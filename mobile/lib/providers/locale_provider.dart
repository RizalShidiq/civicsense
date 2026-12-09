// FILE LOCATION: lib/providers/locale_provider.dart
// 
// Buat folder baru: lib/providers/
// Simpan file ini sebagai: locale_provider.dart
//
// Fungsi: Manage locale (bahasa) state secara global
// Pattern: ChangeNotifier untuk trigger rebuild otomatis

import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class LocaleProvider extends ChangeNotifier {
  // Current locale
  Locale _locale = const Locale('en');

  // Getter untuk akses locale dari luar
  Locale get locale => _locale;

  // Constructor - load bahasa dari storage saat pertama kali
  LocaleProvider() {
    _loadLanguage();
  }

  // Load bahasa yang tersimpan
  void _loadLanguage() {
    String languageCode = StorageService.getLanguage();
    _locale = Locale(languageCode);
    print('[LocaleProvider] Loaded language: $languageCode');
  }

  // Set locale baru dan trigger rebuild
  Future<void> setLocale(String languageCode) async {
    // Skip jika bahasa sama
    if (_locale.languageCode == languageCode) {
      print('[LocaleProvider] Language already set to: $languageCode');
      return;
    }
    
    print('[LocaleProvider] Changing language to: $languageCode');
    
    // Update locale
    _locale = Locale(languageCode);
    
    // Save ke storage
    await StorageService.setLanguage(languageCode);
    
    // IMPORTANT: Trigger rebuild semua widget yang listen ke provider ini!
    notifyListeners();
    
    print('[LocaleProvider] Language changed successfully! UI will rebuild.');
  }

  // Refresh locale dari storage (jika perlu)
  void refreshLocale() {
    _loadLanguage();
    notifyListeners();
  }
}