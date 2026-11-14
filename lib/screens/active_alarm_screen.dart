import 'package:flutter/material.dart';
import '../models/alarm_model.dart';
import '../services/alarm_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/circular_proximity_gauge.dart';
import '../widgets/telemetry_card.dart';
import 'wake_up_screen.dart';

class ActiveAlarmScreen extends StatefulWidget {
  const ActiveAlarmScreen({super.key});

  @override
  State<ActiveAlarmScreen> createState() => _ActiveAlarmScreenState();
}

class _ActiveAlarmScreenState extends State<ActiveAlarmScreen> {
  final AlarmService _alarmService = AlarmService();

  @override
  void initState() {
    super.initState();
    _alarmService.addListener(_checkAlarmStatus);
  }

  @override
  void dispose() {
    _alarmService.removeListener(_checkAlarmStatus);
    super.dispose();
  }

  void _checkAlarmStatus() {
    if (!mounted) return;
    if (_alarmService.state == AlarmState.triggered) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const WakeUpScreen(),
        ),
      );
    } else {
      setState(() {});
    }
  }

  void _confirmCancel() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Cancel Active Tracking?',
          style: AppTypography.titleMd.copyWith(color: AppColors.onSurface),
        ),
        content: Text(
          'Cancel active wake-up tracking for ${_alarmService.selectedDestination.title}?',
          style: AppTypography.bodyMd,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Keep Alarm',
              style: AppTypography.labelLg.copyWith(color: AppColors.primary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorContainer,
              foregroundColor: AppColors.error,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _alarmService.cancelAlarm();
              Navigator.pop(context);
            },
            child: const Text('Cancel Alarm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dest = _alarmService.selectedDestination;
    final remainingKm = _alarmService.remainingDistanceKm;
    final progress = _alarmService.progressRatio;
    final radiusMeters = _alarmService.triggerRadiusMeters;
    final triggerDiffKm = (remainingKm - (radiusMeters / 1000.0)).clamp(0.0, 100.0);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface.withOpacity(0.85),
        elevation: 1,
        shadowColor: Colors.black.withOpacity(0.4),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: const Icon(Icons.alarm_on, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TRAVEL ALARM',
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Active Vigilance',
                  style: AppTypography.titleMd.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary.withOpacity(0.4)),
            ),
            child: const Icon(
              Icons.person,
              color: AppColors.primary,
              size: 18,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Live Tracking & Audio Profile Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.outlineVariant.withOpacity(0.5)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary,
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'TRACKING ACTIVE',
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.volume_up,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Vol 100%',
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '•',
                            style: AppTypography.labelMd.copyWith(
                              color: AppColors.outlineVariant,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.vibration,
                          size: 16,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Vibrate On',
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Hero Telemetry & Circular Proximity Display Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.outlineVariant.withOpacity(0.6),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Station Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.outlineVariant.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.train,
                              color: AppColors.primary,
                              size: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            dest.title,
                            style: AppTypography.titleMd.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.outlineVariant.withOpacity(0.4),
                              ),
                            ),
                            child: Text(
                              dest.zone,
                              style: AppTypography.labelMd.copyWith(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Circular Proximity Gauge
                    CircularProximityGauge(
                      distanceKm: remainingKm,
                      progress: progress,
                      size: 210,
                    ),

                    const SizedBox(height: 18),

                    // Dynamic Countdown Target
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.outlineVariant.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.notifications_active,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              RichText(
                                text: TextSpan(
                                  style: AppTypography.labelMd.copyWith(
                                    color: AppColors.onSurface,
                                  ),
                                  children: [
                                    const TextSpan(text: 'Alarm triggers in '),
                                    TextSpan(
                                      text: triggerDiffKm < 1.0
                                          ? '${(triggerDiffKm * 1000).toInt()}m'
                                          : '${triggerDiffKm.toStringAsFixed(1)} km',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.outlineVariant.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              'at ${radiusMeters}m zone',
                              style: AppTypography.labelMd.copyWith(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Telemetry & GPS 2x2 Grid
              GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  TelemetryCard(
                    title: 'GPS Status',
                    icon: Icons.network_cell,
                    statusDotColor: AppColors.primary,
                    content: Text(
                      'Good Signal',
                      style: AppTypography.labelLg.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: 'Active • 3s sync',
                  ),
                  TelemetryCard(
                    title: 'GPS Precision',
                    icon: Icons.radar,
                    content: RichText(
                      text: TextSpan(
                        style: AppTypography.telemetryNum.copyWith(
                          fontSize: 22,
                          color: AppColors.onSurface,
                        ),
                        children: [
                          TextSpan(text: '±${_alarmService.gpsAccuracyMeters}'),
                          const TextSpan(
                            text: 'm',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    subtitle: 'High confidence',
                  ),
                  TelemetryCard(
                    title: 'Geofence Radius',
                    icon: Icons.adjust,
                    iconColor: AppColors.secondary,
                    content: RichText(
                      text: TextSpan(
                        style: AppTypography.telemetryNum.copyWith(
                          fontSize: 22,
                          color: AppColors.onSurface,
                        ),
                        children: [
                          TextSpan(text: '$radiusMeters'),
                          const TextSpan(
                            text: 'm',
                            style: TextStyle(
                              color: AppColors.secondary,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    subtitle: 'Optimal cushion',
                  ),
                  TelemetryCard(
                    title: 'Est. Arrival',
                    icon: Icons.schedule,
                    iconColor: AppColors.secondary,
                    content: RichText(
                      text: TextSpan(
                        style: AppTypography.telemetryNum.copyWith(
                          fontSize: 22,
                          color: AppColors.primary,
                        ),
                        children: [
                          TextSpan(text: '~${_alarmService.etaMinutes}'),
                          const TextSpan(
                            text: 'min',
                            style: TextStyle(
                              color: AppColors.secondary,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    subtitle: 'On schedule',
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Live Mini Route Map Glance
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.outlineVariant.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primary.withOpacity(0.4)),
                      ),
                      child: const Icon(
                        Icons.near_me,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LIVE ROUTE TRACK',
                            style: AppTypography.labelMd.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 10,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            _alarmService.approachingStation,
                            style: AppTypography.labelLg.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.speed,
                            color: AppColors.primary,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${_alarmService.transitSpeedKmh} km/h',
                            style: AppTypography.labelMd.copyWith(
                              color: AppColors.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Sleep & Safety Reassurance Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.outlineVariant.withOpacity(0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.shield,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sleep safely',
                            style: AppTypography.labelLg.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Alarm rings at full volume even in Do Not Disturb, silent mode, and when your phone screen is locked.',
                            style: AppTypography.bodyMd.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Demo Trigger Button (for testing wake up directly)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () {
                  _alarmService.triggerAlarmNow();
                },
                icon: const Icon(Icons.flash_on, size: 18),
                label: const Text('Simulate Reaching Geofence Threshold'),
              ),

              const SizedBox(height: 12),

              // Cancel Alarm Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surfaceContainer,
                    foregroundColor: AppColors.error,
                    side: BorderSide(color: AppColors.error.withOpacity(0.4)),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _confirmCancel,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.stop_circle,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'CANCEL ALARM',
                        style: AppTypography.labelLg.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
