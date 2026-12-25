import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/distance_formatter.dart';
import '../models/alarm_settings.dart';
import '../models/destination.dart';
import '../models/journey.dart';
import '../models/user_profile.dart';
import '../services/alarm_service.dart';
import '../services/background_tracking_service.dart';
import '../services/distance_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/route_service.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';

class AppState extends ChangeNotifier {
  AppState({
    StorageService? storage,
    LocationService? locationService,
    RouteService? routeService,
    UpdateService? updateService,
  })  : _storage = storage ?? StorageService(),
        _locationService = locationService ?? LocationService(),
        _routeService = routeService ?? RouteService(),
        _updateService = updateService ?? UpdateService();

  final StorageService _storage;
  final LocationService _locationService;
  final RouteService _routeService;
  final UpdateService _updateService;

  bool _initialized = false;
  bool get initialized => _initialized;

  UserProfile _profile = const UserProfile();
  UserProfile get profile => _profile;

  AlarmSettings _settings = const AlarmSettings();
  AlarmSettings get settings => _settings;

  List<Destination> _savedDestinations = const [];
  List<Destination> get savedDestinations => _savedDestinations;

  List<JourneyRecord> _journeyHistory = const [];
  List<JourneyRecord> get journeyHistory => _journeyHistory;

  Destination? _selectedDestination;
  Destination? get selectedDestination => _selectedDestination;

  Position? _currentPosition;
  Position? get currentPosition => _currentPosition;

  LocationPermissionState _permissionState = LocationPermissionState.denied;
  LocationPermissionState get permissionState => _permissionState;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  bool _gpsSignalLost = false;
  bool get gpsSignalLost => _gpsSignalLost;

  String? _gpsError;
  String? get gpsError => _gpsError;

  bool _streamFineMode = false;
  bool _appInBackground = false;
  bool _manuallyStopped = false;

  JourneyStatus _journeyStatus = JourneyStatus.idle;
  JourneyStatus get journeyStatus => _journeyStatus;

  NavigationTrackingState get navigationState {
    if (_manuallyStopped && _journeyStatus == JourneyStatus.idle) {
      return NavigationTrackingState.manuallyStopped;
    }
    if (_journeyStatus == JourneyStatus.completed) {
      return NavigationTrackingState.destinationReached;
    }
    if (_journeyStatus == JourneyStatus.ringing) {
      return NavigationTrackingState.destinationApproaching;
    }
    if (_gpsSignalLost && _journeyStatus == JourneyStatus.tracking) {
      return NavigationTrackingState.gpsUnavailable;
    }
    if (_journeyStatus == JourneyStatus.tracking ||
        _journeyStatus == JourneyStatus.snoozed) {
      final rem = liveRoadDistanceMeters ?? _remainingDistanceMeters;
      if (rem != null && rem <= _settings.alarmDistanceMeters * 1.5) {
        return NavigationTrackingState.destinationApproaching;
      }
      if (_appInBackground) {
        return NavigationTrackingState.backgroundActive;
      }
      return _journeyStartedAt != null &&
              DateTime.now().difference(_journeyStartedAt!).inSeconds < 4
          ? NavigationTrackingState.started
          : NavigationTrackingState.foregroundActive;
    }
    return NavigationTrackingState.started;
  }

  void setAppInBackground(bool inBackground) {
    if (_appInBackground == inBackground) return;
    _appInBackground = inBackground;
    if (!inBackground &&
        (_journeyStatus == JourneyStatus.tracking ||
            _journeyStatus == JourneyStatus.snoozed)) {
      _syncNavigationNotification();
    }
    notifyListeners();
  }

  double? _initialDistanceMeters;
  double? _initialRoadDistanceMeters;
  double? _remainingDistanceMeters;
  double? get remainingDistanceMeters => _remainingDistanceMeters;

  RouteEstimate? _routeEstimate;
  RouteEstimate? get routeEstimate => _routeEstimate;

  DateTime? _journeyStartedAt;
  DateTime? get journeyStartedAt => _journeyStartedAt;

  int _consecutiveInsideCount = 0;
  DateTime? _lastRouteRefresh;
  Position? _lastRouteOrigin;
  double? _routeMatchedRemainingMeters;
  double? _smoothedSpeedMps;
  bool _isOffRoute = false;
  bool _isCalculatingRoute = false;
  Timer? _snoozeTimer;
  Timer? _backgroundUpdateTimer;
  String? _notifiedUpdateVersion;

  InstalledAppInfo? _installedAppInfo;
  InstalledAppInfo? get installedAppInfo => _installedAppInfo;

  DateTime? _lastUpdateCheck;
  DateTime? get lastUpdateCheck => _lastUpdateCheck;

  UpdateCheckResult? _latestUpdateResult;
  UpdateCheckResult? get latestUpdateResult => _latestUpdateResult;

  StreamSubscription<Position>? _fgPositionSub;
  StreamSubscription<ServiceStatus>? _serviceStatusSub;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  StreamSubscription<Map<String, dynamic>?>? _bgLocationSub;
  StreamSubscription<Map<String, dynamic>?>? _bgAlarmSub;

  bool get isOffRoute => _isOffRoute;
  bool get isCalculatingRoute => _isCalculatingRoute;
  bool get hasRouteError => _routeEstimate?.hasError == true;

  bool get isSpeedLowAccuracy {
    final pos = _currentPosition;
    if (pos == null || _gpsSignalLost) return false;
    return pos.accuracy > AppConstants.maxAcceptableGpsAccuracyMeters;
  }

  int? get liveSpeedKmh {
    final pos = _currentPosition;
    if (pos == null || _gpsSignalLost) return null;
    if (DateTime.now().difference(pos.timestamp).inSeconds > 15) return null;
    if (pos.accuracy > AppConstants.maxAcceptableGpsAccuracyMeters) return null;
    final s = _smoothedSpeedMps;
    if (s == null || s.isNaN || s.isInfinite || s < 0) return null;
    return (s * 3.6).round();
  }

  void _updateSmoothedSpeed(Position pos) {
    if (pos.accuracy > AppConstants.maxAcceptableGpsAccuracyMeters) return;
    if (DateTime.now().difference(pos.timestamp).inSeconds > 15) return;
    final raw = pos.speed;
    if (raw.isNaN || raw.isInfinite || raw < 0 || raw > 55.0) return;
    final clean = raw < 0.7 ? 0.0 : raw;
    if (_smoothedSpeedMps == null) {
      _smoothedSpeedMps = clean;
    } else if (clean == 0.0 && _smoothedSpeedMps! < 1.5) {
      _smoothedSpeedMps = 0.0;
    } else {
      _smoothedSpeedMps = 0.45 * clean + 0.55 * _smoothedSpeedMps!;
    }
  }

  bool get isRouteOutdated {
    final fetched = _routeEstimate?.fetchedAt;
    if (fetched == null) return false;
    return !_isOnline && DateTime.now().difference(fetched).inMinutes >= 3;
  }

  double? get liveRoadDistanceMeters {
    final route = _routeEstimate;
    if (route == null || !route.isExactRoute) return null;
    if (_routeMatchedRemainingMeters != null) {
      return _routeMatchedRemainingMeters;
    }
    return route.distanceMeters;
  }

  int? get liveEtaMinutes {
    final route = _routeEstimate;
    if (route == null) return null;
    final baseMins = route.etaMinutes;
    if (baseMins == null) return null;
    final roadRem = liveRoadDistanceMeters;
    if (route.isExactRoute && roadRem != null && route.distanceMeters > 0) {
      final ratio = (roadRem / route.distanceMeters).clamp(0.0, 1.5);
      return (baseMins * ratio).round().clamp(1, 999);
    }
    return baseMins;
  }

  DateTime? get liveEstimatedArrival {
    final mins = liveEtaMinutes;
    if (mins == null) return null;
    return DateTime.now().add(Duration(minutes: mins));
  }

  double get journeyProgress {
    final route = _routeEstimate;
    if (route != null &&
        route.isExactRoute &&
        _initialRoadDistanceMeters != null &&
        _initialRoadDistanceMeters! > 0 &&
        liveRoadDistanceMeters != null) {
      return ((_initialRoadDistanceMeters! - liveRoadDistanceMeters!) /
              _initialRoadDistanceMeters!)
          .clamp(0.0, 1.0);
    }
    final init = _initialDistanceMeters;
    final rem = _remainingDistanceMeters;
    if (init == null || rem == null || init <= 0) return 0.0;
    return ((init - rem) / init).clamp(0.0, 1.0);
  }

  int get suggestedDistanceMeters {
    final speed = _currentPosition?.speed ?? 0.0;
    final acc = _currentPosition?.accuracy ?? 15.0;
    return DistanceService.suggestAlarmDistanceMeters(
      speedMps: speed,
      accuracyMeters: acc,
    );
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      _profile = await _storage.loadProfile();
      _settings = await _storage.loadSettings();
      AppColors.applyThemeColor(_settings.themeColorKey);
      _savedDestinations = await _storage.loadSavedDestinations();
      _journeyHistory = await _storage.loadJourneyHistory();
      _lastUpdateCheck = await _storage.loadLastUpdateCheck();
    } catch (_) {}

    try {
      _installedAppInfo = await _updateService.getInstalledAppInfo();
    } catch (_) {}

    try {
      await NotificationService.instance.initialize();
    } catch (_) {}

    unawaited(refreshLocationPermissionAndFix());

    try {
      final conn = await Connectivity().checkConnectivity();
      _isOnline = !conn.contains(ConnectivityResult.none);
    } catch (_) {}
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final onlineNow = !results.contains(ConnectivityResult.none);
      final changed = onlineNow != _isOnline;
      _isOnline = onlineNow;
      if (onlineNow && changed) {
        if (_selectedDestination != null) {
          unawaited(refreshRouteEstimate());
        }
        if (_settings.autoCheckUpdates &&
            (_lastUpdateCheck == null ||
                DateTime.now().difference(_lastUpdateCheck!).inMinutes >= 15 ||
                _latestUpdateResult?.errorMessage != null)) {
          unawaited(checkForUpdates(silent: true));
        }
      }
      notifyListeners();
    });

    _serviceStatusSub = _locationService.serviceStatusStream().listen((status) async {
      if (status == ServiceStatus.disabled) {
        _permissionState = LocationPermissionState.serviceDisabled;
        _gpsSignalLost = true;
        _gpsError = 'Device GPS is turned off. Please enable Location services.';
        notifyListeners();
      } else {
        await refreshLocationPermissionAndFix();
      }
    });

    _bgLocationSub = BackgroundTrackingService.onLocationUpdate.listen((event) {
      if (event == null || _journeyStatus != JourneyStatus.tracking) return;
      final roadDist = (event['routeRemainingMeters'] as num?)?.toDouble();
      if (roadDist != null) {
        _routeMatchedRemainingMeters = roadDist;
      }
      final dist = (event['distanceMeters'] as num?)?.toDouble();
      if (dist != null) {
        _remainingDistanceMeters = dist;
      }
      notifyListeners();
    });

    _bgAlarmSub = BackgroundTrackingService.onAlarmTriggered.listen((event) {
      if (_journeyStatus == JourneyStatus.tracking ||
          _journeyStatus == JourneyStatus.snoozed) {
        _triggerAlarm();
      }
    });

    final savedActive = await _storage.loadActiveJourney();
    if (savedActive != null && savedActive['destination'] is Map<String, dynamic>) {
      try {
        _selectedDestination = Destination.fromJson(
          savedActive['destination'] as Map<String, dynamic>,
        );
        _journeyStartedAt = DateTime.tryParse(
              (savedActive['startedAt'] as String?) ?? '',
            ) ??
            DateTime.now();
        _initialDistanceMeters =
            (savedActive['initialDistanceMeters'] as num?)?.toDouble();
        _initialRoadDistanceMeters =
            (savedActive['initialRoadDistanceMeters'] as num?)?.toDouble();
        _journeyStatus = JourneyStatus.tracking;
        _recomputePreviewDistance();
        _startForegroundStream();
        unawaited(refreshRouteEstimate());
        unawaited(
          BackgroundTrackingService.startTracking(
            destinationName: _selectedDestination!.name,
            destLat: _selectedDestination!.latitude,
            destLon: _selectedDestination!.longitude,
            radiusMeters: _settings.alarmDistanceMeters,
            toneId: _settings.toneId,
            soundEnabled: _settings.soundEnabled,
            vibrationEnabled: _settings.vibrationEnabled,
            volume: _settings.alarmVolume,
            voiceAnnouncementEnabled: _settings.voiceAnnouncementEnabled,
            snoozeMinutes: _settings.snoozeMinutes,
            customRingtonePath: _settings.customRingtonePath,
            initialRoadDistanceMeters: _initialRoadDistanceMeters,
            primaryInstruction:
                (savedActive['primaryInstruction'] as String?) ?? 'Head along route',
          ),
        );
      } catch (_) {}
    }

    _initialized = true;
    notifyListeners();

    if (_settings.autoCheckUpdates) {
      unawaited(checkForUpdates(silent: true));
      _backgroundUpdateTimer?.cancel();
      _backgroundUpdateTimer = Timer.periodic(
        const Duration(hours: 6),
        (_) {
          if (_settings.autoCheckUpdates && _isOnline) {
            unawaited(checkForUpdates(silent: true));
          }
        },
      );
    }
  }

  Future<bool> checkInternetNow() async {
    try {
      final conn = await Connectivity().checkConnectivity();
      _isOnline = !conn.contains(ConnectivityResult.none);
      if (_isOnline && _selectedDestination != null) {
        unawaited(refreshRouteEstimate());
      }
      notifyListeners();
      return _isOnline;
    } catch (_) {
      return _isOnline;
    }
  }

  Future<void> refreshLocationPermissionAndFix() async {
    _permissionState = await _locationService.checkPermissionState();
    if (_permissionState == LocationPermissionState.grantedAlways ||
        _permissionState == LocationPermissionState.grantedWhileInUse) {
      _gpsError = null;
      _currentPosition = await _locationService.getCurrentPosition();
      if (_currentPosition != null) {
        _gpsSignalLost = false;
      }
      _recomputePreviewDistance();
      if (_fgPositionSub == null) {
        _startForegroundStream(isIdle: _journeyStatus == JourneyStatus.idle);
      }
    } else if (_permissionState == LocationPermissionState.serviceDisabled) {
      _gpsSignalLost = true;
      _gpsError = 'Device GPS is turned off. Please enable Location services.';
    } else {
      _gpsError = 'Location permission is required to detect your position.';
    }
    notifyListeners();
  }

  Future<bool> requestLocationPermission() async {
    _permissionState = await _locationService.requestForegroundPermission();
    if (_permissionState == LocationPermissionState.grantedAlways ||
        _permissionState == LocationPermissionState.grantedWhileInUse) {
      _gpsError = null;
      _currentPosition = await _locationService.getCurrentPosition();
      if (_currentPosition != null) {
        _gpsSignalLost = false;
      }
      _recomputePreviewDistance();
      _startForegroundStream(isIdle: _journeyStatus == JourneyStatus.idle);
      notifyListeners();
      return true;
    }
    _gpsError = _permissionState == LocationPermissionState.serviceDisabled
        ? 'Device GPS is turned off.'
        : 'Location permission denied.';
    notifyListeners();
    return false;
  }

  Future<void> saveProfile(UserProfile updated) async {
    _profile = updated;
    await _storage.saveProfile(updated);
    if (updated.preferredDistanceMeters != _settings.alarmDistanceMeters) {
      await updateSettings(
        _settings.copyWith(alarmDistanceMeters: updated.preferredDistanceMeters),
      );
    }
    notifyListeners();
  }

  Future<void> updateSettings(AlarmSettings updated) async {
    final modeChanged = updated.transportMode != _settings.transportMode;
    _settings = updated;
    AppColors.applyThemeColor(updated.themeColorKey);
    await _storage.saveSettings(updated);
    if (modeChanged && _selectedDestination != null) {
      unawaited(refreshRouteEstimate());
    }
    notifyListeners();
  }

  Future<void> setThemeColor(String key) =>
      updateSettings(_settings.copyWith(themeColorKey: key));

  void selectDestination(Destination destination) {
    _selectedDestination = destination;
    _routeEstimate = null;
    _lastRouteRefresh = null;
    _routeMatchedRemainingMeters = null;
    _isOffRoute = false;
    _initialRoadDistanceMeters = null;
    _recomputePreviewDistance();
    notifyListeners();
    unawaited(refreshRouteEstimate());
  }

  void _recomputePreviewDistance() {
    if (_currentPosition != null && _selectedDestination != null) {
      _remainingDistanceMeters = DistanceService.haversineMeters(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        _selectedDestination!.latitude,
        _selectedDestination!.longitude,
      );
    }
  }

  Future<List<Destination>> searchDestinations(String query) {
    return _routeService.searchDestinations(query);
  }

  Future<void> saveDestination(Destination dest) async {
    final existingIdx = _savedDestinations.indexWhere((d) => d.id == dest.id);
    final updated = List<Destination>.from(_savedDestinations);
    if (existingIdx >= 0) {
      updated[existingIdx] = dest;
    } else {
      updated.insert(0, dest);
    }
    _savedDestinations = updated;
    await _storage.saveDestinations(updated);
    notifyListeners();
  }

  Future<void> deleteSavedDestination(String id) async {
    _savedDestinations = _savedDestinations.where((d) => d.id != id).toList();
    await _storage.saveDestinations(_savedDestinations);
    notifyListeners();
  }

  Future<void> refreshRouteEstimate() async {
    final pos = _currentPosition;
    final dest = _selectedDestination;
    if (pos == null || dest == null) return;
    _isCalculatingRoute = true;
    notifyListeners();
    _routeEstimate = await _routeService.estimateRoute(
      originLat: pos.latitude,
      originLon: pos.longitude,
      destLat: dest.latitude,
      destLon: dest.longitude,
      recentSpeedMps: _smoothedSpeedMps ?? pos.speed,
      transportMode: _settings.transportModeEnum,
    );
    _isCalculatingRoute = false;
    _lastRouteRefresh = DateTime.now();
    _lastRouteOrigin = pos;
    if (_routeEstimate != null &&
        _routeEstimate!.isExactRoute &&
        _routeEstimate!.polylinePoints.length >= 2) {
      final match = DistanceService.matchPositionToRoute(
        lat: pos.latitude,
        lon: pos.longitude,
        polyline: _routeEstimate!.polylinePoints,
      );
      if (match != null) {
        _routeMatchedRemainingMeters = match.remainingRouteMeters;
        _isOffRoute = match.isOffRoute;
      } else {
        _routeMatchedRemainingMeters = _routeEstimate!.distanceMeters;
        _isOffRoute = false;
      }
    } else {
      _routeMatchedRemainingMeters = null;
      _isOffRoute = false;
    }

    if (_journeyStatus != JourneyStatus.idle) {
      if (_routeEstimate != null && _routeEstimate!.isExactRoute) {
        _initialRoadDistanceMeters ??= _routeEstimate!.distanceMeters;
      }
      _syncNavigationNotification();
    }
    notifyListeners();
  }

  void _syncNavigationNotification() {
    if (_journeyStatus != JourneyStatus.tracking &&
        _journeyStatus != JourneyStatus.snoozed) {
      return;
    }
    final dest = _selectedDestination;
    if (dest == null) return;
    final remMeters = liveRoadDistanceMeters ?? _remainingDistanceMeters;
    final distStr = remMeters != null ? DistanceFormatter.formatMeters(remMeters) : '--';
    final etaMins = liveEtaMinutes;
    final instr = _routeEstimate?.primaryInstruction ?? 'Head along route';
    final pct = (journeyProgress * 100).round().clamp(0, 100);
    final meta = '$distStr • ${dest.name}';
    final poly = _routeEstimate?.polylinePoints
        .map((p) => [p.latitude, p.longitude])
        .toList(growable: false);

    unawaited(
      NotificationService.instance.showOngoingNavigationNotification(
        title: instr,
        body: meta,
        progressPercent: pct,
      ),
    );
    BackgroundTrackingService.updateNavigationInfo(
      instruction: instr,
      progressPercent: pct,
      roadDistanceMeters: remMeters,
      etaMinutes: etaMins,
      initialRoadDistanceMeters: _initialRoadDistanceMeters,
      routePolyline: poly,
    );
  }

  Future<bool> startJourney() async {
    final dest = _selectedDestination;
    if (dest == null) return false;
    if (!DistanceService.isValidCoordinate(dest.latitude, dest.longitude)) {
      _gpsError = 'Invalid destination coordinates. Please select a valid place.';
      notifyListeners();
      return false;
    }

    // Fast permission check without blocking on a 12s GPS fix
    _permissionState = await _locationService.checkPermissionState();
    if (_permissionState == LocationPermissionState.denied) {
      _permissionState = await _locationService.requestForegroundPermission();
    }
    if (_permissionState != LocationPermissionState.grantedAlways &&
        _permissionState != LocationPermissionState.grantedWhileInUse) {
      _gpsError = _permissionState == LocationPermissionState.serviceDisabled
          ? 'Device GPS is turned off.'
          : 'Location permission is required to start tracking.';
      notifyListeners();
      return false;
    }

    _gpsError = null;
    _gpsSignalLost = false;
    _manuallyStopped = false;
    _journeyStatus = JourneyStatus.tracking;
    _journeyStartedAt = DateTime.now();
    _consecutiveInsideCount = 0;
    _initialRoadDistanceMeters = (_routeEstimate != null && _routeEstimate!.isExactRoute)
        ? _routeEstimate!.distanceMeters
        : null;
    final poly = _routeEstimate?.polylinePoints
        .map((p) => [p.latitude, p.longitude])
        .toList(growable: false);
    final instr = _routeEstimate?.primaryInstruction ?? 'Head along route';

    if (_currentPosition != null) {
      final d = DistanceService.haversineMeters(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        dest.latitude,
        dest.longitude,
      );
      _initialDistanceMeters = d > _settings.alarmDistanceMeters
          ? d
          : _settings.alarmDistanceMeters.toDouble() + 100;
      _remainingDistanceMeters = d;
    }

    _startForegroundStream(isIdle: false);
    _syncNavigationNotification();
    notifyListeners();

    // Persist active journey BEFORE booting background isolate so recovery never races
    await _storage.saveActiveJourney(
      destination: dest,
      startedAt: _journeyStartedAt!,
      initialDistanceMeters: _initialDistanceMeters,
      initialRoadDistanceMeters: _initialRoadDistanceMeters,
      alarmDistanceMeters: _settings.alarmDistanceMeters,
      primaryInstruction: instr,
      routePolyline: poly,
    );

    // Launch notification permission, background permission, background service, and route fetch without blocking UI navigation
    unawaited(NotificationService.instance.requestPermission().catchError((_) => true));
    unawaited(_locationService.requestBackgroundPermission().catchError((_) => _permissionState));
    unawaited(
      BackgroundTrackingService.startTracking(
        destinationName: dest.name,
        destLat: dest.latitude,
        destLon: dest.longitude,
        radiusMeters: _settings.alarmDistanceMeters,
        toneId: _settings.toneId,
        soundEnabled: _settings.soundEnabled,
        vibrationEnabled: _settings.vibrationEnabled,
        volume: _settings.alarmVolume,
        voiceAnnouncementEnabled: _settings.voiceAnnouncementEnabled,
        snoozeMinutes: _settings.snoozeMinutes,
        customRingtonePath: _settings.customRingtonePath,
        routePolyline: poly,
        initialRoadDistanceMeters: _initialRoadDistanceMeters,
        primaryInstruction: instr,
      ),
    );
    unawaited(refreshRouteEstimate());
    return true;
  }

  void _startForegroundStream({bool isIdle = false}) {
    _fgPositionSub?.cancel();
    final rem = _remainingDistanceMeters ?? 5000;
    _streamFineMode = !isIdle && rem <= 2500;
    _fgPositionSub = _locationService
        .positionStream(remainingMeters: rem, isIdle: isIdle)
        .listen(
      (pos) {
        if (!DistanceService.isValidCoordinate(pos.latitude, pos.longitude)) {
          return;
        }
        _currentPosition = pos;
        _updateSmoothedSpeed(pos);
        _gpsSignalLost = false;
        _gpsError = null;

        if (_journeyStatus != JourneyStatus.tracking || _selectedDestination == null) {
          _recomputePreviewDistance();
          notifyListeners();
          return;
        }

        double? routeMatchedRem;
        if (_routeEstimate != null &&
            _routeEstimate!.isExactRoute &&
            _routeEstimate!.polylinePoints.length >= 2) {
          final match = DistanceService.matchPositionToRoute(
            lat: pos.latitude,
            lon: pos.longitude,
            polyline: _routeEstimate!.polylinePoints,
          );
          if (match != null) {
            routeMatchedRem = match.remainingRouteMeters;
            _routeMatchedRemainingMeters = routeMatchedRem;
            _isOffRoute = match.isOffRoute;
          }
        }

        final eval = DistanceService.evaluate(
          currentLat: pos.latitude,
          currentLon: pos.longitude,
          accuracyMeters: pos.accuracy,
          destLat: _selectedDestination!.latitude,
          destLon: _selectedDestination!.longitude,
          alarmRadiusMeters: _settings.alarmDistanceMeters,
          previousConsecutiveInside: _consecutiveInsideCount,
          routeRemainingMeters: (_isOffRoute ? null : routeMatchedRem),
        );
        _consecutiveInsideCount = eval.consecutiveInsideCount;
        _remainingDistanceMeters = DistanceService.haversineMeters(
          pos.latitude,
          pos.longitude,
          _selectedDestination!.latitude,
          _selectedDestination!.longitude,
        );
        _initialDistanceMeters ??= _remainingDistanceMeters;

        // Upgrade from 15m filter to 5m fine filter as soon as user approaches within 2.5 km
        if (!_streamFineMode && eval.distanceMeters <= 2500) {
          _startForegroundStream(isIdle: false);
        }

        final movedSinceRoute = _lastRouteOrigin == null
            ? 999.0
            : DistanceService.haversineMeters(
                _lastRouteOrigin!.latitude,
                _lastRouteOrigin!.longitude,
                pos.latitude,
                pos.longitude,
              );
        final elapsedSinceRoute = _lastRouteRefresh == null
            ? 999
            : DateTime.now().difference(_lastRouteRefresh!).inSeconds;
        final shouldRefreshEta = _lastRouteRefresh == null ||
            (_isOffRoute && elapsedSinceRoute >= 10) ||
            elapsedSinceRoute >= 20 ||
            movedSinceRoute >= 150.0;
        if (shouldRefreshEta) {
          unawaited(refreshRouteEstimate());
        } else {
          _syncNavigationNotification();
        }

        if (eval.shouldTriggerAlarm) {
          _triggerAlarm();
        } else {
          notifyListeners();
        }
      },
      onError: (_) {
        _gpsSignalLost = true;
        _gpsError = 'GPS signal lost or disabled. Waiting for satellite fix...';
        notifyListeners();
      },
    );
  }

  void pauseJourney() {
    if (_journeyStatus != JourneyStatus.tracking) return;
    _journeyStatus = JourneyStatus.paused;
    BackgroundTrackingService.pauseTracking();
    notifyListeners();
  }

  void resumeJourney() {
    if (_journeyStatus != JourneyStatus.paused) return;
    _journeyStatus = JourneyStatus.tracking;
    _consecutiveInsideCount = 0;
    BackgroundTrackingService.resumeTracking();
    notifyListeners();
  }

  void _triggerAlarm() {
    if (_journeyStatus == JourneyStatus.ringing) return;
    _journeyStatus = JourneyStatus.ringing;
    BackgroundTrackingService.acknowledgeUiAlarm();
    AlarmService.instance.startAlarm(
      toneId: _settings.toneId,
      soundEnabled: _settings.soundEnabled,
      vibrationEnabled: _settings.vibrationEnabled,
      volume: _settings.alarmVolume,
      voiceAnnouncementEnabled: _settings.voiceAnnouncementEnabled,
      destinationName: _selectedDestination?.name,
      customRingtonePath: _settings.customRingtonePath,
    );
    notifyListeners();
  }

  void testTriggerAlarmNow() {
    _triggerAlarm();
  }

  Future<void> snoozeAlarm() async {
    await AlarmService.instance.stopAlarm();
    await NotificationService.instance.cancelAlarmNotification();
    BackgroundTrackingService.snoozeAlarm();
    _journeyStatus = JourneyStatus.snoozed;
    notifyListeners();

    _snoozeTimer?.cancel();
    _snoozeTimer = Timer(Duration(minutes: _settings.snoozeMinutes), () {
      if (_journeyStatus == JourneyStatus.snoozed) {
        _triggerAlarm();
      }
    });
  }

  Future<void> dismissAndCompleteJourney({bool arrivedSafely = true}) async {
    _snoozeTimer?.cancel();
    _snoozeTimer = null;

    final dest = _selectedDestination;
    final started = _journeyStartedAt;
    final totalDist = _initialRoadDistanceMeters ??
        (_routeEstimate?.isExactRoute == true ? _routeEstimate!.distanceMeters : null) ??
        _initialDistanceMeters ??
        _remainingDistanceMeters ??
        0;

    // Immediately transition state to idle so UI & listeners stop right away
    _manuallyStopped = true;
    _journeyStatus = JourneyStatus.idle;
    _journeyStartedAt = null;
    _initialDistanceMeters = null;
    _initialRoadDistanceMeters = null;
    _smoothedSpeedMps = null;
    _consecutiveInsideCount = 0;
    notifyListeners();

    try {
      BackgroundTrackingService.stopAlarmOnly();
      BackgroundTrackingService.stopTracking();
    } catch (_) {}
    unawaited(_storage.clearActiveJourney().catchError((_) {}));

    final sub = _fgPositionSub;
    _fgPositionSub = null;
    if (sub != null) {
      unawaited(sub.cancel().catchError((_) {}));
    }

    unawaited(AlarmService.instance.stopAlarm().catchError((_) {}));
    unawaited(NotificationService.instance.cancelAlarmNotification().catchError((_) {}));
    unawaited(NotificationService.instance.cancelTrackingNotification().catchError((_) {}));

    if (dest != null && started != null) {
      try {
        final record = JourneyRecord(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          destination: dest,
          startedAt: started,
          completedAt: DateTime.now(),
          alarmDistanceMeters: _settings.alarmDistanceMeters,
          totalDistanceMeters: totalDist,
          arrivedSafely: arrivedSafely,
        );
        _journeyHistory = [record, ..._journeyHistory];
        await _storage.saveJourneyHistory(_journeyHistory);
        notifyListeners();
      } catch (_) {}
    }
  }

  Future<void> clearHistory() async {
    _journeyHistory = const [];
    await _storage.saveJourneyHistory(const []);
    notifyListeners();
  }

  Future<UpdateCheckResult> checkForUpdates({bool silent = false}) async {
    final result = await _updateService.checkForUpdates(_settings.updateManifestUrl);
    _latestUpdateResult = result;
    _lastUpdateCheck = DateTime.now();
    await _storage.saveLastUpdateCheck(_lastUpdateCheck!);
    if (result.updateAvailable &&
        result.manifest != null &&
        _settings.updateNotifications &&
        _notifiedUpdateVersion != result.manifest!.latestVersion) {
      _notifiedUpdateVersion = result.manifest!.latestVersion;
      unawaited(
        NotificationService.instance.showUpdateAvailableNotification(
          version: result.manifest!.latestVersion,
          buildNumber: result.manifest!.buildNumber,
        ),
      );
    }
    if (!silent || result.updateAvailable) {
      notifyListeners();
    }
    return result;
  }

  Future<String?> downloadAndInstallUpdate(
    void Function(double progress) onProgress,
  ) async {
    final manifest = _latestUpdateResult?.manifest;
    if (manifest == null) return 'No update manifest loaded.';
    return _updateService.downloadAndInstallApk(
      manifest: manifest,
      onProgress: onProgress,
    );
  }

  @override
  void dispose() {
    _snoozeTimer?.cancel();
    _backgroundUpdateTimer?.cancel();
    _fgPositionSub?.cancel();
    _serviceStatusSub?.cancel();
    _connectivitySub?.cancel();
    _bgLocationSub?.cancel();
    _bgAlarmSub?.cancel();
    super.dispose();
  }
}
