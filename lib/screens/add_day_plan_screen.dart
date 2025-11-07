import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../models/day_plan.dart';
import '../models/itinerary_item.dart';
import '../models/place_details.dart';
import '../services/day_plan_service.dart';
import '../services/place_search_service.dart';
import '../services/favorite_place_service.dart';
import '../widgets/place_details_bottom_sheet.dart';

class AddDayPlanScreen extends StatefulWidget {
  final DayPlan? dayPlan; // If provided, we're editing

  const AddDayPlanScreen({Key? key, this.dayPlan}) : super(key: key);

  @override
  State<AddDayPlanScreen> createState() => _AddDayPlanScreenState();
}

class _AddDayPlanScreenState extends State<AddDayPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _searchController = TextEditingController();
  final DayPlanService _dayPlanService = DayPlanService();
  final FavoritePlaceService _favoriteService = FavoritePlaceService();
  final MapController _mapController = MapController();
  
  DateTime _selectedDate = DateTime.now();
  List<ItineraryItem> _itineraryItems = [];
  List<PlaceInfo> _searchResults = []; // Keep for backward compatibility
  List<PlaceDetails> _enhancedSearchResults = []; // New enhanced results
  bool _isSearching = false;
  bool _showSearchResults = false;
  LatLng? _currentLocation;
  String? _cachedUserCountry; // Cache user's country to avoid repeated API calls
  Timer? _searchDebounceTimer; // Debounce timer for search
  PlaceDetails? _selectedSearchPlace; // Currently selected place from search (for map marker)

  @override
  void initState() {
    super.initState();
    if (widget.dayPlan != null) {
      _titleController.text = widget.dayPlan!.title;
      _selectedDate = widget.dayPlan!.date;
      _loadItineraryItems();
    }
    _searchController.addListener(_onSearchChanged);
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Les services de localisation sont désactivés. Veuillez les activer pour une meilleure recherche.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Permission de localisation refusée. La recherche utilisera le centre de la carte.'),
                duration: Duration(seconds: 3),
              ),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Permission de localisation refusée définitivement. Veuillez l\'activer dans les paramètres pour une meilleure recherche.'),
              duration: Duration(seconds: 4),
            ),
          );
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
        });
        
        // Center map on user's location
        _mapController.move(_currentLocation!, 15.0);
        
        // Pre-fetch and cache user's country for faster searches
        _cacheUserCountry();
      }
    } catch (e) {
      print('Error getting current location: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Impossible de détecter votre localisation: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _cacheUserCountry() async {
    if (_currentLocation != null && _cachedUserCountry == null) {
      _cachedUserCountry = await PlaceSearchService.getUserCountry(_currentLocation!);
    }
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _titleController.dispose();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _onSearchChanged() async {
    // Cancel previous debounce timer
    _searchDebounceTimer?.cancel();

    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _showSearchResults = false;
        _isSearching = false;
      });
      return;
    }

    if (query.length < 3) {
      setState(() {
        _searchResults = [];
        _showSearchResults = false;
        _isSearching = false;
      });
      return; // Wait for at least 3 characters
    }

    // Debounce: wait 250ms after user stops typing (faster response)
    _searchDebounceTimer = Timer(const Duration(milliseconds: 250), () async {
      if (!mounted) return;

      setState(() {
        _isSearching = true;
        _showSearchResults = false; // Hide results while filtering
        _searchResults = []; // Clear previous results
      });

      // Ensure country is cached
      if (_currentLocation != null && _cachedUserCountry == null) {
        await _cacheUserCountry();
      }

      // Use current location if available, otherwise use map center
      final searchLocation = _currentLocation ?? _mapController.camera.center;
      
      // Use enhanced search methods
      List<PlaceDetails> enhancedResults = [];
      final category = PlaceSearchService.detectCategory(query);
      
      if (category != null) {
        // Category-based search
        enhancedResults = await PlaceSearchService.searchCategoryPlaces(
          category,
          searchLocation,
          userLocation: _currentLocation,
          cachedUserCountry: _cachedUserCountry,
        );
      }
      
      // Fallback to text search if category search didn't return results
      // But still try to filter by category if detected
      if (enhancedResults.isEmpty) {
        enhancedResults = await PlaceSearchService.searchTextPlaces(
          query,
          nearLocation: searchLocation,
          userLocation: _currentLocation,
          cachedUserCountry: _cachedUserCountry,
        );
        
        // Optimized filtering: only filter if we have a category and results
        if (category != null && enhancedResults.isNotEmpty) {
          final categoryTags = _getCategoryTagsForCategory(category);
          if (categoryTags.isNotEmpty) {
            // Pre-compute place values for faster filtering
            final filtered = <PlaceDetails>[];
            for (final place in enhancedResults) {
              bool matches = false;
              for (final entry in categoryTags.entries) {
                final key = entry.key;
                final values = entry.value;
                
                String? placeValue;
                if (key == 'amenity') placeValue = place.amenity;
                else if (key == 'tourism') placeValue = place.tourism;
                else if (key == 'shop') placeValue = place.shop;
                
                if (placeValue != null) {
                  if (values.contains(placeValue) || 
                      (values.contains('*') && placeValue.isNotEmpty)) {
                    matches = true;
                    break; // Early exit on match
                  }
                }
              }
              if (matches) filtered.add(place);
            }
            enhancedResults = filtered;
          }
        }
      }
      
      // Convert to PlaceInfo for backward compatibility
      final legacyResults = enhancedResults.map((pd) {
        return PlaceInfo(
          name: pd.name,
          address: pd.address,
          type: pd.category,
          imageUrl: pd.wikipediaImageUrl,
          description: pd.wikipediaSummary,
          wikipediaUrl: pd.wikipediaUrl,
          additionalInfo: pd.additionalInfo,
          email: pd.email,
          website: pd.website,
          phone: pd.phone,
          openingHours: pd.openingHours,
          facebook: pd.facebook,
          instagram: pd.instagram,
          twitter: pd.twitter,
          capacity: pd.capacity,
          parking: pd.parking,
          wifi: pd.wifi,
          cuisine: pd.cuisine,
          dietaryOptions: pd.dietaryOptions,
          rooms: pd.rooms,
          beds: pd.beds,
          checkIn: pd.checkIn,
          checkOut: pd.checkOut,
        );
      }).toList();

      if (mounted) {
        setState(() {
          _enhancedSearchResults = enhancedResults;
          _searchResults = legacyResults;
          _isSearching = false;
          _showSearchResults = enhancedResults.isNotEmpty;
        });
      }
    });
  }

  Future<void> _selectPlaceFromSearch(PlaceInfo placeInfo) async {
    // Find corresponding PlaceDetails
    final placeDetails = _enhancedSearchResults.firstWhere(
      (pd) => pd.name == placeInfo.name,
      orElse: () {
        // Fallback: create from PlaceInfo
        final lat = placeInfo.additionalInfo?['latitude'] as double?;
        final lon = placeInfo.additionalInfo?['longitude'] as double?;
        if (lat != null && lon != null) {
          return PlaceDetails(
            name: placeInfo.name,
            address: placeInfo.address,
            location: LatLng(lat, lon),
            category: placeInfo.type,
          );
        }
        throw Exception('No location found');
      },
    );
    
    await _selectPlaceFromSearchDetails(placeDetails);
  }

  Widget _buildEnhancedSearchResultItem(PlaceDetails place) {
    return InkWell(
      onTap: () => _selectPlaceFromSearchDetails(place),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Category icon or image
            if (place.wikipediaImageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  place.wikipediaImageUrl!,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _buildPlaceIcon(place),
                ),
              )
            else
              _buildPlaceIcon(place),
            const SizedBox(width: 12),
            // Name and info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          place.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (place.formattedDistance != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            place.formattedDistance!,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue[700],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (place.address != null)
                    Text(
                      place.address!,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (place.badges.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: place.badges.take(3).map((badge) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[700],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceIcon(PlaceDetails place) {
    IconData iconData;
    Color iconColor;
    
    if (place.categoryIcon != null) {
      switch (place.categoryIcon) {
        case 'restaurant':
          iconData = Icons.restaurant;
          iconColor = Colors.orange;
          break;
        case 'local_cafe':
          iconData = Icons.local_cafe;
          iconColor = Colors.brown;
          break;
        case 'local_bar':
          iconData = Icons.local_bar;
          iconColor = Colors.purple;
          break;
        case 'hotel':
          iconData = Icons.hotel;
          iconColor = Colors.blue;
          break;
        case 'local_pharmacy':
          iconData = Icons.local_pharmacy;
          iconColor = Colors.red;
          break;
        case 'account_balance':
          iconData = Icons.account_balance;
          iconColor = Colors.green;
          break;
        case 'local_hospital':
          iconData = Icons.local_hospital;
          iconColor = Colors.red;
          break;
        case 'local_gas_station':
          iconData = Icons.local_gas_station;
          iconColor = Colors.amber;
          break;
        case 'shopping_bag':
          iconData = Icons.shopping_bag;
          iconColor = Colors.teal;
          break;
        default:
          iconData = Icons.place;
          iconColor = Colors.blue;
      }
    } else {
      iconData = Icons.place;
      iconColor = Colors.blue;
    }
    
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(iconData, color: iconColor, size: 28),
    );
  }

  Future<void> _selectPlaceFromSearchDetails(PlaceDetails place) async {
    // Clear search
    setState(() {
      _searchController.clear();
      _showSearchResults = false;
    });

    // Center map on selected place
    _mapController.move(place.location, 15.0);

    // Wait a bit for map to move, then fetch extra details and show bottom sheet
    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      // Fetch extra details (with caching)
      final enrichedPlace = await PlaceSearchService.fetchPlaceExtraDetails(place);
      
      // Show bottom sheet with details
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => PlaceDetailsBottomSheet(
          place: enrichedPlace,
          onAddToDayPlan: () {
            Navigator.pop(context);
            _showAddStopDialogFromPlaceDetails(enrichedPlace);
          },
        ),
      );
    }
  }

  Future<void> _showAddStopDialogFromPlaceDetails(PlaceDetails place) async {
    final location = place.location;
    
    // Show time picker
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    
    if (time == null) return;

    // Show category picker
    final category = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choisir une catégorie'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Restaurant'),
              leading: const Icon(Icons.restaurant),
              onTap: () => Navigator.pop(context, 'Restaurant'),
            ),
            ListTile(
              title: const Text('Café'),
              leading: const Icon(Icons.local_cafe),
              onTap: () => Navigator.pop(context, 'Café'),
            ),
            ListTile(
              title: const Text('Hôtel'),
              leading: const Icon(Icons.hotel),
              onTap: () => Navigator.pop(context, 'Hôtel'),
            ),
            ListTile(
              title: const Text('Visite'),
              leading: const Icon(Icons.place),
              onTap: () => Navigator.pop(context, 'Visite'),
            ),
            ListTile(
              title: const Text('Repos'),
              leading: const Icon(Icons.hotel),
              onTap: () => Navigator.pop(context, 'Repos'),
            ),
          ],
        ),
      ),
    );

    // Create itinerary item
    final item = ItineraryItem(
      dayPlanId: widget.dayPlan?.id ?? 0,
      name: place.name,
      latitude: location.latitude,
      longitude: location.longitude,
      time: '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
      note: place.wikipediaSummary,
      category: category ?? place.category,
    );

    setState(() {
      _itineraryItems.add(item);
    });
  }

  /// Helper method to get OSM tags for a category
  Map<String, List<String>> _getCategoryTagsForCategory(String category) {
    const categoryToOsmTags = {
      'restaurant': {'amenity': ['restaurant', 'fast_food', 'food_court', 'cafe']},
      'cafe': {'amenity': ['cafe', 'coffee_shop']},
      'hotel': {'tourism': ['hotel', 'hostel', 'motel', 'guest_house']},
      'bar': {'amenity': ['bar', 'pub', 'nightclub']},
      'shop': {'shop': ['*']},
      'gas': {'amenity': ['fuel']},
      'pharmacy': {'amenity': ['pharmacy']},
      'bank': {'amenity': ['bank', 'atm']},
      'medical': {'amenity': ['hospital', 'clinic', 'doctors']},
    };
    return categoryToOsmTags[category] ?? {};
  }

  Future<void> _loadItineraryItems() async {
    if (widget.dayPlan?.id != null) {
      final items = await _dayPlanService.getItineraryItemsByDayPlanId(widget.dayPlan!.id!);
      setState(() {
        _itineraryItems = items;
      });
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  String? _getCategoryFromPlaceType(String? type) {
    if (type == null) return null;
    
    final lowerType = type.toLowerCase();
    if (lowerType.contains('restaurant') || lowerType.contains('cafe') || lowerType.contains('bar')) {
      return 'Restaurant';
    } else if (lowerType.contains('museum') || lowerType.contains('gallery')) {
      return 'Museum';
    } else if (lowerType.contains('hotel') || lowerType.contains('hostel')) {
      return 'Hotel';
    } else if (lowerType.contains('park') || lowerType.contains('garden')) {
      return 'Rest';
    } else if (lowerType.contains('monument') || lowerType.contains('historic') || lowerType.contains('attraction')) {
      return 'Visit';
    }
    return null;
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) async {
    // Show loading dialog while fetching place info
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    // Fetch place information
    final placeInfo = await PlaceSearchService.getPlaceInfo(point);
    
    // Close loading dialog
    if (mounted) {
      Navigator.pop(context);
    }

    // Show add stop dialog with place info
    _showAddStopDialog(point, placeInfo);
  }

  void _showAddStopDialog(LatLng position, PlaceInfo? placeInfo) {
    final nameController = TextEditingController(text: placeInfo?.name ?? '');
    final timeController = TextEditingController();
    final noteController = TextEditingController(text: placeInfo?.description ?? '');
    String selectedCategory = _getCategoryFromPlaceType(placeInfo?.type) ?? 'Visit';
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Row(
              children: [
                const Expanded(child: Text('Ajouter un arrêt')),
                if (placeInfo != null)
                  FutureBuilder<bool>(
                    future: _favoriteService.isPlaceFavorited(position.latitude, position.longitude),
                    builder: (context, snapshot) {
                      final isFavorited = snapshot.data ?? false;
                      return IconButton(
                        icon: Icon(
                          isFavorited ? Icons.favorite : Icons.favorite_border,
                          color: isFavorited ? Colors.red : Colors.grey,
                        ),
                        onPressed: () async {
                          final favorited = await _favoriteService.toggleFavorite(
                            name: nameController.text.trim().isEmpty ? placeInfo.name : nameController.text.trim(),
                            latitude: position.latitude,
                            longitude: position.longitude,
                            category: selectedCategory,
                            note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
                            address: placeInfo.address,
                          );
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(favorited 
                                  ? 'Ajouté aux favoris' 
                                  : 'Retiré des favoris'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                            setDialogState(() {}); // Refresh the icon
                          }
                        },
                      );
                    },
                  ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Place info section with image
                  if (placeInfo != null) ...[
                    if (placeInfo.imageUrl != null)
                      Container(
                        height: 150,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[200],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            placeInfo.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey[300],
                                child: const Icon(Icons.image, size: 50, color: Colors.grey),
                              );
                            },
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes != null
                                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    if (placeInfo.imageUrl != null) const SizedBox(height: 12),
                    if (placeInfo.address != null)
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.location_on, size: 16, color: Colors.blue.shade700),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                placeInfo.address!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue.shade700,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (placeInfo.address != null) const SizedBox(height: 16),
                    if (placeInfo.description != null)
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline, size: 16, color: Colors.grey.shade700),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                placeInfo.description!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (placeInfo.description != null) const SizedBox(height: 16),
                    // Contact Information Preview
                    if (placeInfo.phone != null || placeInfo.email != null || placeInfo.website != null) ...[
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.info_outline, size: 14, color: Colors.green.shade700),
                                const SizedBox(width: 6),
                                Text(
                                  'Informations disponibles:',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            if (placeInfo.phone != null)
                              Text('📞 ${placeInfo.phone}', style: TextStyle(fontSize: 11, color: Colors.green.shade700)),
                            if (placeInfo.email != null)
                              Text('✉️ ${placeInfo.email}', style: TextStyle(fontSize: 11, color: Colors.green.shade700)),
                            if (placeInfo.website != null)
                              Text('🌐 Site web disponible', style: TextStyle(fontSize: 11, color: Colors.green.shade700)),
                            if (placeInfo.openingHours != null)
                              Text('🕐 Horaires disponibles', style: TextStyle(fontSize: 11, color: Colors.green.shade700)),
                            if (placeInfo.cuisine != null)
                              Text('🍽️ ${placeInfo.cuisine}', style: TextStyle(fontSize: 11, color: Colors.green.shade700)),
                            if (placeInfo.parking != null)
                              Text('🅿️ Parking: ${placeInfo.parking}', style: TextStyle(fontSize: 11, color: Colors.green.shade700)),
                            if (placeInfo.wifi != null)
                              Text('📶 WiFi: ${placeInfo.wifi}', style: TextStyle(fontSize: 11, color: Colors.green.shade700)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nom de l\'arrêt',
                      border: OutlineInputBorder(),
                    ),
                  ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (time != null) {
                      setDialogState(() {
                        selectedTime = time;
                        timeController.text = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Heure',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(timeController.text.isEmpty 
                        ? 'Appuyez pour sélectionner'
                        : timeController.text),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Catégorie',
                    border: OutlineInputBorder(),
                  ),
                  items: ['Restaurant', 'Museum', 'Visit', 'Rest', 'Hotel', 'Other']
                      .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                      .toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedCategory = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Description (optionnel)',
                    hintText: 'Ajoutez une description ou des notes sur cet arrêt',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty || timeController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Veuillez remplir tous les champs requis')),
                  );
                  return;
                }
                final item = ItineraryItem(
                  dayPlanId: widget.dayPlan?.id ?? 0,
                  name: nameController.text.trim(),
                  latitude: position.latitude,
                  longitude: position.longitude,
                  time: timeController.text,
                  note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
                  category: selectedCategory,
                );
                Navigator.pop(context);
                setState(() {
                  _itineraryItems.add(item);
                  _itineraryItems.sort((a, b) => a.time.compareTo(b.time));
                });
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  void _editStop(int index) {
    final item = _itineraryItems[index];
    final nameController = TextEditingController(text: item.name);
    final timeController = TextEditingController(text: item.time);
    final noteController = TextEditingController(text: item.note ?? '');
    String selectedCategory = item.category ?? 'Visit';
    final timeParts = item.time.split(':');
    TimeOfDay selectedTime = TimeOfDay(
      hour: int.parse(timeParts[0]),
      minute: int.parse(timeParts[1]),
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Modifier l\'arrêt'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nom de l\'arrêt',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (time != null) {
                      setDialogState(() {
                        selectedTime = time;
                        timeController.text = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Heure',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(timeController.text),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Catégorie',
                    border: OutlineInputBorder(),
                  ),
                  items: ['Restaurant', 'Museum', 'Visit', 'Rest', 'Hotel', 'Other']
                      .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                      .toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedCategory = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Description (optionnel)',
                    hintText: 'Ajoutez une description ou des notes sur cet arrêt',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty || timeController.text.isEmpty) {
                  return;
                }
                final updatedItem = item.copyWith(
                  name: nameController.text.trim(),
                  time: timeController.text,
                  note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
                  category: selectedCategory,
                );
                Navigator.pop(context);
                setState(() {
                  _itineraryItems[index] = updatedItem;
                  _itineraryItems.sort((a, b) => a.time.compareTo(b.time));
                });
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveDayPlan() async {
    if (_formKey.currentState!.validate()) {
      if (_itineraryItems.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez ajouter au moins un arrêt')),
        );
        return;
      }

      int dayPlanId;
      if (widget.dayPlan != null) {
        // Update existing plan
        final updatedPlan = widget.dayPlan!.copyWith(
          title: _titleController.text.trim(),
          date: _selectedDate,
        );
        await _dayPlanService.updateDayPlan(updatedPlan);
        dayPlanId = widget.dayPlan!.id!;
        // Delete old items and add new ones
        await _dayPlanService.deleteItineraryItemsByDayPlanId(dayPlanId);
      } else {
        // Create new plan
        final newPlan = DayPlan(
          title: _titleController.text.trim(),
          date: _selectedDate,
        );
        dayPlanId = await _dayPlanService.insertDayPlan(newPlan);
      }

      // Insert all itinerary items
      for (var item in _itineraryItems) {
        await _dayPlanService.insertItineraryItem(
          item.copyWith(dayPlanId: dayPlanId),
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.dayPlan == null ? 'Nouveau Plan' : 'Modifier le Plan'),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            // Form section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Titre du plan',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Veuillez entrer un titre';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: _selectDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        border: OutlineInputBorder(),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(DateFormat('EEEE, d MMMM yyyy', 'fr_FR').format(_selectedDate)),
                          const Icon(Icons.calendar_today),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            // Search bar and Map section
            Expanded(
              flex: 2,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: const LatLng(48.8566, 2.3522),
                      initialZoom: 12.0,
                      onTap: (tapPosition, point) {
                        // Hide search results when tapping map
                        setState(() {
                          _showSearchResults = false;
                        });
                        _onMapTap(tapPosition, point);
                      },
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.travel_together',
                        maxZoom: 19,
                      ),
                      // Current location marker - always show if location is detected
                      if (_currentLocation != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _currentLocation!,
                              width: 50,
                              height: 50,
                              alignment: Alignment.center,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.green,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.green.withOpacity(0.6),
                                      blurRadius: 15,
                                      spreadRadius: 3,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.my_location,
                                  color: Colors.green,
                                  size: 35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      // Selected search place marker (highlighted)
                      if (_selectedSearchPlace != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _selectedSearchPlace!.location,
                              width: 60,
                              height: 60,
                              alignment: Alignment.center,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.blue.withOpacity(0.6),
                                      blurRadius: 20,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.place,
                                  color: Colors.white,
                                  size: 35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      // Itinerary items markers
                      MarkerLayer(
                        markers: _itineraryItems.asMap().entries.map((entry) {
                          final index = entry.key;
                          final item = entry.value;
                          return Marker(
                            point: LatLng(item.latitude, item.longitude),
                            width: 50,
                            height: 50,
                            child: GestureDetector(
                              onTap: () => _editStop(index),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.blue.shade400,
                                    Colors.blue.shade600,
                                  ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              // Search bar overlay
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Column(
                  children: [
                    Material(
                      elevation: 4,
                      borderRadius: BorderRadius.circular(12),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Rechercher un lieu...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        onTap: () {
                          setState(() {
                            _showSearchResults = true;
                          });
                        },
                      ),
                    ),
                    // Search results dropdown
                    if (_showSearchResults && (_searchResults.isNotEmpty || _isSearching))
                      Material(
                        elevation: 4,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          margin: const EdgeInsets.only(top: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          constraints: const BoxConstraints(maxHeight: 300),
                          child: _isSearching
                              ? const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Center(child: CircularProgressIndicator()),
                                )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: _enhancedSearchResults.length,
                                  itemBuilder: (context, index) {
                                    final place = _enhancedSearchResults[index];
                                    return _buildEnhancedSearchResultItem(place);
                                  },
                                ),
                        ),
                      ),
                  ],
                ),
              ),
              // Favorites button overlay
              Positioned(
                bottom: 80,
                right: 16,
                child: FloatingActionButton(
                  mini: true,
                  onPressed: _showFavoritesDialog,
                  tooltip: 'Mes favoris',
                  backgroundColor: Colors.pink.shade100,
                  child: const Icon(
                    Icons.favorite,
                    color: Colors.pink,
                  ),
                ),
              ),
              // Location button overlay
              Positioned(
                bottom: 16,
                right: 16,
                child: FloatingActionButton(
                  mini: true,
                  onPressed: _getCurrentLocation,
                  tooltip: 'Aller à ma position',
                  child: Icon(
                    _currentLocation != null ? Icons.my_location : Icons.location_searching,
                    color: _currentLocation != null ? Colors.green : Colors.grey,
                  ),
                ),
              ),
                ],
              ),
            ),
            // Itinerary list section
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Arrêts (${_itineraryItems.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Appuyez sur la carte pour ajouter',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _itineraryItems.isEmpty
                        ? Center(
                            child: Text(
                              'Aucun arrêt ajouté',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _itineraryItems.length,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemBuilder: (context, index) {
                              final item = _itineraryItems[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Theme.of(context).primaryColor,
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                  title: Text(item.name),
                                  subtitle: Text('${item.time} - ${item.category ?? 'N/A'}'),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () {
                                      setState(() {
                                        _itineraryItems.removeAt(index);
                                      });
                                    },
                                  ),
                                  onTap: () => _editStop(index),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveDayPlan,
        icon: const Icon(Icons.save),
        label: const Text('Enregistrer'),
      ),
    );
  }

  /// Show favorites dialog to browse and select favorites
  Future<void> _showFavoritesDialog() async {
    final favorites = await _favoriteService.getAllFavoritePlaces();
    
    if (!mounted) return;
    
    // Capture the main screen context before opening dialog
    final mainContext = context;
    
    if (favorites.isEmpty) {
      ScaffoldMessenger.of(mainContext).showSnackBar(
        const SnackBar(
          content: Text('Aucun favori pour le moment'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: mainContext,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (dialogContext) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.favorite, color: Colors.pink.shade600, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mes favoris',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${favorites.length} lieu${favorites.length > 1 ? 'x' : ''}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: favorites.length,
                itemBuilder: (context, index) {
                  final favorite = favorites[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.pink.shade100,
                        child: Icon(
                          Icons.favorite,
                          color: Colors.pink.shade600,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        favorite.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (favorite.address != null)
                            Text(
                              favorite.address!,
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (favorite.category != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Chip(
                                label: Text(
                                  favorite.category!,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                padding: EdgeInsets.zero,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.add_circle, color: Colors.blue),
                        onPressed: () async {
                          // Close favorites dialog first
                          Navigator.pop(dialogContext);
                          
                          // Wait a bit to ensure dialog is closed
                          await Future.delayed(const Duration(milliseconds: 100));
                          
                          if (!mounted) return;
                          
                          // Show time picker using main screen context
                          final time = await showTimePicker(
                            context: mainContext,
                            initialTime: TimeOfDay.now(),
                          );
                          if (time == null || !mounted) return;

                          // Show category picker using main screen context
                          final category = await showDialog<String>(
                            context: mainContext,
                            builder: (context) => AlertDialog(
                              title: const Text('Choisir une catégorie'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    title: const Text('Restaurant'),
                                    leading: const Icon(Icons.restaurant),
                                    onTap: () => Navigator.pop(context, 'Restaurant'),
                                  ),
                                  ListTile(
                                    title: const Text('Café'),
                                    leading: const Icon(Icons.local_cafe),
                                    onTap: () => Navigator.pop(context, 'Café'),
                                  ),
                                  ListTile(
                                    title: const Text('Hôtel'),
                                    leading: const Icon(Icons.hotel),
                                    onTap: () => Navigator.pop(context, 'Hôtel'),
                                  ),
                                  ListTile(
                                    title: const Text('Visite'),
                                    leading: const Icon(Icons.place),
                                    onTap: () => Navigator.pop(context, 'Visite'),
                                  ),
                                  ListTile(
                                    title: const Text('Repos'),
                                    leading: const Icon(Icons.hotel),
                                    onTap: () => Navigator.pop(context, 'Repos'),
                                  ),
                                ],
                              ),
                            ),
                          );

                          if (!mounted) return;

                          // Create itinerary item from favorite
                          final item = ItineraryItem(
                            dayPlanId: widget.dayPlan?.id ?? 0,
                            name: favorite.name,
                            latitude: favorite.latitude,
                            longitude: favorite.longitude,
                            time: '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                            note: favorite.note,
                            category: category ?? favorite.category,
                          );

                          // Add item to list
                          if (mounted) {
                            setState(() {
                              _itineraryItems.add(item);
                              _itineraryItems.sort((a, b) => a.time.compareTo(b.time));
                            });

                            // Center map on the favorite location
                            _mapController.move(
                              LatLng(favorite.latitude, favorite.longitude),
                              15.0,
                            );

                            ScaffoldMessenger.of(mainContext).showSnackBar(
                              SnackBar(
                                content: Text('${favorite.name} ajouté au plan'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

}

