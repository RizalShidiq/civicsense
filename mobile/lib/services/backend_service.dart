import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/server_config.dart';
import '../models/analysis_model.dart';
import '../models/maintenance_model.dart';
import '../models/notes_model.dart';

/// Unified REST API client connecting CivicSense Mobile App to the
/// CivicSense PHP/MySQL Command Center (`/api/*`).
class BackendService {
  static const _secureStorage = FlutterSecureStorage();
  static const String _authTokenKey = 'civicsense_bearer_token';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: ServerConfig.connectionTimeoutSeconds),
      receiveTimeout: const Duration(seconds: ServerConfig.receiveTimeoutSeconds),
      sendTimeout: const Duration(seconds: ServerConfig.sendTimeoutSeconds),
    ),
  );

  Future<Map<String, String>> _authHeaders({bool isJson = true}) async {
    final token = await _secureStorage.read(key: _authTokenKey);
    final headers = <String, String>{};
    if (isJson) {
      headers['Content-Type'] = 'application/json';
    }
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Optional volunteer/operator login returning a Bearer token stored in FlutterSecureStorage
  Future<bool> login(String username, String password) async {
    try {
      final response = await _dio.post(
        ServerConfig.loginEndpoint,
        data: {'username': username, 'password': password},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      if (response.statusCode == 200 && response.data is Map) {
        final data = response.data['data'];
        final token = data is Map ? data['token']?.toString() : null;
        if (token != null && token.isNotEmpty) {
          await _secureStorage.write(key: _authTokenKey, value: token);
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    await _secureStorage.delete(key: _authTokenKey);
  }

  /// Sync a Visual AI analysis + photo directly into `tb_laporan` via `/api/visual_analysis.php`
  Future<bool> saveAnalysis(AnalysisModel analysis) async {
    try {
      final hasFile = analysis.imagePath.isNotEmpty && File(analysis.imagePath).existsSync();
      if (hasFile) {
        final formData = FormData.fromMap({
          'action': 'save_analysis',
          'analysis_json': json.encode(analysis.toJson()),
          'image': await MultipartFile.fromFile(
            analysis.imagePath,
            filename: analysis.imagePath.split(Platform.pathSeparator).last,
          ),
        });
        final response = await _dio.post(
          ServerConfig.visualAnalysisEndpoint,
          data: formData,
          options: Options(headers: await _authHeaders(isJson: false)),
        );
        return response.statusCode == 200 || response.statusCode == 201;
      } else {
        final response = await _dio.post(
          ServerConfig.visualAnalysisEndpoint,
          data: json.encode({
            'action': 'save_analysis',
            'analysis': analysis.toJson(),
          }),
          options: Options(headers: await _authHeaders(isJson: true)),
        );
        return response.statusCode == 200 || response.statusCode == 201;
      }
    } catch (e) {
      print('[BackendService] Error syncing visual analysis: $e');
      return false;
    }
  }

  /// Sync quick field notes linked to a Visual AI analysis
  Future<bool> saveNotes(NotesModel notes) async {
    try {
      final response = await _dio.post(
        ServerConfig.visualAnalysisEndpoint,
        data: json.encode({
          'action': 'save_notes',
          'analysis_id': notes.analysisId,
          'content': notes.content,
        }),
        options: Options(headers: await _authHeaders(isJson: true)),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('[BackendService] Error syncing notes: $e');
      return false;
    }
  }

  /// Fetch public maintenance status from `/api/maintenance.php`
  Future<MaintenanceModel?> fetchMaintenanceStatus() async {
    try {
      final response = await _dio.get(
        ServerConfig.maintenanceEndpoint,
        options: Options(
          receiveTimeout: const Duration(seconds: 8),
          sendTimeout: const Duration(seconds: 8),
        ),
      );
      if (response.statusCode == 200 && response.data is Map) {
        final payload = response.data['data'];
        if (payload is Map<String, dynamic>) {
          return MaintenanceModel.fromJson(payload);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Verify developer maintenance bypass PIN strictly server-side
  Future<bool> verifyMaintenanceBypassPin(String pin) async {
    try {
      final response = await _dio.post(
        ServerConfig.maintenanceEndpoint,
        data: json.encode({'pin': pin}),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      if (response.statusCode == 200 && response.data is Map) {
        final data = response.data['data'];
        return data is Map && data['verified'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Health check against `/api/health.php`
  Future<bool> testConnection() async {
    try {
      final response = await _dio.get(
        ServerConfig.healthEndpoint,
        options: Options(receiveTimeout: const Duration(seconds: 6)),
      );
      return response.statusCode == 200 &&
          response.data is Map &&
          response.data['success'] == true;
    } catch (_) {
      return false;
    }
  }
}
