import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleProvider with ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  // Lista de idiomas soportados con sus nombres
  static final List<Map<String, dynamic>> supportedLocales = [
    {'code': 'en', 'name': 'English', 'locale': const Locale('en')},
    {'code': 'es', 'name': 'Español', 'locale': const Locale('es')},
    {'code': 'ca', 'name': 'Català', 'locale': const Locale('ca')},
  ];

  String get currentLanguageCode => _locale.languageCode;

  String getCurrentLanguageName() {
    final lang = supportedLocales.firstWhere(
      (lang) => lang['code'] == _locale.languageCode,
      orElse: () => supportedLocales[0],
    );
    return lang['name'] as String;
  }

  void setLocale(Locale locale) {
    _locale = locale;
    _saveLocale();
    notifyListeners();
  }

  void setLanguageByCode(String languageCode) {
    final lang = supportedLocales.firstWhere(
      (lang) => lang['code'] == languageCode,
      orElse: () => supportedLocales[0],
    );
    _locale = lang['locale'] as Locale;
    _saveLocale();
    notifyListeners();
  }

  Future<void> loadSavedLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString('language_code') ?? 'en';
      final lang = supportedLocales.firstWhere(
        (lang) => lang['code'] == savedLang,
        orElse: () => supportedLocales[0],
      );
      _locale = lang['locale'] as Locale;
      notifyListeners();
    } catch (e) {
      print('Error loading saved locale: $e');
      _locale = const Locale('en');
    }
  }

  Future<void> _saveLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language_code', _locale.languageCode);
    } catch (e) {
      print('Error saving locale: $e');
    }
  }
}
