import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../models/alarm_settings.dart';
import '../../services/route_service.dart';
import '../../state/app_state.dart';
import '../../widgets/arrivio_card.dart';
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

        final roadMeters = state.liveRoadDistanceMeters;
        final directMeters = state.remainingDistanceMeters;
        final etaMinutes = state.liveEtaMinutes;
        final etaDuration = etaMinutes != null
            ? DistanceFormatter.formatDurationMinutes(etaMinutes)
            : (state.hasRouteError ? 'Unavailable' : 'Calculating...');
        final arrival = state.liveEstimatedArrival;
        final etaClock = arrival != null
            ? DistanceFormatter.formatEtaClock(arrival)
            : '--:--';

        return Scaffold(
          appBar: AppBar(title: const Text('Confirm Journey')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ArrivioCard(
                padding: const EdgeInsets.all(18),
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
                    const Divider(height: 24, color: AppColors.lavenderBorder),
                    const Text(
                      'Transport Mode',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: TravelTransportMode.values.map((mode) {
                        final selected = state.settings.transportMode == mode.key;
                        return ChoiceChip(
                          avatar: Icon(
                            mode == TravelTransportMode.twoWheeler
                                ? Icons.two_wheeler_rounded
                                : Icons.directions_car_rounded,
                            size: 16,
                            color: selected ? Colors.white : AppColors.primaryDark,
                          ),
                          label: Text(mode.label),
                          selected: selected,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          onSelected: (_) => state.updateSettings(
                            state.settings.copyWith(transportMode: mode.key),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          state.isCalculatingRoute && route == null
                              ? 'Calculating your route...'
                              : (route?.sourceLabel ?? 'Route Summary'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        InkWell(
                          onTap: () => state.refreshRouteEstimate(),
                          child: Text(
                            'Refresh',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (state.hasRouteError) ...[
                      const Text(
                        'Unable to calculate the road route. Please check your internet connection and try again.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.gpsLost,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => state.refreshRouteEstimate(),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Retry Route'),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: _metricBox(
                              'Road Dist',
                              roadMeters != null
                                  ? DistanceFormatter.formatMeters(roadMeters)
                                  : (state.isCalculatingRoute
                                      ? 'Calculating...'
                                      : '--'),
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
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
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
              if (dest != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final opened = await RouteService.openWazeNavigation(
                        destLat: dest.latitude,
                        destLon: dest.longitude,
                      );
                      if (!opened && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not open Waze navigation.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.directions_rounded),
                    label: const Text('Open in Waze'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                ),
              ],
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
