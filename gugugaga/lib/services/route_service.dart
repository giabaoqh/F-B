import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../constants.dart';

class RouteResult {
  final List<LatLng> points;
  final double distanceKm;
  final double durationMin;
  final bool isEstimate;

  const RouteResult({
    required this.points,
    this.distanceKm = 0,
    this.durationMin = 0,
    this.isEstimate = false,
  });

  bool get isEmpty => points.isEmpty;
  bool get isNotEmpty => points.isNotEmpty;
}

class RouteService {
  static const Distance _distance = Distance();

  RouteResult? _cachedRoute;
  LatLng? _cachedStart;
  LatLng? _cachedEnd;
  DateTime? _cachedAt;

  /// Tìm tuyến đường thực tế (ưu tiên Mapbox Driving → fallback OSRM → fallback đường thẳng).
  /// Luôn trả về [RouteResult] có `points` và `distanceKm` để giao diện luôn vẽ được đường và số km.
  Future<RouteResult> getRoute(LatLng start, LatLng end) async {
    if (_cachedRoute != null &&
        _cachedStart != null &&
        _cachedEnd != null &&
        _cachedAt != null) {
      final startDiff = _distance.as(LengthUnit.Meter, start, _cachedStart!);
      final endDiff = _distance.as(LengthUnit.Meter, end, _cachedEnd!);
      final age = DateTime.now().difference(_cachedAt!).inSeconds;
      if (startDiff < 20 && endDiff < 20 && age < 25) {
        return _cachedRoute!;
      }
    }

    RouteResult result = await _getRouteFromMapbox(start, end);
    if (result.isEmpty) {
      result = await _getRouteFromOSRM(
        'https://router.project-osrm.org/route/v1/driving',
        start,
        end,
      );
    }
    if (result.isEmpty) {
      result = await _getRouteFromOSRM(
        'https://routing.openstreetmap.de/routed-car/route/v1/driving',
        start,
        end,
      );
    }

    if (result.isEmpty) {
      // Fallback cuối: đường nối thẳng + ước lượng tốc độ trung bình nội đô ~25 km/h
      final km = _distance.as(LengthUnit.Meter, start, end) / 1000.0;
      result = RouteResult(
        points: [start, end],
        distanceKm: km,
        durationMin: (km / 25.0) * 60.0,
        isEstimate: true,
      );
    } else {
      _cachedRoute = result;
      _cachedStart = start;
      _cachedEnd = end;
      _cachedAt = DateTime.now();
    }

    return result;
  }

  Future<RouteResult> _getRouteFromMapbox(LatLng start, LatLng end) async {
    final token = AppConstants.mapboxAccessToken;
    if (token.isEmpty) return const RouteResult(points: []);

    final url = 'https://api.mapbox.com/directions/v5/mapbox/driving/'
        '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
        '?geometries=geojson&overview=full&access_token=$token';
    return _parseDirectionsResponse(url);
  }

  Future<RouteResult> _getRouteFromOSRM(
    String baseUrl,
    LatLng start,
    LatLng end,
  ) async {
    final url = '$baseUrl/'
        '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
        '?overview=full&geometries=geojson';
    return _parseDirectionsResponse(url);
  }

  Future<RouteResult> _parseDirectionsResponse(String url) async {
    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return const RouteResult(points: []);

      final data = json.decode(response.body);
      final routes = data['routes'] as List?;
      if (routes == null || routes.isEmpty) return const RouteResult(points: []);

      final route = routes[0];
      final coords = route['geometry']['coordinates'] as List;
      final points = coords
          .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList();
      final distanceM = ((route['distance'] ?? 0) as num).toDouble();
      final durationS = ((route['duration'] ?? 0) as num).toDouble();

      return RouteResult(
        points: points,
        distanceKm: distanceM / 1000.0,
        durationMin: durationS / 60.0,
      );
    } catch (_) {
      return const RouteResult(points: []);
    }
  }
}
