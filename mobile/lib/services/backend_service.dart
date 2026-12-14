import 'dart:convert';
import 'dart:developer' as developer;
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
  static const String _authUserKey = 'civicsense_auth_user';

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

  Future<bool> isLoggedIn() async {
    final token = await _secureStorage.read(key: _authTokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<Map<String, dynamic>?> getStoredUser() async {
    try {
      final raw = await _secureStorage.read(key: _authUserKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = json.decode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (e) {
      developer.log('Failed reading stored user: $e', name: 'BackendService');
      return null;
    }
  }

  Future<bool> login(String username, String password) async {
    final result = await loginWithResult(username, password);
    return result['success'] == true;
  }

  /// Authenticates a volunteer or operator and persists Bearer token & user profile encrypted on-device
  Future<Map<String, dynamic>> loginWithResult(String username, String password) async {
    try {
      final response = await _dio.post<dynamic>(
        ServerConfig.loginEndpoint,
        data: {'username': username.trim(), 'password': password},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      if (response.statusCode == 200 && response.data is Map) {
        final body = Map<String, dynamic>.from(response.data as Map<dynamic, dynamic>);
        final data = body['data'];
        if (data is Map) {
          final token = data['token']?.toString();
          final user = data['user'] is Map
              ? Map<String, dynamic>.from(data['user'] as Map<dynamic, dynamic>)
              : null;
          if (token != null && token.isNotEmpty) {
            await _secureStorage.write(key: _authTokenKey, value: token);
            if (user != null) {
              await _secureStorage.write(key: _authUserKey, value: json.encode(user));
            }
            return {
              'success': true,
              'message': body['message']?.toString() ?? 'Login successful.',
              'user': user,
            };
          }
        }
      }
      return {'success': false, 'message': 'Invalid server response.'};
    } on DioException catch (e) {
      final serverMsg = (e.response?.data is Map)
          ? (e.response!.data as Map<dynamic, dynamic>)['message']?.toString()
          : null;
      return {
        'success': false,
        'message': serverMsg ?? 'Could not reach server. Please check your connection.',
      };
    } catch (e) {
      developer.log('Login failed: $e', name: 'BackendService');
      return {'success': false, 'message': 'Unexpected sign-in error.'};
    }
  }

  /// Registers a new citizen volunteer via `/api/auth_register.php` and stores the returned Bearer token
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String username,
    required String password,
    String? email,
    String? phone,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ServerConfig.registerEndpoint,
        data: {
          'nama_relawan': fullName.trim(),
          'username': username.trim(),
          'password': password,
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
          if (phone != null && phone.trim().isNotEmpty) 'no_telepon': phone.trim(),
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map) {
        final body = Map<String, dynamic>.from(response.data as Map<dynamic, dynamic>);
        final data = body['data'];
        if (data is Map) {
          final token = data['token']?.toString();
          final user = data['user'] is Map
              ? Map<String, dynamic>.from(data['user'] as Map<dynamic, dynamic>)
              : null;
          if (token != null && token.isNotEmpty) {
            await _secureStorage.write(key: _authTokenKey, value: token);
            if (user != null) {
              await _secureStorage.write(key: _authUserKey, value: json.encode(user));
            }
            return {
              'success': true,
              'message': body['message']?.toString() ?? 'Registration successful.',
              'user': user,
            };
          }
        }
      }
      return {'success': false, 'message': 'Registration failed.'};
    } on DioException catch (e) {
      final serverMsg = (e.response?.data is Map)
          ? (e.response!.data as Map<dynamic, dynamic>)['message']?.toString()
          : null;
      return {
        'success': false,
        'message': serverMsg ?? 'Could not reach server. Please check your connection.',
      };
    } catch (e) {
      developer.log('Registration failed: $e', name: 'BackendService');
      return {'success': false, 'message': 'Unexpected registration error.'};
    }
  }

  Future<void> logout() async {
    await _secureStorage.delete(key: _authTokenKey);
    await _secureStorage.delete(key: _authUserKey);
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
        final response = await _dio.post<dynamic>(
          ServerConfig.visualAnalysisEndpoint,
          data: formData,
          options: Options(headers: await _authHeaders(isJson: false)),
        );
        return response.statusCode == 200 || response.statusCode == 201;
      } else {
        final response = await _dio.post<dynamic>(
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
      developer.log('Error syncing visual analysis: $e', name: 'BackendService');
      return false;
    }
  }

  /// Sync quick field notes linked to a Visual AI analysis (requires Bearer token)
  Future<bool> saveNotes(NotesModel notes) async {
    try {
      final response = await _dio.post<dynamic>(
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
      developer.log('Error syncing notes: $e', name: 'BackendService');
      return false;
    }
  }

  /// Fetch public maintenance status from `/api/maintenance.php`
  Future<MaintenanceModel?> fetchMaintenanceStatus() async {
    try {
      final response = await _dio.get<dynamic>(
        ServerConfig.maintenanceEndpoint,
        options: Options(
          receiveTimeout: const Duration(seconds: 8),
          sendTimeout: const Duration(seconds: 8),
        ),
      );
      if (response.statusCode == 200 && response.data is Map) {
        final payload = (response.data as Map<dynamic, dynamic>)['data'];
        if (payload is Map) {
          return MaintenanceModel.fromJson(
            Map<String, dynamic>.from(payload),
          );
        }
      }
      return null;
    } catch (e) {
      developer.log('Maintenance fetch failed: $e', name: 'BackendService');
      return null;
    }
  }

  /// Verify developer maintenance bypass PIN strictly server-side
  Future<bool> verifyMaintenanceBypassPin(String pin) async {
    try {
      final response = await _dio.post<dynamic>(
        ServerConfig.maintenanceEndpoint,
        data: json.encode({'pin': pin}),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      if (response.statusCode == 200 && response.data is Map) {
        final data = (response.data as Map<dynamic, dynamic>)['data'];
        return data is Map && data['verified'] == true;
      }
      return false;
    } catch (e) {
      developer.log('Bypass PIN verification failed: $e', name: 'BackendService');
      return false;
    }
  }

  /// Health check against `/api/health.php`
  Future<bool> testConnection() async {
    try {
      final response = await _dio.get<dynamic>(
        ServerConfig.healthEndpoint,
        options: Options(receiveTimeout: const Duration(seconds: 6)),
      );
      return response.statusCode == 200 &&
          response.data is Map &&
          (response.data as Map<dynamic, dynamic>)['success'] == true;
    } catch (e) {
      developer.log('Health check failed: $e', name: 'BackendService');
      return false;
    }
  }
}
