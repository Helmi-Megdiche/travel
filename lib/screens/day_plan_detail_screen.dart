import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import '../models/day_plan.dart';
import '../models/itinerary_item.dart';
import '../models/stop_photo.dart';
import '../services/day_plan_service.dart';
import '../services/routing_service.dart' show RoutingService, RouteInfo;
import '../services/place_search_service.dart';
import '../services/favorite_place_service.dart';
import '../services/stop_photo_service.dart';
import '../utils/file_helper.dart';
import 'add_day_plan_screen.dart';
import 'stop_photos_gallery_screen.dart';

class DayPlanDetailScreen extends StatefulWidget {
  final int dayPlanId;

  const DayPlanDetailScreen({Key? key, required this.dayPlanId}) : super(key: key);

  @override
  State<DayPlanDetailScreen> createState() => _DayPlanDetailScreenState();
}

class _DayPlanDetailScreenState extends State<DayPlanDetailScreen> {
  final DayPlanService _dayPlanService = DayPlanService();
  final FavoritePlaceService _favoriteService = FavoritePlaceService();
  final StopPhotoService _photoService = StopPhotoService();
  final ImagePicker _imagePicker = ImagePicker();
  final MapController _mapController = MapController();

  DayPlan? _dayPlan;
  List<ItineraryItem> _itineraryItems = [];
  List<List<LatLng>> _routes = []; // For backward compatibility
  List<RouteInfo> _routesInfo = []; // Route info with duration and distance
  LatLng? _currentLocation;
  int? _nextStopIndex; // Index of the next stop based on current time
  bool _isLoading = true;
  bool _isLoadingRoutes = false;
  bool _showListView = false;

  @override
  void initState() {
    super.initState();
    _loadDayPlan();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
      });

      // Reload routes to include route from current location
      if (_itineraryItems.isNotEmpty) {
        _loadRoutes();
      }
    } catch (e) {
      // Location error - silently fail
    }
  }

  /// Parse time string (HH:mm) and return TimeOfDay
  TimeOfDay _parseTime(String timeStr) {
    final parts = timeStr.split(':');
    if (parts.length == 2) {
      final hour = int.tryParse(parts[0]) ?? 0;
      final minute = int.tryParse(parts[1]) ?? 0;
      return TimeOfDay(hour: hour, minute: minute);
    }
    return const TimeOfDay(hour: 0, minute: 0);
  }

  /// Find the next stop index based on current time
  int? _findNextStopIndex() {
    if (_itineraryItems.isEmpty) return null;

    final now = TimeOfDay.now();
    
    for (int i = 0; i < _itineraryItems.length; i++) {
      final stopTime = _parseTime(_itineraryItems[i].time);
      if (stopTime.hour > now.hour || 
          (stopTime.hour == now.hour && stopTime.minute >= now.minute)) {
        return i;
      }
    }
    
    // If all stops have passed, return the first one
    return 0;
  }

  Future<void> _loadDayPlan() async {
    setState(() {
      _isLoading = true;
    });
    final plan = await _dayPlanService.getDayPlanById(widget.dayPlanId);
    final items = await _dayPlanService.getItineraryItemsByDayPlanId(widget.dayPlanId);
    setState(() {
      _dayPlan = plan;
      _itineraryItems = items;
      _nextStopIndex = _findNextStopIndex();
      _isLoading = false;
    });
    
    // Load routes between consecutive stops
    if (_itineraryItems.isNotEmpty) {
      _loadRoutes();
    }
    
    // Center map on first item if available
    if (_itineraryItems.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(
          LatLng(_itineraryItems.first.latitude, _itineraryItems.first.longitude),
          13.0,
        );
      });
    }
  }

  Future<void> _loadRoutes() async {
    if (_itineraryItems.isEmpty) {
      return;
    }

    setState(() {
      _isLoadingRoutes = true;
    });

    final routes = <List<LatLng>>[];
    final routesInfo = <RouteInfo>[];

    // If we have current location, add route from current location to first stop
    if (_currentLocation != null && _itineraryItems.isNotEmpty) {
      final routeToFirst = await RoutingService.getRouteInfo(
        _currentLocation!,
        LatLng(_itineraryItems.first.latitude, _itineraryItems.first.longitude),
      );
      if (routeToFirst != null && routeToFirst.points.isNotEmpty) {
        routes.add(routeToFirst.points);
        routesInfo.add(routeToFirst);
      }
    }

    // Add routes between consecutive stops (already sorted by time)
    if (_itineraryItems.length >= 2) {
      final stops = _itineraryItems.map((item) => LatLng(item.latitude, item.longitude)).toList();
      final stopRoutesInfo = await RoutingService.getRoutesInfoForStops(stops);
      for (final routeInfo in stopRoutesInfo) {
        routes.add(routeInfo.points);
        routesInfo.add(routeInfo);
      }
    }
    
    setState(() {
      _routes = routes;
      _routesInfo = routesInfo;
      _isLoadingRoutes = false;
    });

    // Adjust map bounds to show all stops, routes, and user location
    if (_itineraryItems.isNotEmpty && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final points = <LatLng>[];
        if (_currentLocation != null) {
          points.add(_currentLocation!);
        }
        points.addAll(
          _itineraryItems.map((item) => LatLng(item.latitude, item.longitude)),
        );
        
        final bounds = LatLngBounds.fromPoints(points);
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.all(50),
          ),
        );
      });
    }
  }

  void _showStopInfo(ItineraryItem item, int index) {
    // Fetch place info to show additional details
    _showStopInfoWithDetails(item, index);
  }

  Future<void> _showStopInfoWithDetails(ItineraryItem item, int index) async {
    // Show loading while fetching place info
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: const Center(child: CircularProgressIndicator()),
      ),
    );

    // Fetch place information
    final placeInfo = await PlaceSearchService.getPlaceInfo(
      LatLng(item.latitude, item.longitude),
    );

    // Close loading dialog
    if (!mounted) return;
    Navigator.pop(context);

    // Show full info dialog
    _displayStopInfo(item, index, placeInfo);
  }

  void _displayStopInfo(ItineraryItem item, int index, PlaceInfo? placeInfo) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                // Header
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue.shade300,
                            Colors.blue.shade600,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(
                                item.time,
                                style: TextStyle(color: Colors.grey[600], fontSize: 14),
                              ),
                              if (item.category != null) ...[
                                const SizedBox(width: 16),
                                Icon(Icons.label, size: 16, color: Colors.grey[600]),
                                const SizedBox(width: 4),
                                Text(
                                  item.category!,
                                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    FutureBuilder<bool>(
                      future: _favoriteService.isPlaceFavorited(item.latitude, item.longitude),
                      builder: (context, snapshot) {
                        final isFavorited = snapshot.data ?? false;
                        return IconButton(
                          icon: Icon(
                            isFavorited ? Icons.favorite : Icons.favorite_border,
                            color: isFavorited ? Colors.red : Colors.grey,
                          ),
                          onPressed: () async {
                            final favorited = await _favoriteService.toggleFavorite(
                              name: item.name,
                              latitude: item.latitude,
                              longitude: item.longitude,
                              category: item.category,
                              note: item.note,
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
                              setState(() {}); // Refresh the icon
                            }
                          },
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () {
                        Navigator.pop(context);
                        _editStop(item);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        Navigator.pop(context);
                        await _deleteStop(item);
                      },
                    ),
                  ],
                ),
                
                // Description (from note)
                if (item.note != null && item.note!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.description, size: 18, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Text(
                        'Description:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      item.note!,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade800,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],

                // Contact Information
                if (placeInfo != null) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Informations de contact',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (placeInfo.phone != null)
                    _buildInfoRow(Icons.phone, 'Téléphone', placeInfo.phone!),
                  if (placeInfo.email != null)
                    _buildInfoRow(Icons.email, 'Email', placeInfo.email!),
                  if (placeInfo.website != null)
                    _buildInfoRow(Icons.language, 'Site web', placeInfo.website!, isLink: true),
                  if (placeInfo.openingHours != null)
                    _buildInfoRow(Icons.schedule, 'Horaires', placeInfo.openingHours!),
                ],

                // Social Media
                if (placeInfo != null && 
                    (placeInfo.facebook != null || 
                     placeInfo.instagram != null || 
                     placeInfo.twitter != null)) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Réseaux sociaux',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (placeInfo.facebook != null)
                        _buildSocialChip(Icons.facebook, 'Facebook', placeInfo.facebook!),
                      if (placeInfo.instagram != null)
                        _buildSocialChip(Icons.camera_alt, 'Instagram', placeInfo.instagram!),
                      if (placeInfo.twitter != null)
                        _buildSocialChip(Icons.alternate_email, 'Twitter', placeInfo.twitter!),
                    ],
                  ),
                ],

                // Restaurant/Hotel specific info
                if (placeInfo != null) ...[
                  if (placeInfo.cuisine != null || 
                      placeInfo.dietaryOptions != null ||
                      placeInfo.capacity != null ||
                      placeInfo.parking != null ||
                      placeInfo.wifi != null) ...[
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),
                    Text(
                      'Informations pratiques',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (placeInfo.cuisine != null)
                      _buildInfoRow(Icons.restaurant, 'Cuisine', placeInfo.cuisine!),
                    if (placeInfo.dietaryOptions != null && placeInfo.dietaryOptions!.isNotEmpty)
                      _buildInfoRow(
                        Icons.restaurant_menu, 
                        'Options diététiques', 
                        placeInfo.dietaryOptions!.join(', '),
                      ),
                    if (placeInfo.capacity != null)
                      _buildInfoRow(Icons.people, 'Capacité', placeInfo.capacity!),
                    if (placeInfo.parking != null)
                      _buildInfoRow(Icons.local_parking, 'Parking', placeInfo.parking!),
                    if (placeInfo.wifi != null)
                      _buildInfoRow(Icons.wifi, 'WiFi', placeInfo.wifi!),
                  ],

                  // Hotel specific
                  if (placeInfo.rooms != null || 
                      placeInfo.beds != null ||
                      placeInfo.checkIn != null ||
                      placeInfo.checkOut != null) ...[
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),
                    Text(
                      'Informations hôtel',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (placeInfo.rooms != null)
                      _buildInfoRow(Icons.hotel, 'Chambres', placeInfo.rooms!),
                    if (placeInfo.beds != null)
                      _buildInfoRow(Icons.bed, 'Lits', placeInfo.beds!),
                    if (placeInfo.checkIn != null)
                      _buildInfoRow(Icons.login, 'Check-in', placeInfo.checkIn!),
                    if (placeInfo.checkOut != null)
                      _buildInfoRow(Icons.logout, 'Check-out', placeInfo.checkOut!),
                  ],
                ],

                // Photos Section
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.photo_library, size: 18, color: Colors.blue.shade700),
                        const SizedBox(width: 8),
                        Text(
                          'Souvenirs',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () => _addPhotoToStop(item),
                      icon: const Icon(Icons.add_photo_alternate, size: 18),
                      label: const Text('Ajouter'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FutureBuilder<List<StopPhoto>>(
                  future: _photoService.getPhotosByStopId(item.id!),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final photos = snapshot.data ?? [];
                    if (photos.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.photo_library_outlined, size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 8),
                            Text(
                              'Aucune photo pour le moment',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                            ),
                          ],
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 100,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: photos.length > 5 ? 5 : photos.length,
                            itemBuilder: (context, idx) {
                              final photo = photos[idx];
                              return GestureDetector(
                                onTap: () {
                                  Navigator.pop(context);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => StopPhotosGalleryScreen(
                                        dayPlanId: widget.dayPlanId,
                                        stopId: item.id!,
                                        stopName: item.name,
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 100,
                                  height: 100,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.grey.shade300),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: kIsWeb
                                        ? Image.network(
                                            photo.photoPath,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return Container(
                                                color: Colors.grey.shade200,
                                                child: Icon(Icons.broken_image, color: Colors.grey.shade400),
                                              );
                                            },
                                          )
                                        : Image.file(
                                            FileHelper.createFile(photo.photoPath)!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return Container(
                                                color: Colors.grey.shade200,
                                                child: Icon(Icons.broken_image, color: Colors.grey.shade400),
                                              );
                                            },
                                          ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        if (photos.length > 5)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => StopPhotosGalleryScreen(
                                      dayPlanId: widget.dayPlanId,
                                      stopId: item.id!,
                                      stopName: item.name,
                                    ),
                                  ),
                                );
                              },
                              child: Text('Voir toutes les photos (${photos.length})'),
                            ),
                          ),
                      ],
                    );
                  },
                ),

                // Location
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${item.latitude.toStringAsFixed(6)}, ${item.longitude.toStringAsFixed(6)}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {bool isLink = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                if (isLink)
                  InkWell(
                    onTap: () {
                      // Could open URL in browser
                    },
                    child: Text(
                      value,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue.shade700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  )
                else
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addPhotoToStop(ItineraryItem item) async {
    if (item.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ajouter une photo. Veuillez enregistrer le plan d\'abord.')),
      );
      return;
    }

    // Show source selection
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choisir depuis la galerie'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.cancel),
              title: const Text('Annuler'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        // Show loading
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );

        try {
          // Save the image file
          // On web, use the path directly; on mobile/desktop, use File
          final imageFile = kIsWeb ? pickedFile.path : FileHelper.createFile(pickedFile.path)!;
          final savedPath = await _photoService.saveImageFile(imageFile, item.id!);

          // Create and save photo record
          final photo = StopPhoto(
            itineraryItemId: item.id!,
            photoPath: savedPath,
          );
          await _photoService.insertPhoto(photo);

          if (mounted) {
            Navigator.pop(context); // Close loading
            Navigator.pop(context); // Close stop info dialog
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Photo ajoutée avec succès'),
                duration: Duration(seconds: 2),
              ),
            );
            setState(() {}); // Refresh to show new photo
          }
        } catch (e) {
          if (mounted) {
            Navigator.pop(context); // Close loading
            // Show more detailed error message
            final errorMessage = e.toString().replaceAll('Exception: ', '');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Erreur lors de l\'ajout de la photo: $errorMessage'),
                duration: const Duration(seconds: 5),
                action: SnackBarAction(
                  label: 'Détails',
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Erreur détaillée'),
                        content: SingleChildScrollView(
                          child: Text(e.toString()),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Fermer'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Widget _buildSocialChip(IconData icon, String label, String url) {
    return InkWell(
      onTap: () {
        // Could open URL in browser
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.blue.shade700),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editStop(ItineraryItem item) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddDayPlanScreen(dayPlan: _dayPlan),
      ),
    );
    if (result == true) {
      _loadDayPlan();
    }
  }

  Future<void> _deleteStop(ItineraryItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l\'arrêt'),
        content: Text('Êtes-vous sûr de vouloir supprimer "${item.name}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _dayPlanService.deleteItineraryItem(item.id!);
      _loadDayPlan(); // This will reload routes too
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Arrêt supprimé')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Plan de Journée')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_dayPlan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Plan de Journée')),
        body: const Center(child: Text('Plan introuvable')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          _dayPlan!.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.photo_library),
            tooltip: 'Galerie de souvenirs',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => StopPhotosGalleryScreen(
                    dayPlanId: widget.dayPlanId,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(_showListView ? Icons.map : Icons.list),
            onPressed: () {
              setState(() {
                _showListView = !_showListView;
              });
            },
            tooltip: _showListView ? 'Voir la carte' : 'Voir la liste',
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddDayPlanScreen(dayPlan: _dayPlan),
                ),
              );
              if (result == true) {
                _loadDayPlan();
              }
            },
            tooltip: 'Modifier',
          ),
        ],
      ),
      body: _showListView ? _buildListView() : _buildMapView(),
      floatingActionButton: _isLoadingRoutes && _itineraryItems.length >= 2
          ? FloatingActionButton(
              onPressed: null,
              backgroundColor: Colors.blue.shade100,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : null,
    );
  }

  Widget _buildMapView() {
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _itineraryItems.isNotEmpty
                      ? LatLng(_itineraryItems.first.latitude, _itineraryItems.first.longitude)
                      : const LatLng(48.8566, 2.3522),
                  initialZoom: 13.0,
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
              // Route polylines (visual)
              if (!_isLoadingRoutes && _routes.isNotEmpty)
                PolylineLayer(
                  polylines: _routes.asMap().entries.map((entry) {
                    final index = entry.key;
                    final route = entry.value;
                    // Highlight only the first route (from current location to first stop)
                    bool isRouteToNextStop = false;
                    if (_currentLocation != null) {
                        // Only highlight the first route: current location -> first stop
                        isRouteToNextStop = (index == 0);
                    } else if (_nextStopIndex != null) {
                        // No current location, highlight route TO next stop
                        // Route index 0 = stop 0 -> stop 1
                        // Route index 1 = stop 1 -> stop 2
                        isRouteToNextStop = (_nextStopIndex! > 0 && index == _nextStopIndex! - 1);
                    }
                    return Polyline(
                      points: route,
                      strokeWidth: isRouteToNextStop ? 5.0 : 3.0,
                      color: isRouteToNextStop ? Colors.green.shade600 : Colors.blue.shade400,
                      borderStrokeWidth: isRouteToNextStop ? 2.0 : 1.0,
                      borderColor: isRouteToNextStop ? Colors.green.shade300 : Colors.blue.shade300,
                    );
                  }).toList(),
                ),
              // Current location marker
              if (_currentLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation!,
                      width: 40,
                      height: 40,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withOpacity(0.5),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.green,
                          size: 30,
                        ),
                      ),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: _itineraryItems.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final isNextStop = index == _nextStopIndex;
                  final isAfterNext = _nextStopIndex != null && index == _nextStopIndex! + 1;
                  
                  return Marker(
                    point: LatLng(item.latitude, item.longitude),
                    width: isNextStop ? 60 : 50,
                    height: isNextStop ? 60 : 50,
                    child: GestureDetector(
                      onTap: () => _showStopInfo(item, index),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: isNextStop 
                                  ? Colors.green.withOpacity(0.5)
                                  : Colors.black.withOpacity(0.3),
                              blurRadius: isNextStop ? 12 : 8,
                              spreadRadius: isNextStop ? 2 : 0,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: isNextStop ? 50 : 40,
                              height: isNextStop ? 50 : 40,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isNextStop
                                      ? [Colors.green.shade400, Colors.green.shade600]
                                      : isAfterNext
                                          ? [Colors.orange.shade400, Colors.orange.shade600]
                                          : [Colors.blue.shade400, Colors.blue.shade600],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: isNextStop ? 18 : 16,
                                  ),
                                ),
                              ),
                            ),
                            if (isNextStop)
                              Positioned(
                                top: -5,
                                right: -5,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.green.withOpacity(0.5),
                                        blurRadius: 8,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.navigation,
                                    color: Colors.white,
                                    size: 16,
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
              // Route details button overlay
              if (!_isLoadingRoutes && _routes.isNotEmpty)
                Positioned(
                  top: 16,
                  right: 16,
                  child: FloatingActionButton(
                    mini: true,
                    onPressed: _showRouteDetails,
                    tooltip: 'Détails de l\'itinéraire',
                    child: const Icon(Icons.route),
                  ),
                ),
            ],
          ),
        ),
        // Itinerary list below map
        Container(
          height: 200,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Itinéraire (${_itineraryItems.length} arrêts)',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _itineraryItems.isEmpty
                    ? Center(
                        child: Text(
                          'Aucun arrêt',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      )
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _itineraryItems.length,
                        itemBuilder: (context, index) {
                          final item = _itineraryItems[index];
                          return GestureDetector(
                            onTap: () {
                              _mapController.move(
                                LatLng(item.latitude, item.longitude),
                                15.0,
                              );
                              _showStopInfo(item, index);
                            },
                            child: Container(
                              width: 200,
                              margin: const EdgeInsets.only(right: 12),
                              child: Card(
                                color: index == _nextStopIndex 
                                    ? Colors.green.shade50 
                                    : (_nextStopIndex != null && index == _nextStopIndex! + 1)
                                        ? Colors.orange.shade50
                                        : null,
                                elevation: index == _nextStopIndex ? 4 : 2,
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: index == _nextStopIndex
                                                ? Colors.green
                                                : (_nextStopIndex != null && index == _nextStopIndex! + 1)
                                                    ? Colors.orange
                                                    : Theme.of(context).primaryColor,
                                            radius: 16,
                                            child: Text(
                                              '${index + 1}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              item.name,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: index == _nextStopIndex 
                                                    ? Colors.green.shade700 
                                                    : null,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (index == _nextStopIndex)
                                            const Icon(
                                              Icons.navigation,
                                              color: Colors.green,
                                              size: 18,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                                          const SizedBox(width: 4),
                                          Text(
                                            item.time,
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (item.category != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          item.category!,
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildListView() {
    return ListView.builder(
      itemCount: _itineraryItems.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final item = _itineraryItems[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: index == _nextStopIndex 
              ? Colors.green.shade50 
              : (_nextStopIndex != null && index == _nextStopIndex! + 1)
                  ? Colors.orange.shade50
                  : null,
          elevation: index == _nextStopIndex ? 4 : 2,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: index == _nextStopIndex
                  ? Colors.green
                  : (_nextStopIndex != null && index == _nextStopIndex! + 1)
                      ? Colors.orange
                      : Theme.of(context).primaryColor,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${index + 1}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  if (index == _nextStopIndex) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.navigation, color: Colors.white, size: 14),
                  ],
                ],
              ),
            ),
            title: Text(
              item.name,
              style: TextStyle(
                fontWeight: index == _nextStopIndex ? FontWeight.bold : FontWeight.normal,
                color: index == _nextStopIndex ? Colors.green.shade700 : null,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(item.time, style: TextStyle(color: Colors.grey[600])),
                    if (item.category != null) ...[
                      const SizedBox(width: 16),
                      Icon(Icons.label, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(item.category!, style: TextStyle(color: Colors.grey[600])),
                    ],
                  ],
                ),
                if (item.note != null && item.note!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(item.note!),
                ],
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.location_on),
                  onPressed: () {
                    setState(() {
                      _showListView = false;
                    });
                    _mapController.move(
                      LatLng(item.latitude, item.longitude),
                      15.0,
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteStop(item),
                ),
              ],
            ),
            onTap: () => _showStopInfo(item, index),
          ),
        );
      },
    );
  }

  /// Show route details dialog with travel times and distances
  void _showRouteDetails() {
    if (_routesInfo.isEmpty) return;

    // Calculate total time and distance
    Duration totalDuration = Duration.zero;
    double totalDistance = 0.0;
    for (final routeInfo in _routesInfo) {
      totalDuration += routeInfo.duration;
      totalDistance += routeInfo.distance;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Column(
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
                      Icon(Icons.route, color: Theme.of(context).primaryColor, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Détails de l\'itinéraire',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${_routesInfo.length} segment${_routesInfo.length > 1 ? 's' : ''}',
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
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      // Route segments
                      ..._routesInfo.asMap().entries.map((entry) {
                        final index = entry.key;
                        final routeInfo = entry.value;
                        
                        // Determine start and end points
                        String startLabel;
                        String endLabel;
                        ItineraryItem? endItem;
                        
                        if (_currentLocation != null) {
                          if (index == 0) {
                            startLabel = 'Position actuelle';
                            endItem = _itineraryItems[0];
                            endLabel = _itineraryItems[0].name;
                          } else {
                            final startItem = _itineraryItems[index - 1];
                            endItem = _itineraryItems[index];
                            startLabel = startItem.name;
                            endLabel = endItem.name;
                          }
                        } else {
                          if (index < _itineraryItems.length - 1) {
                            final startItem = _itineraryItems[index];
                            endItem = _itineraryItems[index + 1];
                            startLabel = startItem.name;
                            endLabel = endItem.name;
                          } else {
                            return const SizedBox.shrink();
                          }
                        }
                        
                        return _buildRouteSegmentCard(
                          index: index,
                          routeInfo: routeInfo,
                          startLabel: startLabel,
                          endLabel: endLabel,
                          endItem: endItem,
                        );
                      }),
                      
                      const Divider(height: 32),
                      
                      // Total summary
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(Icons.timeline, color: Colors.blue.shade700, size: 24),
                                const SizedBox(width: 12),
                                Text(
                                  'Total',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                Column(
                                  children: [
                                    Icon(Icons.access_time, color: Colors.blue.shade700),
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatDuration(totalDuration),
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade700,
                                      ),
                                    ),
                                    Text(
                                      'Temps total',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.blue.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  children: [
                                    Icon(Icons.straighten, color: Colors.blue.shade700),
                                    const SizedBox(height: 4),
                                    Text(
                                      totalDistance >= 1000
                                          ? '${(totalDistance / 1000).toStringAsFixed(1)} km'
                                          : '${totalDistance.toStringAsFixed(0)} m',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade700,
                                      ),
                                    ),
                                    Text(
                                      'Distance totale',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.blue.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildRouteSegmentCard({
    required int index,
    required RouteInfo routeInfo,
    required String startLabel,
    required String endLabel,
    ItineraryItem? endItem,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.place, size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              startLabel,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.arrow_downward, size: 16, color: Colors.grey[400]),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              endLabel,
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildInfoChip(
                  icon: Icons.access_time,
                  label: routeInfo.formattedDuration,
                  color: Colors.orange,
                ),
                _buildInfoChip(
                  icon: Icons.straighten,
                  label: routeInfo.formattedDistance,
                  color: Colors.green,
                ),
              ],
            ),
            // Show place location details if available
            if (endItem != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.grey[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Coordonnées',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${endItem.latitude.toStringAsFixed(6)}, ${endItem.longitude.toStringAsFixed(6)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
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

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }
}

