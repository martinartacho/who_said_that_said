import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../providers/locale_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> savedGames = [];
  bool isLoading = true;
  bool hasError = false;

  @override
  void initState() {
    super.initState();
    _loadSavedGames();
  }

  Future<void> _loadSavedGames() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedGamesJson = prefs.getStringList('saved_games') ?? [];

      setState(() {
        savedGames = savedGamesJson
            .map((json) {
              try {
                return jsonDecode(json) as Map<String, dynamic>;
              } catch (e) {
                print('Error decoding JSON: $e');
                return <String, dynamic>{};
              }
            })
            .where((game) => game.isNotEmpty)
            .toList()
            .reversed
            .toList(); // Mostrar los más recientes primero
        isLoading = false;
      });
    } catch (e) {
      print('Error loading saved games: $e');
      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  Future<void> _clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('clearHistory', context)),
        content: Text(_getText('confirmClear', context)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_getText('cancel', context)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_getText('delete', context),
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('saved_games');
      setState(() {
        savedGames.clear();
      });
    }
  }

  String _getText(String key, BuildContext context) {
    final provider = Provider.of<LocaleProvider>(context, listen: false);
    final locale = provider.currentLanguageCode;

    final Map<String, Map<String, String>> translations = {
      'en': {
        'history': 'Game History',
        'noGames': 'No saved games yet',
        'date': 'Date',
        'score': 'Score',
        'series': 'Series',
        'clearHistory': 'Clear History',
        'confirmClear': 'Are you sure you want to delete all saved games?',
        'loading': 'Loading...',
        'cancel': 'Cancel',
        'delete': 'Delete',
        'error': 'Error loading history',
        'individual': 'Individual',
        'group': 'Group',
        'points': 'points',
      },
      'es': {
        'history': 'Historial de Juegos',
        'noGames': 'No hay juegos guardados',
        'date': 'Fecha',
        'score': 'Puntuación',
        'series': 'Series',
        'clearHistory': 'Borrar Historial',
        'confirmClear':
            '¿Estás seguro de que quieres borrar todos los juegos guardados?',
        'loading': 'Cargando...',
        'cancel': 'Cancelar',
        'delete': 'Eliminar',
        'error': 'Error cargando historial',
        'individual': 'Individual',
        'group': 'Grupo',
        'points': 'puntos',
      },
      'ca': {
        'history': 'Historial de Jocs',
        'noGames': 'No hi ha jocs guardats',
        'date': 'Data',
        'score': 'Puntuació',
        'series': 'Sèries',
        'clearHistory': 'Esborrar Historial',
        'confirmClear':
            '¿Estàs segur de que vols esborrar tots els jocs guardats?',
        'loading': 'Carregant...',
        'cancel': 'Cancel·lar',
        'delete': 'Eliminar',
        'error': 'Error carregant historial',
        'individual': 'Individual',
        'group': 'Grup',
        'points': 'punts',
      },
    };

    return translations[locale]?[key] ?? translations['en']![key]!;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('history', context)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (savedGames.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _clearHistory,
              tooltip: _getText('clearHistory', context),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(_getText('loading', context)),
          ],
        ),
      );
    }

    if (hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 80, color: Colors.red),
            const SizedBox(height: 20),
            Text(
              _getText('error', context),
              style: const TextStyle(fontSize: 18, color: Colors.red),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _loadSavedGames,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (savedGames.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.history_toggle_off, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            Text(
              _getText('noGames', context),
              style: const TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: savedGames.length,
      itemBuilder: (context, index) {
        final game = savedGames[index];

        // Validar que el juego tiene los datos necesarios
        if (game.isEmpty ||
            game['date'] == null ||
            game['results'] == null ||
            game['config'] == null) {
          return const SizedBox(); // Saltar juegos inválidos
        }

        try {
          final date = DateTime.parse(game['date']);
          final results = List<Map<String, dynamic>>.from(game['results']);
          final config = Map<String, dynamic>.from(game['config']);

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${date.day}/${date.month}/${date.year} '
                        '${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      Chip(
                        label: Text(
                          config['gameMode'] == 'individual'
                              ? _getText('individual', context)
                              : _getText('group', context),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (config['selectedSeries'] != null &&
                      (config['selectedSeries'] as List).isNotEmpty)
                    Text(
                      '${_getText('series', context)}: '
                      '${(config['selectedSeries'] as List).join(', ')}',
                      style: const TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  const SizedBox(height: 12),
                  ...results.map((result) {
                    final playerName = result['playerName'] ?? 'Unknown';
                    final totalScore = result['totalScore'] ?? 0;
                    final correctSeries = result['correctSeries'] ?? 0;
                    final totalSeries = result['totalSeries'] ?? 0;
                    final correctCharacters = result['correctCharacters'] ?? 0;
                    final characterAttempts = result['characterAttempts'] ?? 0;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$playerName: $totalScore ${_getText('points', context)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(
                              '($correctSeries/$totalSeries ${_getText('series', context).toLowerCase()}, '
                              '$correctCharacters/$characterAttempts characters)',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          );
        } catch (e) {
          print('Error displaying game $index: $e');
          return const SizedBox(); // Saltar este juego si hay error
        }
      },
    );
  }
}
