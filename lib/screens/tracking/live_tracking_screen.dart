import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../models/journey.dart';
import '../../services/alarm_service.dart';
import '../../services/notification_service.dart';
import '../../services/route_service.dart';
import '../../state/app_state.dart';
import '../alarm/alarm_trigger_screen.dart';

class LiveTrackingScreen extends StatefulWidget {
  const LiveTrackingScreen({super.key});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen>
    with WidgetsBindingObserver {
  static const EventChannel _compassChannel =
      EventChannel('com.travelalarm.travel_alarm_app/compass');

  final MapController _mapController = MapController();
  bool _navigatedToAlarm = false;
  bool _autoFollow = true;
  bool _headingFollowsDevice = true;
  double _currentZoom = 14.5;
  double _smoothedHeadingDeg = 0.0;
  double _unwrappedHeadingDeg = 0.0;
  bool _hasHeading = false;
  double _lastAppliedMapRotation = 0.0;
  LatLng? _lastCenteredPos;
  StreamSubscription<void>? _exitNavSub;
  StreamSubscription<dynamic>? _compassSub;
  bool _exitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCompassStream();
    _exitNavSub = NotificationService.instance.onExitNavigationRequested.listen((_) {
      if (mounted && !_exitDialogOpen) {
        _confirmStopTracking(context, context.read<AppState>());
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      AlarmService.instance.refreshBluetoothAudioStatus();
      final pending = await NotificationService.instance.consumePendingExitRequest();
      if (pending && mounted && !_exitDialogOpen) {
        await _confirmStopTracking(context, context.read<AppState>());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final appState = context.read<AppState>();
    if (state == AppLifecycleState.resumed) {
      appState.setAppInBackground(false);
      _startCompassStream();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      appState.setAppInBackground(true);
      _compassSub?.cancel();
      _compassSub = null;
    }
  }

  void _startCompassStream() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _compassSub?.cancel();
    _compassSub = _compassChannel.receiveBroadcastStream().listen(
      (dynamic event) {
        if (!mounted || event is! Map) return;
        final heading = (event['heading'] as num?)?.toDouble();
        final accuracy = (event['accuracy'] as num?)?.toInt() ?? 3;
        // Reject unreliable magnetometer readings (SENSOR_STATUS_UNRELIABLE == 0)
        if (heading == null || accuracy == 0) return;

        final pos = context.read<AppState>().currentPosition;
        final useGpsBearing = pos != null &&
            pos.speed >= 2.0 &&
            pos.accuracy <= 50.0 &&
            pos.heading >= 0 &&
            pos.headingAccuracy > 0 &&
            pos.headingAccuracy <= 45.0;
        if (useGpsBearing) return;

        _applyHeadingUpdate(heading);
      },
      onError: (_) {},
      cancelOnError: false,
    );
  }

  double _shortestAngleDelta(double from, double to) {
    return ((to - from + 540.0) % 360.0) - 180.0;
  }

  void _applyHeadingUpdate(double rawHeadingDeg) {
    final normalized = (rawHeadingDeg % 360.0 + 360.0) % 360.0;
    if (!_hasHeading) {
      _hasHeading = true;
      _smoothedHeadingDeg = normalized;
      _unwrappedHeadingDeg = normalized;
    } else {
      final delta = _shortestAngleDelta(_smoothedHeadingDeg, normalized);
      if (delta.abs() < 2.0) return;
      final step = delta * 0.26;
      _smoothedHeadingDeg = ((_smoothedHeadingDeg + step) % 360.0 + 360.0) % 360.0;
      _unwrappedHeadingDeg += step;
    }

    if (_headingFollowsDevice && _autoFollow) {
      final targetRot = -_smoothedHeadingDeg;
      final rotDelta = _shortestAngleDelta(_lastAppliedMapRotation, targetRot).abs();
      if (rotDelta >= 1.5) {
        _lastAppliedMapRotation = targetRot;
        try {
          _mapController.rotate(targetRot);
        } catch (_) {}
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _compassSub?.cancel();
    _exitNavSub?.cancel();
    super.dispose();
  }

  IconData _maneuverIcon(String? type, String? modifier) {
    final m = (modifier ?? '').toLowerCase();
    final t = (type ?? '').toLowerCase();
    if (t == 'arrive') return Icons.flag_rounded;
    if (t.contains('roundabout') || t.contains('rotary')) {
      return Icons.roundabout_right_rounded;
    }
    if (m.contains('left')) {
      return m.contains('slight') ? Icons.turn_slight_left_rounded : Icons.turn_left_rounded;
    }
    if (m.contains('right')) {
      return m.contains('slight') ? Icons.turn_slight_right_rounded : Icons.turn_right_rounded;
    }
    if (m.contains('uturn')) return Icons.u_turn_left_rounded;
    return Icons.arrow_upward_rounded;
  }

  Future<void> _confirmStopTracking(BuildContext context, AppState state) async {
    if (_exitDialogOpen) return;
    _exitDialogOpen = true;
    final shouldStop = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Stop DestAlert Tracking?'),
        content: const Text(
          'Are you sure you want to stop tracking your journey? Your destination alarm will no longer be active.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.gpsLost),
            child: const Text('STOP TRACKING'),
          ),
        ],
      ),
    );
    _exitDialogOpen = false;

    if (shouldStop == true && context.mounted) {
      state.dismissAndCompleteJourney(arrivedSafely: false);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        if (state.journeyStatus == JourneyStatus.ringing && !_navigatedToAlarm) {
          _navigatedToAlarm = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AlarmTriggerScreen()),
            ).then((_) {
              _navigatedToAlarm = false;
            });
          });
        }

        final dest = state.selectedDestination;
        final pos = state.currentPosition;
        final route = state.routeEstimate;
        final roadMeters = state.liveRoadDistanceMeters;
        final distLabel = state.isCalculatingRoute
            ? 'Calculating...'
            : (roadMeters != null
                ? DistanceFormatter.formatMeters(roadMeters)
                : 'Unavailable');
        final etaMinutes = state.liveEtaMinutes;
        final etaDurationLabel = state.isCalculatingRoute
            ? 'Calculating your route...'
            : (etaMinutes != null
                ? DistanceFormatter.formatDurationMinutes(etaMinutes)
                : (state.isRouteOutdated ? 'Outdated' : 'ETA unavailable'));
        final arrival = state.liveEstimatedArrival;
        final arrivalClock = arrival != null
            ? DistanceFormatter.formatEtaClock(arrival)
            : '--:--';

        final speedKmh = state.liveSpeedKmh;

        final isSnoozed = state.journeyStatus == JourneyStatus.snoozed;
        final isCompleted = state.journeyStatus == JourneyStatus.idle;
        final journeyStatusLabel = isCompleted
            ? 'Completed'
            : (isSnoozed ? 'Snoozed (${state.settings.snoozeMinutes}m)' : 'Active');

        final userLatLng = pos != null ? LatLng(pos.latitude, pos.longitude) : null;
        final mapCenter = userLatLng ??
            (dest != null
                ? LatLng(dest.latitude, dest.longitude)
                : const LatLng(13.0827, 80.2707));

        if (pos != null &&
            pos.speed >= 2.0 &&
            pos.accuracy <= 50.0 &&
            pos.heading >= 0 &&
            pos.headingAccuracy > 0 &&
            pos.headingAccuracy <= 45.0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _applyHeadingUpdate(pos.heading);
          });
        }

        if (_autoFollow && userLatLng != null && _lastCenteredPos != userLatLng) {
          _lastCenteredPos = userLatLng;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _autoFollow) {
              try {
                _mapController.move(userLatLng, _currentZoom);
                if (_headingFollowsDevice && _hasHeading) {
                  _mapController.rotate(-_smoothedHeadingDeg);
                }
              } catch (_) {}
            }
          });
        }

        final primaryInstruction = state.isCalculatingRoute
            ? 'Calculating your route...'
            : (route?.primaryInstruction ??
                (dest != null ? 'Heading to ${dest.name}' : 'Monitoring destination'));
        final nextInstruction = route?.nextInstruction;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            _confirmStopTracking(context, state);
          },
          child: Scaffold(
            body: Stack(
              children: [
                // Full-screen Navigation Map
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: mapCenter,
                    initialZoom: _currentZoom,
                    onPositionChanged: (camera, hasGesture) {
                      _currentZoom = camera.zoom;
                      if (hasGesture && _autoFollow) {
                        setState(() => _autoFollow = false);
                      }
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.travelalarm.travel_alarm_app',
                    ),
                    if (route != null && route.polylinePoints.isNotEmpty)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: route.polylinePoints,
                            color: const Color(0xFF1D4ED8),
                            strokeWidth: 8,
                          ),
                          Polyline(
                            points: route.polylinePoints,
                            color: const Color(0xFF00E5FF),
                            strokeWidth: 5,
                          ),
                        ],
                      ),
                    if (dest != null)
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: LatLng(dest.latitude, dest.longitude),
                            radius: state.settings.alarmDistanceMeters.toDouble(),
                            useRadiusInMeter: true,
                            color: AppColors.primary.withValues(alpha: 0.16),
                            borderColor: AppColors.primary,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        if (userLatLng != null)
                          Marker(
                            point: userLatLng,
                            width: 44,
                            height: 44,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF1D4ED8),
                                  width: 3,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x33000000),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  end: (_unwrappedHeadingDeg +
                                          (_headingFollowsDevice
                                              ? _lastAppliedMapRotation
                                              : 0.0)) *
                                      math.pi /
                                      180.0,
                                ),
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                                builder: (_, angle, child) => Transform.rotate(
                                  angle: angle,
                                  child: child,
                                ),
                                child: const Icon(
                                  Icons.navigation_rounded,
                                  color: Color(0xFF005EB2),
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        if (dest != null)
                          Marker(
                            point: LatLng(dest.latitude, dest.longitude),
                            width: 42,
                            height: 42,
                            child: Icon(
                              Icons.location_pin,
                              color: AppColors.primaryDark,
                              size: 42,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),

                // Top Navigation Instruction Panel
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.divider),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.cardShadow,
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.cyanTint,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _maneuverIcon(route?.maneuverType, route?.maneuverModifier),
                                  color: AppColors.primary,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      primaryInstruction,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.onSurface,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        height: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: state.gpsSignalLost
                                                ? AppColors.errorContainer
                                                : AppColors.successContainer,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            state.gpsSignalLost
                                                ? 'GPS Lost'
                                                : 'Tracking Active',
                                            style: TextStyle(
                                              color: state.gpsSignalLost
                                                  ? AppColors.onErrorContainer
                                                  : AppColors.onSuccessContainer,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            state.gpsSignalLost
                                                ? 'Reconnecting...'
                                                : (state.hasRouteError
                                                    ? 'Route unavailable'
                                                    : (state.isOnline
                                                        ? (route?.sourceLabel ?? 'Calculating...')
                                                        : 'Offline mode')),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.onSurfaceMuted,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (nextInstruction != null && nextInstruction.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: AppColors.cyanTint,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.secondaryCyan.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              'Then: $nextInstruction',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.onCyanTint,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Right-Side Floating Map Controls (Compass, Zoom, Recenter, Share)
                Positioned(
                  right: 14,
                  bottom: 245,
                  child: Column(
                    children: [
                      _mapCircleButton(
                        tooltip: _headingFollowsDevice
                            ? 'Switch to North-Up'
                            : 'Follow Heading (Course-Up)',
                        icon: Icons.explore_rounded,
                        highlighted: _headingFollowsDevice,
                        onTap: () {
                          setState(() => _headingFollowsDevice = !_headingFollowsDevice);
                          if (_headingFollowsDevice && _hasHeading) {
                            final target = -_smoothedHeadingDeg;
                            _lastAppliedMapRotation = target;
                            _mapController.rotate(target);
                          } else {
                            _lastAppliedMapRotation = 0.0;
                            _mapController.rotate(0);
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      _mapCircleButton(
                        tooltip: 'Zoom In',
                        icon: Icons.add_rounded,
                        onTap: () {
                          final next = (_currentZoom + 1).clamp(3.0, 18.0);
                          _mapController.move(_mapController.camera.center, next);
                        },
                      ),
                      const SizedBox(height: 8),
                      _mapCircleButton(
                        tooltip: 'Zoom Out',
                        icon: Icons.remove_rounded,
                        onTap: () {
                          final next = (_currentZoom - 1).clamp(3.0, 18.0);
                          _mapController.move(_mapController.camera.center, next);
                        },
                      ),
                      const SizedBox(height: 8),
                      _mapCircleButton(
                        tooltip: 'Recenter on Current Location',
                        icon: Icons.my_location_rounded,
                        highlighted: !_autoFollow,
                        onTap: () {
                          setState(() => _autoFollow = true);
                          if (userLatLng != null) {
                            _mapController.move(userLatLng, 15.0);
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      _mapCircleButton(
                        tooltip: 'Share ETA',
                        icon: Icons.share_rounded,
                        onTap: dest == null
                            ? null
                            : () {
                                Share.share(
                                  'Travelling to ${dest.name}. Remaining: $distLabel. Estimated arrival: $arrivalClock.',
                                );
                              },
                      ),
                      const SizedBox(height: 8),
                      _mapCircleButton(
                        tooltip: 'Open in Waze',
                        icon: Icons.directions_car_rounded,
                        onTap: dest == null
                            ? null
                            : () => RouteService.openWazeNavigation(
                                  destLat: dest.latitude,
                                  destLon: dest.longitude,
                                ),
                      ),
                    ],
                  ),
                ),

                // Bottom-Left Speed Pill
                Positioned(
                  left: 14,
                  bottom: 245,
                  child: Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.lavenderBorder, width: 1.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          speedKmh != null ? '$speedKmh' : '--',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          state.isSpeedLowAccuracy ? 'Low GPS' : 'km/h',
                          style: TextStyle(
                            fontSize: 9,
                            color: state.isSpeedLowAccuracy
                                ? AppColors.gpsFair
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Information Panel
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x24000000),
                          blurRadius: 16,
                          offset: Offset(0, -4),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dest?.name ?? 'Selected Destination',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          distLabel,
                                          style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Text(
                                          'remaining',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.onSurfaceMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$etaDurationLabel • Arrival $arrivalClock',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.onSurfaceMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.lavenderContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  journeyStatusLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: state.journeyProgress,
                              minHeight: 6,
                              backgroundColor: AppColors.lavenderContainer,
                              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              Text(
                                'Wake Radius: ${DistanceFormatter.formatMeters(state.settings.alarmDistanceMeters.toDouble())}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'GPS: ${pos != null ? '±${pos.accuracy.round()} m' : 'Acquiring'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                state.isOnline ? 'Online' : 'Offline',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: state.isOnline
                                      ? AppColors.gpsGood
                                      : AppColors.gpsFair,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          if (state.hasRouteError) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Unable to calculate the road route. Please check your internet connection and try again.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.gpsLost,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => state.refreshRouteEstimate(),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() => _autoFollow = true);
                                    if (userLatLng != null) {
                                      _mapController.move(userLatLng, 15.0);
                                    }
                                  },
                                  icon: const Icon(Icons.near_me_rounded, size: 18),
                                  label: const Text('Recenter'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _confirmStopTracking(context, state),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.gpsLost,
                                    side: const BorderSide(color: AppColors.gpsLost),
                                  ),
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  label: const Text('Exit'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _mapCircleButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback? onTap,
    bool highlighted = false,
  }) {
    return Material(
      color: highlighted ? AppColors.primary : AppColors.surface,
      shape: const CircleBorder(),
      elevation: 3,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(
          icon,
          color: highlighted ? Colors.white : AppColors.textPrimary,
          size: 22,
        ),
      ),
    );
  }
}
