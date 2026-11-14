import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/alarm_model.dart';
import '../models/destination.dart';

class AlarmService extends ChangeNotifier {
  static final AlarmService _instance = AlarmService._internal();
  factory AlarmService() => _instance;
  AlarmService._internal();

  Destination _selectedDestination = Destination.chennaiCentral;
  Destination get selectedDestination => _selectedDestination;

  int _triggerRadiusMeters = 500;
  int get triggerRadiusMeters => _triggerRadiusMeters;

  AlarmState _state = AlarmState.idle;
  AlarmState get state => _state;

  // Real-time Telemetry values
  double _remainingDistanceKm = 2.4;
  double get remainingDistanceKm => _remainingDistanceKm;

  double _totalTripKm = 14.2;
  double get totalTripKm => _totalTripKm;

  double get progressRatio {
    if (_totalTripKm <= 0) return 0.0;
    final covered = _totalTripKm - _remainingDistanceKm;
    return (covered / _totalTripKm).clamp(0.0, 1.0);
  }

  int _gpsAccuracyMeters = 8;
  int get gpsAccuracyMeters => _gpsAccuracyMeters;

  int _transitSpeedKmh = 38;
  int get transitSpeedKmh => _transitSpeedKmh;

  int _etaMinutes = 6;
  int get etaMinutes => _etaMinutes;

  String _approachingStation = 'Approaching Basin Bridge Jn';
  String get approachingStation => _approachingStation;

  Timer? _simulationTimer;
  Timer? _snoozeTimer;

  void setDestination(Destination destination) {
    _selectedDestination = destination;
    _totalTripKm = destination.distanceKm;
    _remainingDistanceKm = 2.4; // Initial demonstration remaining
    _etaMinutes = 6;
    notifyListeners();
  }

  void setTriggerRadius(int meters) {
    _triggerRadiusMeters = meters;
    notifyListeners();
  }

  void startAlarm() {
    _state = AlarmState.monitoring;
    _remainingDistanceKm = 2.4;
    _etaMinutes = 6;
    _startSimulation();
    notifyListeners();
  }

  void cancelAlarm() {
    _stopSimulation();
    _snoozeTimer?.cancel();
    _state = AlarmState.idle;
    notifyListeners();
  }

  void dismissAlarm() {
    _stopSimulation();
    _snoozeTimer?.cancel();
    _state = AlarmState.dismissed;
    notifyListeners();
  }

  void snooze(int seconds) {
    _stopSimulation();
    _state = AlarmState.snoozed;
    notifyListeners();

    _snoozeTimer?.cancel();
    _snoozeTimer = Timer(Duration(seconds: seconds), () {
      _state = AlarmState.triggered;
      notifyListeners();
    });
  }

  void triggerAlarmNow() {
    _stopSimulation();
    _remainingDistanceKm = (_triggerRadiusMeters * 0.95) / 1000.0; // Inside geofence
    _state = AlarmState.triggered;
    notifyListeners();
  }

  void _startSimulation() {
    _simulationTimer?.cancel();
    _simulationTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (_state != AlarmState.monitoring) {
        timer.cancel();
        return;
      }

      // Decrement distance by 150m every 2 seconds
      final currentMeters = _remainingDistanceKm * 1000.0;
      final newMeters = currentMeters - 150.0;

      if (newMeters <= _triggerRadiusMeters) {
        _remainingDistanceKm = (newMeters / 1000.0).clamp(0.1, 100.0);
        _state = AlarmState.triggered;
        timer.cancel();
        notifyListeners();
      } else {
        _remainingDistanceKm = newMeters / 1000.0;
        _etaMinutes = (_remainingDistanceKm / (_transitSpeedKmh / 60.0)).ceil();
        // Dynamic minor jitter for honest GPS telemetry
        _gpsAccuracyMeters = 8 + (timer.tick % 5);
        _transitSpeedKmh = 36 + (timer.tick % 7);
        notifyListeners();
      }
    });
  }

  void _stopSimulation() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
  }

  @override
  void dispose() {
    _stopSimulation();
    _snoozeTimer?.cancel();
    super.dispose();
  }
}
