import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import '../core/utils/distance_formatter.dart';
import 'alarm_service.dart';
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
    String toneId = 'beacon_pulse',
    bool soundEnabled = true,
    bool vibrationEnabled = true,
    double volume = 0.85,
    bool voiceAnnouncementEnabled = true,
    int snoozeMinutes = 2,
  }) async {
    await initialize();
    final running = await _service.isRunning();
    if (!running) {
      await _service.startService();
      await Future.delayed(const Duration(milliseconds: 300));
    }
    _service.invoke('startMonitoring', {
      'destName': destinationName,
      'destLat': destLat,
      'destLon': destLon,
      'radiusMeters': radiusMeters,
      'toneId': toneId,
      'soundEnabled': soundEnabled,
      'vibrationEnabled': vibrationEnabled,
      'volume': volume,
      'voiceAnnouncementEnabled': voiceAnnouncementEnabled,
      'snoozeMinutes': snoozeMinutes,
    });
  }

  static void snoozeAlarm() {
    _service.invoke('snoozeMonitoring');
  }

  static void stopAlarmOnly() {
    _service.invoke('stopAlarmOnly');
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
  String toneId = 'beacon_pulse';
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  double volume = 0.85;
  bool voiceAnnouncementEnabled = true;
  int snoozeMinutes = 2;
  int consecutiveInside = 0;
  bool paused = false;
  bool triggered = false;
  StreamSubscription<Position>? positionSub;
  Timer? snoozeTimer;

  Future<void> triggerServiceAlarm(String distanceLabel) async {
    if (triggered) return;
    triggered = true;
    await NotificationService.instance.showAlarmNotification(
      destinationName: destName,
      distanceLabel: distanceLabel,
    );
    await AlarmService.instance.startAlarm(
      toneId: toneId,
      soundEnabled: soundEnabled,
      vibrationEnabled: vibrationEnabled,
      volume: volume,
      voiceAnnouncementEnabled: voiceAnnouncementEnabled,
      destinationName: destName,
    );
  }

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
        await triggerServiceAlarm(formattedDist);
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
    toneId = (event['toneId'] as String?) ?? 'beacon_pulse';
    soundEnabled = (event['soundEnabled'] as bool?) ?? true;
    vibrationEnabled = (event['vibrationEnabled'] as bool?) ?? true;
    volume = (event['volume'] as num?)?.toDouble() ?? 0.85;
    voiceAnnouncementEnabled = (event['voiceAnnouncementEnabled'] as bool?) ?? true;
    snoozeMinutes = (event['snoozeMinutes'] as num?)?.toInt() ?? 2;
    consecutiveInside = 0;
    paused = false;
    triggered = false;
    snoozeTimer?.cancel();
    snoozeTimer = null;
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

  service.on('snoozeMonitoring').listen((_) async {
    await AlarmService.instance.stopAlarm();
    await NotificationService.instance.cancelAlarmNotification();
    triggered = false;
    snoozeTimer?.cancel();
    snoozeTimer = Timer(Duration(minutes: snoozeMinutes), () async {
      if (!paused && destLat != null && destLon != null && !triggered) {
        await triggerServiceAlarm(
          DistanceFormatter.formatMeters(radiusMeters.toDouble()),
        );
        service.invoke('alarmTriggered', {
          'distanceMeters': radiusMeters.toDouble(),
          'accuracy': 0.0,
        });
      }
    });
  });

  service.on('stopAlarmOnly').listen((_) async {
    await AlarmService.instance.stopAlarm();
    await NotificationService.instance.cancelAlarmNotification();
  });

  service.on('stopMonitoring').listen((_) async {
    snoozeTimer?.cancel();
    snoozeTimer = null;
    final sub = positionSub;
    positionSub = null;
    if (sub != null) {
      unawaited(sub.cancel().catchError((_) {}));
    }
    try {
      await AlarmService.instance.stopAlarm();
      await NotificationService.instance.cancelAlarmNotification();
    } catch (_) {}
    await service.stopSelf();
  });
}
