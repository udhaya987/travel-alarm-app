import 'package:flutter/material.dart';
import '../models/alarm_model.dart';
import '../services/alarm_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'active_alarm_screen.dart';

class AlarmDistanceScreen extends StatefulWidget {
  const AlarmDistanceScreen({super.key});

  @override
  State<AlarmDistanceScreen> createState() => _AlarmDistanceScreenState();
}

class _AlarmDistanceScreenState extends State<AlarmDistanceScreen> {
  final AlarmService _alarmService = AlarmService();
  final TextEditingController _customInputController = TextEditingController();

  late int _selectedRadiusMeters;
  String _unit = 'metres'; // 'metres' or 'km'
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedRadiusMeters = _alarmService.triggerRadiusMeters;
    _customInputController.text = '$_selectedRadiusMeters';
  }

  @override
  void dispose() {
    _customInputController.dispose();
    super.dispose();
  }

  void _selectPreset(int meters) {
    setState(() {
      _selectedRadiusMeters = meters;
      if (_unit == 'km') {
        _customInputController.text = (meters / 1000.0).toStringAsFixed(1);
      } else {
        _customInputController.text = '$meters';
      }
    });
  }

  void _adjustCustom(int delta) {
    int current = int.tryParse(_customInputController.text) ?? 500;
    if (_unit == 'metres') {
      int next = (current + delta).clamp(50, 10000);
      setState(() {
        _customInputController.text = '$next';
        _selectedRadiusMeters = next;
      });
    } else {
      int next = (current + (delta ~/ 50)).clamp(1, 10);
      setState(() {
        _customInputController.text = '$next';
        _selectedRadiusMeters = next * 1000;
      });
    }
  }

  void _setUnit(String unit) {
    if (_unit == unit) return;
    setState(() {
      _unit = unit;
      if (_unit == 'km') {
        final km = (_selectedRadiusMeters / 1000).clamp(1, 10);
        _customInputController.text = km.toInt().toString();
        _selectedRadiusMeters = km.toInt() * 1000;
      } else {
        _customInputController.text = '$_selectedRadiusMeters';
      }
    });
  }

  void _handleSave() async {
    setState(() {
      _isSaving = true;
    });

    _alarmService.setTriggerRadius(_selectedRadiusMeters);

    await Future.delayed(const Duration(milliseconds: 700));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.secondary,
          content: Text(
            'Distance Saved: ${_selectedRadiusMeters >= 1000 ? "${(_selectedRadiusMeters / 1000).toStringAsFixed(1)}km" : "${_selectedRadiusMeters}m"}',
            style: AppTypography.labelLg.copyWith(color: AppColors.onSecondary),
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      setState(() {
        _isSaving = false;
      });

      Navigator.pop(context);
    }
  }

  IconData _getPresetIcon(String iconName) {
    switch (iconName) {
      case 'directions_walk':
        return Icons.directions_walk;
      case 'transfer_within_a_station':
        return Icons.transfer_within_a_station;
      case 'alarm':
        return Icons.alarm;
      case 'directions_subway':
        return Icons.directions_subway;
      case 'tram':
        return Icons.tram;
      case 'bedtime':
        return Icons.bedtime;
      default:
        return Icons.alarm;
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatted = _selectedRadiusMeters >= 1000
        ? '${(_selectedRadiusMeters / 1000).toStringAsFixed(1)} km'
        : '$_selectedRadiusMeters m';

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
                  'Trip Setup',
                  style: AppTypography.titleMd.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Subtitle & GPS Confidence
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'TRIGGER RADIUS SETTINGS',
                    style: AppTypography.labelMd.copyWith(
                      color: AppColors.primary,
                      letterSpacing: 1.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.surfaceVariant),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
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
                          'GPS ±8m',
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Choose how far before your destination the wake-up alarm should trigger.',
                style: AppTypography.bodyMd,
              ),

              const SizedBox(height: 16),

              // Minimalist Geofence Visual Guide / Schematic Graphic
              _buildProximitySimulationCard(formatted),

              const SizedBox(height: 20),

              // Predefined Distance Cards Grid
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Preset Distances',
                    style: AppTypography.titleMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Tap to choose',
                    style: AppTypography.labelMd.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildPresetGrid(),

              const SizedBox(height: 20),

              // Custom Distance Stepper Section
              _buildCustomStepperCard(),

              const SizedBox(height: 16),

              // Reassurance Micro-banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.surfaceVariant.withOpacity(0.6),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.vibration,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Sound and high-intensity vibration bypass Do Not Disturb once the trigger zone is breached.',
                        style: AppTypography.bodyMd.copyWith(
                          fontSize: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Save CTA Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 5,
                    shadowColor: AppColors.primary.withOpacity(0.4),
                  ),
                  onPressed: _isSaving ? null : _handleSave,
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.verified,
                              size: 20,
                              color: AppColors.onPrimary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Save Distance ($formatted)',
                              style: AppTypography.labelLg.copyWith(
                                color: AppColors.onPrimary,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6,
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

  Widget _buildProximitySimulationCard(String formatted) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.surfaceVariant.withOpacity(0.6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.radar,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Proximity Buffer Simulation',
                    style: AppTypography.labelLg.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '$formatted trigger',
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Schematic Visual Graphic
          Container(
            height: 110,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.5)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Concentric glow on destination
                Positioned(
                  right: -10,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),

                // Trajectory Center line
                Positioned(
                  left: 40,
                  right: 40,
                  child: Container(
                    height: 2,
                    color: AppColors.surfaceVariant,
                  ),
                ),

                // Left: Commuter Node
                Positioned(
                  left: 10,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.surfaceVariant),
                        ),
                        child: const Icon(
                          Icons.train,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Commuter',
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                // Center: Wake up threshold marker
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.alarm_on,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    Text(
                      'WAKE UP',
                      style: AppTypography.labelMd.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),

                // Right: Station Target Node
                Positioned(
                  right: 10,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.flag,
                          color: AppColors.onPrimary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Station',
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
          ),
        ],
      ),
    );
  }

  Widget _buildPresetGrid() {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.45,
      ),
      itemCount: AlarmPreset.defaultPresets.length,
      itemBuilder: (context, index) {
        final preset = AlarmPreset.defaultPresets[index];
        final isSelected = _selectedRadiusMeters == preset.distanceMeters;

        return InkWell(
          onTap: () => _selectPreset(preset.distanceMeters),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.surfaceContainerHigh
                  : AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.2),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              children: [
                if (preset.distanceMeters == 500)
                  Positioned(
                    top: 0,
                    right: 28,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'DEFAULT',
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.onPrimary,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(
                          _getPresetIcon(preset.iconName),
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.onSurfaceVariant,
                          size: 22,
                        ),
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.surfaceVariant.withOpacity(0.8),
                            shape: BoxShape.circle,
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: AppColors.onPrimary,
                                  size: 14,
                                )
                              : null,
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          preset.formattedDistance,
                          style: AppTypography.telemetryNum.copyWith(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.onSurface,
                            fontSize: 22,
                          ),
                        ),
                        Text(
                          preset.description,
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomStepperCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.tune,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Enter Custom Distance',
                    style: AppTypography.titleMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Text(
                'Min 50m • Max 10km',
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              // Stepper Controls
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.surfaceVariant.withOpacity(0.7),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove, size: 20),
                        onPressed: () => _adjustCustom(-50),
                      ),
                      SizedBox(
                        width: 70,
                        child: TextField(
                          controller: _customInputController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: AppTypography.telemetryNum.copyWith(
                            color: AppColors.primary,
                            fontSize: 22,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                          ),
                          onChanged: (val) {
                            final n = int.tryParse(val);
                            if (n != null) {
                              setState(() {
                                _selectedRadiusMeters = _unit == 'km' ? n * 1000 : n;
                              });
                            }
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add, size: 20),
                        onPressed: () => _adjustCustom(50),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // Unit Selector Segmented Control (m / km)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.surfaceVariant),
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => _setUnit('metres'),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: _unit == 'metres' ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'm',
                          style: AppTypography.labelLg.copyWith(
                            color: _unit == 'metres'
                                ? AppColors.onPrimary
                                : AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => _setUnit('km'),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: _unit == 'km' ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'km',
                          style: AppTypography.labelLg.copyWith(
                            color: _unit == 'km'
                                ? AppColors.onPrimary
                                : AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
