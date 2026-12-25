import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_alarm_app/core/constants/app_constants.dart';
import 'package:travel_alarm_app/core/utils/distance_formatter.dart';
import 'package:travel_alarm_app/models/alarm_settings.dart';
import 'package:travel_alarm_app/models/destination.dart';
import 'package:travel_alarm_app/models/journey.dart';
import 'package:travel_alarm_app/screens/alarm/alarm_trigger_screen.dart';
import 'package:travel_alarm_app/screens/destination/alarm_distance_screen.dart';
import 'package:travel_alarm_app/screens/destination/saved_destinations_screen.dart';
import 'package:travel_alarm_app/screens/home/home_screen.dart';
import 'package:travel_alarm_app/screens/profile/user_profile_screen.dart';
import 'package:travel_alarm_app/screens/settings/about_screen.dart';
import 'package:travel_alarm_app/screens/settings/accent_theme_screen.dart';
import 'package:travel_alarm_app/screens/settings/settings_screen.dart';
import 'package:travel_alarm_app/screens/settings/sound_selection_screen.dart';
import 'package:travel_alarm_app/screens/tracking/journey_confirmation_screen.dart';
import 'package:travel_alarm_app/screens/tracking/live_tracking_screen.dart';
import 'package:travel_alarm_app/services/distance_service.dart';
import 'package:travel_alarm_app/services/route_service.dart';
import 'package:travel_alarm_app/services/storage_service.dart';
import 'package:travel_alarm_app/services/update_service.dart';
import 'package:travel_alarm_app/state/app_state.dart';
import 'package:travel_alarm_app/widgets/distance_selector.dart';
import 'package:travel_alarm_app/widgets/journey_progress.dart';
import 'package:travel_alarm_app/widgets/travel_alarm_logo.dart';

void main() {
  group('DistanceService & Geofencing', () {
    test('calculates Haversine distance accurately between known points', () {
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

    test('suggests smart wake-up distance based on speed and accuracy', () {
      expect(DistanceService.suggestAlarmDistanceMeters(speedMps: 20.0, accuracyMeters: 10.0), 1000);
      expect(DistanceService.suggestAlarmDistanceMeters(speedMps: 10.0, accuracyMeters: 10.0), 750);
      expect(DistanceService.suggestAlarmDistanceMeters(speedMps: 2.0, accuracyMeters: 15.0), 500);
    });

    test('validates coordinates and triggers across 100m, 250m, 500m, 750m, 1km and custom radii', () {
      expect(DistanceService.isValidCoordinate(13.0827, 80.2707), isTrue);
      expect(DistanceService.isValidCoordinate(0.0, 0.0), isFalse);
      expect(DistanceService.isValidCoordinate(double.nan, 80.27), isFalse);
      expect(DistanceService.isValidCoordinate(95.0, 80.27), isFalse);

      for (final radius in [100, 250, 350, 500, 750, 1000, 2000]) {
        final hit = DistanceService.evaluate(
          currentLat: 13.0827,
          currentLon: 80.2707,
          accuracyMeters: 10,
          destLat: 13.0827,
          destLon: 80.2707,
          alarmRadiusMeters: radius,
          previousConsecutiveInside: 0,
        );
        expect(hit.shouldTriggerAlarm, isTrue, reason: 'Failed for radius $radius');
      }
    });

    test('matches position to route polyline and detects off-route deviation', () {
      const polyline = [
        LatLng(13.0000, 80.2000),
        LatLng(13.0050, 80.2000),
        LatLng(13.0050, 80.2050),
      ];
      // Midpoint along first segment: ~278m north of start, ~815m road distance remaining
      final onRoute = DistanceService.matchPositionToRoute(
        lat: 13.0025,
        lon: 80.2000,
        polyline: polyline,
      );
      expect(onRoute, isNotNull);
      expect(onRoute!.isOffRoute, isFalse);
      expect(onRoute.remainingRouteMeters, inInclusiveRange(700, 950));

      // 500m east of the first segment -> off-route
      final offRoute = DistanceService.matchPositionToRoute(
        lat: 13.0025,
        lon: 80.2050,
        polyline: polyline,
      );
      expect(offRoute, isNotNull);
      expect(offRoute!.isOffRoute, isTrue);
    });
  });

  group('ETA, Journey State & Settings', () {
    test('formats metres, kilometres, and ETA durations cleanly', () {
      expect(DistanceFormatter.formatMeters(850), '850 m');
      expect(DistanceFormatter.formatMeters(1200), '1.2 km');
      expect(DistanceFormatter.formatDurationMinutes(42), '42 min');
      expect(DistanceFormatter.formatDurationMinutes(75), '1h 15m');
      expect(DistanceFormatter.formatEtaClock(DateTime(2026, 12, 12, 14, 5)), '2:05 PM');
    });

    test('RouteEstimate computes estimatedArrival when durationSeconds is available', () {
      const est = RouteEstimate(
        distanceMeters: 4200,
        durationSeconds: 600,
        isExactRoute: true,
        sourceLabel: 'Road Route Estimate',
      );
      expect(est.estimatedArrival, isNotNull);

      const stationary = RouteEstimate(
        distanceMeters: 4200,
        durationSeconds: null,
        isExactRoute: false,
        sourceLabel: 'Offline GPS distance (stationary)',
      );
      expect(stationary.estimatedArrival, isNull);
    });

    test('JourneyRecord and AlarmSettings round-trip JSON cleanly', () {
      const dest = Destination(
        id: 'central',
        name: 'Chennai Central',
        subtitle: 'Railway Station',
        latitude: 13.0827,
        longitude: 80.2755,
      );
      final record = JourneyRecord(
        id: 'j1',
        destination: dest,
        startedAt: DateTime(2026, 12, 12, 8, 0),
        completedAt: DateTime(2026, 12, 12, 8, 35),
        alarmDistanceMeters: 500,
        totalDistanceMeters: 12400,
        arrivedSafely: true,
      );
      final restoredRecord = JourneyRecord.fromJson(record.toJson());
      expect(restoredRecord.duration.inMinutes, 35);
      expect(restoredRecord.destination.name, 'Chennai Central');

      const settings = AlarmSettings(
        alarmDistanceMeters: 750,
        toneId: 'digital_watch_beep',
        voiceAnnouncementEnabled: false,
        fontScale: 1.15,
        themeColorKey: 'sage',
      );
      final restoredSettings = AlarmSettings.fromJson(settings.toJson());
      expect(restoredSettings.alarmDistanceMeters, 750);
      expect(restoredSettings.toneId, 'digital_watch_beep');
      expect(restoredSettings.voiceAnnouncementEnabled, isFalse);
      expect(restoredSettings.fontScale, 1.15);
      expect(restoredSettings.themeColorKey, 'sage');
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

  group('Widgets & Alarm Trigger UI', () {
    testWidgets('TravelAlarmLogo, DistanceSelector & JourneyProgressGauge render cleanly',
        (tester) async {
      int selected = 500;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const TravelAlarmLogo(size: 64),
                  DistanceSelector(
                    selectedMeters: selected,
                    onChanged: (v) => selected = v,
                  ),
                  const JourneyProgressGauge(
                    progress: 0.65,
                    distanceLabel: '1.2 km',
                    etaLabel: 'ETA 4 min',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byType(TravelAlarmLogo), findsOneWidget);
      expect(find.text('1.2 km'), findsOneWidget);
      await tester.tap(find.text('1.0 km'));
      await tester.pump();
      expect(selected, 1000);
    });

    testWidgets('AlarmTriggerScreen displays Stop and Snooze controls', (tester) async {
      final state = AppState();
      state.selectDestination(
        const Destination(
          id: 'd1',
          name: 'Central Station',
          subtitle: 'Platform 1',
          latitude: 13.0827,
          longitude: 80.2755,
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: AlarmTriggerScreen(),
          ),
        ),
      );

      expect(find.text("You're approaching your destination!"), findsOneWidget);
      expect(find.text('Central Station'), findsOneWidget);
      expect(find.text("Stop Alarm • I'm Awake"), findsOneWidget);
      expect(find.text('Snooze (2 min)'), findsOneWidget);
    });

    testWidgets('HomeScreen buttons navigate to Settings, Profile, Saved, Customize, and Confirmation',
        (tester) async {
      final state = AppState();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: HomeScreen()),
        ),
      );

      // Start without destination shows SnackBar
      await tester.tap(find.text('Start Journey'));
      await tester.pump();
      expect(find.text('Please select a destination first.'), findsOneWidget);

      // Navigate to Settings and About
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Voice Announcement'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Accent & Theme Colour'), 200);
      expect(find.text('Accent & Theme Colour'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Font Size'), 200);
      expect(find.text('Font Size'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('About DestAlert'), 200);
      await tester.ensureVisible(find.text('About DestAlert'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About DestAlert'));
      await tester.pumpAndSettle();
      expect(find.byType(AboutScreen), findsOneWidget);

      // Pop back to HomeScreen
      Navigator.of(tester.element(find.byType(AboutScreen))).pop();
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(SettingsScreen))).pop();
      await tester.pumpAndSettle();

      // Navigate to UserProfileScreen
      await tester.tap(find.byType(CircleAvatar).first);
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(UserProfileScreen))).pop();
      await tester.pumpAndSettle();

      // Navigate to SavedDestinationsScreen via bottom navigation bar
      await tester.tap(find.text('Saved Places'));
      await tester.pumpAndSettle();
      expect(find.byType(SavedDestinationsScreen), findsOneWidget);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      // Navigate to AlarmDistanceScreen via Customize
      await tester.tap(find.text('Customize'));
      await tester.pumpAndSettle();
      expect(find.byType(AlarmDistanceScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(AlarmDistanceScreen))).pop();
      await tester.pumpAndSettle();

      // Select destination and navigate to JourneyConfirmationScreen
      state.selectDestination(
        const Destination(
          id: 'dest_1',
          name: 'Central Station',
          subtitle: 'Main Concourse',
          latitude: 13.0827,
          longitude: 80.2755,
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Start Journey'));
      await tester.pumpAndSettle();
      expect(find.byType(JourneyConfirmationScreen), findsOneWidget);
    });

    testWidgets('LiveTrackingScreen has Stop Tracking without Pause and pops cleanly on Stop',
        (tester) async {
      final state = AppState();
      state.selectDestination(
        const Destination(
          id: 'dest_stop',
          name: 'Central Station',
          subtitle: 'Main Concourse',
          latitude: 13.0827,
          longitude: 80.2755,
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute(builder: (_) => const LiveTrackingScreen()),
                  ),
                  child: const Text('Open Tracking'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Tracking'));
      await tester.pumpAndSettle();
      expect(find.byType(LiveTrackingScreen), findsOneWidget);
      expect(find.text('Pause'), findsNothing);
      expect(find.text('Resume'), findsNothing);

      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(find.text('Stop DestAlert Tracking?'), findsOneWidget);

      await tester.tap(find.text('CANCEL'));
      await tester.pumpAndSettle();
      expect(find.byType(LiveTrackingScreen), findsOneWidget);

      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('STOP TRACKING'));
      await tester.pumpAndSettle();
      expect(find.byType(LiveTrackingScreen), findsNothing);
      expect(state.journeyStatus, JourneyStatus.idle);
    });

    testWidgets('SoundSelectionScreen lists all 10 distinct sounds and updates default',
        (tester) async {
      expect(AppConstants.alarmTones.length, 10);
      expect(
        AppConstants.alarmTones.map((t) => t.id).toSet().length,
        10,
      );

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: SoundSelectionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('10 ORIGINAL ALARM SOUNDS'), findsOneWidget);
      expect(find.text('Classic Mechanical Bell'), findsOneWidget);
      expect(AppConstants.assetPathForTone('digital_watch_beep'), 'sounds/digital_watch_beep.mp3');
      expect(AppConstants.assetPathForTone('classic_mechanical_bell'), 'sounds/classic_mechanical_bell.wav');
      expect(find.text('Test Selected Alarm'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Digital Watch Beep'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Digital Watch Beep'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Industrial Siren'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Industrial Siren'), findsOneWidget);

      final selectButtons = find.widgetWithText(FilledButton, 'Select');
      expect(selectButtons, findsWidgets);
      await tester.ensureVisible(selectButtons.last);
      await tester.pumpAndSettle();
      await tester.tap(selectButtons.last);
      await tester.pumpAndSettle();
      expect(state.settings.toneId, isNot(AppConstants.defaultToneId));
    });
  });

  group('Active Journey Persistence & Navigation State', () {
    test('StorageService persists and restores active journey with route polyline', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      const dest = Destination(
        id: 'dest_cit',
        name: 'Chennai Institute Of Technology',
        subtitle: 'Kundrathur, Chennai',
        latitude: 12.9714,
        longitude: 80.0431,
      );
      final startedAt = DateTime(2026, 12, 23, 18, 0);

      await storage.saveActiveJourney(
        destination: dest,
        startedAt: startedAt,
        initialDistanceMeters: 21700,
        initialRoadDistanceMeters: 21700,
        alarmDistanceMeters: 500,
        primaryInstruction: 'Head along route',
        routePolyline: const [
          [13.0827, 80.2707],
          [12.9714, 80.0431],
        ],
      );

      final loaded = await storage.loadActiveJourney();
      expect(loaded, isNotNull);
      expect(loaded!['alarmDistanceMeters'], 500);
      expect(loaded['primaryInstruction'], 'Head along route');
      expect((loaded['routePolyline'] as List).length, 2);
      expect((loaded['destination'] as Map)['name'], 'Chennai Institute Of Technology');

      await storage.clearActiveJourney();
      expect(await storage.loadActiveJourney(), isNull);
    });

    test('AppState transitions to manuallyStopped after dismissAndCompleteJourney', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      state.setAppInBackground(true);
      await state.dismissAndCompleteJourney(arrivedSafely: false);
      expect(state.journeyStatus, JourneyStatus.idle);
      expect(state.navigationState, NavigationTrackingState.manuallyStopped);
    });
  });

  group('Responsive Layout & Font Scaling (80%-200%)', () {
    for (final scale in [0.8, 2.0]) {
      testWidgets('Core screens render cleanly without overflow at ${(scale * 100).round()}% font scale',
          (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final state = AppState();
        for (final screen in [
          const HomeScreen(),
          const SettingsScreen(),
          const AccentThemeScreen(),
          const SoundSelectionScreen(),
          const AlarmTriggerScreen(),
        ]) {
          await tester.pumpWidget(
            ChangeNotifierProvider<AppState>.value(
              value: state,
              child: MediaQuery(
                data: MediaQueryData(
                  size: const Size(320, 640),
                  textScaler: TextScaler.linear(scale),
                ),
                child: MaterialApp(home: screen),
              ),
            ),
          );
          await tester.pump();
        }
      });
    }
  });
}
