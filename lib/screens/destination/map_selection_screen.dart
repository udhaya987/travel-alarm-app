import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../models/destination.dart';
import '../../services/distance_service.dart';
import '../../services/route_service.dart';
import '../../state/app_state.dart';
import '../../widgets/custom_buttons.dart';

class MapSelectionScreen extends StatefulWidget {
  const MapSelectionScreen({
    super.key,
    this.returnSelectionOnly = false,
  });

  final bool returnSelectionOnly;

  @override
  State<MapSelectionScreen> createState() => _MapSelectionScreenState();
}

class _MapSelectionScreenState extends State<MapSelectionScreen> {
  final MapController _mapController = MapController();
  final RouteService _routeService = RouteService();
  Destination? _pendingDest;
  RouteEstimate? _previewRoute;

  @override
  void initState() {
    super.initState();
    if (!widget.returnSelectionOnly) {
      _pendingDest = context.read<AppState>().selectedDestination;
      _previewRoute = context.read<AppState>().routeEstimate;
      if (_pendingDest != null && _previewRoute == null) {
        _fetchPreviewRoute(_pendingDest!);
      }
    }
  }

  Future<void> _fetchPreviewRoute(Destination dest) async {
    final appState = context.read<AppState>();
    final pos = appState.currentPosition;
    if (pos == null) return;
    final est = await _routeService.estimateRoute(
      originLat: pos.latitude,
      originLon: pos.longitude,
      destLat: dest.latitude,
      destLon: dest.longitude,
      recentSpeedMps: pos.speed,
      transportMode: appState.settings.transportModeEnum,
    );
    if (mounted && _pendingDest?.id == dest.id) {
      setState(() => _previewRoute = est);
    }
  }

  Future<void> _onTapMap(LatLng latLng) async {
    final initialDest = Destination(
      id: 'pin_${latLng.latitude.toStringAsFixed(5)}_${latLng.longitude.toStringAsFixed(5)}',
      name: 'Pinned Stop (${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)})',
      subtitle: 'Locating place name on OpenStreetMap...',
      latitude: latLng.latitude,
      longitude: latLng.longitude,
      category: DestinationCategory.custom,
    );
    setState(() {
      _pendingDest = initialDest;
      _previewRoute = null;
    });
    _fetchPreviewRoute(initialDest);

    final resolved = await _routeService.reverseGeocode(latLng.latitude, latLng.longitude);
    if (mounted && resolved != null && _pendingDest?.id == initialDest.id) {
      setState(() => _pendingDest = resolved);
    }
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
                    if (_previewRoute != null && _previewRoute!.polylinePoints.isNotEmpty)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: _previewRoute!.polylinePoints,
                            color: AppColors.primary,
                            strokeWidth: 4,
                          ),
                        ],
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
                            child: Icon(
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
                  _previewRoute != null
                      ? 'Road: ${DistanceFormatter.formatMeters(_previewRoute!.distanceMeters)}'
                        '${previewDistance != null ? ' (Direct: ${DistanceFormatter.formatMeters(previewDistance)})' : ''}'
                        ' • Wake: ${DistanceFormatter.formatMeters(radiusMeters)}'
                      : (previewDistance != null
                          ? 'Direct Distance: ${DistanceFormatter.formatMeters(previewDistance)} • Wake: ${DistanceFormatter.formatMeters(radiusMeters)}'
                          : 'Wake radius: ${DistanceFormatter.formatMeters(radiusMeters)}'),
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
                        icon: Icon(Icons.favorite_border_rounded, color: AppColors.primary),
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
                                if (widget.returnSelectionOnly) {
                                  Navigator.of(context).pop(_pendingDest);
                                  return;
                                }
                                state.selectDestination(_pendingDest!);
                                Navigator.of(context).pop(true);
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
