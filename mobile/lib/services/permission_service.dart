import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  /// Request all necessary permissions
  static Future<Map<String, bool>> requestAllPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.location,
      Permission.storage,
      Permission.photos,
    ].request();

    return {
      'camera': statuses[Permission.camera]?.isGranted ?? false,
      'location': statuses[Permission.location]?.isGranted ?? false,
      'storage': statuses[Permission.storage]?.isGranted ?? false,
      'photos': statuses[Permission.photos]?.isGranted ?? false,
    };
  }

  /// Check camera permission
  static Future<bool> checkCameraPermission() async {
    return await Permission.camera.isGranted;
  }

  /// Request camera permission
  static Future<bool> requestCameraPermission() async {
    PermissionStatus status = await Permission.camera.request();
    return status.isGranted;
  }

  /// Check location permission
  static Future<bool> checkLocationPermission() async {
    return await Permission.location.isGranted;
  }

  /// Request location permission
  static Future<bool> requestLocationPermission() async {
    PermissionStatus status = await Permission.location.request();
    return status.isGranted;
  }

  /// Check storage permission
  static Future<bool> checkStoragePermission() async {
    return await Permission.storage.isGranted || await Permission.photos.isGranted;
  }

  /// Request storage permission
  static Future<bool> requestStoragePermission() async {
    PermissionStatus status = await Permission.photos.request();
    return status.isGranted;
  }

  /// Open app settings
  static Future<void> openSettings() async {
    await openAppSettings();
  }
}