import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config_screen.dart';
import '../services/quote_service.dart';
import '../providers/locale_provider.dart';
import 'history_screen.dart';
import 'about_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<String> allSeries = [];
  List<String> selectedSeries = [];

  @override
  void initState() {
    super.initState();
    _loadSeries();
  }

  Future<void> _loadSeries() async {
    try {
      final availableSeries = await QuoteService.getAvailableSeries();
      setState(() {
        allSeries = availableSeries;
        if (allSeries.isEmpty) {
          allSeries = [
            'The Office',
            'Parks and Recreation',
            'Friends',
            'The Good Place',
            'Fleabag',
            'Brooklyn 99',
            'Schitt\'s Creek',
            'The Marvelous Mrs. Maisel',
            'Over the Garden Wall',
            'Avatar: The Last Airbender',
            'What We Do in the Shadows',
            'Derry Girls',
            'Twin Peaks',
            'Futurama',
          ];
        }
      });
    } catch (e) {
      print('Error loading series: $e');
      setState(() {
        allSeries = [
          'The Office',
          'Parks and Recreation',
          'Friends',
          'The Good Place',
          'Fleabag',
          'Brooklyn 99',
          'Schitt\'s Creek',
          'The Marvelous Mrs. Maisel',
          'Over the Garden Wall',
          'Avatar: The Last Airbender',
          'What We Do in the Shadows',
          'Derry Girls',
          'Twin Peaks',
          'Futurama',
        ];
      });
    }
  }

  // Función para obtener textos según idioma
  String _getText(String key, BuildContext context) {
    final provider = Provider.of<LocaleProvider>(context, listen: false);
    final locale = provider.currentLanguageCode;

    final Map<String, Map<String, String>> translations = {
      'en': {
        'appTitle': 'Who Said That?',
        'selectSeries': 'Select 2-3 series to play',
        'loading': 'Loading...',
        'maxSeries': 'Maximum 3 series selected',
        'continue': 'Continue to Settings',
        'settings': 'Settings',
      },
      'es': {
        'appTitle': '¿Quién Dijo Eso?',
        'selectSeries': 'Selecciona 2-3 series para jugar',
        'loading': 'Cargando...',
        'maxSeries': 'Máximo 3 series seleccionadas',
        'continue': 'Continuar a Configuración',
        'settings': 'Configuración',
      },
      'ca': {
        'appTitle': 'Qui Va Dir Això?',
        'selectSeries': 'Selecciona 2-3 sèries per jugar',
        'loading': 'Carregant...',
        'maxSeries': 'Màxim 3 sèries seleccionades',
        'continue': 'Continuar a Configuració',
        'settings': 'Configuració',
      },
    };

    return translations[locale]?[key] ?? translations['en']![key]!;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('appTitle', context)),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline), // Icono de información
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AboutScreen()),
              );
            },
            tooltip: 'About', // Cambia tooltip
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => HistoryScreen()),
              );
            },
            tooltip: 'History',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ConfigScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              _getText('selectSeries', context),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          if (allSeries.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 20),
                    Text(_getText('loading', context)),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: allSeries.length,
                itemBuilder: (context, index) {
                  final series = allSeries[index];
                  final isSelected = selectedSeries.contains(series);

                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    color: isSelected ? Colors.blue[100] : null,
                    child: ListTile(
                      title: Text(series),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : null,
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            selectedSeries.remove(series);
                          } else if (selectedSeries.length < 4) {
                            selectedSeries.add(series);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(_getText('maxSeries', context)),
                              ),
                            );
                          }
                        });
                      },
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: selectedSeries.length >= 2 && allSeries.isNotEmpty
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ConfigScreen(
                            initialSelectedSeries: selectedSeries,
                          ),
                        ),
                      );
                    }
                  : null,
              icon: const Icon(Icons.play_arrow, size: 24),
              label: Text(
                _getText('continue', context),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 60),
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
