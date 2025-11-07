import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Route information including geometry, duration, and distance
class RouteInfo {
  final List<LatLng> points;
  final Duration duration; // Travel time in seconds
  final double distance; // Distance in meters

  RouteInfo({
    required this.points,
    required this.duration,
    required this.distance,
  });

  String get formattedDuration {
    if (duration.inHours > 0) {
      final hours = duration.inHours;
      final minutes = duration.inMinutes % 60;
      if (minutes > 0) {
        return '${hours}h ${minutes}min';
      }
      return '${hours}h';
    }
    return '${duration.inMinutes}min';
  }

  String get formattedDistance {
    if (distance >= 1000) {
      return '${(distance / 1000).toStringAsFixed(1)} km';
    }
    return '${distance.toStringAsFixed(0)} m';
  }
}

class RoutingService {
  // Using OSRM (Open Source Routing Machine) public API
  static const String _baseUrl = 'https://router.project-osrm.org/route/v1/driving';

  /// Get route between two points with duration and distance
  /// Returns RouteInfo with points, duration, and distance
  static Future<RouteInfo?> getRouteInfo(LatLng start, LatLng end) async {
    try {
      // OSRM API format: /route/v1/{profile}/{coordinates}?overview=full&geometries=geojson
      // Coordinates format: lon1,lat1;lon2,lat2
      final url = Uri.parse(
        '$_baseUrl/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['code'] == 'Ok' && data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry'];
          
          // Extract duration and distance
          final durationSeconds = route['duration'] as double? ?? 0.0;
          final distanceMeters = route['distance'] as double? ?? 0.0;
          
          if (geometry != null && geometry['coordinates'] != null) {
            // GeoJSON format: [lon, lat] pairs
            final coordinates = geometry['coordinates'] as List;
            final points = coordinates.map((coord) {
              return LatLng(coord[1] as double, coord[0] as double);
            }).toList();
            
            return RouteInfo(
              points: points,
              duration: Duration(seconds: durationSeconds.toInt()),
              distance: distanceMeters,
            );
          }
        }
      }
      
      return null;
    } catch (e) {
      print('Error fetching route: $e');
      return null;
    }
  }

  /// Get route between two points (backward compatibility)
  /// Returns a list of LatLng points representing the route
  static Future<List<LatLng>?> getRoute(LatLng start, LatLng end) async {
    final routeInfo = await getRouteInfo(start, end);
    return routeInfo?.points;
  }

  /// Get routes for multiple consecutive points with duration and distance
  /// Returns a list of RouteInfo objects
  static Future<List<RouteInfo>> getRoutesInfoForStops(List<LatLng> stops) async {
    if (stops.length < 2) {
      return [];
    }

    final routes = <RouteInfo>[];
    
    for (int i = 0; i < stops.length - 1; i++) {
      final routeInfo = await getRouteInfo(stops[i], stops[i + 1]);
      if (routeInfo != null && routeInfo.points.isNotEmpty) {
        routes.add(routeInfo);
      }
    }

    return routes;
  }

  /// Get routes for multiple consecutive points (backward compatibility)
  /// Returns a list of route segments (each segment is a list of LatLng points)
  static Future<List<List<LatLng>>> getRoutesForStops(List<LatLng> stops) async {
    final routesInfo = await getRoutesInfoForStops(stops);
    return routesInfo.map((info) => info.points).toList();
  }
}

