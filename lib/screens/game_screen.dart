import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/game_config.dart';
import '../models/quote.dart';
import '../services/quote_service.dart';
import '../providers/locale_provider.dart';

class GameScreen extends StatefulWidget {
  final GameConfig config;

  const GameScreen({super.key, required this.config});

  @override
  _GameScreenState createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  // Variables del juego
  int currentQuestion = 1;
  List<int> playerScores = [0];
  int currentPlayerIndex = 0;
  List<Quote> gameQuotes = [];
  bool isLoading = true;
  String errorMessage = '';

  // Variables para la lógica de dos preguntas por cita
  int currentPhase = 1;
  String? seriesAnswer;
  bool? seriesCorrect;
  List<String> characterOptions = [];
  String? correctCharacter;

  // Variables para estadísticas
  List<List<bool>> playerStats = [];
  List<List<bool?>> characterStats = [];
  bool gameFinished = false;
  List<Map<String, dynamic>> gameResults = [];

  // Historial de logs
  List<String> gameLogs = [];

  @override
  void initState() {
    super.initState();
    // Inicializar puntuaciones según número de jugadores
    final playerCount =
        widget.config.players.isNotEmpty ? widget.config.players.length : 1;
    playerScores = List<int>.filled(playerCount, 0);

    // Inicializar estadísticas
    playerStats = List.generate(playerCount, (_) => []);
    characterStats = List.generate(playerCount, (_) => []);

    // Inicializar logs
    gameLogs.add('🎮 Iniciando juego...');
    gameLogs.add('📊 Modo: ${widget.config.gameMode}');
    gameLogs.add('📺 Series: ${widget.config.selectedSeries.join(", ")}');
    gameLogs.add(
        '❓ Preguntas: ${widget.config.questionCount == 0 ? "Sin límite" : widget.config.questionCount}');

    _loadGameQuotes();
  }

  Future<void> _loadGameQuotes() async {
    try {
      setState(() => isLoading = true);

      final allQuotes = await QuoteService.loadQuotes();

      // Filtrar por series seleccionadas
      final filteredQuotes = allQuotes
          .where((quote) =>
              widget.config.selectedSeries.contains(quote.correctSeries))
          .toList();

      if (filteredQuotes.isEmpty) {
        gameQuotes = allQuotes;
      } else {
        gameQuotes = filteredQuotes;
      }

      gameQuotes.shuffle();

      if (widget.config.questionCount > 0 &&
          gameQuotes.length > widget.config.questionCount) {
        gameQuotes = gameQuotes.take(widget.config.questionCount).toList();
      }

      _addLog('📚 Cargadas ${gameQuotes.length} citas');
      _prepareCurrentQuestion();

      setState(() => isLoading = false);
    } catch (e) {
      setState(() {
        errorMessage = 'Error cargando las citas: $e';
        isLoading = false;
        gameQuotes = QuoteService.getDefaultQuotes();
        _prepareCurrentQuestion();
      });
    }
  }

  void _addLog(String message) {
    gameLogs.add(
        '${DateTime.now().hour}:${DateTime.now().minute}:${DateTime.now().second} - $message');
    // Mantener solo los últimos 20 logs
    if (gameLogs.length > 20) {
      gameLogs.removeAt(0);
    }
  }

  void _prepareCurrentQuestion() {
    if (gameQuotes.isEmpty) return;

    final currentQuote = gameQuotes[currentQuestion - 1];
    correctCharacter = currentQuote.character;

    if (currentPhase == 2) {
      // Siempre preparar opciones de personajes
      final seriesToUse = seriesAnswer ?? currentQuote.correctSeries;
      characterOptions = _getCharacterOptionsForSeries(seriesToUse);

      if (!characterOptions.contains(correctCharacter)) {
        characterOptions.add(correctCharacter!);
      }
      characterOptions.shuffle();

      _addLog('🔍 Pregunta $currentQuestion - Fase 2: Personajes preparados');
    } else {
      _addLog('🔍 Pregunta $currentQuestion - Fase 1: Adivinar serie');
    }
  }

  List<String> _getCharacterOptionsForSeries(String series) {
    final Map<String, List<String>> seriesCharacters = {
      'The Office': [
        'Michael Scott',
        'Dwight Schrute',
        'Jim Halpert',
        'Pam Beesly',
        'Andy Bernard',
        'Stanley Hudson'
      ],
      'Friends': [
        'Joey Tribbiani',
        'Ross Geller',
        'Chandler Bing',
        'Phoebe Buffay',
        'Monica Geller',
        'Rachel Green'
      ],
      'Parks and Recreation': [
        'Leslie Knope',
        'Ron Swanson',
        'April Ludgate',
        'Andy Dwyer',
        'Tom Haverford'
      ],
      'The Good Place': [
        'Eleanor Shellstrop',
        'Chidi Anagonye',
        'Tahani Al-Jamil',
        'Jason Mendoza'
      ],
      'Brooklyn 99': [
        'Jake Peralta',
        'Raymond Holt',
        'Amy Santiago',
        'Rosa Diaz',
        'Terry Jeffords'
      ],
    };

    return seriesCharacters[series] ??
        ['Character 1', 'Character 2', 'Character 3', 'Character 4'];
  }

  void answerQuestion(bool isCorrect, String? answer) {
    setState(() {
      if (currentPhase == 1) {
        // Guardar estadística de serie
        playerStats[currentPlayerIndex].add(isCorrect);

        seriesAnswer = answer;
        seriesCorrect = isCorrect;

        // LOGS PARA DEPURAR
        final playerName = widget.config.players.isNotEmpty &&
                currentPlayerIndex < widget.config.players.length
            ? widget.config.players[currentPlayerIndex]
            : 'Jugador ${currentPlayerIndex + 1}';

        if (isCorrect) {
          playerScores[currentPlayerIndex] += 1;
          final log = '✅ $playerName: Acertó serie "$answer". +1 punto';
          print(log);
          _addLog(log);
        } else {
          final correctSeries = gameQuotes[currentQuestion - 1].correctSeries;
          final log =
              '❌ $playerName: Error. Serie correcta: "$correctSeries". Eligió: "$answer"';
          print(log);
          _addLog(log);
        }

        currentPhase = 2;
        _prepareCurrentQuestion();
      } else {
        // Guardar estadística de personaje
        final playerName = widget.config.players.isNotEmpty &&
                currentPlayerIndex < widget.config.players.length
            ? widget.config.players[currentPlayerIndex]
            : 'Jugador ${currentPlayerIndex + 1}';

        if (seriesCorrect == true) {
          // Solo sumar puntos si acertó la serie
          characterStats[currentPlayerIndex].add(isCorrect);
          if (isCorrect) {
            playerScores[currentPlayerIndex] += 1;
            final log =
                '✅ $playerName: Acertó personaje "$answer". +1 punto adicional';
            print(log);
            _addLog(log);
          } else {
            final log =
                '❌ $playerName: Error. Personaje correcto: "$correctCharacter". Eligió: "$answer"';
            print(log);
            _addLog(log);
          }
        } else {
          // No acertó serie: NO sumar puntos, pero registrar intento
          characterStats[currentPlayerIndex].add(isCorrect);
          if (isCorrect) {
            final log =
                '❓ $playerName: Acertó personaje "$answer" PERO no había acertado serie. 0 puntos';
            print(log);
            _addLog(log);
          } else {
            final correctSeries = gameQuotes[currentQuestion - 1].correctSeries;
            final log =
                '❓ $playerName: Error personaje "$answer". Serie incorrecta: "$seriesAnswer" vs "$correctSeries"';
            print(log);
            _addLog(log);
          }
        }

        // Pasar a siguiente pregunta
        _nextQuestion();
      }
    });
  }

  void _nextQuestion() {
    setState(() {
      seriesAnswer = null;
      seriesCorrect = null;
      characterOptions = [];
      correctCharacter = null;
      currentPhase = 1;

      if (currentQuestion < gameQuotes.length) {
        currentQuestion++;

        if (playerScores.length > 1) {
          currentPlayerIndex = (currentPlayerIndex + 1) % playerScores.length;
        }

        _addLog('➡️ Pasando a pregunta $currentQuestion/${gameQuotes.length}');
        _prepareCurrentQuestion();
      } else {
        _prepareGameResults();
        gameFinished = true;
        _addLog('🏁 Juego terminado!');
      }
    });
  }

  void _prepareGameResults() {
    gameResults.clear();

    final playerNames = widget.config.players.isNotEmpty
        ? widget.config.players
        : ['${_getTexts(context)['player'] ?? 'Player'} 1'];

    for (int i = 0; i < playerScores.length; i++) {
      final correctSeries = playerStats[i].where((correct) => correct).length;
      final totalSeries = playerStats[i].length;

      final characterAttempts =
          characterStats[i].where((stat) => stat != null).length;
      final correctCharacters =
          characterStats[i].where((stat) => stat == true).length;

      gameResults.add({
        'playerName': playerNames[i],
        'totalScore': playerScores[i],
        'correctSeries': correctSeries,
        'totalSeries': totalSeries,
        'correctCharacters': correctCharacters,
        'characterAttempts': characterAttempts,
        'seriesPercentage':
            totalSeries > 0 ? (correctSeries / totalSeries * 100).round() : 0,
        'characterPercentage': characterAttempts > 0
            ? (correctCharacters / characterAttempts * 100).round()
            : 0,
        'timestamp': DateTime.now().toIso8601String(),
        'gameMode': widget.config.gameMode,
        'seriesCount': widget.config.selectedSeries.length,
        'totalQuestions': gameQuotes.length,
      });
    }
  }

  Future<void> _saveGameResults() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedGames = prefs.getStringList('saved_games') ?? [];

      final gameData = {
        'date': DateTime.now().toIso8601String(),
        'results': gameResults,
        'config': {
          'selectedSeries': widget.config.selectedSeries,
          'gameMode': widget.config.gameMode,
          'questionCount': widget.config.questionCount,
        },
      };

      savedGames.add(json.encode(gameData));

      if (savedGames.length > 50) {
        savedGames.removeAt(0);
      }

      await prefs.setStringList('saved_games', savedGames);
    } catch (e) {
      print('Error saving game results: $e');
    }
  }

  void _showGameOverDialog() {
    final l10n = _getTexts(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          bool saveResults = true;

          return AlertDialog(
            title: Text(l10n['gameOver']!),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n['finalScore']!,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 10),

                  // Estadísticas por jugador
                  ...gameResults.asMap().entries.map((entry) {
                    final result = entry.value;
                    final index = entry.key;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${result['playerName']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Colors.blue,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${l10n['totalScore']!}: ${result['totalScore']} puntos',
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Series: ${result['correctSeries']}/${result['totalSeries']} (${result['seriesPercentage']}%)',
                              style: const TextStyle(
                                  fontSize: 14, color: Colors.grey),
                            ),
                            Text(
                              'Personajes: ${result['correctCharacters']}/${result['characterAttempts']} (${result['characterPercentage']}%)',
                              style: const TextStyle(
                                  fontSize: 14, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),

                  const SizedBox(height: 15),

                  // Opción para guardar resultados
                  if (widget.config.gameMode == 'individual')
                    CheckboxListTile(
                      title: Text(l10n['saveResults']!),
                      value: saveResults,
                      onChanged: (value) {
                        setState(() {
                          saveResults = value ?? true;
                        });
                      },
                    ),

                  const SizedBox(height: 10),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.popUntil(context, ModalRoute.withName('/')),
                child: Text(l10n['backToHome']!),
              ),
              if (widget.config.gameMode == 'individual')
                TextButton(
                  onPressed: () async {
                    if (saveResults) {
                      await _saveGameResults();
                    }
                    Navigator.pop(context);
                    setState(() {
                      currentQuestion = 1;
                      playerScores = List<int>.filled(playerScores.length, 0);
                      currentPlayerIndex = 0;
                      gameQuotes.shuffle();
                      currentPhase = 1;
                      seriesAnswer = null;
                      seriesCorrect = null;
                      characterOptions = [];
                      correctCharacter = null;
                      playerStats =
                          List.generate(playerScores.length, (_) => []);
                      characterStats =
                          List.generate(playerScores.length, (_) => []);
                      gameFinished = false;
                      gameResults.clear();
                      gameLogs.clear();
                      gameLogs.add('🔄 Juego reiniciado');
                      _prepareCurrentQuestion();
                    });
                  },
                  child: Text(l10n['playAgain']!),
                ),
            ],
          );
        },
      ),
    );
  }

  void _showGameLogs() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.history, color: Colors.blue),
            SizedBox(width: 10),
            Text('Historial del Juego'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: gameLogs.isEmpty
              ? const Center(
                  child: Text(
                    'Aún no hay actividad registrada',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  itemCount: gameLogs.length,
                  itemBuilder: (context, index) {
                    final log = gameLogs[index];
                    final isError = log.contains('❌') || log.contains('❓');
                    final isSuccess = log.contains('✅');

                    return Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 0),
                      decoration: BoxDecoration(
                        border: index < gameLogs.length - 1
                            ? const Border(
                                bottom:
                                    BorderSide(color: Colors.grey, width: 0.2))
                            : null,
                      ),
                      child: Text(
                        log,
                        style: TextStyle(
                          fontSize: 12,
                          color: isError
                              ? Colors.red.shade700
                              : isSuccess
                                  ? Colors.green.shade700
                                  : Colors.grey.shade700,
                          fontFamily: 'Monospace',
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Map<String, String> _getTexts(BuildContext context) {
    final provider = Provider.of<LocaleProvider>(context, listen: false);
    final locale = provider.currentLanguageCode;

    final Map<String, Map<String, String>> translations = {
      'en': {
        'gameTitle': 'Who Said That?',
        'question': 'Question',
        'totalScore': 'Total Score',
        'turn': 'Turn of',
        'seriesQuestion': 'Which series does this quote belong to?',
        'characterQuestion': 'Which character said this?',
        'next': 'Next',
        'finish': 'Finish Game',
        'gameOver': 'Game Over!',
        'finalScore': 'Final Score:',
        'yourScore': 'Your score',
        'winner': 'Winner',
        'tie': 'Tie',
        'player': 'Player',
        'backToHome': 'Back to Home',
        'playAgain': 'Play Again',
        'saveResults': 'Save my results',
        'loading': 'Loading...',
      },
      'es': {
        'gameTitle': '¿Quién Dijo Eso?',
        'question': 'Pregunta',
        'totalScore': 'Puntuación Total',
        'turn': 'Turno de',
        'seriesQuestion': '¿A qué serie pertenece esta cita?',
        'characterQuestion': '¿Qué personaje dijo esto?',
        'next': 'Siguiente',
        'finish': 'Finalizar Juego',
        'gameOver': '¡Juego Terminado!',
        'finalScore': 'Puntuación final:',
        'yourScore': 'Tu puntuación',
        'winner': 'Ganador',
        'tie': 'Empate',
        'player': 'Jugador',
        'backToHome': 'Volver al Inicio',
        'playAgain': 'Jugar otra vez',
        'saveResults': 'Guardar mis resultados',
        'loading': 'Cargando...',
      },
      'ca': {
        'gameTitle': 'Qui Va Dir Això?',
        'question': 'Pregunta',
        'totalScore': 'Puntuació Total',
        'turn': 'Torn de',
        'seriesQuestion': 'A quina sèrie pertany aquesta cita?',
        'characterQuestion': 'Quin personatge va dir això?',
        'next': 'Següent',
        'finish': 'Finalitzar Joc',
        'gameOver': 'Joc Acabat!',
        'finalScore': 'Puntuació final:',
        'yourScore': 'La teva puntuació',
        'winner': 'Guanyador',
        'tie': 'Empat',
        'player': 'Jugador',
        'backToHome': 'Tornar a l\'Inici',
        'playAgain': 'Jugar una altra vegada',
        'saveResults': 'Guardar els meus resultats',
        'loading': 'Carregant...',
      },
    };

    return translations[locale] ?? translations['en']!;
  }

  Widget _buildLoadingScreen() {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      final l10n = _getTexts(context);
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(l10n['loading']!),
            ],
          ),
        ),
      );
    }

    if (errorMessage.isNotEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error, color: Colors.red, size: 50),
                const SizedBox(height: 20),
                Text(
                  errorMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Volver'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (gameQuotes.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('No Quotes')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No quotes available for selected series.'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Change Series'),
              ),
            ],
          ),
        ),
      );
    }

    // Si el juego ha terminado, mostrar pantalla de resultados
    if (gameFinished) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showGameOverDialog();
      });

      return _buildLoadingScreen();
    }

    final l10n = _getTexts(context);
    final currentQuote = gameQuotes[currentQuestion - 1];

    final playerNames = widget.config.players.isNotEmpty
        ? widget.config.players
        : ['${l10n['player']!} 1'];

    List<String> currentOptions = [];
    String currentQuestionText = '';

    if (currentPhase == 1) {
      currentOptions = widget.config.selectedSeries;
      currentQuestionText = l10n['seriesQuestion']!;
    } else {
      // SIEMPRE mostrar pregunta de personaje
      currentOptions = characterOptions;
      currentQuestionText = l10n['characterQuestion']!;

      // Añadir mensaje informativo si no acertó serie
      if (seriesCorrect == false) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final playerName = widget.config.players.isNotEmpty &&
                  currentPlayerIndex < widget.config.players.length
              ? widget.config.players[currentPlayerIndex]
              : 'Jugador ${currentPlayerIndex + 1}';
          _addLog(
              '⚠️ $playerName: Intentando personaje (sin puntos por no acertar serie)');
        });
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n['gameTitle']!),
        actions: [
          // Botón para ver historial de logs
          IconButton(
            icon: const Icon(Icons.history, color: Colors.blue),
            onPressed: _showGameLogs,
            tooltip: 'Ver historial',
          ),
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () =>
                Navigator.popUntil(context, ModalRoute.withName('/')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Encabezado
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${l10n['question']!} $currentQuestion/${gameQuotes.length}',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '${l10n['totalScore']!}: ${playerScores.reduce((a, b) => a + b)}',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Turno del jugador
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.person, color: Colors.blue),
                const SizedBox(width: 10),
                Text(
                  '${l10n['turn']!}: ${playerNames[currentPlayerIndex]}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                const Spacer(),
                // Indicador de fase
                Chip(
                  label: Text(
                    currentPhase == 1 ? 'Serie' : 'Personaje',
                    style: const TextStyle(fontSize: 12),
                  ),
                  backgroundColor: currentPhase == 1
                      ? Colors.blue.shade100
                      : Colors.green.shade100,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Marcador - Versión compacta
          if (playerScores.length > 1)
            SizedBox(
              height: 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4.0, bottom: 4.0),
                    child: Text(
                      'Marcadores:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: playerScores.asMap().entries.map((entry) {
                          final index = entry.key;
                          final score = entry.value;
                          final isCurrent = currentPlayerIndex == index;

                          return Container(
                            margin: const EdgeInsets.only(right: 8),
                            child: _buildPlayerScore(
                              name: playerNames.length > index
                                  ? playerNames[index]
                                  : 'J ${index + 1}',
                              score: score,
                              isCurrent: isCurrent,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (playerScores.length == 1)
            SizedBox(
              height: 100,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Text(
                      'Tu puntuación:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: _buildPlayerScore(
                        name: playerNames[0],
                        score: playerScores[0],
                        isCurrent: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),

          // Cita
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              children: [
                const Icon(Icons.format_quote, size: 30, color: Colors.grey),
                const SizedBox(height: 10),
                Text(
                  '"${currentQuote.text}"',
                  style: const TextStyle(
                    fontSize: 20,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Pregunta actual
          Text(
            currentQuestionText,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 20),

          // Opciones de respuesta
          SizedBox(
            height: 200,
            child: ListView.builder(
              itemCount: currentOptions.length,
              itemBuilder: (context, index) {
                final option = currentOptions[index];
                final isCorrect = currentPhase == 1
                    ? option == currentQuote.correctSeries
                    : option == correctCharacter;

                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    title: Text(
                      option,
                      style: const TextStyle(fontSize: 16),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () => answerQuestion(isCorrect, option),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 40),

          // Botón finalizar
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.stop),
              label: Text(l10n['finish']!),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () {
                _prepareGameResults();
                _showGameOverDialog();
              },
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPlayerScore(
      {required String name, required int score, required bool isCurrent}) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isCurrent ? Colors.blue.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isCurrent ? Colors.blue : Colors.grey.shade300,
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              name,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isCurrent ? Colors.blue : Colors.grey.shade800,
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$score',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isCurrent ? Colors.blue : Colors.grey.shade800,
            ),
          ),
        ],
      ),
    );
  }
}
