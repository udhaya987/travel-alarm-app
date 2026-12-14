import 'dart:convert';
import '../core/constants/app_constants.dart';
import 'destination.dart';

class UserProfile {
  const UserProfile({
    this.name = '',
    this.onboardingCompleted = false,
    this.homeDestination,
    this.workOrCollegeDestination,
    this.frequentDestination,
    this.preferredDistanceMeters = AppConstants.defaultDistanceMeters,
    this.preferredToneId = AppConstants.defaultToneId,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
  });

  final String name;
  final bool onboardingCompleted;
  final Destination? homeDestination;
  final Destination? workOrCollegeDestination;
  final Destination? frequentDestination;
  final int preferredDistanceMeters;
  final String preferredToneId;
  final bool soundEnabled;
  final bool vibrationEnabled;

  String get displayName => name.trim().isEmpty ? 'Traveler' : name.trim();

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'T';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    bool? onboardingCompleted,
    Destination? homeDestination,
    bool clearHome = false,
    Destination? workOrCollegeDestination,
    bool clearWork = false,
    Destination? frequentDestination,
    bool clearFrequent = false,
    int? preferredDistanceMeters,
    String? preferredToneId,
    bool? soundEnabled,
    bool? vibrationEnabled,
  }) {
    return UserProfile(
      name: name ?? this.name,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      homeDestination: clearHome ? null : (homeDestination ?? this.homeDestination),
      workOrCollegeDestination:
          clearWork ? null : (workOrCollegeDestination ?? this.workOrCollegeDestination),
      frequentDestination:
          clearFrequent ? null : (frequentDestination ?? this.frequentDestination),
      preferredDistanceMeters: preferredDistanceMeters ?? this.preferredDistanceMeters,
      preferredToneId: preferredToneId ?? this.preferredToneId,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'onboardingCompleted': onboardingCompleted,
        'homeDestination': homeDestination?.toJson(),
        'workOrCollegeDestination': workOrCollegeDestination?.toJson(),
        'frequentDestination': frequentDestination?.toJson(),
        'preferredDistanceMeters': preferredDistanceMeters,
        'preferredToneId': preferredToneId,
        'soundEnabled': soundEnabled,
        'vibrationEnabled': vibrationEnabled,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: (json['name'] as String?) ?? '',
        onboardingCompleted: (json['onboardingCompleted'] as bool?) ?? false,
        homeDestination: json['homeDestination'] is Map<String, dynamic>
            ? Destination.fromJson(json['homeDestination'] as Map<String, dynamic>)
            : null,
        workOrCollegeDestination: json['workOrCollegeDestination'] is Map<String, dynamic>
            ? Destination.fromJson(json['workOrCollegeDestination'] as Map<String, dynamic>)
            : null,
        frequentDestination: json['frequentDestination'] is Map<String, dynamic>
            ? Destination.fromJson(json['frequentDestination'] as Map<String, dynamic>)
            : null,
        preferredDistanceMeters:
            (json['preferredDistanceMeters'] as num?)?.toInt() ?? AppConstants.defaultDistanceMeters,
        preferredToneId: (json['preferredToneId'] as String?) ?? AppConstants.defaultToneId,
        soundEnabled: (json['soundEnabled'] as bool?) ?? true,
        vibrationEnabled: (json['vibrationEnabled'] as bool?) ?? true,
      );

  static String encode(UserProfile profile) => jsonEncode(profile.toJson());
  static UserProfile decode(String raw) =>
      UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
