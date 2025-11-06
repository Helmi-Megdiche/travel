import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/place.dart';
import '../services/place_service.dart';
import '../widgets/place_card.dart';
import 'add_place_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({Key? key}) : super(key: key);

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final PlaceService _placeService = PlaceService();
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  List<Place> _places = [];
  List<Place> _filteredPlaces = [];
  LatLng? _currentLocation;
  bool _isLoadingLocation = false;
  bool _showListView = false; // Toggle between map and list view
  String _filterType = 'Tous'; // Filter by type

  // Default location (Paris, France)
  static const LatLng _initialPosition = LatLng(48.8566, 2.3522);
  static const double _initialZoom = 12.0;

  @override
  void initState() {
    super.initState();
    _loadPlaces();
    _getCurrentLocation();
    _searchController.addListener(_filterPlaces);
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
    });

    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Les services de localisation sont désactivés. Veuillez les activer.'),
            ),
          );
        }
        setState(() {
          _isLoadingLocation = false;
        });
        return;
      }

      // Request location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Permission de localisation refusée.'),
              ),
            );
          }
          setState(() {
            _isLoadingLocation = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Permission de localisation refusée définitivement. Veuillez l\'activer dans les paramètres.'),
            ),
          );
        }
        setState(() {
          _isLoadingLocation = false;
        });
        return;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _isLoadingLocation = false;
      });

      // Center map on current location
      _mapController.move(_currentLocation!, 15.0);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la récupération de la localisation: $e'),
          ),
        );
      }
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  Future<void> _loadPlaces() async {
    final places = await _placeService.getAll();
    setState(() {
      _places = places;
      _filterPlaces();
    });
  }

  void _filterPlaces() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredPlaces = _places.where((place) {
        final matchesSearch = place.name.toLowerCase().contains(query) ||
            place.type.toLowerCase().contains(query);
        final matchesType = _filterType == 'Tous' || place.type == _filterType;
        return matchesSearch && matchesType;
      }).toList();
    });
  }

  Future<void> _onMapTap(TapPosition tapPosition, LatLng point) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddPlaceScreen(
          initialLatitude: point.latitude,
          initialLongitude: point.longitude,
        ),
      ),
    );

    if (result == true) {
      _loadPlaces();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          _showListView ? 'Mes Lieux' : 'Carte Interactive',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(_showListView ? Icons.map : Icons.list),
            onPressed: () {
              setState(() {
                _showListView = !_showListView;
              });
            },
            tooltip: _showListView ? 'Voir la carte' : 'Voir la liste',
          ),
          if (!_showListView)
            IconButton(
              icon: const Icon(Icons.my_location),
              onPressed: _getCurrentLocation,
              tooltip: 'Aller à ma position',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPlaces,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _showListView ? _buildListView() : _buildMapView(),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          if (_showListView) {
            // If in list view, add place at default location
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddPlaceScreen(
                  initialLatitude: _currentLocation?.latitude ?? _initialPosition.latitude,
                  initialLongitude: _currentLocation?.longitude ?? _initialPosition.longitude,
                ),
              ),
            );

            if (result == true) {
              _loadPlaces();
            }
          } else {
            // If in map view, add place at map center
            final center = _mapController.camera.center;
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddPlaceScreen(
                  initialLatitude: center.latitude,
                  initialLongitude: center.longitude,
                ),
              ),
            );

            if (result == true) {
              _loadPlaces();
            }
          }
        },
        child: const Icon(Icons.add_location),
      ),
    );
  }

  Widget _buildMapView() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _initialPosition,
            initialZoom: _initialZoom,
            onTap: _onMapTap,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all,
            ),
            minZoom: 3.0,
            maxZoom: 19.0,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.travel_together',
              maxZoom: 19,
            ),
            MarkerLayer(
              markers: [
                // Current location marker
                if (_currentLocation != null)
                  Marker(
                    point: _currentLocation!,
                    width: 30,
                    height: 30,
                    child: const Icon(
                      Icons.my_location,
                      color: Colors.green,
                      size: 30,
                    ),
                  ),
                // Place markers
                ..._places.map((place) {
                  return Marker(
                    point: LatLng(place.latitude, place.longitude),
                    width: 50,
                    height: 50,
                    child: GestureDetector(
                      onTap: () {
                        _showPlaceInfo(place);
                      },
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
                                  colors: place.isFavorite
                                      ? [Colors.red.shade400, Colors.red.shade600]
                                      : [Colors.blue.shade400, Colors.blue.shade600],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _getIconForType(place.type),
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            if (place.isFavorite)
                              Positioned(
                                top: 0,
                                right: 0,
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.favorite,
                                    color: Colors.white,
                                    size: 10,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ],
        ),
        if (_isLoadingLocation)
          const Center(
            child: CircularProgressIndicator(),
          ),
        // Zoom controls
        Positioned(
          bottom: 100,
          right: 20,
          child: Column(
            children: [
              Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () {
                    final currentZoom = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center, currentZoom + 1);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.add, color: Colors.blue),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () {
                    final currentZoom = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center, currentZoom - 1);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.remove, color: Colors.blue),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildListView() {
    final theme = Theme.of(context);
    final placeTypes = ['Tous', 'Museum', 'Monument', 'Restaurant', 'Hotel', 'Park', 'Other'];

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.all(16),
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
              fillColor: theme.colorScheme.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
        // Filter chips
        SizedBox(
          height: 50,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: placeTypes.length,
            itemBuilder: (context, index) {
              final type = placeTypes[index];
              final isSelected = _filterType == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(type),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _filterType = type;
                      _filterPlaces();
                    });
                  },
                  selectedColor: theme.primaryColor.withOpacity(0.2),
                  checkmarkColor: theme.primaryColor,
                  labelStyle: TextStyle(
                    color: isSelected ? theme.primaryColor : theme.colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // Places count
        if (_filteredPlaces.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${_filteredPlaces.length} lieu${_filteredPlaces.length > 1 ? 'x' : ''} trouvé${_filteredPlaces.length > 1 ? 's' : ''}',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                  fontSize: 14,
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        // Places list
        Expanded(
          child: _filteredPlaces.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _searchController.text.isNotEmpty || _filterType != 'Tous'
                            ? Icons.search_off
                            : Icons.location_off,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _searchController.text.isNotEmpty || _filterType != 'Tous'
                            ? 'Aucun résultat'
                            : 'Aucun lieu ajouté',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _searchController.text.isNotEmpty || _filterType != 'Tous'
                            ? 'Essayez une autre recherche'
                            : 'Appuyez sur le bouton + pour ajouter un lieu',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[500],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _filteredPlaces.length,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemBuilder: (context, index) {
                    final place = _filteredPlaces[index];
                    return PlaceCard(
                      place: place,
                      onTap: () {
                        // Switch to map view and center on this place
                        setState(() {
                          _showListView = false;
                        });
                        _mapController.move(
                          LatLng(place.latitude, place.longitude),
                          15.0,
                        );
                      },
                      onFavoriteToggle: () async {
                        final updatedPlace = place.copyWith(isFavorite: !place.isFavorite);
                        await _placeService.update(updatedPlace);
                        _loadPlaces();
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showPlaceInfo(Place place) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: place.isFavorite
                          ? [Colors.red.shade400, Colors.red.shade600]
                          : [Colors.blue.shade300, Colors.blue.shade600],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getIconForType(place.type),
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        place.type,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    place.isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: place.isFavorite ? Colors.red : null,
                  ),
                  onPressed: () async {
                    final updatedPlace = place.copyWith(isFavorite: !place.isFavorite);
                    await _placeService.update(updatedPlace);
                    _loadPlaces();
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(
                  '${place.latitude.toStringAsFixed(6)}, ${place.longitude.toStringAsFixed(6)}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'museum':
        return Icons.museum;
      case 'monument':
        return Icons.account_tree;
      case 'restaurant':
        return Icons.restaurant;
      case 'hotel':
        return Icons.hotel;
      case 'park':
        return Icons.park;
      default:
        return Icons.place;
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}
