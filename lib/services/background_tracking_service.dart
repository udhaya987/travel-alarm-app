import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import '../core/utils/distance_formatter.dart';
import 'distance_service.dart';
import 'notification_service.dart';

class BackgroundTrackingService {
  BackgroundTrackingService._();

  static final FlutterBackgroundService _service = FlutterBackgroundService();
  static bool _configured = false;

  static Future<void> initialize() async {
    if (_configured) return;
    await NotificationService.instance.initialize();
    await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: false,
        notificationChannelId: NotificationService.trackingChannelId,
        initialNotificationTitle: 'Travel Alarm',
        initialNotificationContent: 'Background monitoring',
        foregroundServiceNotificationId: NotificationService.trackingNotificationId,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(autoStart: false),
    );
    _configured = true;
  }

  static Future<void> startTracking({
    required String destinationName,
    required double destLat,
    required double destLon,
    required int radiusMeters,
  }) async {
    await initialize();
    final running = await _service.isRunning();
    if (!running) {
      await _service.startService();
    }
    _service.invoke('startMonitoring', {
      'destName': destinationName,
      'destLat': destLat,
      'destLon': destLon,
      'radiusMeters': radiusMeters,
    });
  }

  static void pauseTracking() {
    _service.invoke('pauseMonitoring');
  }

  static void resumeTracking() {
    _service.invoke('resumeMonitoring');
  }

  static void stopTracking() {
    _service.invoke('stopMonitoring');
  }

  static Stream<Map<String, dynamic>?> get onLocationUpdate =>
      _service.on('locationUpdate');

  static Stream<Map<String, dynamic>?> get onAlarmTriggered =>
      _service.on('alarmTriggered');
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  String destName = 'Destination';
  double? destLat;
  double? destLon;
  int radiusMeters = 500;
  int consecutiveInside = 0;
  bool paused = false;
  bool triggered = false;
  StreamSubscription<Position>? positionSub;

  void startStream() {
    positionSub?.cancel();
    positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((pos) async {
      if (paused || destLat == null || destLon == null) return;

      final eval = DistanceService.evaluate(
        currentLat: pos.latitude,
        currentLon: pos.longitude,
        accuracyMeters: pos.accuracy,
        destLat: destLat!,
        destLon: destLon!,
        alarmRadiusMeters: radiusMeters,
        previousConsecutiveInside: consecutiveInside,
      );
      consecutiveInside = eval.consecutiveInsideCount;

      final formattedDist = DistanceFormatter.formatMeters(eval.distanceMeters);
      final radiusLabel = DistanceFormatter.formatMeters(radiusMeters.toDouble());
      if (service is AndroidServiceInstance) {
        if (await service.isForegroundService()) {
          final speedMps = pos.speed;
          String title;
          String content;
          if (!eval.accuracyAccepted) {
            title = 'Heading to $destName';
            content = 'Weak GPS (±${pos.accuracy.round()}m) • Wake alarm at $radiusLabel';
          } else if (speedMps >= 1.0) {
            final etaMins = ((eval.distanceMeters / speedMps) / 60.0).ceil().clamp(1, 999);
            final etaClock = DistanceFormatter.formatEtaClock(
              DateTime.now().add(Duration(minutes: etaMins)),
            );
            title = '$formattedDist • ${DistanceFormatter.formatDurationMinutes(etaMins)} to $destName';
            content = 'ETA $etaClock • Wake alarm at $radiusLabel';
          } else {
            title = '$formattedDist to $destName';
            content = 'Live GPS (±${pos.accuracy.round()}m) • Wake alarm at $radiusLabel';
          }
          service.setForegroundNotificationInfo(
            title: title,
            content: content,
          );
        }
      }

      service.invoke('locationUpdate', {
        'lat': pos.latitude,
        'lon': pos.longitude,
        'accuracy': pos.accuracy,
        'speed': pos.speed,
        'distanceMeters': eval.distanceMeters,
        'accuracyAccepted': eval.accuracyAccepted,
      });

      if (eval.shouldTriggerAlarm && !triggered) {
        triggered = true;
        await NotificationService.instance.showAlarmNotification(
          destinationName: destName,
          distanceLabel: formattedDist,
        );
        service.invoke('alarmTriggered', {
          'distanceMeters': eval.distanceMeters,
          'accuracy': pos.accuracy,
        });
      }
    });
  }

  service.on('startMonitoring').listen((event) async {
    if (event == null) return;
    destName = (event['destName'] as String?) ?? 'Destination';
    destLat = (event['destLat'] as num?)?.toDouble();
    destLon = (event['destLon'] as num?)?.toDouble();
    radiusMeters = (event['radiusMeters'] as num?)?.toInt() ?? 500;
    consecutiveInside = 0;
    paused = false;
    triggered = false;
    if (service is AndroidServiceInstance) {
      if (await service.isForegroundService()) {
        service.setForegroundNotificationInfo(
          title: 'Heading to $destName',
          content: 'Updating live distance & ETA • Wake alarm at ${DistanceFormatter.formatMeters(radiusMeters.toDouble())}',
        );
      }
    }
    startStream();
  });

  service.on('pauseMonitoring').listen((_) async {
    paused = true;
    if (service is AndroidServiceInstance) {
      if (await service.isForegroundService()) {
        service.setForegroundNotificationInfo(
          title: 'Travel Alarm Paused',
          content: 'Tracking paused for $destName',
        );
      }
    }
  });

  service.on('resumeMonitoring').listen((_) {
    paused = false;
    triggered = false;
    consecutiveInside = 0;
  });

  service.on('stopMonitoring').listen((_) async {
    final sub = positionSub;
    positionSub = null;
    if (sub != null) {
      unawaited(sub.cancel().catchError((_) {}));
    }
    try {
      await NotificationService.instance.cancelAlarmNotification();
    } catch (_) {}
    await service.stopSelf();
  });
}
