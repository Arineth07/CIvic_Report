import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';

/// Service to handle app permissions
class PermissionService {
  static final PermissionService _instance = PermissionService._internal();
  factory PermissionService() => _instance;
  PermissionService._internal();

  /// Request camera permission
  static Future<bool> requestCameraPermission() async {
    try {
      final status = await Permission.camera.request();
      return status == PermissionStatus.granted;
    } catch (e) {
      print('Error requesting camera permission: $e');
      return false;
    }
  }

  /// Request storage permission
  static Future<bool> requestStoragePermission() async {
    try {
      final status = await Permission.storage.request();
      return status == PermissionStatus.granted;
    } catch (e) {
      print('Error requesting storage permission: $e');
      return false;
    }
  }

  /// Request location permission
  static Future<bool> requestLocationPermission() async {
    try {
      final status = await Permission.location.request();
      return status == PermissionStatus.granted;
    } catch (e) {
      print('Error requesting location permission: $e');
      return false;
    }
  }

  /// Check if camera permission is granted
  static Future<bool> isCameraPermissionGranted() async {
    try {
      final status = await Permission.camera.status;
      return status == PermissionStatus.granted;
    } catch (e) {
      print('Error checking camera permission: $e');
      return false;
    }
  }

  /// Check if storage permission is granted
  static Future<bool> isStoragePermissionGranted() async {
    try {
      final status = await Permission.storage.status;
      return status == PermissionStatus.granted;
    } catch (e) {
      print('Error checking storage permission: $e');
      return false;
    }
  }

  /// Check if location permission is granted
  static Future<bool> isLocationPermissionGranted() async {
    try {
      final status = await Permission.location.status;
      return status == PermissionStatus.granted;
    } catch (e) {
      print('Error checking location permission: $e');
      return false;
    }
  }

  /// Request multiple permissions at once
  static Future<Map<Permission, PermissionStatus>> requestMultiplePermissions(
    List<Permission> permissions,
  ) async {
    try {
      return await permissions.request();
    } catch (e) {
      print('Error requesting multiple permissions: $e');
      return {};
    }
  }

  /// Show permission denied dialog
  static void showPermissionDeniedDialog(
    BuildContext context,
    String permissionName,
    String reason,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$permissionName Permission Required'),
        content: Text(reason),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Settings'),
          ),
        ],
      ),
    );
  }

  /// Request camera and storage permissions together
  static Future<bool> requestCameraAndStoragePermissions() async {
    try {
      final permissions = await requestMultiplePermissions([
        Permission.camera,
        Permission.storage,
      ]);

      final cameraGranted = permissions[Permission.camera] == PermissionStatus.granted;
      final storageGranted = permissions[Permission.storage] == PermissionStatus.granted;

      return cameraGranted && storageGranted;
    } catch (e) {
      print('Error requesting camera and storage permissions: $e');
      return false;
    }
  }

  /// Show camera permission dialog with instructions
  static void showCameraPermissionDialog(BuildContext context) {
    showPermissionDeniedDialog(
      context,
      'Camera',
      'Camera permission is required to take photos of civic issues. Please enable it in app settings.',
    );
  }

  /// Show location permission dialog with instructions
  static void showLocationPermissionDialog(BuildContext context) {
    showPermissionDeniedDialog(
      context,
      'Location',
      'Location permission is required to pinpoint the exact location of civic issues. Please enable it in app settings.',
    );
  }
}
