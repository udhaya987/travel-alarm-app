import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../models/destination.dart';
import '../../services/distance_service.dart';
import '../../state/app_state.dart';
import '../../widgets/custom_buttons.dart';

class MapSelectionScreen extends StatefulWidget {
  const MapSelectionScreen({super.key});

  @override
  State<MapSelectionScreen> createState() => _MapSelectionScreenState();
}

class _MapSelectionScreenState extends State<MapSelectionScreen> {
  final MapController _mapController = MapController();
  Destination? _pendingDest;

  @override
  void initState() {
    super.initState();
    _pendingDest = context.read<AppState>().selectedDestination;
  }

  void _onTapMap(LatLng latLng) {
    setState(() {
      _pendingDest = Destination(
        id: 'pin_${latLng.latitude.toStringAsFixed(5)}_${latLng.longitude.toStringAsFixed(5)}',
        name: 'Pinned Stop (${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)})',
        subtitle: 'Selected on OpenStreetMap',
        latitude: latLng.latitude,
        longitude: latLng.longitude,
        category: DestinationCategory.custom,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pos = state.currentPosition;
    final initialTarget = _pendingDest != null
        ? LatLng(_pendingDest!.latitude, _pendingDest!.longitude)
        : (pos != null ? LatLng(pos.latitude, pos.longitude) : const LatLng(13.0827, 80.2707));

    final radiusMeters = state.settings.alarmDistanceMeters.toDouble();

    double? previewDistance;
    if (pos != null && _pendingDest != null) {
      previewDistance = DistanceService.haversineMeters(
        pos.latitude,
        pos.longitude,
        _pendingDest!.latitude,
        _pendingDest!.longitude,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Select on OpenStreetMap')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: initialTarget,
                    initialZoom: 14,
                    onTap: (_, latLng) => _onTapMap(latLng),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.travelalarm.travel_alarm_app',
                    ),
                    if (_pendingDest != null)
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: LatLng(_pendingDest!.latitude, _pendingDest!.longitude),
                            radius: radiusMeters,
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
                            width: 24,
                            height: 24,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.gpsGood,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                              ),
                            ),
                          ),
                        if (_pendingDest != null)
                          Marker(
                            point: LatLng(_pendingDest!.latitude, _pendingDest!.longitude),
                            width: 42,
                            height: 42,
                            child: const Icon(
                              Icons.location_pin,
                              color: AppColors.primary,
                              size: 42,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.lavenderBorder),
                    ),
                    child: const Text(
                      'Tap anywhere on OpenStreetMap to drop your wake-up pin',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                if (pos != null)
                  Positioned(
                    bottom: 14,
                    right: 14,
                    child: FloatingActionButton.small(
                      heroTag: 'center_osm_me',
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.primary,
                      onPressed: () {
                        _mapController.move(LatLng(pos.latitude, pos.longitude), 15);
                      },
                      child: const Icon(Icons.my_location_rounded),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.lavenderBorder)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _pendingDest?.name ?? 'No destination pinned yet',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  previewDistance != null
                      ? 'Distance: ${DistanceFormatter.formatMeters(previewDistance)} • Wake radius: ${DistanceFormatter.formatMeters(radiusMeters)}'
                      : 'Wake radius: ${DistanceFormatter.formatMeters(radiusMeters)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (_pendingDest != null) ...[
                      IconButton.outlined(
                        tooltip: 'Save to Favourites',
                        onPressed: () async {
                          await state.saveDestination(_pendingDest!.copyWith(isFavourite: true));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Saved to favourites!')),
                          );
                        },
                        icon: const Icon(Icons.favorite_border_rounded, color: AppColors.primary),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: PrimaryPillButton(
                        label: 'Confirm Destination',
                        icon: Icons.check_rounded,
                        onPressed: _pendingDest == null
                            ? null
                            : () {
                                state.selectDestination(_pendingDest!);
                                Navigator.of(context).pop();
                              },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
