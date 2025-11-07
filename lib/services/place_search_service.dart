import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/place_details.dart';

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
  static const String _nominatimUrl =
      'https://nominatim.openstreetmap.org/reverse';
  static const String _nominatimSearchUrl =
      'https://nominatim.openstreetmap.org/search';

  // Using Overpass API for detailed place information
  static const String _overpassUrl = 'https://overpass-api.de/api/interpreter';

  // Using Wikipedia API for descriptions and images
  static const String _wikipediaUrl =
      'https://en.wikipedia.org/api/rest_v1/page';

  // Category keywords mapping - easily configurable
  // Supports both single words and phrases
  static const Map<String, List<String>> CATEGORY_KEYWORDS = {
    'restaurant': [
      'restaurant',
      'resto',
      'food',
      'dining',
      'eat',
      'meal',
      'bistro',
      'restaurant near',
      'food place',
      'dining place',
      'where to eat',
    ],
    'cafe': [
      'cafe',
      'coffee',
      'café',
      'espresso',
      'latte',
      'cappuccino',
      'coffeeshop',
      'coffee shop',
      'coffeehouse',
      'coffee house',
      'café shop',
      'coffee place',
      'coffee bar',
      'coffee near',
    ],
    'hotel': [
      'hotel',
      'lodging',
      'accommodation',
      'stay',
      'hostel',
      'motel',
      'hotel near',
      'where to stay',
      'accommodation near',
      'lodging near',
    ],
    'bar': [
      'bar',
      'pub',
      'nightclub',
      'club',
      'cocktail',
      'drinks',
      'bar near',
      'pub near',
      'nightclub near',
    ],
    'shop': [
      'shop',
      'store',
      'mall',
      'market',
      'boutique',
      'supermarket',
      'shopping',
      'shopping mall',
      'shopping center',
    ],
    'gas': [
      'gas',
      'fuel',
      'petrol',
      'station',
      'gasoline',
      'gas station',
      'fuel station',
      'petrol station',
      'gas pump',
    ],
    'pharmacy': [
      'pharmacy',
      'drugstore',
      'pharmacie',
      'apotheke',
      'pharmacy near',
    ],
    'bank': [
      'bank',
      'atm',
      'banque',
      'credit',
      'union',
      'bank near',
      'atm near',
    ],
    'medical': [
      'hospital',
      'clinic',
      'medical',
      'doctor',
      'health',
      'urgent',
      'hospital near',
      'clinic near',
      'doctor near',
      'medical center',
    ],
  };

  // Category to OSM tags mapping
  static const Map<String, Map<String, List<String>>> CATEGORY_TO_OSM_TAGS = {
    'restaurant': {
      'amenity': ['restaurant', 'fast_food', 'food_court', 'cafe'],
    },
    'cafe': {
      'amenity': ['cafe', 'coffee_shop'],
    },
    'hotel': {
      'tourism': ['hotel', 'hostel', 'motel', 'guest_house'],
    },
    'bar': {
      'amenity': ['bar', 'pub', 'nightclub'],
    },
    'shop': {
      'shop': ['*'],
    },
    'gas': {
      'amenity': ['fuel'],
    },
    'pharmacy': {
      'amenity': ['pharmacy'],
    },
    'bank': {
      'amenity': ['bank', 'atm'],
    },
    'medical': {
      'amenity': ['hospital', 'clinic', 'doctors'],
    },
  };

  // Relevance scoring weights
  static const double DISTANCE_WEIGHT = 0.6;
  static const double METADATA_BONUS = 0.3;
  static const double POPULARITY_BONUS = 0.1;

  // Cache for place details
  static final Map<String, PlaceDetails> _placeDetailsCache = {};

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
      final wikipediaInfo =
          wikipediaTag != null ? await _getWikipediaInfo(wikipediaTag) : null;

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
  static Future<Map<String, dynamic>?> _getBasicPlaceInfo(
      LatLng location) async {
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
  static Future<Map<String, dynamic>?> _getDetailedPlaceInfo(
      LatLng location) async {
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
          final element =
              (data['elements'] as List).first as Map<String, dynamic>;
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
  static Future<Map<String, dynamic>?> _getWikipediaInfo(
      String wikipediaTag) async {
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
            if (imagesData['items'] != null &&
                (imagesData['items'] as List).isNotEmpty) {
              final firstImage =
                  (imagesData['items'] as List).first as Map<String, dynamic>;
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

  /// Get user's country from their location (public method for caching)
  static Future<String?> getUserCountry(LatLng location) async {
    return _getUserCountry(location);
  }

  /// Get user's country from their location
  static Future<String?> _getUserCountry(LatLng location) async {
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
        if (data['address'] != null) {
          final addressData = data['address'] as Map<String, dynamic>;
          final country = addressData['country'] as String?;
          return country;
        }
      }
    } catch (e) {
      print('Error getting user country: $e');
    }
    return null;
  }

  /// Detect category from query using configurable keyword mapping (public for UI)
  static String? detectCategory(String query) {
    return _detectCategory(query);
  }

  /// Detect category from query using configurable keyword mapping
  /// Handles both single words and phrases
  static String? _detectCategory(String query) {
    final lowerQuery = query.toLowerCase().trim();

    // Remove common stop words and location words that might interfere
    final cleanedQuery = lowerQuery
        .replaceAll(RegExp(r'\b(near|in|at|the|a|an|me|my|here|there)\b'), '')
        .trim();

    // Try exact phrase matches first (longer phrases have priority)
    final sortedCategories = CATEGORY_KEYWORDS.entries.toList()
      ..sort((a, b) {
        // Sort by longest keyword first
        final aMaxLen =
            a.value.map((k) => k.length).reduce((a, b) => a > b ? a : b);
        final bMaxLen =
            b.value.map((k) => k.length).reduce((a, b) => a > b ? a : b);
        return bMaxLen.compareTo(aMaxLen);
      });

    for (final entry in sortedCategories) {
      // Check if any keyword matches (as substring or exact word)
      for (final keyword in entry.value) {
        // Exact match or contains as whole word
        if (cleanedQuery == keyword ||
            cleanedQuery.contains(keyword) ||
            lowerQuery.contains(keyword)) {
          return entry.key;
        }
      }
    }

    return null;
  }

  /// Get OSM tags for a category using configurable mapping
  static Map<String, List<String>> _getCategoryTags(String query) {
    final category = _detectCategory(query);
    if (category == null) return {};
    return CATEGORY_TO_OSM_TAGS[category] ?? {};
  }

  /// Search places using Overpass API for category-based searches
  static Future<List<Map<String, dynamic>>> _searchByCategory(
    String query,
    LatLng? nearLocation,
    Map<String, List<String>> categoryTags,
  ) async {
    try {
      if (nearLocation == null) {
        return [];
      }

      const radius = 10000; // 10km radius for better coverage
      final overpassQueries = <String>[];

      // Build Overpass queries for each category
      for (final entry in categoryTags.entries) {
        final key = entry.key; // amenity, tourism, shop, etc.
        final values = entry.value;

        for (final value in values) {
          final tagFilter = value == '*' ? '["$key"]' : '["$key"="$value"]';
          overpassQueries.add('''
            (
              node$tagFilter(around:$radius,${nearLocation.latitude},${nearLocation.longitude});
              way$tagFilter(around:$radius,${nearLocation.latitude},${nearLocation.longitude});
              relation$tagFilter(around:$radius,${nearLocation.latitude},${nearLocation.longitude});
            );
          ''');
        }
      }

      if (overpassQueries.isEmpty) {
        return [];
      }

      final overpassQuery = '''
        [out:json][timeout:15];
        (
          ${overpassQueries.join('\n')}
        );
        out center meta;
      ''';

      final response = await http.post(
        Uri.parse(_overpassUrl),
        body: overpassQuery,
        headers: {'Content-Type': 'text/plain'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final elements = data['elements'] as List?;
        if (elements == null || elements.isEmpty) return [];

        final results = <Map<String, dynamic>>[];
        for (final element in elements) {
          final tags = element['tags'] as Map<String, dynamic>?;
          if (tags == null || tags['name'] == null) continue;

          double? lat, lon;
          if (element['type'] == 'node') {
            lat = element['lat'] as double?;
            lon = element['lon'] as double?;
          } else if (element['center'] != null) {
            final center = element['center'] as Map<String, dynamic>;
            lat = center['lat'] as double?;
            lon = center['lon'] as double?;
          }

          if (lat == null || lon == null) continue;

          // Build display name
          final name = tags['name'] as String;
          final addressParts = <String>[];
          if (tags['addr:street'] != null) {
            addressParts.add(tags['addr:street']);
          }
          if (tags['addr:city'] != null) {
            addressParts.add(tags['addr:city']);
          }
          final address =
              addressParts.isNotEmpty ? addressParts.join(', ') : null;

          results.add({
            'display_name': address != null ? '$name, $address' : name,
            'name': name,
            'lat': lat.toString(),
            'lon': lon.toString(),
            'address': {
              'country': tags['addr:country'] as String?,
              'type': tags['amenity'] as String? ??
                  tags['tourism'] as String? ??
                  tags['shop'] as String?,
            },
          });
        }

        return results;
      }
    } catch (e) {
      print('Error searching by category: $e');
    }
    return [];
  }

  /// Search for places by name (for future use)
  static Future<List<PlaceInfo>> searchPlaces(
    String query, {
    LatLng? nearLocation,
    LatLng? userLocation,
    String? cachedUserCountry, // Accept cached country to avoid API call
  }) async {
    try {
      // Check if query matches a category
      final categoryTags = _getCategoryTags(query);
      final isCategorySearch = categoryTags.isNotEmpty;

      List<dynamic> data = [];

      // Use Overpass API for category searches, Nominatim for general searches
      if (isCategorySearch && nearLocation != null) {
        final categoryResults =
            await _searchByCategory(query, nearLocation, categoryTags);
        if (categoryResults.isNotEmpty) {
          data = categoryResults;
        }
      }

      // Fallback to Nominatim if category search didn't return results or for general searches
      if (data.isEmpty) {
        String searchUrl;
        // Enhance query for better results
        final enhancedQuery = Uri.encodeComponent(query);
        if (nearLocation != null) {
          searchUrl =
              'https://nominatim.openstreetmap.org/search?format=json&q=$enhancedQuery&lat=${nearLocation.latitude}&lon=${nearLocation.longitude}&limit=50&addressdetails=1&accept-language=fr&dedupe=1';
        } else {
          searchUrl =
              'https://nominatim.openstreetmap.org/search?format=json&q=$enhancedQuery&limit=50&addressdetails=1&accept-language=fr&dedupe=1';
        }

        final response = await http.get(
          Uri.parse(searchUrl),
          headers: {
            'User-Agent': 'TravelTogether/1.0',
          },
        );

        if (response.statusCode == 200) {
          data = json.decode(response.body) as List;
        }
      }

      if (data.isNotEmpty) {
        // Get user's country if location is available (use cache if provided)
        String? userCountry;
        if (userLocation != null) {
          userCountry =
              cachedUserCountry ?? await _getUserCountry(userLocation);
        }

        final placesWithDistance = <Map<String, dynamic>>[];

        // Calculate distance and extract country for each place
        for (final item in data) {
          final address = item['address'] as Map<String, dynamic>?;
          // Handle both string and number formats for lat/lon
          final latStr = item['lat']?.toString();
          final lonStr = item['lon']?.toString();

          if (latStr == null || lonStr == null) continue;

          final placeLat = double.tryParse(latStr);
          final placeLon = double.tryParse(lonStr);

          if (placeLat == null || placeLon == null) continue;

          final placeCountry = address?['country'] as String?;

          // Handle both Nominatim (display_name) and Overpass (name) formats
          final displayName =
              item['display_name'] as String? ?? item['name'] as String?;
          final placeName =
              item['name'] as String? ?? displayName?.split(',').first.trim();

          final place = PlaceInfo(
            name: placeName ?? displayName ?? 'Lieu',
            address: displayName,
            type: address?['type'] as String?,
            additionalInfo: {
              'latitude': placeLat,
              'longitude': placeLon,
              'country': placeCountry,
            },
          );

          // Calculate distance if user location is available
          double distance = double.infinity;
          if (userLocation != null) {
            distance = Geolocator.distanceBetween(
              userLocation.latitude,
              userLocation.longitude,
              placeLat,
              placeLon,
            );
          } else if (nearLocation != null) {
            distance = Geolocator.distanceBetween(
              nearLocation.latitude,
              nearLocation.longitude,
              placeLat,
              placeLon,
            );
          }

          final isSameCountry = userCountry != null &&
              placeCountry != null &&
              placeCountry.toLowerCase().trim() ==
                  userCountry.toLowerCase().trim();

          placesWithDistance.add({
            'place': place,
            'distance': distance,
            'country': placeCountry,
            'isSameCountry': isSameCountry,
          });
        }

        // Separate places by country
        final sameCountryPlaces = placesWithDistance
            .where((p) => p['isSameCountry'] == true)
            .toList();
        final otherCountryPlaces = placesWithDistance
            .where((p) => p['isSameCountry'] != true)
            .toList();

        // Sort each group by distance (closest first)
        sameCountryPlaces.sort((a, b) {
          final distA = a['distance'] as double;
          final distB = b['distance'] as double;
          return distA.compareTo(distB);
        });

        otherCountryPlaces.sort((a, b) {
          final distA = a['distance'] as double;
          final distB = b['distance'] as double;
          return distA.compareTo(distB);
        });

        // Apply smart filtering: prioritize same country with distance-based selection
        final filteredSameCountry = <PlaceInfo>[];
        if (sameCountryPlaces.isNotEmpty) {
          // Take top results from same country (already sorted by distance)
          // This is faster and simpler than complex tier-based filtering
          const maxSameCountry = 8;
          filteredSameCountry.addAll(
            sameCountryPlaces
                .take(maxSameCountry)
                .map((p) => p['place'] as PlaceInfo)
                .toList(),
          );
        }

        // Take up to 2 from other countries (closest ones, already sorted)
        const maxOtherCountries = 2;
        final filteredOtherCountries = otherCountryPlaces
            .take(maxOtherCountries)
            .map((p) => p['place'] as PlaceInfo)
            .toList();

        // Combine: same country first, then other countries
        final filteredPlaces = <PlaceInfo>[];
        filteredPlaces.addAll(filteredSameCountry);
        filteredPlaces.addAll(filteredOtherCountries);

        // If we still don't have enough results, fill with closest remaining places
        if (filteredPlaces.length < 10) {
          final allPlaces = [...sameCountryPlaces, ...otherCountryPlaces];
          final remaining = allPlaces
              .where((p) => !filteredPlaces.contains(p['place'] as PlaceInfo))
              .take(10 - filteredPlaces.length)
              .map((p) => p['place'] as PlaceInfo)
              .toList();
          filteredPlaces.addAll(remaining);
        }

        // Store distance in additionalInfo for display
        for (final place in filteredPlaces) {
          final allPlaces = [...sameCountryPlaces, ...otherCountryPlaces];
          final placeData = allPlaces.firstWhere(
            (p) => p['place'] == place,
            orElse: () => allPlaces.firstWhere(
              (p) => (p['place'] as PlaceInfo).name == place.name,
              orElse: () => {
                'place': place,
                'distance': 0.0,
                'country': null,
                'isSameCountry': false
              },
            ),
          );
          place.additionalInfo?['distance'] = placeData['distance'] as double;
        }

        return filteredPlaces.take(10).toList();
      }
    } catch (e) {
      print('Error searching places: $e');
    }

    return [];
  }

  // ==================== ENHANCED SEARCH METHODS ====================

  /// Search for category-based places (restaurants, cafes, hotels, etc.)
  static Future<List<PlaceDetails>> searchCategoryPlaces(
    String category,
    LatLng nearLocation, {
    LatLng? userLocation,
    String? cachedUserCountry,
  }) async {
    final categoryTags = CATEGORY_TO_OSM_TAGS[category];
    if (categoryTags == null) return [];

    final results = await _searchByCategory('', nearLocation, categoryTags);
    return await _convertToPlaceDetails(
      results,
      userLocation: userLocation,
      cachedUserCountry: cachedUserCountry,
    );
  }

  /// Search for text-based places (names, addresses)
  static Future<List<PlaceDetails>> searchTextPlaces(
    String query, {
    LatLng? nearLocation,
    LatLng? userLocation,
    String? cachedUserCountry,
  }) async {
    try {
      String searchUrl;
      final enhancedQuery = Uri.encodeComponent(query);

      // Add extratags and namedetails for richer data
      // Reduced limit for faster response (filtering happens client-side)
      final baseParams =
          'format=json&q=$enhancedQuery&limit=30&addressdetails=1&extratags=1&namedetails=1&accept-language=fr&dedupe=1';

      if (nearLocation != null) {
        searchUrl =
            '$_nominatimSearchUrl?$baseParams&lat=${nearLocation.latitude}&lon=${nearLocation.longitude}';
      } else {
        searchUrl = '$_nominatimSearchUrl?$baseParams';
      }

      final response = await http.get(
        Uri.parse(searchUrl),
        headers: {'User-Agent': 'TravelTogether/1.0'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        return await _convertToPlaceDetails(
          data,
          userLocation: userLocation,
          cachedUserCountry: cachedUserCountry,
        );
      }
    } catch (e) {
      print('Error searching text places: $e');
    }
    return [];
  }

  /// Convert raw search results to PlaceDetails with enrichment
  /// Optimized for performance with early filtering
  static Future<List<PlaceDetails>> _convertToPlaceDetails(
    List<dynamic> rawResults, {
    LatLng? userLocation,
    String? cachedUserCountry,
  }) async {
    if (rawResults.isEmpty) return [];

    // Get user country once (cached if provided)
    String? userCountry;
    if (userLocation != null) {
      userCountry = cachedUserCountry ?? await _getUserCountry(userLocation);
    }

    final places = <PlaceDetails>[];
    final maxResults = 30; // Limit early for better performance
    final limitedResults = rawResults.take(maxResults).toList();

    for (final item in limitedResults) {
      final address = item['address'] as Map<String, dynamic>?;
      final latStr = item['lat']?.toString();
      final lonStr = item['lon']?.toString();

      if (latStr == null || lonStr == null) continue;

      final placeLat = double.tryParse(latStr);
      final placeLon = double.tryParse(lonStr);
      if (placeLat == null || placeLon == null) continue;

      final location = LatLng(placeLat, placeLon);

      // Calculate distance
      double? distance;
      if (userLocation != null) {
        distance = Geolocator.distanceBetween(
          userLocation.latitude,
          userLocation.longitude,
          placeLat,
          placeLon,
        );
      }

      // Get basic info
      final displayName =
          item['display_name'] as String? ?? item['name'] as String?;
      final name = item['name'] as String? ??
          displayName?.split(',').first.trim() ??
          'Lieu';
      final placeCountry = address?['country'] as String?;

      // Get OSM tags from extratags or address
      final extraTags = item['extratags'] as Map<String, dynamic>? ?? {};
      final amenity =
          extraTags['amenity'] as String? ?? address?['amenity'] as String?;
      final tourism =
          extraTags['tourism'] as String? ?? address?['tourism'] as String?;
      final shop = extraTags['shop'] as String? ?? address?['shop'] as String?;

      // Determine category
      String? category;
      if (amenity != null) {
        if (['restaurant', 'fast_food', 'food_court'].contains(amenity)) {
          category = 'restaurant';
        } else if (['cafe', 'coffee_shop'].contains(amenity)) {
          category = 'cafe';
        } else if (['bar', 'pub', 'nightclub'].contains(amenity)) {
          category = 'bar';
        } else if (amenity == 'pharmacy') {
          category = 'pharmacy';
        } else if (['bank', 'atm'].contains(amenity)) {
          category = 'bank';
        } else if (['hospital', 'clinic', 'doctors'].contains(amenity)) {
          category = 'medical';
        } else if (amenity == 'fuel') {
          category = 'gas';
        }
      }
      if (category == null && tourism != null) {
        if (['hotel', 'hostel', 'motel', 'guest_house'].contains(tourism)) {
          category = 'hotel';
        }
      }
      if (category == null && shop != null) {
        category = 'shop';
      }

      // Count metadata tags for richness score
      final allTags = <String, dynamic>{};
      if (address != null) allTags.addAll(address);
      if (extraTags.isNotEmpty) allTags.addAll(extraTags);
      final tagCount = allTags.length;

      // Build place details (without Wikipedia - fetched on demand)
      final place = PlaceDetails(
        name: name,
        displayName: displayName,
        location: location,
        address: displayName,
        country: placeCountry,
        category: category,
        amenity: amenity,
        tourism: tourism,
        shop: shop,
        distance: distance,
        tagCount: tagCount,
        rawTags: allTags.isNotEmpty ? allTags : null,
        additionalInfo: {
          'latitude': placeLat,
          'longitude': placeLon,
          'country': placeCountry,
        },
      );

      places.add(place);
    }

    // Early return if no places
    if (places.isEmpty) return [];

    // Calculate relevance scores in one pass
    for (final place in places) {
      place.relevanceScore = _calculateRelevanceScore(place);
    }

    // Separate by country efficiently using a single pass
    final sameCountry = <PlaceDetails>[];
    final otherCountry = <PlaceDetails>[];

    final userCountryLower = userCountry?.toLowerCase().trim();

    for (final place in places) {
      if (userCountryLower != null &&
          place.country != null &&
          place.country!.toLowerCase().trim() == userCountryLower) {
        sameCountry.add(place);
      } else {
        otherCountry.add(place);
      }
    }

    // Sort by relevance score (higher is better) - more efficient comparator
    sameCountry.sort((a, b) {
      final scoreA = a.relevanceScore ?? 0.0;
      final scoreB = b.relevanceScore ?? 0.0;
      if (scoreB != scoreA) return scoreB.compareTo(scoreA);
      // If scores equal, prefer closer
      final distA = a.distance ?? double.infinity;
      final distB = b.distance ?? double.infinity;
      return distA.compareTo(distB);
    });

    otherCountry.sort((a, b) {
      final scoreA = a.relevanceScore ?? 0.0;
      final scoreB = b.relevanceScore ?? 0.0;
      if (scoreB != scoreA) return scoreB.compareTo(scoreA);
      final distA = a.distance ?? double.infinity;
      final distB = b.distance ?? double.infinity;
      return distA.compareTo(distB);
    });

    // Combine: same country first, then others (limit early)
    final result = <PlaceDetails>[];
    result.addAll(sameCountry.take(8));
    result.addAll(otherCountry.take(2));

    return result;
  }

  /// Calculate relevance score for a place
  static double _calculateRelevanceScore(PlaceDetails place) {
    double score = 0.0;

    // Distance component (inverse - closer is better)
    if (place.distance != null && place.distance! < 100000) {
      final normalizedDistance = (100000 - place.distance!) / 100000;
      score += DISTANCE_WEIGHT * normalizedDistance;
    }

    // Metadata richness bonus
    if (place.tagCount != null) {
      final metadataScore = (place.tagCount! / 50).clamp(0.0, 1.0);
      score += METADATA_BONUS * metadataScore;
    }

    // Wikipedia popularity bonus (will be added when fetched)
    if (place.wikipediaUrl != null) {
      score += POPULARITY_BONUS;
    }

    return score;
  }

  /// Fetch extra details for a place (Overpass tags + Wikipedia)
  static Future<PlaceDetails> fetchPlaceExtraDetails(PlaceDetails place) async {
    // Check cache first
    final cacheKey = '${place.location.latitude},${place.location.longitude}';
    if (_placeDetailsCache.containsKey(cacheKey)) {
      return _placeDetailsCache[cacheKey]!;
    }

    try {
      // Fetch Overpass details
      final overpassDetails = await _getDetailedPlaceInfo(place.location);

      // Fetch Wikipedia if available
      Map<String, dynamic>? wikipediaInfo;
      final wikipediaTag = overpassDetails?['wikipedia'] as String?;
      if (wikipediaTag != null) {
        wikipediaInfo = await _getWikipediaInfo(wikipediaTag);
      }

      // Merge all data
      final enriched =
          _enrichPlaceDetails(place, overpassDetails, wikipediaInfo);

      // Cache it
      _placeDetailsCache[cacheKey] = enriched;

      return enriched;
    } catch (e) {
      print('Error fetching extra details: $e');
      return place;
    }
  }

  /// Enrich place details with Overpass and Wikipedia data
  static PlaceDetails _enrichPlaceDetails(
    PlaceDetails place,
    Map<String, dynamic>? overpassData,
    Map<String, dynamic>? wikipediaData,
  ) {
    final tags = overpassData ?? place.rawTags ?? {};

    return PlaceDetails(
      name: place.name,
      displayName: place.displayName,
      location: place.location,
      address: place.address,
      country: place.country,
      category: place.category,
      amenity: place.amenity ?? tags['amenity'] as String?,
      tourism: place.tourism ?? tags['tourism'] as String?,
      shop: place.shop ?? tags['shop'] as String?,
      email: tags['email'] as String? ?? tags['contact:email'] as String?,
      website: tags['website'] as String? ?? tags['contact:website'] as String?,
      phone: tags['phone'] as String? ?? tags['contact:phone'] as String?,
      operator: tags['operator'] as String?,
      brand: tags['brand'] as String?,
      facebook:
          tags['contact:facebook'] as String? ?? tags['facebook'] as String?,
      instagram: tags['contact:instagram'] as String?,
      twitter: tags['contact:twitter'] as String?,
      openingHours: tags['opening_hours'] as String?,
      isOpen24h:
          tags['opening_hours']?.toString().toLowerCase().contains('24/7'),
      capacity: tags['capacity'] as String?,
      parking: tags['parking'] as String?,
      wifi: tags['wifi'] as String? ?? tags['internet_access'] as String?,
      wheelchairAccessible:
          tags['wheelchair']?.toString().toLowerCase() == 'yes',
      cuisine: tags['cuisine'] as String?,
      dietaryOptions:
          tags['dietary:vegan'] == 'yes' || tags['dietary:vegetarian'] == 'yes'
              ? ['vegan', 'vegetarian']
              : null,
      takeaway: tags['takeaway']?.toString().toLowerCase() == 'yes',
      delivery: tags['delivery']?.toString().toLowerCase() == 'yes',
      rooms: tags['rooms'] as String?,
      beds: tags['beds'] as String?,
      checkIn: tags['check_in'] as String?,
      checkOut: tags['check_out'] as String?,
      stars: int.tryParse(tags['stars']?.toString() ?? ''),
      wikipediaUrl: tags['wikipedia'] as String?,
      wikipediaSummary: wikipediaData?['description'] as String?,
      wikipediaImageUrl: wikipediaData?['image'] as String?,
      distance: place.distance,
      relevanceScore: place.relevanceScore,
      tagCount: tags.length,
      rawTags: tags,
      additionalInfo: place.additionalInfo,
    );
  }
}
