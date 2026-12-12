import '../core/constants/app_constants.dart';

class AlarmSettings {
  const AlarmSettings({
    this.alarmDistanceMeters = AppConstants.defaultDistanceMeters,
    this.toneId = 'gentle_chime',
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.snoozeMinutes = AppConstants.defaultSnoozeMinutes,
    this.alarmVolume = 0.9,
    this.autoCheckUpdates = true,
    this.updateNotifications = true,
    this.updateManifestUrl = AppConstants.defaultUpdateManifestUrl,
  });

  final int alarmDistanceMeters;
  final String toneId;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final int snoozeMinutes;
  final double alarmVolume;
  final bool autoCheckUpdates;
  final bool updateNotifications;
  final String updateManifestUrl;

  AlarmSettings copyWith({
    int? alarmDistanceMeters,
    String? toneId,
    bool? soundEnabled,
    bool? vibrationEnabled,
    int? snoozeMinutes,
    double? alarmVolume,
    bool? autoCheckUpdates,
    bool? updateNotifications,
    String? updateManifestUrl,
  }) {
    return AlarmSettings(
      alarmDistanceMeters: alarmDistanceMeters ?? this.alarmDistanceMeters,
      toneId: toneId ?? this.toneId,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      alarmVolume: alarmVolume ?? this.alarmVolume,
      autoCheckUpdates: autoCheckUpdates ?? this.autoCheckUpdates,
      updateNotifications: updateNotifications ?? this.updateNotifications,
      updateManifestUrl: updateManifestUrl ?? this.updateManifestUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'alarmDistanceMeters': alarmDistanceMeters,
        'toneId': toneId,
        'soundEnabled': soundEnabled,
        'vibrationEnabled': vibrationEnabled,
        'snoozeMinutes': snoozeMinutes,
        'alarmVolume': alarmVolume,
        'autoCheckUpdates': autoCheckUpdates,
        'updateNotifications': updateNotifications,
        'updateManifestUrl': updateManifestUrl,
      };

  factory AlarmSettings.fromJson(Map<String, dynamic> json) => AlarmSettings(
        alarmDistanceMeters:
            (json['alarmDistanceMeters'] as num?)?.toInt() ?? AppConstants.defaultDistanceMeters,
        toneId: (json['toneId'] as String?) ?? 'gentle_chime',
        soundEnabled: (json['soundEnabled'] as bool?) ?? true,
        vibrationEnabled: (json['vibrationEnabled'] as bool?) ?? true,
        snoozeMinutes: (json['snoozeMinutes'] as num?)?.toInt() ?? AppConstants.defaultSnoozeMinutes,
        alarmVolume: (json['alarmVolume'] as num?)?.toDouble() ?? 0.9,
        autoCheckUpdates: (json['autoCheckUpdates'] as bool?) ?? true,
        updateNotifications: (json['updateNotifications'] as bool?) ?? true,
        updateManifestUrl:
            (json['updateManifestUrl'] as String?) ?? AppConstants.defaultUpdateManifestUrl,
      );
}
