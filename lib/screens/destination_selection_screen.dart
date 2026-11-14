import 'package:flutter/material.dart';
import '../models/destination.dart';
import '../services/alarm_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/tactical_map_view.dart';
import 'alarm_distance_screen.dart';

class DestinationSelectionScreen extends StatefulWidget {
  const DestinationSelectionScreen({super.key});

  @override
  State<DestinationSelectionScreen> createState() => _DestinationSelectionScreenState();
}

class _DestinationSelectionScreenState extends State<DestinationSelectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  final AlarmService _alarmService = AlarmService();
  late Destination _selectedDest;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _selectedDest = _alarmService.selectedDestination;
    _searchController.text = _selectedDest.title;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _chooseDestination(Destination dest) {
    setState(() {
      _selectedDest = dest;
      _searchController.text = dest.title;
    });
    _alarmService.setDestination(dest);
  }

  @override
  Widget build(BuildContext context) {
    final currentRadius = _alarmService.triggerRadiusMeters;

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
                    color: AppColors.secondary,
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
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.4),
                  blurRadius: 8,
                ),
              ],
            ),
            child: const Icon(
              Icons.person,
              color: AppColors.onPrimary,
              size: 18,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Box
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.surfaceContainerHigh.withOpacity(0.6),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search,
                      color: AppColors.onSurfaceVariant,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.onSurface,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Search destination or transit station',
                          hintStyle: TextStyle(color: AppColors.outline),
                        ),
                        onSubmitted: (query) {
                          // Search logic
                        },
                      ),
                    ),
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.cancel, size: 18, color: AppColors.onSurfaceVariant),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                          });
                        },
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Suggested Stop Chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.surfaceContainerHigh.withOpacity(0.5),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.train,
                      color: AppColors.secondary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_selectedDest.subtitle} • ${_selectedDest.distanceKm} km away',
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Auto-Snapped',
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Interactive Tactical Map View
              TacticalMapView(
                height: 320,
                showControls: true,
                destinationName: _selectedDest.title,
                triggerRadiusMeters: currentRadius,
              ),

              const SizedBox(height: 16),

              // Bottom Confirmation Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.surfaceContainerHigh.withOpacity(0.7),
                  ),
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
                    // Destination header row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.surfaceContainerHighest),
                          ),
                          child: const Icon(
                            Icons.directions_railway,
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      _selectedDest.title,
                                      style: AppTypography.titleMd.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.verified,
                                    color: AppColors.secondary,
                                    size: 16,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedDest.address,
                                style: AppTypography.bodyMd.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _isSaved ? Icons.bookmark : Icons.bookmark_border,
                            color: AppColors.secondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _isSaved = !_isSaved;
                            });
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Live Journey Telemetry Row
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.surfaceContainerHigh.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildTelemetryCell(
                              title: 'Distance',
                              val: '${_selectedDest.distanceKm} km',
                              color: AppColors.onSurface,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 32,
                            color: AppColors.outlineVariant.withOpacity(0.4),
                          ),
                          Expanded(
                            child: _buildTelemetryCell(
                              title: 'Est. Travel',
                              val: '${_selectedDest.estimatedMinutes} min',
                              color: AppColors.primary,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 32,
                            color: AppColors.outlineVariant.withOpacity(0.4),
                          ),
                          Expanded(
                            child: _buildTelemetryCell(
                              title: 'Radius',
                              val: '$currentRadius m',
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Assurance banner
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.surfaceContainerHigh.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.alarm_on,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'High-volume alarm triggers instantly once inside radius.',
                              style: AppTypography.labelMd.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Primary Button: CONFIRM DESTINATION
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 4,
                          shadowColor: AppColors.primary.withOpacity(0.4),
                        ),
                        onPressed: () {
                          _alarmService.setDestination(_selectedDest);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AlarmDistanceScreen(),
                            ),
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'CONFIRM DESTINATION',
                              style: AppTypography.labelLg.copyWith(
                                color: AppColors.onPrimary,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward,
                              size: 20,
                              color: AppColors.onPrimary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Presets quick-select list
              Text(
                'Popular Transit Hubs',
                style: AppTypography.titleMd.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              ...Destination.presets.map((dest) {
                final isCurrent = dest.id == _selectedDest.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    tileColor: isCurrent
                        ? AppColors.surfaceContainerHighest
                        : AppColors.surfaceContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: Border.all(
                        color: isCurrent
                            ? AppColors.primary
                            : AppColors.outlineVariant.withOpacity(0.4),
                      ),
                    ),
                    leading: Icon(
                      Icons.place,
                      color: isCurrent ? AppColors.primary : AppColors.secondary,
                    ),
                    title: Text(
                      dest.title,
                      style: AppTypography.titleMd.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${dest.subtitle} • ${dest.distanceKm} km',
                      style: AppTypography.labelMd,
                    ),
                    trailing: isCurrent
                        ? const Icon(Icons.check_circle, color: AppColors.primary)
                        : null,
                    onTap: () => _chooseDestination(dest),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTelemetryCell({
    required String title,
    required String val,
    required Color color,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          title,
          style: AppTypography.labelMd.copyWith(
            color: AppColors.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          val,
          style: AppTypography.labelLg.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
