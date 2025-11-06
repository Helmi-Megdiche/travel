import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RoutingService {
  // Using OSRM (Open Source Routing Machine) public API
  static const String _baseUrl = 'https://router.project-osrm.org/route/v1/driving';

  /// Get route between two points
  /// Returns a list of LatLng points representing the route
  static Future<List<LatLng>?> getRoute(LatLng start, LatLng end) async {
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
          
          if (geometry != null && geometry['coordinates'] != null) {
            // GeoJSON format: [lon, lat] pairs
            final coordinates = geometry['coordinates'] as List;
            return coordinates.map((coord) {
              return LatLng(coord[1] as double, coord[0] as double);
            }).toList();
          }
        }
      }
      
      return null;
    } catch (e) {
      print('Error fetching route: $e');
      return null;
    }
  }

  /// Get routes for multiple consecutive points
  /// Returns a list of route segments (each segment is a list of LatLng points)
  static Future<List<List<LatLng>>> getRoutesForStops(List<LatLng> stops) async {
    if (stops.length < 2) {
      return [];
    }

    final routes = <List<LatLng>>[];
    
    for (int i = 0; i < stops.length - 1; i++) {
      final route = await getRoute(stops[i], stops[i + 1]);
      if (route != null && route.isNotEmpty) {
        routes.add(route);
      }
    }

    return routes;
  }
}

