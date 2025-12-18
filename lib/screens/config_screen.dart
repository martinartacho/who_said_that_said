import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/game_config.dart';
import '../providers/locale_provider.dart';
import 'game_screen.dart';

class ConfigScreen extends StatefulWidget {
  final List<String>? initialSelectedSeries;

  const ConfigScreen({super.key, this.initialSelectedSeries});

  @override
  _ConfigScreenState createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  List<String> selectedSeries = [];
  String gameMode = 'individual';
  List<TextEditingController> playerControllers = [];
  String timer = 'sin tiempo';
  int questionCount = 5;
  String selectedLanguage = 'en';

  @override
  void initState() {
    super.initState();
    selectedSeries = widget.initialSelectedSeries ?? [];
    playerControllers = [TextEditingController()];

    final provider = Provider.of<LocaleProvider>(context, listen: false);
    selectedLanguage = provider.currentLanguageCode;
  }

  @override
  void dispose() {
    for (var controller in playerControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  String _getText(String key, BuildContext context) {
    final provider = Provider.of<LocaleProvider>(context, listen: false);
    final locale = provider.currentLanguageCode;

    final Map<String, Map<String, String>> translations = {
      'en': {
        'configTitle': 'Game Configuration',
        'selectedSeries': 'Selected Series:',
        'gameMode': 'Game Mode:',
        'individual': 'Individual',
        'group': 'Group (2-4)',
        'players': 'Players:',
        'player': 'Player',
        'addPlayer': '+ Add Player',
        'timer': 'Timer:',
        'noTime': 'No time',
        'questions': 'Number of questions:',
        'noLimit': 'No limit',
        'back': 'Back',
        'startGame': 'Start Game!',
        'language': 'Language:',
        'english': 'English',
        'spanish': 'Spanish',
        'catalan': 'Catalan',
      },
      'es': {
        'configTitle': 'Configuración del Juego',
        'selectedSeries': 'Series seleccionadas:',
        'gameMode': 'Modalidad:',
        'individual': 'Individual',
        'group': 'Grupo (2-4)',
        'players': 'Jugadores:',
        'player': 'Jugador',
        'addPlayer': '+ Añadir jugador',
        'timer': 'Cronómetro:',
        'noTime': 'Sin tiempo',
        'questions': 'Número de preguntas:',
        'noLimit': 'Sin límite',
        'back': 'Atrás',
        'startGame': '¡Comenzar Juego!',
        'language': 'Idioma:',
        'english': 'Inglés',
        'spanish': 'Español',
        'catalan': 'Catalán',
      },
      'ca': {
        'configTitle': 'Configuració del Joc',
        'selectedSeries': 'Sèries seleccionades:',
        'gameMode': 'Modalitat:',
        'individual': 'Individual',
        'group': 'Grup (2-4)',
        'players': 'Jugadors:',
        'player': 'Jugador',
        'addPlayer': '+ Afegir jugador',
        'timer': 'Cronòmetre:',
        'noTime': 'Sense temps',
        'questions': 'Nombre de preguntes:',
        'noLimit': 'Sense límit',
        'back': 'Enrere',
        'startGame': 'Començar Joc!',
        'language': 'Idioma:',
        'english': 'Anglès',
        'spanish': 'Espanyol',
        'catalan': 'Català',
      },
    };

    return translations[locale]?[key] ?? translations['en']![key]!;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<LocaleProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('configTitle', context)), // Usando traducción
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // SELECTOR DE IDIOMA
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getText('language', context),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<String>(
                    value: selectedLanguage,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(
                        value: 'en',
                        child: Text(_getText('english', context)),
                      ),
                      DropdownMenuItem(
                        value: 'es',
                        child: Text(_getText('spanish', context)),
                      ),
                      DropdownMenuItem(
                        value: 'ca',
                        child: Text(_getText('catalan', context)),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        selectedLanguage = value!;
                      });
                      provider.setLanguageByCode(value!);
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Series seleccionadas
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getText('selectedSeries', context),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: selectedSeries
                        .map((series) => Chip(label: Text(series)))
                        .toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Modalidad de juego
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getText('gameMode', context),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile(
                          title: Text(_getText('individual', context)),
                          value: 'individual',
                          groupValue: gameMode,
                          onChanged: (value) {
                            setState(() => gameMode = value.toString());
                          },
                        ),
                      ),
                      Expanded(
                        child: RadioListTile(
                          title: Text(_getText('group', context)),
                          value: 'group',
                          groupValue: gameMode,
                          onChanged: (value) {
                            setState(() => gameMode = value.toString());
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Jugadores (solo para grupo)
          if (gameMode == 'group') ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getText('players', context),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    ...playerControllers.asMap().entries.map((entry) {
                      final index = entry.key;
                      final controller = entry.value;
                      return Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: controller,
                              decoration: InputDecoration(
                                hintText:
                                    '${_getText('player', context)} ${index + 1}',
                              ),
                            ),
                          ),
                          if (playerControllers.length > 1)
                            IconButton(
                              icon: const Icon(Icons.remove),
                              onPressed: () {
                                setState(() {
                                  controller.dispose();
                                  playerControllers.removeAt(index);
                                });
                              },
                            ),
                        ],
                      );
                    }).toList(),
                    if (playerControllers.length < 4)
                      TextButton(
                        onPressed: () {
                          setState(() {
                            playerControllers.add(TextEditingController());
                          });
                        },
                        child: Text(_getText('addPlayer', context)),
                      ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Cronómetro
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getText('timer', context),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  DropdownButton<String>(
                    value: timer,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(
                        value: 'sin tiempo',
                        child: Text(_getText('noTime', context)),
                      ),
                      const DropdownMenuItem(
                        value: '15s',
                        child: Text('15s'),
                      ),
                      const DropdownMenuItem(
                        value: '30s',
                        child: Text('30s'),
                      ),
                      const DropdownMenuItem(
                        value: '45s',
                        child: Text('45s'),
                      ),
                    ].toList(),
                    onChanged: (value) {
                      setState(() => timer = value!);
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Número de preguntas
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getText('questions', context),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  DropdownButton<int>(
                    value: questionCount,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(
                        value: 5,
                        child: Text('5'),
                      ),
                      const DropdownMenuItem(
                        value: 10,
                        child: Text('10'),
                      ),
                      const DropdownMenuItem(
                        value: 15,
                        child: Text('15'),
                      ),
                      const DropdownMenuItem(
                        value: 20,
                        child: Text('20'),
                      ),
                      DropdownMenuItem(
                        value: 0,
                        child: Text(_getText('noLimit', context)),
                      ),
                    ].toList(),
                    onChanged: (value) {
                      setState(() => questionCount = value!);
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Botones
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(_getText('back', context)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final players = playerControllers
                        .map((c) => c.text.trim())
                        .where((text) => text.isNotEmpty)
                        .toList();

                    // Si es individual y no hay jugadores, añadir "Player 1"
                    if (gameMode == 'individual' && players.isEmpty) {
                      players.add(_getText('player', context) + ' 1');
                    }

                    final config = GameConfig(
                      selectedSeries: selectedSeries,
                      gameMode: gameMode,
                      players: players,
                      timer: timer,
                      questionCount: questionCount,
                    );

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => GameScreen(config: config),
                      ),
                    );
                  },
                  child: Text(_getText('startGame', context)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
