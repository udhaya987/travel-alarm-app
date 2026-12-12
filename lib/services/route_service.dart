import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../core/constants/app_constants.dart';
import '../models/destination.dart';
import 'distance_service.dart';

class RouteEstimate {
  const RouteEstimate({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.isExactRoute,
    required this.sourceLabel,
    this.polylinePoints = const [],
  });

  final double distanceMeters;
  final int? durationSeconds;
  final bool isExactRoute;
  final String sourceLabel;
  final List<LatLng> polylinePoints;

  int? get etaMinutes => durationSeconds == null
      ? null
      : (durationSeconds! / 60.0).round().clamp(1, 999);

  DateTime? get estimatedArrival => etaMinutes == null
      ? null
      : DateTime.now().add(Duration(minutes: etaMinutes!));
}

class RouteService {
  RouteService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<Destination>> searchDestinations(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    if (AppConstants.googleMapsApiKey.isNotEmpty) {
      final googleResults = await _searchGooglePlaces(trimmed);
      if (googleResults.isNotEmpty) return googleResults;
    }
    return _searchNominatim(trimmed);
  }

  Future<List<Destination>> _searchGooglePlaces(String query) async {
    try {
      final uri = Uri.https(
        'maps.googleapis.com',
        '/maps/api/place/textsearch/json',
        {
          'query': query,
          'key': AppConstants.googleMapsApiKey,
        },
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const [];
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final results = body['results'] as List<dynamic>? ?? const [];
      return results.take(8).map((item) {
        final map = item as Map<String, dynamic>;
        final loc = (map['geometry'] as Map<String, dynamic>)['location'] as Map<String, dynamic>;
        return Destination(
          id: (map['place_id'] as String?) ?? '${loc['lat']}_${loc['lng']}',
          name: (map['name'] as String?) ?? query,
          subtitle: (map['formatted_address'] as String?) ?? '',
          latitude: (loc['lat'] as num).toDouble(),
          longitude: (loc['lng'] as num).toDouble(),
          category: DestinationCategory.transit,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<Destination>> _searchNominatim(String query) async {
    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        {
          'format': 'json',
          'limit': '8',
          'addressdetails': '1',
          'q': query,
        },
      );
      final res = await _client.get(
        uri,
        headers: {'User-Agent': 'TravelAlarmApp/1.0 (Flutter)'},
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const [];
      final list = jsonDecode(res.body) as List<dynamic>;
      return list.map((item) {
        final map = item as Map<String, dynamic>;
        final display = (map['display_name'] as String?) ?? query;
        final parts = display.split(',');
        final title = parts.first.trim();
        final subtitle = parts.skip(1).take(3).join(', ').trim();
        return Destination(
          id: 'osm_${map['place_id'] ?? display.hashCode}',
          name: title.isEmpty ? query : title,
          subtitle: subtitle,
          latitude: double.parse(map['lat'].toString()),
          longitude: double.parse(map['lon'].toString()),
          category: DestinationCategory.transit,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<RouteEstimate> estimateRoute({
    required double originLat,
    required double originLon,
    required double destLat,
    required double destLon,
    required double recentSpeedMps,
  }) async {
    if (AppConstants.googleMapsApiKey.isNotEmpty) {
      final googleRoute = await _fetchGoogleRoutes(originLat, originLon, destLat, destLon);
      if (googleRoute != null) return googleRoute;
    }

    final osrmRoute = await _fetchOsrmRoute(originLat, originLon, destLat, destLon);
    if (osrmRoute != null) return osrmRoute;

    // Honest approximate fallback based on live observed speed only
    final straightMeters = DistanceService.haversineMeters(originLat, originLon, destLat, destLon);
    final int? approxSeconds = recentSpeedMps >= 1.0
        ? (straightMeters / recentSpeedMps).round()
        : null;

    return RouteEstimate(
      distanceMeters: straightMeters,
      durationSeconds: approxSeconds,
      isExactRoute: false,
      sourceLabel: approxSeconds == null
          ? 'Offline GPS distance (stationary)'
          : 'Approximate ETA from current speed',
      polylinePoints: [
        LatLng(originLat, originLon),
        LatLng(destLat, destLon),
      ],
    );
  }

  Future<RouteEstimate?> _fetchGoogleRoutes(
    double originLat,
    double originLon,
    double destLat,
    double destLon,
  ) async {
    try {
      final uri = Uri.https('routes.googleapis.com', '/directions/v2:computeRoutes');
      final res = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': AppConstants.googleMapsApiKey,
              'X-Goog-FieldMask':
                  'routes.distanceMeters,routes.duration,routes.polyline.encodedPolyline',
            },
            body: jsonEncode({
              'origin': {
                'location': {
                  'latLng': {'latitude': originLat, 'longitude': originLon}
                }
              },
              'destination': {
                'location': {
                  'latLng': {'latitude': destLat, 'longitude': destLon}
                }
              },
              'travelMode': 'DRIVE',
              'routingPreference': 'TRAFFIC_AWARE',
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final routes = body['routes'] as List<dynamic>? ?? const [];
      if (routes.isEmpty) return null;
      final route = routes.first as Map<String, dynamic>;
      final dist = (route['distanceMeters'] as num).toDouble();
      final durRaw = (route['duration'] as String?) ?? '0s';
      final seconds = int.tryParse(durRaw.replaceAll('s', '')) ?? 0;
      final encoded = (route['polyline'] as Map<String, dynamic>?)?['encodedPolyline'] as String?;
      return RouteEstimate(
        distanceMeters: dist,
        durationSeconds: seconds,
        isExactRoute: true,
        sourceLabel: 'Google Routes (Traffic-Aware)',
        polylinePoints: encoded != null ? _decodePolyline(encoded) : const [],
      );
    } catch (_) {
      return null;
    }
  }

  Future<RouteEstimate?> _fetchOsrmRoute(
    double originLat,
    double originLon,
    double destLat,
    double destLon,
  ) async {
    try {
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/$originLon,$originLat;$destLon,$destLat?overview=full&geometries=geojson',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final routes = body['routes'] as List<dynamic>? ?? const [];
      if (routes.isEmpty) return null;
      final route = routes.first as Map<String, dynamic>;
      final dist = (route['distance'] as num).toDouble();
      final dur = (route['duration'] as num).round();
      final coords = ((route['geometry'] as Map<String, dynamic>)['coordinates'] as List<dynamic>)
          .map((c) {
        final pair = c as List<dynamic>;
        return LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble());
      }).toList();

      return RouteEstimate(
        distanceMeters: dist,
        durationSeconds: dur,
        isExactRoute: true,
        sourceLabel: 'Road Route Estimate',
        polylinePoints: coords,
      );
    } catch (_) {
      return null;
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }
}
