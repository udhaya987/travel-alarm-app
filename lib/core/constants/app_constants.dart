class AppConstants {
  AppConstants._();

  static const String appName = 'Travel Alarm';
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

  static const List<int> distancePresetsMeters = [100, 250, 500, 750, 1000, 2000];
  static const int minCustomDistanceMeters = 50;
  static const int maxCustomDistanceMeters = 5000;
  static const int defaultDistanceMeters = 500;

  static const double goodGpsAccuracyMeters = 25.0;
  static const double maxAcceptableGpsAccuracyMeters = 100.0;

  static const int defaultSnoozeMinutes = 2;

  static const List<AlarmToneOption> alarmTones = [
    AlarmToneOption(
      id: 'tritone_siren',
      name: 'Tri-Tone Transit Alert',
      subtitle: 'Distinctive 3-pitch repeating wake pattern',
    ),
    AlarmToneOption(
      id: 'pulse_beacon',
      name: 'Pulse Beacon',
      subtitle: 'Alternating high-low alert with crisp harmonics',
    ),
    AlarmToneOption(
      id: 'high_low_chime',
      name: 'High-Low Wake',
      subtitle: 'Wide octave-jump interval for music listeners',
    ),
    AlarmToneOption(
      id: 'rapid_bell',
      name: 'Rapid Transit Bell',
      subtitle: 'Sharp rhythmic bell bursts with pause',
    ),
  ];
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
