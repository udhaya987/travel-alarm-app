import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/distance_formatter.dart';
import 'alarm_service.dart';
import 'distance_service.dart';
import 'notification_service.dart';

class BackgroundTrackingService {
  BackgroundTrackingService._();

  static final FlutterBackgroundService _service = FlutterBackgroundService();
  static bool _configured = false;

  static Future<void> initialize() async {
    if (_configured || kIsWeb) return;
    await NotificationService.instance.initialize();
    await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: NotificationService.trackingChannelId,
        initialNotificationTitle: 'Arrivio',
        initialNotificationContent: 'Starting live GPS tracking...',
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
    String toneId = AppConstants.defaultToneId,
    bool soundEnabled = true,
    bool vibrationEnabled = true,
    double volume = 0.9,
    bool voiceAnnouncementEnabled = true,
    int snoozeMinutes = 2,
  }) async {
    if (kIsWeb) return;
    await initialize();
    final running = await _service.isRunning();
    if (!running) {
      await _service.startService();
      await Future.delayed(const Duration(milliseconds: 350));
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

  static void updateNavigationInfo({
    String? instruction,
    int? progressPercent,
    double? roadDistanceMeters,
    int? etaMinutes,
  }) {
    if (kIsWeb) return;
    _service.invoke('updateNavigationInfo', {
      'instruction': instruction,
      'progressPercent': progressPercent,
      'roadDistanceMeters': roadDistanceMeters,
      'etaMinutes': etaMinutes,
    });
  }

  static void acknowledgeUiAlarm() {
    if (kIsWeb) return;
    _service.invoke('ackAlarm');
  }

  static void snoozeAlarm() {
    if (kIsWeb) return;
    _service.invoke('snoozeMonitoring');
  }

  static void stopAlarmOnly() {
    if (kIsWeb) return;
    _service.invoke('stopAlarmOnly');
  }

  static void pauseTracking() {
    if (kIsWeb) return;
    _service.invoke('pauseMonitoring');
  }

  static void resumeTracking() {
    if (kIsWeb) return;
    _service.invoke('resumeMonitoring');
  }

  static void stopTracking() {
    if (kIsWeb) return;
    _service.invoke('stopMonitoring');
  }

  static Stream<Map<String, dynamic>?> get onLocationUpdate =>
      kIsWeb ? const Stream.empty() : _service.on('locationUpdate');

  static Stream<Map<String, dynamic>?> get onAlarmTriggered =>
      kIsWeb ? const Stream.empty() : _service.on('alarmTriggered');
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  String destName = 'Destination';
  double? destLat;
  double? destLon;
  int radiusMeters = 500;
  String? currentInstruction;
  int progressPercent = 0;
  double? initialDistanceMeters;
  int? latestEtaMinutes;
  int lastUiSyncEpochMs = 0;
  String toneId = AppConstants.defaultToneId;
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  double volume = 0.9;
  bool voiceAnnouncementEnabled = true;
  int snoozeMinutes = 2;
  int consecutiveInside = 0;
  bool paused = false;
  bool triggered = false;
  bool uiAcknowledged = false;
  StreamSubscription<Position>? positionSub;
  Timer? snoozeTimer;
  Timer? uiAckTimer;

  Future<void> triggerServiceAlarm(String distanceLabel) async {
    if (triggered) return;
    triggered = true;
    uiAcknowledged = false;

    await NotificationService.instance.showAlarmNotification(
      destinationName: destName,
      distanceLabel: distanceLabel,
    );
    service.invoke('alarmTriggered', {
      'distanceLabel': distanceLabel,
    });

    uiAckTimer?.cancel();
    uiAckTimer = Timer(const Duration(milliseconds: 600), () async {
      if (!uiAcknowledged && triggered) {
        await AlarmService.instance.startAlarm(
          toneId: toneId,
          soundEnabled: soundEnabled,
          vibrationEnabled: vibrationEnabled,
          volume: volume,
          voiceAnnouncementEnabled: voiceAnnouncementEnabled,
          destinationName: destName,
        );
      }
    });
  }

  void startStream() {
    positionSub?.cancel();
    positionSub = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
        intervalDuration: const Duration(seconds: 3),
      ),
    ).listen(
      (pos) async {
        if (paused || destLat == null || destLon == null) return;
        if (!DistanceService.isValidCoordinate(pos.latitude, pos.longitude) ||
            !DistanceService.isValidCoordinate(destLat!, destLon!)) {
          return;
        }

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
        initialDistanceMeters ??= eval.distanceMeters;
        if (initialDistanceMeters != null && initialDistanceMeters! > 0) {
          progressPercent = (((initialDistanceMeters! - eval.distanceMeters) /
                      initialDistanceMeters!) *
                  100)
              .round()
              .clamp(0, 100);
        }

        if (service is AndroidServiceInstance) {
          if (await service.isForegroundService()) {
            final uiStale =
                DateTime.now().millisecondsSinceEpoch - lastUiSyncEpochMs > 12000;
            if (uiStale) {
              final speedMps = pos.speed;
              String title;
              String content;
              if (!eval.accuracyAccepted) {
                title = currentInstruction ?? 'Heading to $destName';
                content = 'Weak GPS (±${pos.accuracy.round()}m) • Wake alarm at $radiusLabel';
              } else if (latestEtaMinutes != null || speedMps >= 1.0) {
                final etaMins = latestEtaMinutes ??
                    ((eval.distanceMeters / speedMps) / 60.0).ceil().clamp(1, 999);
                final etaClock = DistanceFormatter.formatEtaClock(
                  DateTime.now().add(Duration(minutes: etaMins)),
                );
                title = currentInstruction ?? '$formattedDist • ${DistanceFormatter.formatDurationMinutes(etaMins)} to $destName';
                content = '$destName • $formattedDist • ETA $etaClock';
              } else {
                title = currentInstruction ?? '$formattedDist to $destName';
                content = '$destName • Live GPS (±${pos.accuracy.round()}m) • Wake at $radiusLabel';
              }
              await NotificationService.instance.showOngoingNavigationNotification(
                title: title,
                body: content,
                progressPercent: progressPercent,
              );
            }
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
        }
      },
      onError: (_) async {
        if (service is AndroidServiceInstance && await service.isForegroundService()) {
          service.setForegroundNotificationInfo(
            title: 'Waiting for GPS signal...',
            content: 'Keep GPS enabled to monitor arrival at $destName',
          );
        }
      },
    );
  }

  service.on('ackAlarm').listen((_) {
    uiAcknowledged = true;
    uiAckTimer?.cancel();
  });

  service.on('updateNavigationInfo').listen((event) {
    if (event == null) return;
    lastUiSyncEpochMs = DateTime.now().millisecondsSinceEpoch;
    final instr = event['instruction'] as String?;
    if (instr != null && instr.trim().isNotEmpty) {
      currentInstruction = instr.trim();
    }
    final pct = (event['progressPercent'] as num?)?.toInt();
    if (pct != null) {
      progressPercent = pct.clamp(0, 100);
    }
    final eta = (event['etaMinutes'] as num?)?.toInt();
    if (eta != null) {
      latestEtaMinutes = eta;
    }
  });

  service.on('startMonitoring').listen((event) async {
    if (event == null) return;
    destName = (event['destName'] as String?) ?? 'Destination';
    destLat = (event['destLat'] as num?)?.toDouble();
    destLon = (event['destLon'] as num?)?.toDouble();
    radiusMeters = (event['radiusMeters'] as num?)?.toInt() ?? 500;
    currentInstruction = null;
    progressPercent = 0;
    initialDistanceMeters = null;
    latestEtaMinutes = null;
    toneId = (event['toneId'] as String?) ?? AppConstants.defaultToneId;
    soundEnabled = (event['soundEnabled'] as bool?) ?? true;
    vibrationEnabled = (event['vibrationEnabled'] as bool?) ?? true;
    volume = (event['volume'] as num?)?.toDouble() ?? 0.9;
    voiceAnnouncementEnabled = (event['voiceAnnouncementEnabled'] as bool?) ?? true;
    snoozeMinutes = (event['snoozeMinutes'] as num?)?.toInt() ?? 2;
    consecutiveInside = 0;
    paused = false;
    triggered = false;
    uiAcknowledged = false;
    snoozeTimer?.cancel();
    snoozeTimer = null;
    uiAckTimer?.cancel();
    uiAckTimer = null;

    if (service is AndroidServiceInstance) {
      if (await service.isForegroundService()) {
        service.setForegroundNotificationInfo(
          title: 'Heading to $destName',
          content: 'Monitoring distance • Wake alarm at ${DistanceFormatter.formatMeters(radiusMeters.toDouble())}',
        );
      }
    }
    startStream();
  });

  service.on('pauseMonitoring').listen((_) async {
    paused = true;
    if (service is AndroidServiceInstance && await service.isForegroundService()) {
      service.setForegroundNotificationInfo(
        title: 'Arrivio Paused',
        content: 'Tracking paused for $destName',
      );
    }
  });

  service.on('resumeMonitoring').listen((_) {
    paused = false;
    triggered = false;
    consecutiveInside = 0;
  });

  service.on('snoozeMonitoring').listen((_) async {
    uiAckTimer?.cancel();
    await AlarmService.instance.stopAlarm();
    await NotificationService.instance.cancelAlarmNotification();
    triggered = false;
    uiAcknowledged = false;
    snoozeTimer?.cancel();
    snoozeTimer = Timer(Duration(minutes: snoozeMinutes), () async {
      if (!paused && destLat != null && destLon != null && !triggered) {
        await triggerServiceAlarm(
          DistanceFormatter.formatMeters(radiusMeters.toDouble()),
        );
      }
    });
  });

  service.on('stopAlarmOnly').listen((_) async {
    uiAckTimer?.cancel();
    await AlarmService.instance.stopAlarm();
    await NotificationService.instance.cancelAlarmNotification();
  });

  service.on('stopMonitoring').listen((_) async {
    uiAckTimer?.cancel();
    uiAckTimer = null;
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
      await NotificationService.instance.cancelTrackingNotification();
    } catch (_) {}
    await service.stopSelf();
  });
}
