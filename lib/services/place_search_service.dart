import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class PlaceInfo {
  final String name;
  final String? address;
  final String? type;
  final String? imageUrl;
  final String? description;
  final String? wikipediaUrl;
  final Map<String, dynamic>? additionalInfo;
  
  // Extended OSM fields
  final String? email;
  final String? website;
  final String? phone;
  final String? openingHours;
  final String? facebook;
  final String? instagram;
  final String? twitter;
  final String? capacity;
  final String? parking;
  final String? wifi;
  final String? cuisine;
  final List<String>? dietaryOptions;
  final String? rooms;
  final String? beds;
  final String? checkIn;
  final String? checkOut;

  PlaceInfo({
    required this.name,
    this.address,
    this.type,
    this.imageUrl,
    this.description,
    this.wikipediaUrl,
    this.additionalInfo,
    this.email,
    this.website,
    this.phone,
    this.openingHours,
    this.facebook,
    this.instagram,
    this.twitter,
    this.capacity,
    this.parking,
    this.wifi,
    this.cuisine,
    this.dietaryOptions,
    this.rooms,
    this.beds,
    this.checkIn,
    this.checkOut,
  });
}

class PlaceSearchService {
  // Using Nominatim (OpenStreetMap) for reverse geocoding
  static const String _nominatimUrl = 'https://nominatim.openstreetmap.org/reverse';
  
  // Using Overpass API for detailed place information
  static const String _overpassUrl = 'https://overpass-api.de/api/interpreter';
  
  // Using Wikipedia API for descriptions and images
  static const String _wikipediaUrl = 'https://en.wikipedia.org/api/rest_v1/page';

  /// Get place information from coordinates using multiple sources
  static Future<PlaceInfo?> getPlaceInfo(LatLng location) async {
    try {
      // Step 1: Reverse geocoding to get basic info
      final basicInfo = await _getBasicPlaceInfo(location);
      if (basicInfo == null) return null;

      // Step 2: Get detailed info from Overpass API
      final detailedInfo = await _getDetailedPlaceInfo(location);

      // Step 3: Get Wikipedia info and image if available
      String? wikipediaTag = detailedInfo?['wikipedia'] as String?;
      final wikipediaInfo = wikipediaTag != null 
          ? await _getWikipediaInfo(wikipediaTag)
          : null;

      // Combine all information
      return PlaceInfo(
        name: detailedInfo?['name'] as String? ?? basicInfo['name'] as String,
        address: basicInfo['address'] as String?,
        type: detailedInfo?['type'] as String? ?? basicInfo['type'] as String?,
        imageUrl: wikipediaInfo?['image'] as String?,
        description: wikipediaInfo?['description'] as String?,
        wikipediaUrl: wikipediaTag,
        additionalInfo: detailedInfo,
        email: detailedInfo?['email'] as String?,
        website: detailedInfo?['website'] as String?,
        phone: detailedInfo?['phone'] as String?,
        openingHours: detailedInfo?['opening_hours'] as String?,
        facebook: detailedInfo?['facebook'] as String?,
        instagram: detailedInfo?['instagram'] as String?,
        twitter: detailedInfo?['twitter'] as String?,
        capacity: detailedInfo?['capacity'] as String?,
        parking: detailedInfo?['parking'] as String?,
        wifi: detailedInfo?['wifi'] as String?,
        cuisine: detailedInfo?['cuisine'] as String?,
        dietaryOptions: detailedInfo?['dietaryOptions'] != null 
            ? List<String>.from(detailedInfo!['dietaryOptions'] as List)
            : null,
        rooms: detailedInfo?['rooms'] as String?,
        beds: detailedInfo?['beds'] as String?,
        checkIn: detailedInfo?['checkIn'] as String?,
        checkOut: detailedInfo?['checkOut'] as String?,
      );
    } catch (e) {
      print('Error fetching place info: $e');
      return null;
    }
  }

  /// Get basic place information from Nominatim
  static Future<Map<String, dynamic>?> _getBasicPlaceInfo(LatLng location) async {
    try {
      final reverseGeocodeUrl = Uri.parse(
        '$_nominatimUrl?format=json&lat=${location.latitude}&lon=${location.longitude}&addressdetails=1&accept-language=fr',
      );

      final response = await http.get(
        reverseGeocodeUrl,
        headers: {
          'User-Agent': 'TravelTogether/1.0',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        String? name;
        String? address;
        String? type;

        if (data['address'] != null) {
          final addressData = data['address'] as Map<String, dynamic>;
          
          // Try to get a meaningful name
          name = addressData['name'] as String? ??
                 addressData['tourism'] as String? ??
                 addressData['amenity'] as String? ??
                 addressData['shop'] as String? ??
                 addressData['building'] as String? ??
                 addressData['historic'] as String?;
          
          // Build address string
          final addressParts = <String>[];
          if (addressData['road'] != null) {
            addressParts.add(addressData['road']);
          }
          if (addressData['house_number'] != null) {
            addressParts.add(addressData['house_number']);
          }
          if (addressData['city'] != null) {
            addressParts.add(addressData['city']);
          } else if (addressData['town'] != null) {
            addressParts.add(addressData['town']);
          } else if (addressData['village'] != null) {
            addressParts.add(addressData['village']);
          }
          if (addressData['postcode'] != null) {
            addressParts.add(addressData['postcode']);
          }
          
          address = addressParts.isNotEmpty ? addressParts.join(', ') : null;
          
          // Determine type
          if (addressData['tourism'] != null) {
            type = addressData['tourism'];
          } else if (addressData['amenity'] != null) {
            type = addressData['amenity'];
          } else if (addressData['shop'] != null) {
            type = addressData['shop'];
          } else if (addressData['historic'] != null) {
            type = addressData['historic'];
          }
        }

        // Fallback to display_name if no name found
        if (name == null || name.isEmpty) {
          final displayName = data['display_name'] as String?;
          if (displayName != null) {
            name = displayName.split(',').first.trim();
            address = displayName;
          } else {
            name = 'Lieu';
          }
        }

        return {
          'name': name,
          'address': address,
          'type': type,
        };
      }
      
      return null;
    } catch (e) {
      print('Error fetching basic place info: $e');
      return null;
    }
  }

  /// Get detailed place information from Overpass API
  static Future<Map<String, dynamic>?> _getDetailedPlaceInfo(LatLng location) async {
    try {
      // Query Overpass API for nearby places with names
      final query = '''
        [out:json][timeout:10];
        (
          node["name"](around:100,${location.latitude},${location.longitude});
          way["name"](around:100,${location.latitude},${location.longitude});
          relation["name"](around:100,${location.latitude},${location.longitude});
        );
        out body;
      ''';

      final response = await http.post(
        Uri.parse(_overpassUrl),
        body: query,
        headers: {'Content-Type': 'text/plain'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['elements'] != null && (data['elements'] as List).isNotEmpty) {
          // Get the first element (closest match)
          final element = (data['elements'] as List).first as Map<String, dynamic>;
          final tags = element['tags'] as Map<String, dynamic>?;
          
          if (tags != null) {
            final result = <String, dynamic>{};
            
            // Extract useful information
            if (tags['name'] != null) {
              result['name'] = tags['name'];
            }
            if (tags['wikipedia'] != null) {
              result['wikipedia'] = tags['wikipedia'];
            }
            if (tags['wikidata'] != null) {
              result['wikidata'] = tags['wikidata'];
            }
            if (tags['tourism'] != null) {
              result['type'] = tags['tourism'];
            } else if (tags['amenity'] != null) {
              result['type'] = tags['amenity'];
            } else if (tags['historic'] != null) {
              result['type'] = tags['historic'];
            }
            
            // Add other useful tags
            if (tags['description'] != null) {
              result['description'] = tags['description'];
            }
            if (tags['website'] != null) {
              result['website'] = tags['website'];
            }
            if (tags['phone'] != null) {
              result['phone'] = tags['phone'];
            }
            if (tags['opening_hours'] != null) {
              result['opening_hours'] = tags['opening_hours'];
            }
            
            // Extended OSM fields
            if (tags['email'] != null) {
              result['email'] = tags['email'];
            }
            if (tags['contact:email'] != null) {
              result['email'] = tags['contact:email'];
            }
            if (tags['contact:facebook'] != null) {
              result['facebook'] = tags['contact:facebook'];
            }
            if (tags['contact:instagram'] != null) {
              result['instagram'] = tags['contact:instagram'];
            }
            if (tags['contact:twitter'] != null) {
              result['twitter'] = tags['contact:twitter'];
            }
            if (tags['capacity'] != null) {
              result['capacity'] = tags['capacity'];
            }
            if (tags['parking'] != null) {
              result['parking'] = tags['parking'];
            }
            if (tags['internet_access'] != null) {
              result['wifi'] = tags['internet_access'];
            }
            if (tags['wifi'] != null) {
              result['wifi'] = tags['wifi'];
            }
            if (tags['cuisine'] != null) {
              result['cuisine'] = tags['cuisine'];
            }
            // Dietary options
            final dietaryOptions = <String>[];
            if (tags['diet:vegetarian'] == 'yes') {
              dietaryOptions.add('Vegetarian');
            }
            if (tags['diet:vegan'] == 'yes') {
              dietaryOptions.add('Vegan');
            }
            if (tags['diet:gluten_free'] == 'yes') {
              dietaryOptions.add('Gluten-free');
            }
            if (tags['diet:halal'] == 'yes') {
              dietaryOptions.add('Halal');
            }
            if (tags['diet:kosher'] == 'yes') {
              dietaryOptions.add('Kosher');
            }
            if (dietaryOptions.isNotEmpty) {
              result['dietaryOptions'] = dietaryOptions;
            }
            // Hotel-specific
            if (tags['rooms'] != null) {
              result['rooms'] = tags['rooms'];
            }
            if (tags['beds'] != null) {
              result['beds'] = tags['beds'];
            }
            if (tags['checkin'] != null) {
              result['checkIn'] = tags['checkin'];
            }
            if (tags['checkout'] != null) {
              result['checkOut'] = tags['checkout'];
            }
            
            return result;
          }
        }
      }
    } catch (e) {
      print('Error getting detailed place info: $e');
    }
    return null;
  }

  /// Get Wikipedia information including images and descriptions
  static Future<Map<String, dynamic>?> _getWikipediaInfo(String wikipediaTag) async {
    try {
      // Parse Wikipedia tag (format: "en:Article Name" or "fr:Article Name")
      final parts = wikipediaTag.split(':');
      if (parts.length != 2) return null;
      
      final lang = parts[0];
      final article = parts[1].replaceAll(' ', '_');
      
      // Get Wikipedia page summary
      final summaryUrl = Uri.parse('$_wikipediaUrl/summary/$article');
      final summaryResponse = await http.get(summaryUrl);
      
      if (summaryResponse.statusCode == 200) {
        final summaryData = json.decode(summaryResponse.body);
        
        // Get page images
        String? imageUrl;
        try {
          final imagesUrl = Uri.parse('$_wikipediaUrl/media/$article');
          final imagesResponse = await http.get(imagesUrl);
          
          if (imagesResponse.statusCode == 200) {
            final imagesData = json.decode(imagesResponse.body);
            if (imagesData['items'] != null && (imagesData['items'] as List).isNotEmpty) {
              final firstImage = (imagesData['items'] as List).first as Map<String, dynamic>;
              if (firstImage['original'] != null) {
                imageUrl = firstImage['original']['source'] as String?;
              } else if (firstImage['thumbnail'] != null) {
                imageUrl = firstImage['thumbnail']['source'] as String?;
              }
            }
          }
        } catch (e) {
          print('Error getting Wikipedia images: $e');
        }
        
        return {
          'description': summaryData['extract'] as String?,
          'image': imageUrl,
        };
      }
    } catch (e) {
      print('Error getting Wikipedia info: $e');
    }
    return null;
  }

  /// Search for places by name (for future use)
  static Future<List<PlaceInfo>> searchPlaces(String query, {LatLng? nearLocation}) async {
    try {
      String searchUrl;
      if (nearLocation != null) {
        searchUrl = 'https://nominatim.openstreetmap.org/search?format=json&q=$query&lat=${nearLocation.latitude}&lon=${nearLocation.longitude}&limit=10&addressdetails=1&accept-language=fr';
      } else {
        searchUrl = 'https://nominatim.openstreetmap.org/search?format=json&q=$query&limit=10&addressdetails=1&accept-language=fr';
      }

      final response = await http.get(
        Uri.parse(searchUrl),
        headers: {
          'User-Agent': 'TravelTogether/1.0',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        return data.map((item) {
          final address = item['address'] as Map<String, dynamic>?;
          final lat = item['lat'] as String?;
          final lon = item['lon'] as String?;
          
          return PlaceInfo(
            name: item['display_name'] as String? ?? 'Lieu',
            address: item['display_name'] as String?,
            type: address?['type'] as String?,
            // Store coordinates in additionalInfo for now
            additionalInfo: lat != null && lon != null
                ? {
                    'latitude': double.parse(lat),
                    'longitude': double.parse(lon),
                  }
                : null,
          );
        }).toList();
      }
    } catch (e) {
      print('Error searching places: $e');
    }
    
    return [];
  }
}
