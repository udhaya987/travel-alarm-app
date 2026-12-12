import '../core/constants/app_constants.dart';

class AlarmSettings {
  const AlarmSettings({
    this.alarmDistanceMeters = AppConstants.defaultDistanceMeters,
    this.toneId = AppConstants.defaultToneId,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.voiceAnnouncementEnabled = true,
    this.snoozeMinutes = AppConstants.defaultSnoozeMinutes,
    this.alarmVolume = 0.9,
    this.autoCheckUpdates = true,
    this.updateNotifications = true,
    this.updateManifestUrl = AppConstants.defaultUpdateManifestUrl,
    this.fontScale = 1.0,
    this.themeColorKey = 'cyan',
  });

  final int alarmDistanceMeters;
  final String toneId;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool voiceAnnouncementEnabled;
  final int snoozeMinutes;
  final double alarmVolume;
  final bool autoCheckUpdates;
  final bool updateNotifications;
  final String updateManifestUrl;
  final double fontScale;
  final String themeColorKey;

  AlarmSettings copyWith({
    int? alarmDistanceMeters,
    String? toneId,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? voiceAnnouncementEnabled,
    int? snoozeMinutes,
    double? alarmVolume,
    bool? autoCheckUpdates,
    bool? updateNotifications,
    String? updateManifestUrl,
    double? fontScale,
    String? themeColorKey,
  }) {
    return AlarmSettings(
      alarmDistanceMeters: alarmDistanceMeters ?? this.alarmDistanceMeters,
      toneId: toneId ?? this.toneId,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      voiceAnnouncementEnabled:
          voiceAnnouncementEnabled ?? this.voiceAnnouncementEnabled,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      alarmVolume: alarmVolume ?? this.alarmVolume,
      autoCheckUpdates: autoCheckUpdates ?? this.autoCheckUpdates,
      updateNotifications: updateNotifications ?? this.updateNotifications,
      updateManifestUrl: updateManifestUrl ?? this.updateManifestUrl,
      fontScale: fontScale ?? this.fontScale,
      themeColorKey: themeColorKey ?? this.themeColorKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'alarmDistanceMeters': alarmDistanceMeters,
        'toneId': toneId,
        'soundEnabled': soundEnabled,
        'vibrationEnabled': vibrationEnabled,
        'voiceAnnouncementEnabled': voiceAnnouncementEnabled,
        'snoozeMinutes': snoozeMinutes,
        'alarmVolume': alarmVolume,
        'autoCheckUpdates': autoCheckUpdates,
        'updateNotifications': updateNotifications,
        'updateManifestUrl': updateManifestUrl,
        'fontScale': fontScale,
        'themeColorKey': themeColorKey,
      };

  factory AlarmSettings.fromJson(Map<String, dynamic> json) => AlarmSettings(
        alarmDistanceMeters:
            (json['alarmDistanceMeters'] as num?)?.toInt() ?? AppConstants.defaultDistanceMeters,
        toneId: AppConstants.resolveToneId(json['toneId'] as String?),
        soundEnabled: (json['soundEnabled'] as bool?) ?? true,
        vibrationEnabled: (json['vibrationEnabled'] as bool?) ?? true,
        voiceAnnouncementEnabled: (json['voiceAnnouncementEnabled'] as bool?) ?? true,
        snoozeMinutes: (json['snoozeMinutes'] as num?)?.toInt() ?? AppConstants.defaultSnoozeMinutes,
        alarmVolume: (json['alarmVolume'] as num?)?.toDouble() ?? 0.9,
        autoCheckUpdates: (json['autoCheckUpdates'] as bool?) ?? true,
        updateNotifications: (json['updateNotifications'] as bool?) ?? true,
        updateManifestUrl:
            (json['updateManifestUrl'] as String?) ?? AppConstants.defaultUpdateManifestUrl,
        fontScale: ((json['fontScale'] as num?)?.toDouble() ?? 1.0).clamp(0.85, 1.35),
        themeColorKey: (json['themeColorKey'] as String?) ?? 'cyan',
      );
}
