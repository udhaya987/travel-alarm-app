import 'package:flutter/material.dart';
import '../models/destination.dart';
import '../services/alarm_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/tactical_map_view.dart';
import 'active_alarm_screen.dart';
import 'alarm_distance_screen.dart';
import 'destination_selection_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final AlarmService _alarmService = AlarmService();

  bool _isMapPreviewOpen = false;
  bool _isCustomSliderOpen = false;
  bool _showToast = false;
  String _toastMessage = '';

  late AnimationController _pingController;

  @override
  void initState() {
    super.initState();
    _pingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _searchController.text = _alarmService.selectedDestination.title;
    _alarmService.addListener(_onServiceChanged);
  }

  void _onServiceChanged() {
    if (mounted) {
      setState(() {
        _searchController.text = _alarmService.selectedDestination.title;
      });
    }
  }

  @override
  void dispose() {
    _alarmService.removeListener(_onServiceChanged);
    _searchController.dispose();
    _pingController.dispose();
    super.dispose();
  }

  void _showActiveToast(String msg) {
    setState(() {
      _showToast = true;
      _toastMessage = msg;
    });

    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          _showToast = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentRadius = _alarmService.triggerRadiusMeters;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 8),

                  // Brand & Hero Status Section
                  _buildBrandHeader(),

                  const SizedBox(height: 20),

                  // Destination & Route Discovery Card
                  _buildDestinationCard(),

                  // Collapsible Map Preview
                  if (_isMapPreviewOpen) ...[
                    const SizedBox(height: 12),
                    TacticalMapView(
                      height: 180,
                      showControls: false,
                      destinationName: _alarmService.selectedDestination.title,
                      triggerRadiusMeters: currentRadius,
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Alarm Trigger Distance Section
                  _buildDistanceSelector(currentRadius),

                  const SizedBox(height: 24),

                  // Primary Vigilant Action Section (START ALARM)
                  _buildStartAlarmButton(),

                  const SizedBox(height: 12),

                  // Vigilance Reassurance
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.verified_user,
                        color: AppColors.secondary,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Runs reliably with screen locked & sleep mode active',
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 80),
                ],
              ),
            ),

            // Active Toast Overlay
            if (_showToast)
              Positioned(
                bottom: 24,
                left: 16,
                right: 16,
                child: _buildToastCard(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandHeader() {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.outlineVariant,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Icon(
                Icons.alarm_on,
                color: AppColors.primary,
                size: 36,
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: AnimatedBuilder(
                animation: _pingController,
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 14 + 8 * _pingController.value,
                        height: 14 + 8 * _pingController.value,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(1.0 - _pingController.value),
                          shape: BoxShape.circle,
                        ),
                      ),
                      Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Travel Alarm',
          style: AppTypography.headlineLgMobile,
        ),
        const SizedBox(height: 4),
        Text(
          'Sleep peacefully. Never miss your stop.',
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),

        // Honest GPS Telemetry Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.outlineVariant.withOpacity(0.6),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary,
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'GPS: Ready • High Accuracy (±8m)',
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDestinationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withOpacity(0.6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.near_me,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Where are you heading?',
                style: AppTypography.labelLg.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tap to Search Field Container
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DestinationSelectionScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.outlineVariant.withOpacity(0.8),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search,
                    color: AppColors.onSurfaceVariant,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _searchController.text.isNotEmpty
                          ? _searchController.text
                          : 'e.g., Central Station, Terminal 2',
                      style: AppTypography.bodyMd.copyWith(
                        color: _searchController.text.isNotEmpty
                            ? AppColors.onSurface
                            : AppColors.outline,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _searchController.clear();
                        });
                      },
                      child: const Icon(
                        Icons.close,
                        size: 18,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Map Selection Alternative Button
          InkWell(
            onTap: () {
              setState(() {
                _isMapPreviewOpen = !_isMapPreviewOpen;
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.outlineVariant.withOpacity(0.6),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.pin_drop,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select directly from map',
                          style: AppTypography.labelLg.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                        Text(
                          _isMapPreviewOpen ? 'Hide map preview' : 'Drop a pin on your transit line',
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isMapPreviewOpen ? Icons.keyboard_arrow_up : Icons.chevron_right,
                    color: AppColors.onSurfaceVariant,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDistanceSelector(int currentRadius) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withOpacity(0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Alarm Distance',
                    style: AppTypography.titleMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Trigger alert before arrival',
                    style: AppTypography.bodyMd.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Text(
                  'Pre-Arrival',
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 3 Fast Selection Cards: 250m, 500m (Default), 1000m
          Row(
            children: [
              Expanded(
                child: _buildDistanceRadio(
                  meters: 250,
                  title: '250m',
                  sub: 'Tight Stop',
                  isSelected: currentRadius == 250,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildDistanceRadio(
                  meters: 500,
                  title: '500m',
                  sub: 'Default',
                  isSelected: currentRadius == 500,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildDistanceRadio(
                  meters: 1000,
                  title: '1.0km',
                  sub: 'Long Prep',
                  isSelected: currentRadius == 1000,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Active Radius readout & Customise toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.schedule,
                    color: AppColors.secondary,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    currentRadius < 1000
                        ? '$currentRadius metres (~${(currentRadius / 200).round().clamp(1, 10)} mins before)'
                        : '${(currentRadius / 1000).toStringAsFixed(1)} km (~${(currentRadius / 200).round()} mins before)',
                    style: AppTypography.labelMd.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    _isCustomSliderOpen = !_isCustomSliderOpen;
                  });
                },
                child: Text(
                  _isCustomSliderOpen ? 'Hide slider' : 'Customise →',
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          // Granular Slider Drawer
          if (_isCustomSliderOpen) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Adjust Trigger Geofence',
                  style: AppTypography.labelMd,
                ),
                Text(
                  '$currentRadius m',
                  style: AppTypography.labelLg.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.surfaceContainerHighest,
                thumbColor: AppColors.onSurface,
                overlayColor: AppColors.primary.withOpacity(0.2),
                trackHeight: 6,
              ),
              child: Slider(
                value: currentRadius.toDouble().clamp(100.0, 3000.0),
                min: 100,
                max: 3000,
                divisions: 58,
                onChanged: (val) {
                  _alarmService.setTriggerRadius(val.toInt());
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('100m', style: AppTypography.labelMd.copyWith(color: AppColors.outline)),
                Text('1.5km', style: AppTypography.labelMd.copyWith(color: AppColors.outline)),
                Text('3.0km', style: AppTypography.labelMd.copyWith(color: AppColors.outline)),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AlarmDistanceScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.tune, size: 16, color: AppColors.primary),
                label: Text(
                  'Open Detailed Presets Page',
                  style: AppTypography.labelMd.copyWith(color: AppColors.primary),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDistanceRadio({
    required int meters,
    required String title,
    required String sub,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () {
        _alarmService.setTriggerRadius(meters);
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.outlineVariant,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            if (isSelected)
              Align(
                alignment: Alignment.topRight,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: AppColors.primary,
                    size: 12,
                  ),
                ),
              ),
            Text(
              title,
              style: AppTypography.headlineMd.copyWith(
                color: isSelected ? AppColors.onPrimary : AppColors.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: AppTypography.labelMd.copyWith(
                color: isSelected ? AppColors.onPrimary.withOpacity(0.8) : AppColors.outline,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartAlarmButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          shape: const StadiumBorder(),
          elevation: 6,
          shadowColor: AppColors.primary.withOpacity(0.4),
        ),
        onPressed: () {
          _alarmService.startAlarm();
          _showActiveToast(
            'Geofence (${_alarmService.triggerRadiusMeters}m) active for ${_alarmService.selectedDestination.title}',
          );

          // Navigate directly to Active Alarm Screen
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ActiveAlarmScreen(),
            ),
          );
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.notifications_active,
              size: 22,
              color: AppColors.onPrimary,
            ),
            const SizedBox(width: 10),
            Text(
              'START ALARM',
              style: AppTypography.labelLg.copyWith(
                color: AppColors.onPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToastCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 16,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.secondaryContainer,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.outlineVariant),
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
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Vigilance Guard Active',
                  style: AppTypography.labelLg.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _toastMessage,
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () {
              setState(() {
                _showToast = false;
              });
            },
          ),
        ],
      ),
    );
  }
}
