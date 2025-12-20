import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/game_config.dart';
import '../models/quote.dart';
import '../services/quote_service.dart';
import '../providers/locale_provider.dart';
import 'package:flutter/services.dart';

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

  // // Obtener variables de forma dinamica
  late List<Map<String, dynamic>> _allSeriesData =
      []; // Todas las series del JSON
  List<String> _selectedSeriesCharacters =
      []; // Personajes de series seleccionadas
  bool _seriesDataLoaded = false;

  // Historial de logs
  List<String> gameLogs = [];

  // Control para tooltip
  bool _isTooltipVisible = false;
  OverlayEntry? _tooltipEntry;

  // Control para diálogo
  bool _dialogShown = false;

  @override
  void initState() {
    super.initState();
    print('🎮 GameScreen initState()');
    // Inicializar puntuaciones según número de jugadores
    final playerCount = widget.config.players.isNotEmpty
        ? widget.config.players.length
        : 1;
    playerScores = List<int>.filled(playerCount, 0);

    // Inicializar estadísticas
    playerStats = List.generate(playerCount, (_) => []);
    characterStats = List.generate(playerCount, (_) => []);

    // Inicializar logs
    gameLogs.add('🎮 Iniciando juego...');
    gameLogs.add('📊 Modo: ${widget.config.gameMode}');
    gameLogs.add('📺 Series: ${widget.config.selectedSeries.join(", ")}');
    gameLogs.add(
      '❓ Preguntas: ${widget.config.questionCount == 0 ? "Sin límite" : widget.config.questionCount}',
    );

    _loadGameQuotes();
  }

  @override
  void dispose() {
    _hideAnswerTooltip();
    super.dispose();
  }

  Future<void> _loadGameQuotes() async {
    try {
      setState(() => isLoading = true);

      // Cargar citas
      final allQuotes = await QuoteService.loadQuotes();

      // Cargar datos de series
      await _loadSeriesData();

      // Filtrar por series seleccionadas
      final filteredQuotes = allQuotes
          .where(
            (quote) =>
                widget.config.selectedSeries.contains(quote.correctSeries),
          )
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

  // MÉTODO para cargar datos de series
  Future<void> _loadSeriesData() async {
    try {
      // Cargar el JSON completo
      final jsonString = await rootBundle.loadString('assets/data/quotes.json');
      final Map<String, dynamic> jsonData = json.decode(jsonString);

      // Obtener todas las series
      _allSeriesData = List<Map<String, dynamic>>.from(jsonData['series']);

      // Obtener personajes de las series seleccionadas
      _selectedSeriesCharacters = _getCharactersFromSelectedSeries();

      _seriesDataLoaded = true;
      _addLog('📊 Cargados datos de ${_allSeriesData.length} series');
    } catch (e) {
      print('Error cargando datos de series: $e');
      _seriesDataLoaded = false;
    }
  }

  // MÉTODO para obtener personajes de series seleccionadas
  List<String> _getCharactersFromSelectedSeries() {
    Set<String> characters = {};

    for (var seriesName in widget.config.selectedSeries) {
      final series = _allSeriesData.firstWhere(
        (s) => s['name'] == seriesName,
        orElse: () => {'characters': []},
      );

      final seriesChars = List<String>.from(series['characters'] ?? []);
      characters.addAll(seriesChars);
    }

    return characters.toList();
  }

  void _addLog(String message) {
    gameLogs.add(
      '${DateTime.now().hour}:${DateTime.now().minute}:${DateTime.now().second} - $message',
    );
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
    if (!_seriesDataLoaded) {
      // Fallback si no se cargaron los datos
      return ['Character 1', 'Character 2', 'Character 3', 'Character 4'];
    }

    // 1. Obtener el personaje correcto de la cita actual
    final currentQuote = gameQuotes[currentQuestion - 1];
    final correctCharacter = currentQuote.character!;

    List<String> options = [correctCharacter];
    List<String> availableCharacters = List.from(_selectedSeriesCharacters);

    // 2. Remover el personaje correcto para no duplicar
    availableCharacters.remove(correctCharacter);

    // 3. Si no hay suficientes personajes en series seleccionadas,
    // buscar personajes de TODAS las series
    if (availableCharacters.length < 3) {
      Set<String> allCharacters = {};

      // Obtener personajes de TODAS las series
      for (var seriesData in _allSeriesData) {
        final chars = List<String>.from(seriesData['characters'] ?? []);
        allCharacters.addAll(chars);
      }

      // Remover el personaje correcto
      allCharacters.remove(correctCharacter);

      // Añadir personajes adicionales
      final additionalChars = allCharacters
          .where((char) => !availableCharacters.contains(char))
          .toList();

      availableCharacters.addAll(additionalChars);
    }

    // 4. Seleccionar 3 personajes incorrectos
    availableCharacters.shuffle();
    for (int i = 0; i < 3 && i < availableCharacters.length; i++) {
      options.add(availableCharacters[i]);
    }

    // 5. Asegurar que siempre haya 4 opciones
    while (options.length < 4) {
      options.add("Character ${options.length}");
    }

    // 6. Mezclar el orden final
    options.shuffle();

    return options;
  }

  void answerQuestion(bool isCorrect, String? answer) {
    setState(() {
      if (currentPhase == 1) {
        // Guardar estadística de serie
        playerStats[currentPlayerIndex].add(isCorrect);

        seriesAnswer = answer;
        seriesCorrect = isCorrect;

        // LOGS PARA DEPURAR
        final playerName =
            widget.config.players.isNotEmpty &&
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
        final playerName =
            widget.config.players.isNotEmpty &&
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

      final characterAttempts = characterStats[i]
          .where((stat) => stat != null)
          .length;
      final correctCharacters = characterStats[i]
          .where((stat) => stat == true)
          .length;

      gameResults.add({
        'playerName': playerNames[i],
        'totalScore': playerScores[i],
        'correctSeries': correctSeries,
        'totalSeries': totalSeries,
        'correctCharacters': correctCharacters,
        'characterAttempts': characterAttempts,
        'seriesPercentage': totalSeries > 0
            ? (correctSeries / totalSeries * 100).round()
            : 0,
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
      print('🔄 Iniciando guardado de resultados...');
      final prefs = await SharedPreferences.getInstance();
      final savedGames = prefs.getStringList('saved_games') ?? [];

      print('📊 Antes del guardado - Total juegos: ${savedGames.length}');

      final gameData = {
        'date': DateTime.now().toIso8601String(),
        'results': gameResults,
        'config': {
          'selectedSeries': widget.config.selectedSeries,
          'gameMode': widget.config.gameMode,
          'questionCount': widget.config.questionCount,
        },
      };

      print('💾 Datos a guardar:');
      print('   📅 Fecha: ${gameData['date']}');
      print('   🎯 Modo: ${widget.config.gameMode}');
      print('   📺 Series: ${widget.config.selectedSeries}');
      print('   👥 Resultados:');
      for (var result in gameResults) {
        print(
          '      👤 ${result['playerName']}: ${result['totalScore']} puntos',
        );
      }

      savedGames.add(json.encode(gameData));

      if (savedGames.length > 50) {
        print('🗑️ Eliminando juego más antiguo (límite: 50 juegos)');
        savedGames.removeAt(0);
      }

      await prefs.setStringList('saved_games', savedGames);

      // Verificar que se guardó
      final verifyGames = prefs.getStringList('saved_games') ?? [];
      print('✅ Después del guardado - Total juegos: ${verifyGames.length}');
    } catch (e) {
      print('❌ Error saving game results: $e');
      print('🔍 Stack trace: $e');
    }
  }

  Future<void> _debugShowSavedGames() async {
    try {
      print('🔍 === DEPURACIÓN: Juegos Guardados ===');

      final prefs = await SharedPreferences.getInstance();
      final savedGames = prefs.getStringList('saved_games') ?? [];

      if (savedGames.isEmpty) {
        print('📭 No hay juegos guardados');
        return;
      }

      print('📂 Total de juegos guardados: ${savedGames.length}');
      print(''); // Línea en blanco para separar

      for (int i = 0; i < savedGames.length; i++) {
        try {
          final dynamic decoded = json.decode(savedGames[i]);

          if (decoded is Map<String, dynamic>) {
            final gameData = decoded;

            print('🎮 Juego ${i + 1}:');
            print('   📅 Fecha: ${gameData['date'] ?? "Desconocida"}');

            if (gameData['config'] is Map<String, dynamic>) {
              final config = gameData['config'] as Map<String, dynamic>;
              print('   🎯 Modo: ${config['gameMode'] ?? "Desconocido"}');
              print('   📺 Series: ${config['selectedSeries'] ?? []}');
            }

            if (gameData['results'] is List) {
              final results = gameData['results'] as List;
              print('   👥 Jugadores: ${results.length}');

              for (var result in results) {
                if (result is Map<String, dynamic>) {
                  print(
                    '      👤 ${result['playerName'] ?? "Desconocido"}: '
                    '${result['totalScore'] ?? 0} puntos',
                  );
                }
              }
            }
          } else {
            print('⚠️ Juego ${i + 1}: Formato inesperado');
          }
        } catch (e) {
          print('❌ Error procesando juego ${i + 1}: $e');
        }
        print(''); // Separador entre juegos
      }

      print('🔍 === FIN DEPURACIÓN ===');
    } catch (e) {
      print('❌ Error crítico leyendo juegos guardados: $e');
    }
  }

  void _showGameOverDialog() {
    if (_dialogShown) {
      print('⚠️ Diálogo ya mostrado, ignorando...');
      return;
    }

    print('📋 Mostrando diálogo de Game Over...');
    _dialogShown = true;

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
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              'Personajes: ${result['correctCharacters']}/${result['characterAttempts']} (${result['characterPercentage']}%)',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),

                  const SizedBox(height: 15),

                  // Opción para guardar resultados (SIMPLIFICADO: siempre guardar)
                  if (widget.config.gameMode == 'individual')
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        'Los resultados se guardarán automáticamente',
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),

                  const SizedBox(height: 10),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  print('🏠 Volviendo al inicio...');
                  Navigator.popUntil(context, ModalRoute.withName('/'));
                },
                child: Text(l10n['backToHome']!),
              ),

              // BOTÓN "JUGAR OTRA VEZ" DESHABILITADO TEMPORALMENTE
              if (widget.config.gameMode == 'individual')
                TextButton(
                  onPressed: () async {
                    print('🎮 Botón "Jugar otra vez" presionado');
                    Navigator.pop(context); // Cerrar el diálogo

                    // Guardar resultados automáticamente
                    await _saveGameResults();

                    // Reiniciar el juego
                    _restartGame();
                  },
                  child: Text(l10n['playAgain']!),
                ),
            ],
          );
        },
      ),
    ).then((value) {
      print('🗑️ Diálogo cerrado');
      _dialogShown = false;
      // Guardar resultados cuando se cierra el diálogo
      if (widget.config.gameMode == 'individual') {
        _saveGameResults();
      }
    });
  }

  void _restartGame() {
    print('🔄 Reiniciando juego...');

    // Resetear todas las variables
    setState(() {
      currentQuestion = 1;
      playerScores = List<int>.filled(
        widget.config.players.isNotEmpty ? widget.config.players.length : 1,
        0,
      );
      currentPlayerIndex = 0;

      // Barajar las citas nuevamente
      gameQuotes.shuffle();

      currentPhase = 1;
      seriesAnswer = null;
      seriesCorrect = null;
      characterOptions = [];
      correctCharacter = null;

      final playerCount = playerScores.length;
      playerStats = List.generate(playerCount, (_) => []);
      characterStats = List.generate(playerCount, (_) => []);

      gameFinished = false;
      gameResults.clear();
      gameLogs.clear();
      gameLogs.add('🔄 Juego reiniciado');

      isLoading = false;
      _dialogShown = false;

      // Preparar la primera pregunta
      if (gameQuotes.isNotEmpty) {
        _prepareCurrentQuestion();
      }
    });

    print('✅ Juego reiniciado exitosamente');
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
                        vertical: 4,
                        horizontal: 0,
                      ),
                      decoration: BoxDecoration(
                        border: index < gameLogs.length - 1
                            ? const Border(
                                bottom: BorderSide(
                                  color: Colors.grey,
                                  width: 0.2,
                                ),
                              )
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

  // =============== FUNCIONES PARA MOSTRAR RESPUESTAS ===============

  void _showAnswerTooltip(
    BuildContext context,
    Quote quote,
    int phase,
    bool fromMouse,
  ) {
    if (!fromMouse) return;
    if (!fromMouse || widget.config.gameMode != 'individual') return;

    if (_isTooltipVisible) return;

    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final offset = renderBox.localToGlobal(Offset.zero);

    _hideAnswerTooltip();

    _isTooltipVisible = true;

    _tooltipEntry = OverlayEntry(
      builder: (context) => Positioned(
        left: offset.dx + 10,
        top: offset.dy + 50,
        child: MouseRegion(
          onExit: (event) => _hideAnswerTooltip(),
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.yellow.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Respuesta correcta:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    phase == 1 ? quote.correctSeries! : quote.character!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade800,
                    ),
                  ),
                  if (phase == 2)
                    Text(
                      'Serie: ${quote.correctSeries!}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    overlay?.insert(_tooltipEntry!);
  }

  void _hideAnswerTooltip() {
    _isTooltipVisible = false;
    if (_tooltipEntry != null) {
      _tooltipEntry!.remove();
      _tooltipEntry = null;
    }
  }

  void _showAnswerDialog(BuildContext context, Quote quote, int phase) {
    final l10n = _getTexts(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.lightbulb_outline, color: Colors.yellow.shade700),
            const SizedBox(width: 10),
            Text(l10n['hint'] ?? 'Pista'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              phase == 1 ? l10n['seriesQuestion']! : l10n['characterQuestion']!,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${phase == 1 ? 'Serie' : 'Personaje'}:',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade700,
                    ),
                  ),
                  Text(
                    phase == 1 ? quote.correctSeries! : quote.character!,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade800,
                    ),
                  ),
                ],
              ),
            ),
            if (phase == 2) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Serie:',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    Text(
                      quote.correctSeries!,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'Esta es la respuesta correcta.',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n['close'] ?? 'Cerrar'),
          ),
          if (widget.config.gameMode == 'individual')
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                answerQuestion(
                  true,
                  phase == 1 ? quote.correctSeries! : quote.character!,
                );
              },
              child: Text(l10n['useAnswer'] ?? 'Usar respuesta'),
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
        'hint': 'Hint',
        'close': 'Close',
        'useAnswer': 'Use answer',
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
        'hint': 'Pista',
        'close': 'Cerrar',
        'useAnswer': 'Usar respuesta',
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
        'yourScore': 'La teva puntuación',
        'winner': 'Guanyador',
        'tie': 'Empat',
        'player': 'Jugador',
        'backToHome': 'Tornar a l\'Inici',
        'playAgain': 'Jugar una altra vegada',
        'saveResults': 'Guardar els meus resultats',
        'loading': 'Carregant...',
        'hint': 'Pista',
        'close': 'Tancar',
        'useAnswer': 'Utilitzar resposta',
      },
    };

    return translations[locale] ?? translations['en']!;
  }

  Widget _buildLoadingScreen() {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  @override
  Widget build(BuildContext context) {
    print(
      '🏗️ GameScreen build() - isLoading: $isLoading, gameFinished: $gameFinished',
    );

    if (isLoading) {
      final l10n = _getTexts(context);
      return Scaffold(
        appBar: AppBar(title: Text(l10n['gameTitle']!)),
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
      print('🏁 Juego terminado, mostrando diálogo...');

      // SOLUCIÓN SIMPLE: Mostrar el diálogo directamente sin banderas complicadas
      WidgetsBinding.instance.addPostFrameCallback((_) {
        print('📅 addPostFrameCallback ejecutado');

        // Resetear la bandera primero
        _dialogShown = false;

        // Mostrar diálogo solo si estamos montados
        if (mounted) {
          _showGameOverDialog();
        }
      });

      // Mientras se muestra el diálogo, mostrar pantalla congelada
      return _buildFrozenGameScreen();
    }

    // Juego en curso - pantalla normal
    return _buildNormalGameScreen();
  }

  Widget _buildFrozenGameScreen() {
    final l10n = _getTexts(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n['gameTitle']!)),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text('Procesando resultados...'),
          ],
        ),
      ),
    );
  }

  Widget _buildNormalGameScreen() {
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
      currentOptions = characterOptions;
      currentQuestionText = l10n['characterQuestion']!;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n['gameTitle']!),
        actions: [
          IconButton(
            icon: const Icon(Icons.list, color: Colors.blue),
            onPressed: _showGameLogs,
            tooltip: 'Ver historial del juego',
          ),
          IconButton(
            icon: const Icon(Icons.storage, color: Colors.green),
            onPressed: _debugShowSavedGames,
            tooltip: 'Depurar juegos guardados',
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
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${l10n['totalScore']!}: ${playerScores.reduce((a, b) => a + b)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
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
                MouseRegion(
                  onEnter: (event) => _showAnswerTooltip(
                    context,
                    currentQuote,
                    currentPhase,
                    true,
                  ),
                  onExit: (event) => _hideAnswerTooltip(),
                  child: GestureDetector(
                    onDoubleTap: () =>
                        _showAnswerDialog(context, currentQuote, currentPhase),
                    child: Text(
                      '"${currentQuote.text}"',
                      style: const TextStyle(
                        fontSize: 20,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Pregunta actual
          Text(
            currentQuestionText,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                    title: Text(option, style: const TextStyle(fontSize: 16)),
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
                setState(() {
                  gameFinished = true;
                });
              },
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPlayerScore({
    required String name,
    required int score,
    required bool isCurrent,
  }) {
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
