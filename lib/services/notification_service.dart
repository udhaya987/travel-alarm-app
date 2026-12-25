import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _navActionsChannel.setMethodCallHandler((call) async {
        if (call.method == 'onExitNavigationRequested') {
          _exitNavController.add(null);
        }
      });
    }
  }

  static final NotificationService instance = NotificationService._();
  static const MethodChannel _navChannel =
      MethodChannel('com.travelalarm.travel_alarm_app/navigation_notification');
  static const MethodChannel _navActionsChannel =
      MethodChannel('com.travelalarm.travel_alarm_app/navigation_actions');

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final StreamController<void> _exitNavController = StreamController<void>.broadcast();
  bool _initialized = false;

  static const String trackingChannelId = 'travel_alarm_tracking';
  static const String alarmChannelId = 'travel_alarm_alert_v2';
  static const String updateChannelId = 'travel_alarm_updates';
  static const int trackingNotificationId = 888;
  static const int alarmNotificationId = 999;
  static const int updateNotificationId = 777;

  Stream<void> get onExitNavigationRequested => _exitNavController.stream;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    const androidInit = AndroidInitializationSettings('@drawable/ic_stat_arrivio');
    const initSettings = InitializationSettings(android: androidInit);
    try {
      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (details) {
          if (details.actionId == 'exit_nav') {
            _exitNavController.add(null);
          }
        },
      );
    } catch (_) {
      try {
        await _plugin.initialize(
          const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          ),
          onDidReceiveNotificationResponse: (details) {
            if (details.actionId == 'exit_nav') {
              _exitNavController.add(null);
            }
          },
        );
      } catch (_) {}
    }

    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        trackingChannelId,
        'Live Journey Tracking',
        description: 'Keeps GPS destination tracking active in the background.',
        importance: Importance.low,
      ),
    );

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        alarmChannelId,
        'Destination Wake-Up Alarm',
        description: 'High-priority alert when approaching your destination.',
        importance: Importance.max,
        playSound: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: true,
      ),
    );

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        updateChannelId,
        'App Updates',
        description: 'Notifies when a new DestAlert update is available.',
        importance: Importance.defaultImportance,
      ),
    );

    _initialized = true;
  }

  Future<bool> consumePendingExitRequest() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final pending = await _navActionsChannel.invokeMethod<bool>('consumePendingExitRequest');
      return pending ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return true;
    await initialize();
    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await androidPlugin?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> showAlarmNotification({
    required String destinationName,
    required String distanceLabel,
  }) async {
    if (kIsWeb) return;
    await initialize();
    const androidDetails = AndroidNotificationDetails(
      alarmChannelId,
      'Destination Wake-Up Alarm',
      channelDescription: 'High-priority alert when approaching your destination.',
      importance: Importance.max,
      priority: Priority.max,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      ongoing: true,
      autoCancel: false,
      icon: '@drawable/ic_stat_arrivio',
    );
    await _plugin.show(
      alarmNotificationId,
      'Approaching $destinationName',
      'You are $distanceLabel from your destination. Wake up!',
      const NotificationDetails(android: androidDetails),
    );
  }

  Future<void> showOngoingNavigationNotification({
    required String title,
    required String body,
    required int progressPercent,
  }) async {
    if (kIsWeb) return;
    await initialize();

    // Consolidated single native Android DecoratedCustomViewStyle RemoteViews notification
    // registered across both foreground and background FlutterEngines via DestalertNavNotifPlugin.
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _navChannel.invokeMethod('showNavigationNotification', {
          'instruction': title,
          'metaLine': body,
          'progress': progressPercent.clamp(0, 100),
        });
      } catch (_) {}
    }
  }

  Future<void> cancelTrackingNotification() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _navChannel.invokeMethod('cancelNavigationNotification');
      } catch (_) {}
    }
    try {
      await _plugin.cancel(trackingNotificationId);
    } catch (_) {}
  }

  Future<void> cancelAlarmNotification() async {
    if (kIsWeb) return;
    try {
      await _plugin.cancel(alarmNotificationId);
    } catch (_) {}
  }

  Future<void> showUpdateAvailableNotification({
    required String version,
    required int buildNumber,
  }) async {
    if (kIsWeb) return;
    await initialize();
    const androidDetails = AndroidNotificationDetails(
      updateChannelId,
      'App Updates',
      channelDescription: 'Notifies when a new DestAlert update is available.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      onlyAlertOnce: true,
      icon: '@drawable/ic_stat_arrivio',
    );
    await _plugin.show(
      updateNotificationId,
      'DestAlert v$version Available',
      'Build $buildNumber is ready. Open DestAlert to download and install.',
      const NotificationDetails(android: androidDetails),
    );
  }
}
