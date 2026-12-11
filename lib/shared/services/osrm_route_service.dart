import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Parsed driving route polyline, distance, and ETA returned by [OsrmRouteService].
class OsrmRouteResult {
  const OsrmRouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
    required this.isFallbackStraightLine,
  });

  final List<LatLng> points;
  final double distanceKm;
  final int durationMinutes;
  final bool isFallbackStraightLine;
}

/// Fetches driving route geometry and ETA from the public OSRM API with deterministic fallback.
class OsrmRouteService {
  const OsrmRouteService._();

  static const Duration _requestTimeout = Duration(seconds: 5);
  static const Distance _haversine = Distance();

  /// Queries OSRM driving route between [origin] and [destination].
  ///
  /// Falls back to a straight-line Haversine route if the request fails, times out,
  /// or returns an invalid payload.
  static Future<OsrmRouteResult> fetchRoute({
    required LatLng origin,
    required LatLng destination,
    http.Client? client,
  }) async {
    final uri = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${origin.longitude},${origin.latitude};'
      '${destination.longitude},${destination.latitude}'
      '?overview=full&geometries=geojson',
    );

    final http.Client? ownedClient = client == null ? http.Client() : null;
    final activeClient = client ?? ownedClient!;

    try {
      final response = await activeClient.get(uri).timeout(_requestTimeout);
      if (response.statusCode != 200) {
        return fallbackRoute(origin: origin, destination: destination);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return fallbackRoute(origin: origin, destination: destination);
      }
      if (decoded['code']?.toString() != 'Ok') {
        return fallbackRoute(origin: origin, destination: destination);
      }

      final routes = decoded['routes'];
      if (routes is! List || routes.isEmpty || routes.first is! Map) {
        return fallbackRoute(origin: origin, destination: destination);
      }

      final primary = Map<String, dynamic>.from(routes.first as Map);
      final geometry = primary['geometry'];
      if (geometry is! Map) {
        return fallbackRoute(origin: origin, destination: destination);
      }

      final coordinates = geometry['coordinates'];
      if (coordinates is! List || coordinates.length < 2) {
        return fallbackRoute(origin: origin, destination: destination);
      }

      final points = <LatLng>[];
      for (final coord in coordinates) {
        if (coord is List && coord.length >= 2) {
          final lng = (coord[0] as num?)?.toDouble();
          final lat = (coord[1] as num?)?.toDouble();
          if (lat != null &&
              lng != null &&
              lat.isFinite &&
              lng.isFinite &&
              lat >= -90 &&
              lat <= 90 &&
              lng >= -180 &&
              lng <= 180) {
            points.add(LatLng(lat, lng));
          }
        }
      }

      if (points.length < 2) {
        return fallbackRoute(origin: origin, destination: destination);
      }

      final distanceMeters = (primary['distance'] as num?)?.toDouble();
      final durationSeconds = (primary['duration'] as num?)?.toDouble();

      final distanceKm = distanceMeters != null && distanceMeters >= 0
          ? distanceMeters / 1000.0
          : _haversine.as(LengthUnit.Meter, origin, destination) / 1000.0;
      final durationMinutes = durationSeconds != null && durationSeconds >= 0
          ? math.max(1, (durationSeconds / 60.0).ceil())
          : math.max(1, (distanceKm / 25.0 * 60).round());

      return OsrmRouteResult(
        points: List<LatLng>.unmodifiable(points),
        distanceKm: distanceKm,
        durationMinutes: durationMinutes,
        isFallbackStraightLine: false,
      );
    } catch (_) {
      return fallbackRoute(origin: origin, destination: destination);
    } finally {
      ownedClient?.close();
    }
  }

  /// Deterministic 2-point straight-line Haversine route used when OSRM is unavailable.
  static OsrmRouteResult fallbackRoute({
    required LatLng origin,
    required LatLng destination,
  }) {
    final meters = _haversine.as(LengthUnit.Meter, origin, destination);
    final distanceKm = meters / 1000.0;
    final durationMinutes = math.max(1, (distanceKm / 25.0 * 60).round());

    return OsrmRouteResult(
      points: List<LatLng>.unmodifiable(<LatLng>[origin, destination]),
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      isFallbackStraightLine: true,
    );
  }
}
