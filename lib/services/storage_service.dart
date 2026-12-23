import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/alarm_settings.dart';
import '../models/destination.dart';
import '../models/journey.dart';
import '../models/user_profile.dart';

class StorageService {
  static const _kProfile = 'travel_alarm_profile_v1';
  static const _kSettings = 'travel_alarm_settings_v1';
  static const _kSavedDestinations = 'travel_alarm_saved_dests_v1';
  static const _kHistory = 'travel_alarm_history_v1';
  static const _kLastUpdateCheck = 'travel_alarm_last_update_check_v1';
  static const _kActiveJourney = 'travel_alarm_active_journey_v1';

  Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kProfile);
    if (raw == null || raw.isEmpty) return const UserProfile();
    try {
      return UserProfile.decode(raw);
    } catch (_) {
      return const UserProfile();
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProfile, UserProfile.encode(profile));
  }

  Future<AlarmSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSettings);
    if (raw == null || raw.isEmpty) return const AlarmSettings();
    try {
      return AlarmSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AlarmSettings();
    }
  }

  Future<void> saveSettings(AlarmSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  Future<List<Destination>> loadSavedDestinations() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSavedDestinations);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(Destination.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveDestinations(List<Destination> destinations) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kSavedDestinations,
      jsonEncode(destinations.map((d) => d.toJson()).toList()),
    );
  }

  Future<List<JourneyRecord>> loadJourneyHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kHistory);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(JourneyRecord.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveJourneyHistory(List<JourneyRecord> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kHistory,
      jsonEncode(history.take(50).map((h) => h.toJson()).toList()),
    );
  }

  Future<DateTime?> loadLastUpdateCheck() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLastUpdateCheck);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> saveLastUpdateCheck(DateTime time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastUpdateCheck, time.toIso8601String());
  }

  Future<void> saveActiveJourney({
    required Destination destination,
    required DateTime startedAt,
    required double? initialDistanceMeters,
    required double? initialRoadDistanceMeters,
    int? alarmDistanceMeters,
    String? primaryInstruction,
    List<List<double>>? routePolyline,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kActiveJourney,
      jsonEncode({
        'destination': destination.toJson(),
        'startedAt': startedAt.toIso8601String(),
        'initialDistanceMeters': initialDistanceMeters,
        'initialRoadDistanceMeters': initialRoadDistanceMeters,
        if (alarmDistanceMeters != null) 'alarmDistanceMeters': alarmDistanceMeters,
        if (primaryInstruction != null) 'primaryInstruction': primaryInstruction,
        if (routePolyline != null && routePolyline.isNotEmpty)
          'routePolyline': routePolyline,
      }),
    );
  }

  Future<Map<String, dynamic>?> loadActiveJourney() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kActiveJourney);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearActiveJourney() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kActiveJourney);
  }
}
