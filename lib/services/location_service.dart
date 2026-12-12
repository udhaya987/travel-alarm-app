import 'package:geolocator/geolocator.dart';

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
      return await Geolocator.getLastKnownPosition();
    }
  }

  Stream<Position> positionStream({required double remainingMeters}) {
    final distanceFilter = remainingMeters <= 2000
        ? 5
        : (remainingMeters <= 10000 ? 25 : 60);

    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
      ),
    );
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
