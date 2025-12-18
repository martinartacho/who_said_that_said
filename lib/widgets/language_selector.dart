import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<LocaleProvider>(context);
    final l10n = AppLocalizations.of(context);

    return PopupMenuButton<Locale>(
      icon: const Icon(Icons.language),
      onSelected: (Locale locale) {
        provider.setLocale(locale);
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<Locale>>[
        PopupMenuItem<Locale>(
          value: const Locale('en'),
          child: Text(l10n?.english ?? 'English'),
        ),
        PopupMenuItem<Locale>(
          value: const Locale('es'),
          child: Text(l10n?.spanish ?? 'Spanish'),
        ),
        PopupMenuItem<Locale>(
          value: const Locale('ca'),
          child: Text(l10n?.catalan ?? 'Catalan'),
        ),
      ],
    );
  }
}
