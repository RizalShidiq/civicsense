// FILE LOCATION: lib/screens/language_selector_screen.dart
//
// File ini REPLACE language_selector_screen.dart yang lama
//
// Perubahan utama:
// 1. Import provider
// 2. Update locale via Provider saat continue

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_colors.dart';
import '../services/storage_service.dart';
import '../services/api_key_service.dart';
import '../models/api_key_model.dart';
import '../config/constants.dart';
import '../providers/locale_provider.dart';
import 'setup_api_screen.dart';

class LanguageSelectorScreen extends StatefulWidget {
  const LanguageSelectorScreen({super.key});

  @override
  State<LanguageSelectorScreen> createState() => _LanguageSelectorScreenState();
}

class _LanguageSelectorScreenState extends State<LanguageSelectorScreen> {
  String? _selectedLanguage;

  final List<Map<String, String>> _languages = [
    {
      'code': AppConstants.langEnglish,
      'name': 'English',
      'nativeName': 'English',
      'flag': '🇬🇧',
    },
    {
      'code': AppConstants.langIndonesian,
      'name': 'Indonesian',
      'nativeName': 'Bahasa Indonesia',
      'flag': '🇮🇩',
    },
    {
      'code': AppConstants.langJapanese,
      'name': 'Japanese',
      'nativeName': '日本語',
      'flag': '🇯🇵',
    },
    {
      'code': AppConstants.langChinese,
      'name': 'Chinese (Taiwan)',
      'nativeName': '中文（台灣）',
      'flag': '🇹🇼',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              
              // Logo
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(60),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.search,
                    size: 60,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // App Name
              const Text(
                'CivicSense',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              // Tagline
              const Text(
                'Visual AI-Powered Civic Intelligence',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 50),

              // Title
              const Text(
                'Select Language',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              const Text(
                'Choose your preferred language',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),

              // Language Options
              ..._languages.map((lang) => _buildLanguageOption(
                    code: lang['code']!,
                    name: lang['name']!,
                    nativeName: lang['nativeName']!,
                    flag: lang['flag']!,
                  )),

              const SizedBox(height: 40),

              // Continue Button
              ElevatedButton(
                onPressed: _selectedLanguage != null ? _continueToApp : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 5,
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),


            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageOption({
    required String code,
    required String name,
    required String nativeName,
    required String flag,
  }) {
    bool isSelected = _selectedLanguage == code;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedLanguage = code;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white24,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Text(
              flag,
              style: const TextStyle(fontSize: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nativeName,
                    style: TextStyle(
                      color: isSelected ? AppColors.primary : Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    name,
                    style: TextStyle(
                      color: isSelected ? AppColors.primary : Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: AppColors.primary,
                size: 28,
              ),
          ],
        ),
      ),
    );
  }

  // IMPORTANT: Update locale via Provider saat continue
  Future<void> _continueToApp() async {
    if (_selectedLanguage != null) {
      print('[LanguageSelector] User selected: $_selectedLanguage');
      
      // IMPORTANT: Update locale menggunakan Provider
      final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
      await localeProvider.setLocale(_selectedLanguage!);

      if (mounted) {
        print('[LanguageSelector] Navigating to API setup screen');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const SetupApiScreen(),
          ),
        );
      }
    }
  }


}