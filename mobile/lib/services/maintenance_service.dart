import 'dart:convert';
import '../models/maintenance_model.dart';
import 'backend_service.dart';
import 'storage_service.dart';

/// Checks maintenance status from the unified CivicSense Backend (`/api/maintenance.php`)
/// and verifies developer bypass PIN strictly server-side (never exposes PIN to client).
class MaintenanceService {
  final BackendService _backendService = BackendService();

  static const String _maintenanceKey = 'maintenance_status';
  static const String _bypassKey = 'maintenance_bypass';

  MaintenanceModel? _cachedMaintenance;
  DateTime? _lastCheckTime;
  static const Duration _cacheValidDuration = Duration(seconds: 3);

  Future<MaintenanceModel> checkMaintenanceStatus({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _cachedMaintenance != null &&
        _lastCheckTime != null &&
        DateTime.now().difference(_lastCheckTime!) < _cacheValidDuration) {
      return _cachedMaintenance!;
    }

    final remote = await _backendService.fetchMaintenanceStatus();
    if (remote != null) {
      _cachedMaintenance = remote;
      _lastCheckTime = DateTime.now();
      await StorageService.setString(_maintenanceKey, jsonEncode(remote.toJson()));
      return remote;
    }

    final cached = _getCachedMaintenanceStatus();
    _cachedMaintenance = cached;
    _lastCheckTime = DateTime.now();
    return cached;
  }

  MaintenanceModel _getCachedMaintenanceStatus() {
    try {
      final cached = StorageService.getString(_maintenanceKey);
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached);
        if (decoded is Map) {
          return MaintenanceModel.fromJson(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (_) {}
    return MaintenanceModel(isActive: false, message: '');
  }

  /// Server-side bypass PIN verification via POST /api/maintenance.php
  Future<bool> verifyBypassPinServerSide(String pin, MaintenanceModel maintenance) async {
    if (!maintenance.bypassEnabled || pin.trim().isEmpty) {
      return false;
    }
    return _backendService.verifyMaintenanceBypassPin(pin.trim());
  }

  Future<void> setBypassStatus(bool bypassed) async {
    await StorageService.setBool(_bypassKey, bypassed);
  }

  bool getBypassStatus() => StorageService.getBool(_bypassKey) ?? false;

  Future<void> clearBypassStatus() async {
    await StorageService.setBool(_bypassKey, false);
  }

  Future<bool> shouldShowMaintenance({bool forceRefresh = false}) async {
    final maintenance = await checkMaintenanceStatus(forceRefresh: forceRefresh);
    if (!maintenance.isActive) {
      if (getBypassStatus()) {
        await clearBypassStatus();
      }
      return false;
    }
    return !getBypassStatus();
  }

  void clearCache() {
    _cachedMaintenance = null;
    _lastCheckTime = null;
  }
}
