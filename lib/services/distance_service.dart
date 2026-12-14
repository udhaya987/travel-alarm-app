import 'dart:math' as math;
import '../core/constants/app_constants.dart';

class GeofenceEvaluation {
  const GeofenceEvaluation({
    required this.distanceMeters,
    required this.accuracyAccepted,
    required this.shouldTriggerAlarm,
    required this.consecutiveInsideCount,
  });

  final double distanceMeters;
  final bool accuracyAccepted;
  final bool shouldTriggerAlarm;
  final int consecutiveInsideCount;
}

class DistanceService {
  DistanceService._();

  static const double _earthRadiusMeters = 6371000.0;

  static double haversineMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusMeters * c;
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;

  static bool isValidCoordinate(double lat, double lon) {
    if (lat.isNaN || lon.isNaN || lat.isInfinite || lon.isInfinite) {
      return false;
    }
    if (lat < -90.0 || lat > 90.0 || lon < -180.0 || lon > 180.0) {
      return false;
    }
    if (lat == 0.0 && lon == 0.0) return false;
    return true;
  }

  static bool isAccuracyAcceptable(double accuracyMeters) {
    return accuracyMeters >= 0 &&
        accuracyMeters <= AppConstants.maxAcceptableGpsAccuracyMeters;
  }

  static GeofenceEvaluation evaluate({
    required double currentLat,
    required double currentLon,
    required double accuracyMeters,
    required double destLat,
    required double destLon,
    required int alarmRadiusMeters,
    required int previousConsecutiveInside,
  }) {
    final distance = haversineMeters(currentLat, currentLon, destLat, destLon);
    final accepted = isAccuracyAcceptable(accuracyMeters);
    if (!accepted) {
      return GeofenceEvaluation(
        distanceMeters: distance,
        accuracyAccepted: false,
        shouldTriggerAlarm: false,
        consecutiveInsideCount: previousConsecutiveInside,
      );
    }

    if (distance <= alarmRadiusMeters) {
      final nextCount = previousConsecutiveInside + 1;
      final deepInside = distance <= alarmRadiusMeters * 0.5;
      return GeofenceEvaluation(
        distanceMeters: distance,
        accuracyAccepted: true,
        shouldTriggerAlarm: deepInside || nextCount >= 2,
        consecutiveInsideCount: nextCount,
      );
    }

    return GeofenceEvaluation(
      distanceMeters: distance,
      accuracyAccepted: true,
      shouldTriggerAlarm: false,
      consecutiveInsideCount: 0,
    );
  }

  /// Suggests a practical wake-up buffer based on speed and GPS accuracy.
  static int suggestAlarmDistanceMeters({
    required double speedMps,
    required double accuracyMeters,
  }) {
    if (speedMps >= 18.0) return 1000; // Express rail / highway (> 65 km/h)
    if (speedMps >= 8.0) return 750;   // City bus / metro (> 28 km/h)
    if (accuracyMeters > 35.0) return 500;
    return 500;
  }
}
