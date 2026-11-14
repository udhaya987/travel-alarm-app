import 'package:flutter/material.dart';
import '../services/alarm_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/audio_haptic_pill.dart';
import 'home_screen.dart';

class WakeUpScreen extends StatefulWidget {
  const WakeUpScreen({super.key});

  @override
  State<WakeUpScreen> createState() => _WakeUpScreenState();
}

class _WakeUpScreenState extends State<WakeUpScreen>
    with TickerProviderStateMixin {
  final AlarmService _alarmService = AlarmService();

  late AnimationController _pulseController;
  late AnimationController _soundwaveController;

  bool _isAwakeConfirmed = false;
  bool _isSnoozed = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _soundwaveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _soundwaveController.dispose();
    super.dispose();
  }

  void _onAwakePressed() async {
    setState(() {
      _isAwakeConfirmed = true;
    });

    _alarmService.dismissAlarm();

    await Future.delayed(const Duration(milliseconds: 1400));

    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    }
  }

  void _onSnoozePressed() async {
    setState(() {
      _isSnoozed = true;
    });

    _alarmService.snooze(120);

    await Future.delayed(const Duration(milliseconds: 1200));

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dest = _alarmService.selectedDestination;
    final radius = _alarmService.triggerRadiusMeters;
    final remainingMeters = (_alarmService.remainingDistanceKm * 1000).toInt();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Audio & Haptic Status Pill
              const Center(
                child: AudioHapticPill(
                  text: 'LOUD RING & STRONG VIBRATION ACTIVE',
                  isTriggered: true,
                ),
              ),

              const SizedBox(height: 16),

              // Hero Soundwave & Ringing Beacon Area
              _buildSoundwaveBeacon(),

              const SizedBox(height: 12),

              // Proximity Alert Text
              Text(
                'Wake Up!',
                style: AppTypography.displayLgMobile.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppColors.onSurface,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Your destination is nearby.',
                style: AppTypography.titleMd.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 20),

              // Route Card & Geofence Telemetry Card
              _buildRouteTelemetryCard(dest, radius, remainingMeters),

              const SizedBox(height: 14),

              // Mini Context Banner
              _buildMiniContextBanner(),

              const SizedBox(height: 24),

              // Primary "I'M AWAKE" CTA Button
              _buildAwakeButton(),

              const SizedBox(height: 12),

              // Secondary Snooze CTA Button
              _buildSnoozeButton(),

              const SizedBox(height: 16),

              // Ambient Reassurance
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.verified_user,
                    color: AppColors.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Alarm silenced only when confirmed. Have a safe arrival!',
                    style: AppTypography.labelMd.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSoundwaveBeacon() {
    return SizedBox(
      height: 200,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Animated concentric soundwaves
          AnimatedBuilder(
            animation: _soundwaveController,
            builder: (context, child) {
              final v = _soundwaveController.value;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 140 + 80 * v,
                    height: 140 + 80 * v,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withOpacity(0.15 * (1.0 - v)),
                    ),
                  ),
                  Container(
                    width: 110 + 50 * v,
                    height: 110 + 50 * v,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withOpacity(0.25 * (1.0 - v)),
                    ),
                  ),
                ],
              );
            },
          ),

          // Glowing Center Beacon
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  gradient: AppColors.heroSoundwaveGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.4 + 0.3 * _pulseController.value),
                      blurRadius: 36,
                      spreadRadius: 8 * _pulseController.value,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.notifications_active,
                      color: AppColors.onPrimary,
                      size: 52,
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.primary,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRouteTelemetryCard(dest, int radius, int remainingMeters) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Station Identity & GPS Chip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    child: const Icon(
                      Icons.train,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TARGET DESTINATION',
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.primary,
                          letterSpacing: 0.8,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        dest.title,
                        style: AppTypography.headlineMd.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.outlineVariant.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'GPS ±4m',
                      style: AppTypography.labelMd.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Proximity Progress
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Approaching Stop',
                style: AppTypography.bodyMd,
              ),
              Text(
                '${remainingMeters}m',
                style: AppTypography.telemetryNum.copyWith(
                  fontSize: 22,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: LinearProgressIndicator(
                value: 0.88,
                backgroundColor: AppColors.surfaceContainer,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Geofence Trigger Stamp
          Row(
            children: [
              const Icon(
                Icons.radio_button_checked,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              RichText(
                text: TextSpan(
                  style: AppTypography.bodyMd.copyWith(fontSize: 13),
                  children: [
                    const TextSpan(text: 'Crossed '),
                    TextSpan(
                      text: '${radius}m geofence trigger',
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const TextSpan(text: ' threshold'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniContextBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outlineVariant.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.outlineVariant.withOpacity(0.6)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.my_location,
                      color: AppColors.primary,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Transit Speed: ${_alarmService.transitSpeedKmh} km/h',
                      style: AppTypography.labelMd.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outlineVariant.withOpacity(0.6)),
            ),
            child: Text(
              'ETA ~${_alarmService.etaMinutes} Mins',
              style: AppTypography.labelMd.copyWith(
                color: AppColors.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAwakeButton() {
    return SizedBox(
      width: double.infinity,
      height: 64,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: _isAwakeConfirmed ? AppColors.secondary : AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          shape: const StadiumBorder(),
          elevation: 8,
          shadowColor: AppColors.primary.withOpacity(0.5),
        ),
        onPressed: _onAwakePressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isAwakeConfirmed ? Icons.done_all : Icons.check_circle,
              size: 26,
              color: AppColors.onPrimary,
            ),
            const SizedBox(width: 10),
            Text(
              _isAwakeConfirmed ? 'ALARM STOPPED' : "I'M AWAKE",
              style: AppTypography.headlineMd.copyWith(
                color: AppColors.onPrimary,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSnoozeButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.secondaryContainer,
          foregroundColor: AppColors.onSurface,
          shape: const StadiumBorder(),
          elevation: 3,
          side: BorderSide(color: AppColors.outlineVariant.withOpacity(0.7)),
        ),
        onPressed: _onSnoozePressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.snooze,
              size: 20,
              color: AppColors.onSurface,
            ),
            const SizedBox(width: 8),
            Text(
              _isSnoozed ? 'SNOOZED FOR 120s' : 'SNOOZE (2 MIN)',
              style: AppTypography.labelLg.copyWith(
                color: AppColors.onSurface,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
