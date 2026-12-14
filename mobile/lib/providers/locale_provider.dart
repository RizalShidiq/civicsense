import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  LocaleProvider() {
    _loadLanguage();
  }

  void _loadLanguage() {
    final languageCode = StorageService.getLanguage();
    _locale = Locale(languageCode);
    developer.log('Loaded language: $languageCode', name: 'LocaleProvider');
  }

  Future<void> setLocale(String languageCode) async {
    if (_locale.languageCode == languageCode) {
      return;
    }
    _locale = Locale(languageCode);
    await StorageService.setLanguage(languageCode);
    notifyListeners();
    developer.log('Changed language to: $languageCode', name: 'LocaleProvider');
  }

  void refreshLocale() {
    _loadLanguage();
    notifyListeners();
  }
}
