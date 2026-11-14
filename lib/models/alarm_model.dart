enum AlarmState {
  idle,
  monitoring,
  triggered,
  snoozed,
  dismissed,
}

class AlarmPreset {
  final int distanceMeters;
  final String label;
  final String description;
  final String iconName;

  const AlarmPreset({
    required this.distanceMeters,
    required this.label,
    required this.description,
    required this.iconName,
  });

  String get formattedDistance {
    if (distanceMeters >= 1000) {
      final km = distanceMeters / 1000;
      return '${km == km.toInt() ? km.toInt() : km.toStringAsFixed(1)} km';
    }
    return '$distanceMeters m';
  }

  static const List<AlarmPreset> defaultPresets = [
    AlarmPreset(
      distanceMeters: 100,
      label: '100m',
      description: 'Light sleeper',
      iconName: 'directions_walk',
    ),
    AlarmPreset(
      distanceMeters: 250,
      label: '250m',
      description: 'Walking distance',
      iconName: 'transfer_within_a_station',
    ),
    AlarmPreset(
      distanceMeters: 500,
      label: '500m',
      description: 'Recommended (Default)',
      iconName: 'alarm',
    ),
    AlarmPreset(
      distanceMeters: 750,
      label: '750m',
      description: 'Bus / Metro transit',
      iconName: 'directions_subway',
    ),
    AlarmPreset(
      distanceMeters: 1000,
      label: '1.0km',
      description: 'Suburban rail',
      iconName: 'tram',
    ),
    AlarmPreset(
      distanceMeters: 2000,
      label: '2.0km',
      description: 'Deep sleeper',
      iconName: 'bedtime',
    ),
  ];
}
