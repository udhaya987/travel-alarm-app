class AppConstants {
  AppConstants._();

  static const String appName = 'DestAlert';
  static const String tagline = 'Never Miss Your Destination.';

  /// Configurable HTTPS update manifest URL (real hosted manifest from this project).
  static const String defaultUpdateManifestUrl =
      'https://udhaya987.github.io/travel-alarm-app/releases/manifest.json';

  /// Optional Google Maps / Places / Routes API key passed at build/run time via:
  /// flutter run --dart-define=GOOGLE_MAPS_API_KEY=your_key
  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: '',
  );

  static const String mapplsRestApiKey = String.fromEnvironment(
    'MAPPLS_REST_API_KEY',
    defaultValue: '',
  );

  static const String hereApiKey = String.fromEnvironment(
    'HERE_API_KEY',
    defaultValue: '',
  );

  static const List<int> distancePresetsMeters = [100, 250, 500, 750, 1000, 2000];
  static const int minCustomDistanceMeters = 50;
  static const int maxCustomDistanceMeters = 5000;
  static const int defaultDistanceMeters = 500;

  static const double goodGpsAccuracyMeters = 25.0;
  static const double maxAcceptableGpsAccuracyMeters = 100.0;

  static const int defaultSnoozeMinutes = 2;

  static const String defaultToneId = 'classic_mechanical_bell';
  static const String customToneId = 'custom';

  static const List<AlarmToneOption> alarmTones = [
    AlarmToneOption(
      id: 'classic_mechanical_bell',
      name: 'Classic Mechanical Bell',
      subtitle: 'Traditional twin alarm-clock hammer ringing',
    ),
    AlarmToneOption(
      id: 'digital_futuristic',
      name: 'Digital Futuristic',
      subtitle: 'Sci-fi FM electronic sweep & arpeggio',
    ),
    AlarmToneOption(
      id: 'orchestral_wake',
      name: 'Orchestral Wake',
      subtitle: 'Dramatic brass and string ensemble stabs',
    ),
    AlarmToneOption(
      id: 'marimba_alert',
      name: 'Marimba Alert',
      subtitle: 'Rhythmic wooden percussion bar pattern',
    ),
    AlarmToneOption(
      id: 'metallic_chime',
      name: 'Metallic Chime',
      subtitle: 'Clear, resonating tubular metallic strikes',
    ),
    AlarmToneOption(
      id: 'drum_wake',
      name: 'Drum Wake',
      subtitle: 'Powerful rhythmic kick, snare & tom beat',
    ),
    AlarmToneOption(
      id: 'air_horn',
      name: 'Air Horn',
      subtitle: 'Bold, attention-grabbing dual-reed horn blasts',
    ),
    AlarmToneOption(
      id: 'heartbeat_alarm',
      name: 'Heartbeat Alarm',
      subtitle: 'Deep heartbeat rhythm with crisp alert pings',
    ),
    AlarmToneOption(
      id: 'birdsong_wake',
      name: 'Birdsong Wake',
      subtitle: 'Natural morning bird calls with wake chime',
    ),
    AlarmToneOption(
      id: 'industrial_siren',
      name: 'Industrial Siren',
      subtitle: 'Distinctive rising and falling warning siren',
    ),
  ];

  static String resolveToneId(String? id) {
    if (id == customToneId) {
      return customToneId;
    }
    if (id != null && alarmTones.any((t) => t.id == id)) {
      return id;
    }
    return defaultToneId;
  }
}

class AlarmToneOption {
  const AlarmToneOption({
    required this.id,
    required this.name,
    required this.subtitle,
  });

  final String id;
  final String name;
  final String subtitle;
}
