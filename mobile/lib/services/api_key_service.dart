import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/api_key_model.dart';

/// Encrypted Gemini API key management backed by FlutterSecureStorage.
/// Replaces legacy plaintext SharedPreferences storage and removes
/// unauthenticated public Firebase key fetching.
class ApiKeyService {
  static const _secureStorage = FlutterSecureStorage();
  static const String _apiKeyListKey = 'secure_api_key_list';
  static const String _activeApiKeyKey = 'secure_active_api_key';

  /// Safely masks an API key of any length without throwing RangeError.
  static String maskApiKey(String key) {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return '(empty)';
    if (trimmed.length <= 8) {
      return '${trimmed.substring(0, 2)}${'*' * (trimmed.length - 2)}';
    }
    return '${trimmed.substring(0, 5)}••••••${trimmed.substring(trimmed.length - 4)}';
  }

  static Future<List<ApiKeyModel>> getAllApiKeys() async {
    try {
      final jsonString = await _secureStorage.read(key: _apiKeyListKey);
      if (jsonString == null || jsonString.isEmpty) {
        return [];
      }
      final decoded = json.decode(jsonString);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((item) => ApiKeyModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      developer.log('Error reading API keys: $e', name: 'ApiKeyService');
      return [];
    }
  }

  static Future<void> saveApiKeys(List<ApiKeyModel> apiKeys) async {
    final jsonString = json.encode(apiKeys.map((k) => k.toJson()).toList());
    await _secureStorage.write(key: _apiKeyListKey, value: jsonString);
  }

  static Future<void> addApiKey(ApiKeyModel apiKey) async {
    final apiKeys = await getAllApiKeys();
    final keyExists = apiKeys.any((k) => k.key == apiKey.key);
    if (!keyExists) {
      apiKeys.add(apiKey);
      await saveApiKeys(apiKeys);
      if (apiKeys.length == 1) {
        await setActiveApiKey(apiKey.id);
      }
    }
  }

  static Future<void> updateApiKey(ApiKeyModel apiKey) async {
    final apiKeys = await getAllApiKeys();
    final index = apiKeys.indexWhere((k) => k.id == apiKey.id);
    if (index != -1) {
      apiKeys[index] = apiKey;
      await saveApiKeys(apiKeys);
    }
  }

  static Future<void> deleteApiKey(String id) async {
    final apiKeys = await getAllApiKeys();
    apiKeys.removeWhere((k) => k.id == id);
    await saveApiKeys(apiKeys);

    final activeKeyId = await _secureStorage.read(key: _activeApiKeyKey);
    if (activeKeyId == id) {
      if (apiKeys.isNotEmpty) {
        await setActiveApiKey(apiKeys.first.id);
      } else {
        await _secureStorage.delete(key: _activeApiKeyKey);
      }
    }
  }

  static Future<void> setActiveApiKey(String id) async {
    final apiKeys = await getAllApiKeys();
    for (int i = 0; i < apiKeys.length; i++) {
      if (apiKeys[i].isActive) {
        apiKeys[i] = apiKeys[i].copyWith(isActive: false);
      }
    }

    final index = apiKeys.indexWhere((k) => k.id == id);
    if (index != -1) {
      apiKeys[index] = apiKeys[index].copyWith(
        isActive: true,
        lastUsed: DateTime.now(),
      );
      await saveApiKeys(apiKeys);
      await _secureStorage.write(key: _activeApiKeyKey, value: id);
    }
  }

  static Future<ApiKeyModel?> getActiveApiKey() async {
    final activeKeyId = await _secureStorage.read(key: _activeApiKeyKey);
    if (activeKeyId == null || activeKeyId.isEmpty) {
      return null;
    }
    final apiKeys = await getAllApiKeys();
    try {
      return apiKeys.firstWhere((k) => k.id == activeKeyId);
    } catch (_) {
      return null;
    }
  }

  static ApiKeyModel createNewApiKey({
    required String name,
    required String key,
    String provider = 'gemini',
  }) {
    return ApiKeyModel(
      id: const Uuid().v4(),
      name: name.trim(),
      key: key.trim(),
      provider: provider,
      isActive: false,
      createdAt: DateTime.now(),
    );
  }
}
