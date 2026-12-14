import 'dart:async';
import 'package:flutter/material.dart';
import '../models/maintenance_model.dart';
import '../screens/maintenance_screen.dart';
import '../screens/splash_screen.dart';
import 'maintenance_service.dart';

class MaintenanceMonitorService {
  static final MaintenanceMonitorService _instance =
      MaintenanceMonitorService._internal();
  factory MaintenanceMonitorService() => _instance;
  MaintenanceMonitorService._internal();

  final MaintenanceService _maintenanceService = MaintenanceService();
  Timer? _timer;
  GlobalKey<NavigatorState>? _navigatorKey;
  bool _isCheckingMaintenance = false;
  bool _isMaintenanceScreenShown = false;

  void initialize(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
  }

  void markMaintenanceScreenShown(bool shown) {
    _isMaintenanceScreenShown = shown;
  }

  void startMonitoring() {
    _timer?.cancel();
    Future<void>.delayed(const Duration(milliseconds: 800), () {
      _checkMaintenanceStatus();
    });
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      _checkMaintenanceStatus();
    });
  }

  void stopMonitoring() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _checkMaintenanceStatus({bool forceRefresh = false}) async {
    if (_isCheckingMaintenance || _navigatorKey == null) return;
    _isCheckingMaintenance = true;

    try {
      final maintenance = await _maintenanceService.checkMaintenanceStatus(
        forceRefresh: forceRefresh,
      );
      final shouldShow = await _maintenanceService.shouldShowMaintenance();

      final context = _navigatorKey!.currentContext ??
          _navigatorKey!.currentState?.overlay?.context;
      if (context == null || !context.mounted) {
        return;
      }

      if (shouldShow && !_isMaintenanceScreenShown) {
        _showMaintenanceScreen(context, maintenance);
      } else if (!shouldShow && _isMaintenanceScreenShown) {
        _hideMaintenanceScreen(context);
      }
    } catch (_) {
    } finally {
      _isCheckingMaintenance = false;
    }
  }

  void _showMaintenanceScreen(BuildContext context, MaintenanceModel maintenance) {
    if (_isMaintenanceScreenShown) return;
    _isMaintenanceScreenShown = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil<void>(
          MaterialPageRoute<void>(
            builder: (_) => MaintenanceScreen(maintenance: maintenance),
            settings: const RouteSettings(name: '/maintenance'),
          ),
          (_) => false,
        );
      }
    });
  }

  void _hideMaintenanceScreen(BuildContext context) {
    if (!_isMaintenanceScreenShown) return;
    _isMaintenanceScreenShown = false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil<void>(
          MaterialPageRoute<void>(
            builder: (_) => const SplashScreen(),
            settings: const RouteSettings(name: '/splash'),
          ),
          (_) => false,
        );
      }
    });
  }

  /// Forces a fresh server check bypassing the short memory cache without overlapping active checks
  Future<bool> forceCheckMaintenance() async {
    _maintenanceService.clearCache();
    if (!_isCheckingMaintenance) {
      await _checkMaintenanceStatus(forceRefresh: true);
    }
    return _maintenanceService.shouldShowMaintenance();
  }

  bool get isMonitoring => _timer != null && _timer!.isActive;
  bool get isMaintenanceScreenShown => _isMaintenanceScreenShown;
  void resetMaintenanceScreenFlag() => _isMaintenanceScreenShown = false;
}
