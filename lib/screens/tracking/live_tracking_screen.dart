import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../models/journey.dart';
import '../../state/app_state.dart';
import '../../widgets/journey_progress.dart';
import '../alarm/alarm_trigger_screen.dart';

class LiveTrackingScreen extends StatefulWidget {
  const LiveTrackingScreen({super.key});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  bool _navigatedToAlarm = false;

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
        final directMeters = state.remainingDistanceMeters;
        final roadMeters = state.liveRoadDistanceMeters;
        final primaryMeters = (route?.isExactRoute == true && roadMeters != null)
            ? roadMeters
            : directMeters;
        final distLabel = primaryMeters != null
            ? DistanceFormatter.formatMeters(primaryMeters)
            : '--';
        final etaLabel = route?.durationSeconds != null
            ? 'ETA ${DistanceFormatter.formatDurationMinutes((route!.durationSeconds! / 60).ceil())}'
            : (route?.sourceLabel ?? 'Estimating...');
        final arrivalClock = route?.estimatedArrival != null
            ? DistanceFormatter.formatEtaClock(route!.estimatedArrival!)
            : '--:--';

        final isPaused = state.journeyStatus == JourneyStatus.paused;
        final isSnoozed = state.journeyStatus == JourneyStatus.snoozed;

        return Scaffold(
          appBar: AppBar(
            title: Text(dest?.name ?? 'Live Tracking'),
            actions: [
              IconButton(
                tooltip: 'Share ETA',
                icon: const Icon(Icons.share_rounded),
                onPressed: dest == null
                    ? null
                    : () {
                        Share.share(
                          'Travelling to ${dest.name}. Remaining: $distLabel. Estimated arrival: $arrivalClock.',
                        );
                      },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Tracking Status Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isPaused
                      ? AppColors.pastelPink.withValues(alpha: 0.5)
                      : AppColors.lavenderContainer,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppColors.lavenderBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isPaused
                          ? Icons.pause_circle_filled_rounded
                          : (isSnoozed ? Icons.snooze_rounded : Icons.gps_fixed_rounded),
                      size: 16,
                      color: isPaused ? AppColors.gpsFair : AppColors.gpsGood,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isPaused
                          ? 'TRACKING PAUSED'
                          : (isSnoozed
                              ? 'SNOOZED (${state.settings.snoozeMinutes}m)'
                              : 'LIVE BACKGROUND GPS ACTIVE'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Prominent Gauge
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      JourneyProgressGauge(
                        progress: state.journeyProgress,
                        distanceLabel: distLabel,
                        etaLabel: etaLabel,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        route?.isExactRoute == true && directMeters != null
                            ? '${route!.sourceLabel} • Straight-line: ${DistanceFormatter.formatMeters(directMeters)}'
                            : (route?.sourceLabel ?? 'Acquiring route...'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2x2 Telemetry Grid
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.1,
                children: [
                  _telemetryTile(
                    'Arrival Time',
                    arrivalClock,
                    Icons.schedule_rounded,
                  ),
                  _telemetryTile(
                    'Wake Radius',
                    DistanceFormatter.formatMeters(
                      state.settings.alarmDistanceMeters.toDouble(),
                    ),
                    Icons.radar_rounded,
                  ),
                  _telemetryTile(
                    'GPS Accuracy',
                    pos != null ? '±${pos.accuracy.round()} m' : '--',
                    Icons.satellite_alt_rounded,
                  ),
                  _telemetryTile(
                    'Speed',
                    pos != null ? '${(pos.speed * 3.6).round()} km/h' : '--',
                    Icons.speed_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Live OpenStreetMap Card
              if (dest != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    height: 200,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: pos != null
                            ? LatLng(pos.latitude, pos.longitude)
                            : LatLng(dest.latitude, dest.longitude),
                        initialZoom: 13,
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
                                color: AppColors.primary,
                                strokeWidth: 4,
                              ),
                            ],
                          ),
                        CircleLayer(
                          circles: [
                            CircleMarker(
                              point: LatLng(dest.latitude, dest.longitude),
                              radius: state.settings.alarmDistanceMeters.toDouble(),
                              useRadiusInMeter: true,
                              color: AppColors.primary.withValues(alpha: 0.18),
                              borderColor: AppColors.primary,
                              borderStrokeWidth: 2,
                            ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            if (pos != null)
                              Marker(
                                point: LatLng(pos.latitude, pos.longitude),
                                width: 20,
                                height: 20,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.gpsGood,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2.5),
                                  ),
                                ),
                              ),
                            Marker(
                              point: LatLng(dest.latitude, dest.longitude),
                              width: 38,
                              height: 38,
                              child: const Icon(
                                Icons.location_pin,
                                color: AppColors.primary,
                                size: 38,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isPaused ? state.resumeJourney : state.pauseJourney,
                      icon: Icon(isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                      label: Text(isPaused ? 'Resume' : 'Pause'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await state.dismissAndCompleteJourney(arrivedSafely: false);
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.stop_circle_outlined, color: AppColors.gpsLost),
                      label: const Text('Stop', style: TextStyle(color: AppColors.gpsLost)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _telemetryTile(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lavenderBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
