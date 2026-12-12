import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String trackingChannelId = 'travel_alarm_tracking';
  static const String alarmChannelId = 'travel_alarm_alert_v2';
  static const int trackingNotificationId = 888;
  static const int alarmNotificationId = 999;

  Future<void> initialize() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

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

    _initialized = true;
  }

  Future<bool> requestPermission() async {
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
    );
    await _plugin.show(
      alarmNotificationId,
      'Approaching $destinationName',
      'You are $distanceLabel from your destination. Wake up!',
      const NotificationDetails(android: androidDetails),
    );
  }

  Future<void> cancelAlarmNotification() async {
    await _plugin.cancel(alarmNotificationId);
  }
}
