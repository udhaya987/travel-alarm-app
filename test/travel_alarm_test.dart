import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_alarm_app/core/utils/distance_formatter.dart';
import 'package:travel_alarm_app/services/distance_service.dart';
import 'package:travel_alarm_app/services/update_service.dart';
import 'package:travel_alarm_app/widgets/distance_selector.dart';
import 'package:travel_alarm_app/widgets/travel_alarm_logo.dart';

void main() {
  group('DistanceService & Geofencing', () {
    test('calculates Haversine distance accurately between known points', () {
      // ~1.11 km per 0.01 degree latitude
      final meters = DistanceService.haversineMeters(13.0000, 80.2000, 13.0100, 80.2000);
      expect(meters, inInclusiveRange(1100.0, 1125.0));
    });

    test('rejects unreliable GPS readings above 100m accuracy', () {
      final eval = DistanceService.evaluate(
        currentLat: 13.0000,
        currentLon: 80.2000,
        accuracyMeters: 150.0,
        destLat: 13.0000,
        destLon: 80.2000,
        alarmRadiusMeters: 500,
        previousConsecutiveInside: 0,
      );
      expect(eval.accuracyAccepted, isFalse);
      expect(eval.shouldTriggerAlarm, isFalse);
    });

    test('uses 2-fix hysteresis near 500m boundary and immediate trigger <= 50%', () {
      // Outside at ~550m
      final outside = DistanceService.evaluate(
        currentLat: 13.0050,
        currentLon: 80.2000,
        accuracyMeters: 12.0,
        destLat: 13.0000,
        destLon: 80.2000,
        alarmRadiusMeters: 500,
        previousConsecutiveInside: 0,
      );
      expect(outside.shouldTriggerAlarm, isFalse);
      expect(outside.consecutiveInsideCount, 0);

      // First fix inside (~444m) should not trigger immediately
      final firstInside = DistanceService.evaluate(
        currentLat: 13.0040,
        currentLon: 80.2000,
        accuracyMeters: 12.0,
        destLat: 13.0000,
        destLon: 80.2000,
        alarmRadiusMeters: 500,
        previousConsecutiveInside: 0,
      );
      expect(firstInside.shouldTriggerAlarm, isFalse);
      expect(firstInside.consecutiveInsideCount, 1);

      // Second consecutive fix inside (~444m) triggers alarm
      final secondInside = DistanceService.evaluate(
        currentLat: 13.0040,
        currentLon: 80.2000,
        accuracyMeters: 12.0,
        destLat: 13.0000,
        destLon: 80.2000,
        alarmRadiusMeters: 500,
        previousConsecutiveInside: firstInside.consecutiveInsideCount,
      );
      expect(secondInside.shouldTriggerAlarm, isTrue);

      // Deep inside (<= 250m) triggers immediately even on first fix
      final deepInside = DistanceService.evaluate(
        currentLat: 13.0010,
        currentLon: 80.2000,
        accuracyMeters: 10.0,
        destLat: 13.0000,
        destLon: 80.2000,
        alarmRadiusMeters: 500,
        previousConsecutiveInside: 0,
      );
      expect(deepInside.shouldTriggerAlarm, isTrue);
    });
  });

  group('Formatters & UpdateService', () {
    test('formats metres and kilometres cleanly', () {
      expect(DistanceFormatter.formatMeters(850), '850 m');
      expect(DistanceFormatter.formatMeters(1200), '1.2 km');
    });

    test('compares semantic versions and build numbers accurately', () {
      expect(
        UpdateService.isNewerVersion(
          installedVersion: '1.0.0',
          installedBuild: 1,
          latestVersion: '1.1.0',
          latestBuild: 2,
        ),
        isTrue,
      );
      expect(
        UpdateService.isNewerVersion(
          installedVersion: '1.1.0',
          installedBuild: 2,
          latestVersion: '1.1.0',
          latestBuild: 2,
        ),
        isFalse,
      );
    });
  });

  group('Widgets', () {
    testWidgets('TravelAlarmLogo and DistanceSelector render and select presets', (tester) async {
      int selected = 500;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const TravelAlarmLogo(size: 64),
                DistanceSelector(
                  selectedMeters: selected,
                  onChanged: (v) => selected = v,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(TravelAlarmLogo), findsOneWidget);
      await tester.tap(find.text('1.0 km'));
      await tester.pump();
      expect(selected, 1000);
    });
  });
}
