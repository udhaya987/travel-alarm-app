import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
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
  GoogleMapController? _mapController;
  Destination? _pendingDest;

  @override
  void initState() {
    super.initState();
    _pendingDest = context.read<AppState>().selectedDestination;
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  void _onTapMap(LatLng latLng) {
    setState(() {
      _pendingDest = Destination(
        id: 'pin_${latLng.latitude.toStringAsFixed(5)}_${latLng.longitude.toStringAsFixed(5)}',
        name: 'Pinned Stop (${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)})',
        subtitle: 'Selected on map',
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
    final markers = <Marker>{
      if (_pendingDest != null)
        Marker(
          markerId: const MarkerId('dest'),
          position: LatLng(_pendingDest!.latitude, _pendingDest!.longitude),
          infoWindow: InfoWindow(title: _pendingDest!.name),
        ),
    };
    final circles = <Circle>{
      if (_pendingDest != null)
        Circle(
          circleId: const CircleId('wake_zone'),
          center: LatLng(_pendingDest!.latitude, _pendingDest!.longitude),
          radius: radiusMeters,
          fillColor: AppColors.primary.withValues(alpha: 0.16),
          strokeColor: AppColors.primary,
          strokeWidth: 2,
        ),
    };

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
      appBar: AppBar(title: const Text('Select on Map')),
      body: Column(
        children: [
          if (AppConstants.googleMapsApiKey.isEmpty)
            Container(
              width: double.infinity,
              color: AppColors.lavenderContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: const Text(
                'Google Maps API key not set in AndroidManifest/dart-define; map tiles may stay blank until configured.',
                style: TextStyle(fontSize: 11, color: AppColors.primaryDark),
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(target: initialTarget, zoom: 14),
                  myLocationEnabled: pos != null,
                  myLocationButtonEnabled: true,
                  markers: markers,
                  circles: circles,
                  onTap: _onTapMap,
                  onMapCreated: (c) => _mapController = c,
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
                      'Tap anywhere on the map to drop your wake-up pin',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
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
