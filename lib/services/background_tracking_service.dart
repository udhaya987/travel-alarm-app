import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/distance_formatter.dart';
import 'alarm_service.dart';
import 'distance_service.dart';
import 'notification_service.dart';
import 'route_service.dart';
import 'storage_service.dart';

class BackgroundTrackingService {
  BackgroundTrackingService._();

  static final FlutterBackgroundService _service = FlutterBackgroundService();
  static bool _configured = false;

  static Future<void> initialize() async {
    if (_configured || kIsWeb) return;
    try {
      await NotificationService.instance.initialize();
    } catch (_) {}
    await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: NotificationService.trackingChannelId,
        initialNotificationTitle: 'DestAlert',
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
    String? customRingtonePath,
    List<List<double>>? routePolyline,
    double? initialRoadDistanceMeters,
    String? primaryInstruction,
  }) async {
    if (kIsWeb) return;
    await initialize();
    final running = await _service.isRunning();
    if (!running) {
      final readyFuture = _service
          .on('serviceReady')
          .first
          .timeout(const Duration(seconds: 3), onTimeout: () => null);
      await _service.startService();
      await readyFuture;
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
      'customRingtonePath': customRingtonePath,
      if (routePolyline != null && routePolyline.isNotEmpty)
        'routePolyline': routePolyline,
      if (initialRoadDistanceMeters != null)
        'initialRoadDistanceMeters': initialRoadDistanceMeters,
      if (primaryInstruction != null) 'primaryInstruction': primaryInstruction,
    });
  }

  static void updateNavigationInfo({
    String? instruction,
    int? progressPercent,
    double? roadDistanceMeters,
    int? etaMinutes,
    double? initialRoadDistanceMeters,
    List<List<double>>? routePolyline,
  }) {
    if (kIsWeb) return;
    _service.invoke('updateNavigationInfo', {
      'instruction': instruction,
      'progressPercent': progressPercent,
      'roadDistanceMeters': roadDistanceMeters,
      'etaMinutes': etaMinutes,
      if (initialRoadDistanceMeters != null)
        'initialRoadDistanceMeters': initialRoadDistanceMeters,
      if (routePolyline != null && routePolyline.isNotEmpty)
        'routePolyline': routePolyline,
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
  try {
    await NotificationService.instance.initialize();
  } catch (_) {}
  if (service is AndroidServiceInstance) {
    try {
      await service.setAsForegroundService();
    } catch (_) {}
  }
  const bgBridgeChannel =
      MethodChannel('com.travelalarm.travel_alarm_app/navigation_notification');

  final routeService = RouteService();
  String destName = 'Destination';
  double? destLat;
  double? destLon;
  int radiusMeters = 500;
  String? currentInstruction;
  int progressPercent = 0;
  double? initialDistanceMeters;
  double? initialRoadDistanceMeters;
  double? latestRoadDistanceMeters;
  List<LatLng> routePolyline = const [];
  Position? lastAcceptedPos;
  DateTime? lastRouteRecalcAt;
  bool recalculatingRoute = false;
  bool receivedStartCommand = false;
  int lastUiSyncEpochMs = 0;
  String toneId = AppConstants.defaultToneId;
  String? customRingtonePath;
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

  List<LatLng> parsePolyline(dynamic raw) {
    if (raw is! List) return const [];
    final pts = <LatLng>[];
    for (final item in raw) {
      if (item is List && item.length >= 2) {
        final lat = (item[0] as num?)?.toDouble();
        final lon = (item[1] as num?)?.toDouble();
        if (lat != null && lon != null && DistanceService.isValidCoordinate(lat, lon)) {
          pts.add(LatLng(lat, lon));
        }
      }
    }
    return pts;
  }

  Future<void> maybeRefreshBackgroundRoute(Position pos) async {
    if (recalculatingRoute || destLat == null || destLon == null) return;
    final now = DateTime.now();
    if (lastRouteRecalcAt != null &&
        now.difference(lastRouteRecalcAt!).inSeconds < 25) {
      return;
    }
    recalculatingRoute = true;
    lastRouteRecalcAt = now;
    try {
      final est = await routeService.estimateRoute(
        originLat: pos.latitude,
        originLon: pos.longitude,
        destLat: destLat!,
        destLon: destLon!,
        recentSpeedMps: pos.speed.isFinite && pos.speed > 0 ? pos.speed : 0.0,
      );
      if (est.isExactRoute && est.polylinePoints.length >= 2) {
        routePolyline = est.polylinePoints;
        initialRoadDistanceMeters ??= est.distanceMeters;
        latestRoadDistanceMeters = est.distanceMeters;
        if (est.primaryInstruction != null &&
            est.primaryInstruction!.trim().isNotEmpty) {
          currentInstruction = est.primaryInstruction!.trim();
        }
      }
    } catch (_) {
      // Keep last known route geometry if temporarily offline
    } finally {
      recalculatingRoute = false;
    }
  }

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
          customRingtonePath: customRingtonePath,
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

        final accuracyAccepted = DistanceService.isAccuracyAcceptable(pos.accuracy);
        // Reject implausible GPS spikes (>150m jump at >75 m/s) when we have a recent fix
        if (accuracyAccepted && lastAcceptedPos != null) {
          final jumpMeters = DistanceService.haversineMeters(
            lastAcceptedPos!.latitude,
            lastAcceptedPos!.longitude,
            pos.latitude,
            pos.longitude,
          );
          final dtSec = pos.timestamp
              .difference(lastAcceptedPos!.timestamp)
              .inMilliseconds /
              1000.0;
          if (dtSec > 0.2 && jumpMeters > 150 && (jumpMeters / dtSec) > 75.0) {
            return;
          }
        }
        if (accuracyAccepted) {
          lastAcceptedPos = pos;
        }

        double? matchedRoadMeters;
        if (routePolyline.length >= 2) {
          final match = DistanceService.matchPositionToRoute(
            lat: pos.latitude,
            lon: pos.longitude,
            polyline: routePolyline,
          );
          if (match != null) {
            matchedRoadMeters = match.remainingRouteMeters;
            latestRoadDistanceMeters = matchedRoadMeters;
            if (match.isOffRoute && accuracyAccepted) {
              unawaited(maybeRefreshBackgroundRoute(pos));
            }
          }
        } else if (accuracyAccepted) {
          unawaited(maybeRefreshBackgroundRoute(pos));
        }

        final eval = DistanceService.evaluate(
          currentLat: pos.latitude,
          currentLon: pos.longitude,
          accuracyMeters: pos.accuracy,
          destLat: destLat!,
          destLon: destLon!,
          alarmRadiusMeters: radiusMeters,
          previousConsecutiveInside: consecutiveInside,
          routeRemainingMeters: matchedRoadMeters ?? latestRoadDistanceMeters,
        );
        consecutiveInside = eval.consecutiveInsideCount;

        final formattedDist = DistanceFormatter.formatMeters(eval.distanceMeters);
        final baselineMeters = initialRoadDistanceMeters ?? initialDistanceMeters;
        if (baselineMeters == null) {
          initialDistanceMeters = eval.distanceMeters;
        } else if (baselineMeters > 0) {
          progressPercent =
              (((baselineMeters - eval.distanceMeters) / baselineMeters) * 100)
                  .round()
                  .clamp(0, 100);
        }

        if (service is AndroidServiceInstance) {
          if (await service.isForegroundService()) {
            final uiStale =
                DateTime.now().millisecondsSinceEpoch - lastUiSyncEpochMs > 6000;
            if (uiStale) {
              final String title = currentInstruction ?? 'Head along route';
              final String content;
              if (!eval.accuracyAccepted) {
                content = 'Weak GPS (±${pos.accuracy.round()}m) • $destName';
              } else {
                content = '$formattedDist • $destName';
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
          if (matchedRoadMeters != null) 'routeRemainingMeters': matchedRoadMeters,
          if (currentInstruction != null) 'instruction': currentInstruction,
          'accuracyAccepted': eval.accuracyAccepted,
        });

        if (eval.shouldTriggerAlarm && !triggered) {
          await triggerServiceAlarm(formattedDist);
        }
      },
      onError: (_) async {
        if (service is AndroidServiceInstance && await service.isForegroundService()) {
          await NotificationService.instance.showOngoingNavigationNotification(
            title: 'Waiting for GPS signal...',
            body: 'Keep GPS enabled • $destName',
            progressPercent: progressPercent,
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
    final roadDist = (event['roadDistanceMeters'] as num?)?.toDouble();
    if (roadDist != null && roadDist >= 0) {
      latestRoadDistanceMeters = roadDist;
    }
    final initRoad = (event['initialRoadDistanceMeters'] as num?)?.toDouble();
    if (initRoad != null && initRoad > 0) {
      initialRoadDistanceMeters = initRoad;
    }
    final poly = parsePolyline(event['routePolyline']);
    if (poly.length >= 2) {
      routePolyline = poly;
    }
  });

  service.on('startMonitoring').listen((event) async {
    if (event == null) return;
    receivedStartCommand = true;
    destName = (event['destName'] as String?) ?? 'Destination';
    destLat = (event['destLat'] as num?)?.toDouble();
    destLon = (event['destLon'] as num?)?.toDouble();
    radiusMeters = (event['radiusMeters'] as num?)?.toInt() ?? 500;
    final initInstr = (event['primaryInstruction'] as String?)?.trim();
    currentInstruction = (initInstr != null && initInstr.isNotEmpty)
        ? initInstr
        : 'Head along route';
    progressPercent = 0;
    initialDistanceMeters = null;
    initialRoadDistanceMeters =
        (event['initialRoadDistanceMeters'] as num?)?.toDouble();
    latestRoadDistanceMeters = initialRoadDistanceMeters;
    routePolyline = parsePolyline(event['routePolyline']);
    lastAcceptedPos = null;
    lastRouteRecalcAt = null;
    toneId = (event['toneId'] as String?) ?? AppConstants.defaultToneId;
    customRingtonePath = event['customRingtonePath'] as String?;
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
      try {
        await service.setAsForegroundService();
      } catch (_) {}
      try {
        await bgBridgeChannel.invokeMethod('acquireWakeLock');
      } catch (_) {}
      if (await service.isForegroundService()) {
        final initialBody = latestRoadDistanceMeters != null
            ? '${DistanceFormatter.formatMeters(latestRoadDistanceMeters!)} • $destName'
            : 'Calculating distance • $destName';
        await NotificationService.instance.showOngoingNavigationNotification(
          title: currentInstruction ?? 'Head along route',
          body: initialBody,
          progressPercent: 0,
        );
      }
    }
    startStream();
  });

  service.invoke('serviceReady', {'ready': true});

  // Recover persisted active journey if Android restarts the sticky foreground service
  Timer(const Duration(milliseconds: 1500), () async {
    if (receivedStartCommand || destLat != null) return;
    try {
      final storage = StorageService();
      final saved = await storage.loadActiveJourney();
      if (saved == null || saved['destination'] is! Map<String, dynamic>) return;
      final destMap = saved['destination'] as Map<String, dynamic>;
      final dLat = (destMap['latitude'] as num?)?.toDouble();
      final dLon = (destMap['longitude'] as num?)?.toDouble();
      if (dLat == null || dLon == null || !DistanceService.isValidCoordinate(dLat, dLon)) {
        return;
      }
      final settings = await storage.loadSettings();
      destName = (destMap['name'] as String?) ?? 'Destination';
      destLat = dLat;
      destLon = dLon;
      radiusMeters = (saved['alarmDistanceMeters'] as num?)?.toInt() ??
          settings.alarmDistanceMeters;
      initialDistanceMeters = (saved['initialDistanceMeters'] as num?)?.toDouble();
      initialRoadDistanceMeters =
          (saved['initialRoadDistanceMeters'] as num?)?.toDouble();
      latestRoadDistanceMeters = initialRoadDistanceMeters;
      currentInstruction =
          (saved['primaryInstruction'] as String?) ?? 'Head along route';
      routePolyline = parsePolyline(saved['routePolyline']);
      toneId = settings.toneId;
      customRingtonePath = settings.customRingtonePath;
      soundEnabled = settings.soundEnabled;
      vibrationEnabled = settings.vibrationEnabled;
      volume = settings.alarmVolume;
      voiceAnnouncementEnabled = settings.voiceAnnouncementEnabled;
      snoozeMinutes = settings.snoozeMinutes;

      if (service is AndroidServiceInstance) {
        try {
          await service.setAsForegroundService();
        } catch (_) {}
        try {
          await bgBridgeChannel.invokeMethod('acquireWakeLock');
        } catch (_) {}
      }
      if (service is AndroidServiceInstance && await service.isForegroundService()) {
        await NotificationService.instance.showOngoingNavigationNotification(
          title: currentInstruction ?? 'Head along route',
          body: 'Resuming tracking • $destName',
          progressPercent: progressPercent,
        );
      }
      startStream();
    } catch (_) {}
  });

  service.on('pauseMonitoring').listen((_) async {
    paused = true;
    if (service is AndroidServiceInstance && await service.isForegroundService()) {
      await NotificationService.instance.showOngoingNavigationNotification(
        title: 'DestAlert Paused',
        body: 'Tracking paused • $destName',
        progressPercent: progressPercent,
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
      await bgBridgeChannel.invokeMethod('releaseWakeLock');
    } catch (_) {}
    try {
      await AlarmService.instance.stopAlarm();
      await NotificationService.instance.cancelAlarmNotification();
      await NotificationService.instance.cancelTrackingNotification();
    } catch (_) {}
    await service.stopSelf();
  });
}
