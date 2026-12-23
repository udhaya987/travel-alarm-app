import 'destination.dart';

enum JourneyStatus { idle, tracking, paused, ringing, snoozed, completed }

enum NavigationTrackingState {
  started,
  foregroundActive,
  backgroundActive,
  screenLockedTracking,
  gpsUnavailable,
  destinationApproaching,
  destinationReached,
  manuallyStopped,
}

class JourneyRecord {
  const JourneyRecord({
    required this.id,
    required this.destination,
    required this.startedAt,
    required this.completedAt,
    required this.alarmDistanceMeters,
    required this.totalDistanceMeters,
    required this.arrivedSafely,
  });

  final String id;
  final Destination destination;
  final DateTime startedAt;
  final DateTime completedAt;
  final int alarmDistanceMeters;
  final double totalDistanceMeters;
  final bool arrivedSafely;

  Duration get duration => completedAt.difference(startedAt);

  Map<String, dynamic> toJson() => {
        'id': id,
        'destination': destination.toJson(),
        'startedAt': startedAt.toIso8601String(),
        'completedAt': completedAt.toIso8601String(),
        'alarmDistanceMeters': alarmDistanceMeters,
        'totalDistanceMeters': totalDistanceMeters,
        'arrivedSafely': arrivedSafely,
      };

  factory JourneyRecord.fromJson(Map<String, dynamic> json) => JourneyRecord(
        id: (json['id'] as String?) ?? '',
        destination: Destination.fromJson(json['destination'] as Map<String, dynamic>),
        startedAt: DateTime.parse(json['startedAt'] as String),
        completedAt: DateTime.parse(json['completedAt'] as String),
        alarmDistanceMeters: (json['alarmDistanceMeters'] as num).toInt(),
        totalDistanceMeters: (json['totalDistanceMeters'] as num).toDouble(),
        arrivedSafely: (json['arrivedSafely'] as bool?) ?? true,
      );
}
