import 'dart:math' as math;
import 'package:latlong2/latlong.dart';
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

class RouteMatchResult {
  const RouteMatchResult({
    required this.remainingRouteMeters,
    required this.offRouteDistanceMeters,
    required this.closestSegmentIndex,
    required this.isOffRoute,
  });

  final double remainingRouteMeters;
  final double offRouteDistanceMeters;
  final int closestSegmentIndex;
  final bool isOffRoute;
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

  /// Projects the user's current GPS coordinate onto the active route polyline,
  /// computing exact untravelled road distance and off-route deviation.
  static RouteMatchResult? matchPositionToRoute({
    required double lat,
    required double lon,
    required List<LatLng> polyline,
    double offRouteThresholdMeters = 80.0,
  }) {
    if (polyline.length < 2 || !isValidCoordinate(lat, lon)) return null;

    final cosLat = math.cos(_toRadians(lat)).clamp(0.1, 1.0);
    const metersPerDegLat = 111320.0;
    final metersPerDegLon = 111320.0 * cosLat;

    double bestDistSq = double.infinity;
    int bestSegIdx = 0;
    double bestProjLat = polyline.first.latitude;
    double bestProjLon = polyline.first.longitude;

    for (int i = 0; i < polyline.length - 1; i++) {
      final a = polyline[i];
      final b = polyline[i + 1];

      final ax = (a.longitude - lon) * metersPerDegLon;
      final ay = (a.latitude - lat) * metersPerDegLat;
      final bx = (b.longitude - lon) * metersPerDegLon;
      final by = (b.latitude - lat) * metersPerDegLat;

      final dx = bx - ax;
      final dy = by - ay;
      final lenSq = dx * dx + dy * dy;

      double t = 0.0;
      if (lenSq > 1e-6) {
        t = (-(ax * dx + ay * dy) / lenSq).clamp(0.0, 1.0);
      }

      final px = ax + t * dx;
      final py = ay + t * dy;
      final distSq = px * px + py * py;
      if (distSq < bestDistSq) {
        bestDistSq = distSq;
        bestSegIdx = i;
        bestProjLat = a.latitude + t * (b.latitude - a.latitude);
        bestProjLon = a.longitude + t * (b.longitude - a.longitude);
      }
    }

    final offRouteMeters = math.sqrt(bestDistSq);

    // Sum untravelled road segments from projected point to destination end
    double remainingMeters = haversineMeters(
      bestProjLat,
      bestProjLon,
      polyline[bestSegIdx + 1].latitude,
      polyline[bestSegIdx + 1].longitude,
    );
    for (int i = bestSegIdx + 1; i < polyline.length - 1; i++) {
      remainingMeters += haversineMeters(
        polyline[i].latitude,
        polyline[i].longitude,
        polyline[i + 1].latitude,
        polyline[i + 1].longitude,
      );
    }

    return RouteMatchResult(
      remainingRouteMeters: remainingMeters.clamp(0.0, double.infinity),
      offRouteDistanceMeters: offRouteMeters,
      closestSegmentIndex: bestSegIdx,
      isOffRoute: offRouteMeters > offRouteThresholdMeters,
    );
  }

  static GeofenceEvaluation evaluate({
    required double currentLat,
    required double currentLon,
    required double accuracyMeters,
    required double destLat,
    required double destLon,
    required int alarmRadiusMeters,
    required int previousConsecutiveInside,
    double? routeRemainingMeters,
  }) {
    final straightDistance = haversineMeters(currentLat, currentLon, destLat, destLon);
    final distance = routeRemainingMeters ?? straightDistance;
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
