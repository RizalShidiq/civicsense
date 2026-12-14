import '../services/api_key_service.dart';
import '../services/storage_service.dart';

/// Unified CivicSense Backend & AI endpoint configuration.
/// Removes all hardcoded public Firebase URLs and production hostnames.
/// Override the default backend URL at build time via:
///   --dart-define=CIVICSENSE_API_URL=https://your-server.example.com
/// or at runtime in Settings > Backend Server URL.
class ServerConfig {
  static const String _defaultBackendUrl = String.fromEnvironment(
    'CIVICSENSE_API_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static const String _geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  static const String _backendUrlStorageKey = 'custom_backend_url';

  /// Active unified backend base URL (normalized without trailing slash)
  static String get backendBaseUrl {
    final override = StorageService.getString(_backendUrlStorageKey);
    final raw = (override != null && override.trim().isNotEmpty)
        ? override.trim()
        : _defaultBackendUrl;
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  static bool isValidBackendUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return false;
    }
    return uri.scheme == 'https' || uri.scheme == 'http';
  }

  static bool isCleartextNonLocal(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'http') return false;
    final host = uri.host.toLowerCase();
    return host != 'localhost' && host != '127.0.0.1' && host != '10.0.2.2';
  }

  static Future<void> setBackendBaseUrl(String url) async {
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (!isValidBackendUrl(normalized)) {
      throw const FormatException('Backend URL must start with http:// or https://');
    }
    await StorageService.setString(_backendUrlStorageKey, normalized);
  }

  // Unified CivicSense Backend REST API endpoints
  static String get healthEndpoint => '$backendBaseUrl/api/health.php';
  static String get loginEndpoint => '$backendBaseUrl/api/auth_login.php';
  static String get registerEndpoint => '$backendBaseUrl/api/auth_register.php';
  static String get visualAnalysisEndpoint => '$backendBaseUrl/api/visual_analysis.php';
  static String get submitReportEndpoint => '$backendBaseUrl/api/submit_report.php';
  static String get reportsEndpoint => '$backendBaseUrl/api/reports.php';
  static String get maintenanceEndpoint => '$backendBaseUrl/api/maintenance.php';

  // Gemini Visual AI endpoint (API key passed securely via x-goog-api-key header)
  static String get geminiBaseUrl =>
      'https://generativelanguage.googleapis.com/v1beta/models/$_geminiModel:generateContent';

  static Future<String> get geminiApiKey async {
    final activeKey = await ApiKeyService.getActiveApiKey();
    if (activeKey != null && activeKey.key.isNotEmpty) {
      return activeKey.key;
    }
    throw Exception(
      'No API key configured. Please add a Gemini API key in Settings > API Key Management.',
    );
  }

  static const int connectionTimeoutSeconds = 30;
  static const int receiveTimeoutSeconds = 60;
  static const int sendTimeoutSeconds = 90;

  static const int maxFileSize = 50 * 1024 * 1024;
  static const List<String> supportedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
  ];

  static bool isServerConfigured() => backendBaseUrl.isNotEmpty;
}
