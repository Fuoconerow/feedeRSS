import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider with ChangeNotifier {
  static const String _keyLang = 'default_lang';
  String _defaultLanguage = 'it'; // Default to Italian

  String get defaultLanguage => _defaultLanguage;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _defaultLanguage = prefs.getString(_keyLang) ?? 'it';
    notifyListeners();
  }

  Future<void> setDefaultLanguage(String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLang, langCode);
    _defaultLanguage = langCode;
    notifyListeners();
  }
}
