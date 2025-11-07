import 'package:latlong2/latlong.dart';

/// Unified place details model that merges data from Nominatim, Overpass, and Wikipedia
class PlaceDetails {
  // Basic info
  final String name;
  final String? displayName;
  final LatLng location;
  final String? address;
  final String? country;
  
  // Category/Type
  final String? category; // restaurant, cafe, hotel, etc.
  final String? amenity; // OSM amenity tag
  final String? tourism; // OSM tourism tag
  final String? shop; // OSM shop tag
  
  // Contact info
  final String? email;
  final String? website;
  final String? phone;
  final String? operator;
  final String? brand;
  
  // Social media
  final String? facebook;
  final String? instagram;
  final String? twitter;
  
  // Practical info
  final String? openingHours;
  final bool? isOpen24h;
  final String? capacity;
  final String? parking;
  final String? wifi;
  final bool? wheelchairAccessible;
  
  // Restaurant specific
  final String? cuisine;
  final List<String>? dietaryOptions;
  final bool? takeaway;
  final bool? delivery;
  
  // Hotel specific
  final String? rooms;
  final String? beds;
  final String? checkIn;
  final String? checkOut;
  final int? stars;
  
  // Wikipedia info
  final String? wikipediaUrl;
  final String? wikipediaSummary;
  final String? wikipediaImageUrl;
  
  // Metadata
  final double? distance; // Distance from user in meters
  double? relevanceScore; // Calculated relevance score (mutable for calculation)
  final int? tagCount; // Number of OSM tags (metadata richness)
  final Map<String, dynamic>? rawTags; // Raw OSM tags
  
  // Additional info
  final Map<String, dynamic>? additionalInfo;

  PlaceDetails({
    required this.name,
    this.displayName,
    required this.location,
    this.address,
    this.country,
    this.category,
    this.amenity,
    this.tourism,
    this.shop,
    this.email,
    this.website,
    this.phone,
    this.operator,
    this.brand,
    this.facebook,
    this.instagram,
    this.twitter,
    this.openingHours,
    this.isOpen24h,
    this.capacity,
    this.parking,
    this.wifi,
    this.wheelchairAccessible,
    this.cuisine,
    this.dietaryOptions,
    this.takeaway,
    this.delivery,
    this.rooms,
    this.beds,
    this.checkIn,
    this.checkOut,
    this.stars,
    this.wikipediaUrl,
    this.wikipediaSummary,
    this.wikipediaImageUrl,
    this.distance,
    this.relevanceScore,
    this.tagCount,
    this.rawTags,
    this.additionalInfo,
  });

  /// Get primary category icon
  String? get categoryIcon {
    if (amenity != null) {
      switch (amenity) {
        case 'restaurant':
        case 'fast_food':
        case 'food_court':
          return 'restaurant';
        case 'cafe':
        case 'coffee_shop':
          return 'local_cafe';
        case 'bar':
        case 'pub':
        case 'nightclub':
          return 'local_bar';
        case 'hotel':
          return 'hotel';
        case 'pharmacy':
          return 'local_pharmacy';
        case 'bank':
        case 'atm':
          return 'account_balance';
        case 'hospital':
        case 'clinic':
        case 'doctors':
          return 'local_hospital';
        case 'fuel':
          return 'local_gas_station';
        default:
          return 'place';
      }
    }
    if (tourism != null) {
      switch (tourism) {
        case 'hotel':
        case 'hostel':
        case 'motel':
        case 'guest_house':
          return 'hotel';
        default:
          return 'place';
      }
    }
    if (shop != null) return 'shopping_bag';
    return 'place';
  }

  /// Get formatted distance string
  String? get formattedDistance {
    if (distance == null) return null;
    if (distance! < 1000) {
      return '${distance!.toStringAsFixed(0)} m';
    }
    return '${(distance! / 1000).toStringAsFixed(1)} km';
  }

  /// Check if place has WiFi
  bool get hasWifi => wifi != null && (wifi!.toLowerCase() == 'yes' || wifi!.toLowerCase() == 'free');

  /// Check if place has parking
  bool get hasParking => parking != null && parking!.toLowerCase() != 'no';

  /// Check if place is wheelchair accessible
  bool get isWheelchairAccessible => wheelchairAccessible == true;

  /// Check if place is open 24h
  bool get isOpen24Hours => isOpen24h == true || (openingHours != null && openingHours!.toLowerCase().contains('24/7'));

  /// Get available badges
  List<String> get badges {
    final badges = <String>[];
    if (hasWifi) badges.add('WiFi');
    if (hasParking) badges.add('Parking');
    if (isWheelchairAccessible) badges.add('Wheelchair');
    if (isOpen24Hours) badges.add('24h');
    if (phone != null) badges.add('Phone');
    if (website != null) badges.add('Website');
    return badges;
  }
}

