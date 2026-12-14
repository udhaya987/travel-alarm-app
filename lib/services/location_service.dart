import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' hide ServiceStatus;

enum LocationPermissionState {
  grantedAlways,
  grantedWhileInUse,
  denied,
  deniedForever,
  serviceDisabled,
}

class LocationService {
  Future<LocationPermissionState> checkPermissionState() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return LocationPermissionState.serviceDisabled;

      final perm = await Geolocator.checkPermission();
      return _mapPermission(perm);
    } catch (_) {
      return LocationPermissionState.denied;
    }
  }

  Future<LocationPermissionState> requestForegroundPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return LocationPermissionState.serviceDisabled;

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      return _mapPermission(perm);
    } catch (_) {
      return LocationPermissionState.denied;
    }
  }

  Future<LocationPermissionState> requestBackgroundPermission() async {
    final current = await checkPermissionState();
    if (current != LocationPermissionState.grantedWhileInUse &&
        current != LocationPermissionState.grantedAlways) {
      return current;
    }
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return current;
    }
    try {
      final status = await Permission.locationAlways.request();
      if (status.isGranted) {
        return LocationPermissionState.grantedAlways;
      }
    } catch (_) {}
    return await checkPermissionState();
  }

  Future<bool> isBatteryOptimizationIgnored() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    try {
      return await Permission.ignoreBatteryOptimizations.isGranted;
    } catch (_) {
      return true;
    }
  }

  Future<bool> requestIgnoreBatteryOptimizations() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    try {
      final status = await Permission.ignoreBatteryOptimizations.request();
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<Position?> getCurrentPosition() async {
    final state = await checkPermissionState();
    if (state != LocationPermissionState.grantedAlways &&
        state != LocationPermissionState.grantedWhileInUse) {
      return null;
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (_) {
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          final age = DateTime.now().difference(last.timestamp);
          if (age.inMinutes <= 2 && last.accuracy <= 100.0) {
            return last;
          }
        }
      } catch (_) {}
      return null;
    }
  }

  Stream<Position> positionStream({
    required double remainingMeters,
    bool isIdle = false,
  }) {
    final int distanceFilter = isIdle
        ? 25
        : (remainingMeters <= 2500 ? 5 : 15);

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return Geolocator.getPositionStream(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilter,
          intervalDuration: Duration(seconds: isIdle ? 5 : 2),
        ),
      );
    }

    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
      ),
    );
  }

  Stream<ServiceStatus> serviceStatusStream() {
    if (kIsWeb) return const Stream.empty();
    return Geolocator.getServiceStatusStream();
  }

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  LocationPermissionState _mapPermission(LocationPermission perm) {
    switch (perm) {
      case LocationPermission.always:
        return LocationPermissionState.grantedAlways;
      case LocationPermission.whileInUse:
        return LocationPermissionState.grantedWhileInUse;
      case LocationPermission.deniedForever:
        return LocationPermissionState.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationPermissionState.denied;
    }
  }
}
