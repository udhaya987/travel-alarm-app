import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../core/constants/app_constants.dart';
import '../models/alarm_settings.dart';
import '../models/destination.dart';
import 'distance_service.dart';

class RouteEstimate {
  const RouteEstimate({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.isExactRoute,
    required this.sourceLabel,
    this.polylinePoints = const [],
    this.primaryInstruction,
    this.nextInstruction,
    this.maneuverType,
    this.maneuverModifier,
    this.fetchedAt,
  });

  final double distanceMeters;
  final int? durationSeconds;
  final bool isExactRoute;
  final String sourceLabel;
  final List<LatLng> polylinePoints;
  final String? primaryInstruction;
  final String? nextInstruction;
  final String? maneuverType;
  final String? maneuverModifier;
  final DateTime? fetchedAt;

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

    // Query both free OpenStreetMap geocoders (Photon + Nominatim) scoped to India
    final results = await Future.wait([
      _searchPhotonIndia(trimmed),
      _searchNominatimIndia(trimmed),
    ]);

    final merged = <Destination>[];
    final seenCoords = <String>{};
    for (final list in results) {
      for (final d in list) {
        final key = '${d.latitude.toStringAsFixed(3)}_${d.longitude.toStringAsFixed(3)}';
        if (seenCoords.add(key)) {
          merged.add(d);
        }
      }
    }
    return merged.take(15).toList();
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

  Future<List<Destination>> _searchPhotonIndia(String query) async {
    try {
      final uri = Uri.https(
        'photon.komoot.io',
        '/api',
        {
          'q': query,
          'limit': '12',
          'lang': 'en',
          'bbox': '68.1,6.5,97.4,35.7',
        },
      );
      final res = await _client.get(
        uri,
        headers: {'User-Agent': 'TravelAlarmApp/1.0 (Flutter)'},
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const [];
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final features = body['features'] as List<dynamic>? ?? const [];
      return features.map((item) {
        final f = item as Map<String, dynamic>;
        final props = (f['properties'] as Map<String, dynamic>?) ?? const {};
        final coords = ((f['geometry'] as Map<String, dynamic>)['coordinates'] as List<dynamic>);
        final lon = (coords[0] as num).toDouble();
        final lat = (coords[1] as num).toDouble();
        final name = (props['name'] as String?)?.trim();
        final subParts = <String>[
          if ((props['locality'] as String?)?.trim().isNotEmpty == true)
            (props['locality'] as String).trim(),
          if ((props['city'] as String?)?.trim().isNotEmpty == true)
            (props['city'] as String).trim(),
          if ((props['district'] as String?)?.trim().isNotEmpty == true)
            (props['district'] as String).trim(),
          if ((props['state'] as String?)?.trim().isNotEmpty == true)
            (props['state'] as String).trim(),
        ];
        final title = (name != null && name.isNotEmpty)
            ? name
            : (subParts.isNotEmpty ? subParts.first : query);
        final subtitle = subParts.where((p) => p != title).take(3).join(', ');
        return Destination(
          id: 'photon_${props['osm_id'] ?? '${lat}_$lon'}',
          name: title,
          subtitle: subtitle.isEmpty ? 'India' : subtitle,
          latitude: lat,
          longitude: lon,
          category: DestinationCategory.transit,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<Destination>> _searchNominatimIndia(String query) async {
    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        {
          'format': 'json',
          'limit': '12',
          'addressdetails': '1',
          'countrycodes': 'in',
          'accept-language': 'en',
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

  Future<Destination?> reverseGeocode(double lat, double lon) async {
    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/reverse',
        {
          'format': 'json',
          'lat': lat.toString(),
          'lon': lon.toString(),
          'zoom': '16',
          'addressdetails': '1',
          'accept-language': 'en',
        },
      );
      final res = await _client.get(
        uri,
        headers: {'User-Agent': 'TravelAlarmApp/1.0 (Flutter)'},
      ).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      final display = (map['display_name'] as String?) ?? '';
      if (display.isEmpty) return null;
      final parts = display.split(',');
      final title = parts.first.trim();
      final subtitle = parts.skip(1).take(3).join(', ').trim();
      return Destination(
        id: 'pin_${lat.toStringAsFixed(5)}_${lon.toStringAsFixed(5)}',
        name: title.isEmpty
            ? 'Pinned Stop (${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)})'
            : title,
        subtitle: subtitle.isEmpty ? 'Selected on OpenStreetMap' : subtitle,
        latitude: lat,
        longitude: lon,
        category: DestinationCategory.custom,
      );
    } catch (_) {
      return null;
    }
  }

  Future<RouteEstimate> estimateRoute({
    required double originLat,
    required double originLon,
    required double destLat,
    required double destLon,
    required double recentSpeedMps,
    TravelTransportMode transportMode = TravelTransportMode.bus,
  }) async {
    if (AppConstants.googleMapsApiKey.isNotEmpty) {
      final googleRoute = await _fetchGoogleRoutes(
        originLat,
        originLon,
        destLat,
        destLon,
        transportMode: transportMode,
      );
      if (googleRoute != null) return googleRoute;
    }

    final osrmRoute = await _fetchOsrmRoute(
      originLat,
      originLon,
      destLat,
      destLon,
      transportMode: transportMode,
    );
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
    double destLon, {
    TravelTransportMode transportMode = TravelTransportMode.bus,
  }) async {
    try {
      final uri = Uri.https('routes.googleapis.com', '/directions/v2:computeRoutes');
      final gMode = transportMode.googleTravelMode;
      final bodyMap = <String, dynamic>{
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
        'travelMode': gMode,
      };
      if (gMode == 'DRIVE' || gMode == 'TWO_WHEELER') {
        bodyMap['routingPreference'] = 'TRAFFIC_AWARE';
      }
      final res = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': AppConstants.googleMapsApiKey,
              'X-Goog-FieldMask':
                  'routes.distanceMeters,routes.duration,routes.polyline.encodedPolyline,routes.legs.steps.navigationInstruction,routes.legs.steps.distanceMeters',
            },
            body: jsonEncode(bodyMap),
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
      String? primaryInstr;
      String? nextInstr;
      String? mType;
      String? mMod;
      final legs = route['legs'] as List<dynamic>? ?? const [];
      if (legs.isNotEmpty) {
        final steps = (legs.first as Map<String, dynamic>)['steps'] as List<dynamic>? ?? const [];
        if (steps.isNotEmpty) {
          final nav0 = (steps[0] as Map<String, dynamic>)['navigationInstruction']
                  as Map<String, dynamic>? ??
              const {};
          primaryInstr = (nav0['instructions'] as String?)?.trim();
          final man0 = (nav0['maneuver'] as String?) ?? '';
          mType = man0.toLowerCase();
          mMod = man0.toLowerCase();
          if (steps.length > 1) {
            final nav1 = (steps[1] as Map<String, dynamic>)['navigationInstruction']
                    as Map<String, dynamic>? ??
                const {};
            nextInstr = (nav1['instructions'] as String?)?.trim();
          }
        }
      }
      return RouteEstimate(
        distanceMeters: dist,
        durationSeconds: seconds,
        isExactRoute: true,
        sourceLabel: 'Google Routes (Live Traffic)',
        polylinePoints: encoded != null ? _decodePolyline(encoded) : const [],
        primaryInstruction: (primaryInstr?.isNotEmpty == true) ? primaryInstr : null,
        nextInstruction: (nextInstr?.isNotEmpty == true) ? nextInstr : null,
        maneuverType: mType,
        maneuverModifier: mMod,
        fetchedAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<RouteEstimate?> _fetchOsrmRoute(
    double originLat,
    double originLon,
    double destLat,
    double destLon, {
    TravelTransportMode transportMode = TravelTransportMode.bus,
  }) async {
    try {
      final profile = transportMode.osrmProfile;
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/$profile/$originLon,$originLat;$destLon,$destLat?overview=full&geometries=geojson&steps=true',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final routes = body['routes'] as List<dynamic>? ?? const [];
      if (routes.isEmpty) return null;
      final route = routes.first as Map<String, dynamic>;
      final dist = (route['distance'] as num).toDouble();
      final rawDur = (route['duration'] as num).toDouble();
      final adjustedDur = (rawDur * transportMode.osrmTrafficFactor).round();
      final coords = ((route['geometry'] as Map<String, dynamic>)['coordinates'] as List<dynamic>)
          .map((c) {
        final pair = c as List<dynamic>;
        return LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble());
      }).toList();

      String? primaryInstr;
      String? nextInstr;
      String? mType;
      String? mMod;
      final legs = route['legs'] as List<dynamic>? ?? const [];
      if (legs.isNotEmpty) {
        final steps = (legs.first as Map<String, dynamic>)['steps'] as List<dynamic>? ?? const [];
        if (steps.isNotEmpty) {
          final s0 = steps[0] as Map<String, dynamic>;
          final man0 = s0['maneuver'] as Map<String, dynamic>? ?? const {};
          mType = man0['type'] as String?;
          mMod = man0['modifier'] as String?;
          primaryInstr = _formatOsrmStep(s0);
          if (steps.length > 1) {
            nextInstr = _formatOsrmStep(steps[1] as Map<String, dynamic>);
          }
        }
      }

      return RouteEstimate(
        distanceMeters: dist,
        durationSeconds: adjustedDur,
        isExactRoute: true,
        sourceLabel: 'Estimated Route (${transportMode.label})',
        polylinePoints: coords,
        primaryInstruction: primaryInstr,
        nextInstruction: nextInstr,
        maneuverType: mType,
        maneuverModifier: mMod,
        fetchedAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  String? _formatOsrmStep(Map<String, dynamic> step) {
    final man = step['maneuver'] as Map<String, dynamic>? ?? const {};
    final type = (man['type'] as String?) ?? '';
    final mod = (man['modifier'] as String?) ?? '';
    final road = (step['name'] as String?)?.trim() ?? '';

    String action;
    switch (type) {
      case 'depart':
        action = road.isNotEmpty ? 'Head toward $road' : 'Head along route';
      case 'arrive':
        action = 'Arrive at destination';
      case 'roundabout':
      case 'rotary':
        action = road.isNotEmpty ? 'At roundabout, take $road' : 'Enter roundabout';
      case 'turn':
      case 'end of road':
      case 'fork':
      case 'merge':
      case 'on ramp':
      case 'off ramp':
        final dir = mod.isNotEmpty ? mod : 'ahead';
        action = road.isNotEmpty ? 'Turn $dir onto $road' : 'Turn $dir';
      default:
        action = road.isNotEmpty ? 'Continue on $road' : 'Continue straight';
    }
    return action;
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
