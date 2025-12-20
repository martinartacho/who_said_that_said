import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/locale_provider.dart';
// import 'package:package_info_plus/package_info_plus.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  String _getText(String key, BuildContext context) {
    final provider = Provider.of<LocaleProvider>(context, listen: false);
    final locale = provider.currentLanguageCode;

    final Map<String, Map<String, String>> translations = {
      'en': {
        'aboutTitle': 'About the App',
        'description':
            'Test your knowledge of TV series quotes! Guess which character said each phrase.',
        'tutoredMode': 'Tutored Mode:',
        'tutoredDesc':
            'In this mode, you can select specific series to focus your learning on particular shows.',
        'acknowledgments': 'Acknowledgments',
        'originalIdea': 'Original idea by Raquel Duarte',
        'techLead': 'Tech Lead by Blai Martín',
        'development': 'Development by hartacho.com',
        'version': 'Version 1.0.0',
        'back': 'Back',
      },
      'es': {
        'aboutTitle': 'Acerca de la App',
        'description':
            '¡Pon a prueba tu conocimiento de citas de series de TV! Adivina qué personaje dijo cada frase.',
        'tutoredMode': 'Modo Tutorizado:',
        'tutoredDesc':
            'En este modo, puedes seleccionar series específicas para enfocar tu aprendizaje en programas particulares.',
        'acknowledgments': 'Agradecimientos',
        'originalIdea': 'Idea original de Raquel Duarte',
        'techLead': 'Responsable tecnològic by Blai Martín',
        'development': 'Desarrollo por hartacho.com',
        'version': 'Versión 1.0.0',
        'back': 'Atrás',
      },
      'ca': {
        'aboutTitle': 'Quant a l\'App',
        'description':
            '¡Posa a prova el teu coneixement de cites de sèries de TV! Endevina quin personatge va dir cada frase.',
        'tutoredMode': 'Mode Tutoritzat:',
        'tutoredDesc':
            'En aquest mode, pots seleccionar sèries específiques per enfocar el teu aprenentatge en programes particulars.',
        'acknowledgments': 'Agraïments',
        'originalIdea': 'Idea original de Raquel Duarte',
        'techLead': 'Responsable tecnològic by Blai Martín',
        'development': 'Desenvolupament per hartacho.com',
        'version': 'Versió 1.0.0',
        'back': 'Enrere',
      },
    };

    return translations[locale]?[key] ?? translations['en']![key]!;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('aboutTitle', context)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Logo o icono
            Center(
              child: Container(
                margin: const EdgeInsets.only(bottom: 30),
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.movie,
                  size: 60,
                  color: Colors.white,
                ),
              ),
            ),

            // Descripción
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getText('description', context),
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.5,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Modo tutorizado
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getText('tutoredMode', context),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getText('tutoredDesc', context),
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.4,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Agradecimientos
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getText('acknowledgments', context),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 15),
                    ListTile(
                      leading: const Icon(Icons.lightbulb_outline,
                          color: Colors.amber),
                      title: Text(
                        _getText('originalIdea', context),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    ListTile(
                      leading:
                          const Icon(Icons.engineering, color: Colors.blueGrey),
                      title: Text(
                        _getText('techLead', context),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.code, color: Colors.green),
                      title: Text(
                        _getText('development', context),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Versión
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _getText('version', context),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Botón de regresar
            Center(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.home),
                label: Text(_getText('back', context)),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
