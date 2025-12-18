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
            .map((json) => jsonDecode(json) as Map<String, dynamic>)
            .toList()
            .reversed
            .toList(); // Mostrar los más recientes primero
        isLoading = false;
      });
    } catch (e) {
      print('Error loading saved games: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear History'),
        content: const Text('Are you sure you want to delete all saved games?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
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
        'loading': 'Loading...',
      },
      'es': {
        'history': 'Historial de Juegos',
        'noGames': 'No hay juegos guardados',
        'date': 'Fecha',
        'score': 'Puntuación',
        'series': 'Series',
        'clearHistory': 'Borrar Historial',
        'loading': 'Cargando...',
      },
      'ca': {
        'history': 'Historial de Jocs',
        'noGames': 'No hi ha jocs guardats',
        'date': 'Data',
        'score': 'Puntuació',
        'series': 'Sèries',
        'clearHistory': 'Esborrar Historial',
        'loading': 'Carregant...',
      },
    };

    return translations[locale]?[key] ?? translations['en']![key]!;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _getText('', context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('history', context)),
        actions: [
          if (savedGames.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _clearHistory,
              tooltip: _getText('clearHistory', context),
            ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : savedGames.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.history, size: 80, color: Colors.grey),
                      const SizedBox(height: 20),
                      Text(
                        _getText('noGames', context),
                        style:
                            const TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: savedGames.length,
                  itemBuilder: (context, index) {
                    final game = savedGames[index];
                    final date = DateTime.parse(game['date']);
                    final results =
                        List<Map<String, dynamic>>.from(game['results']);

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
                                  '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    game['config']['gameMode'] == 'individual'
                                        ? 'Individual'
                                        : 'Group',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${_getText('series', context)}: ${(game['config']['selectedSeries'] as List).join(', ')}',
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 14),
                            ),
                            const SizedBox(height: 12),
                            ...results.map((result) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '${result['playerName']}: ${result['totalScore']} puntos '
                                  '(${result['correctSeries']}/${result['totalSeries']} series, '
                                  '${result['correctCharacters']}/${result['characterAttempts']} personajes)',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
