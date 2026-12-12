import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../state/app_state.dart';
import '../../widgets/custom_buttons.dart';
import '../destination/alarm_distance_screen.dart';
import '../destination/destination_search_screen.dart';
import 'live_tracking_screen.dart';

class JourneyConfirmationScreen extends StatelessWidget {
  const JourneyConfirmationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final dest = state.selectedDestination;
        final pos = state.currentPosition;
        final route = state.routeEstimate;

        final roadMeters = state.liveRoadDistanceMeters ?? state.remainingDistanceMeters;
        final directMeters = state.remainingDistanceMeters;
        final etaMinutes = route?.etaMinutes;
        final etaDuration = etaMinutes != null
            ? DistanceFormatter.formatDurationMinutes(etaMinutes)
            : 'Calculating...';
        final etaClock = route?.estimatedArrival != null
            ? DistanceFormatter.formatEtaClock(route!.estimatedArrival!)
            : '--:--';

        return Scaffold(
          appBar: AppBar(title: const Text('Confirm Journey')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.lavenderBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _rowItem(
                      icon: Icons.my_location_rounded,
                      label: 'Starting Location',
                      value: pos != null
                          ? 'Live GPS (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})'
                          : 'Waiting for GPS fix...',
                    ),
                    const Divider(height: 24, color: AppColors.lavenderBorder),
                    _rowItem(
                      icon: Icons.place_rounded,
                      label: 'Destination',
                      value: dest?.name ?? 'Not selected',
                      trailing: TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const DestinationSearchScreen()),
                        ),
                        child: const Text('Edit'),
                      ),
                    ),
                    const Divider(height: 24, color: AppColors.lavenderBorder),
                    _rowItem(
                      icon: Icons.notifications_active_rounded,
                      label: 'Alarm Wake-Up Radius',
                      value: DistanceFormatter.formatMeters(
                        state.settings.alarmDistanceMeters.toDouble(),
                      ),
                      trailing: TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AlarmDistanceScreen()),
                        ),
                        child: const Text('Edit'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.lavenderContainer,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.lavenderBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      route?.sourceLabel ?? 'Route Summary',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _metricBox(
                            route?.isExactRoute == true ? 'Road Dist' : 'Direct Dist',
                            roadMeters != null
                                ? DistanceFormatter.formatMeters(roadMeters)
                                : '--',
                          ),
                        ),
                        Expanded(child: _metricBox('Est. Time', etaDuration)),
                        Expanded(child: _metricBox('Arrival', etaClock)),
                      ],
                    ),
                    if (route?.isExactRoute == true && directMeters != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Straight-line (geofence) distance: ${DistanceFormatter.formatMeters(directMeters)}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              PrimaryPillButton(
                label: 'Start Journey',
                icon: Icons.play_arrow_rounded,
                onPressed: dest == null
                    ? null
                    : () async {
                        final ok = await state.startJourney();
                        if (!context.mounted) return;
                        if (!ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Location permission is required to start live GPS tracking.',
                              ),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const LiveTrackingScreen()),
                        );
                      },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _rowItem({
    required IconData icon,
    required String label,
    required String value,
    Widget? trailing,
  }) {
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.lavenderContainer,
          child: Icon(icon, size: 18, color: AppColors.primaryDark),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _metricBox(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
