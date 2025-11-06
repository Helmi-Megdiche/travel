import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import '../models/day_plan.dart';
import '../models/itinerary_item.dart';
import '../services/day_plan_service.dart';
import '../services/place_search_service.dart';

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
  final MapController _mapController = MapController();
  
  DateTime _selectedDate = DateTime.now();
  List<ItineraryItem> _itineraryItems = [];
  List<PlaceInfo> _searchResults = [];
  bool _isSearching = false;
  bool _showSearchResults = false;

  @override
  void initState() {
    super.initState();
    if (widget.dayPlan != null) {
      _titleController.text = widget.dayPlan!.title;
      _selectedDate = widget.dayPlan!.date;
      _loadItineraryItems();
    }
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _onSearchChanged() async {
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
      return; // Wait for at least 3 characters
    }

    setState(() {
      _isSearching = true;
      _showSearchResults = true;
    });

    // Get current map center for nearby search
    final mapCenter = _mapController.camera.center;
    final results = await PlaceSearchService.searchPlaces(
      query,
      nearLocation: mapCenter,
    );

    if (mounted) {
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    }
  }

  Future<void> _selectPlaceFromSearch(PlaceInfo placeInfo) async {
    // Get coordinates from additionalInfo
    final lat = placeInfo.additionalInfo?['latitude'] as double?;
    final lon = placeInfo.additionalInfo?['longitude'] as double?;
    
    if (lat != null && lon != null) {
      final location = LatLng(lat, lon);
      
      // Clear search
      setState(() {
        _searchController.clear();
        _showSearchResults = false;
      });

      // Center map on selected place
      _mapController.move(location, 15.0);

      // Wait a bit for map to move, then show add dialog
      await Future.delayed(const Duration(milliseconds: 500));

      // Fetch detailed place info and show dialog
      final detailedPlaceInfo = await PlaceSearchService.getPlaceInfo(location);
      if (mounted) {
        _showAddStopDialog(location, detailedPlaceInfo);
      }
    } else {
      // Fallback: just clear search
      setState(() {
        _searchController.clear();
        _showSearchResults = false;
      });
    }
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
            title: const Text('Ajouter un arrêt'),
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
                                  itemCount: _searchResults.length,
                                  itemBuilder: (context, index) {
                                    final place = _searchResults[index];
                                    return ListTile(
                                      leading: Icon(
                                        Icons.location_on,
                                        color: Colors.blue.shade700,
                                      ),
                                      title: Text(
                                        place.name,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      subtitle: place.address != null
                                          ? Text(
                                              place.address!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            )
                                          : null,
                                      onTap: () => _selectPlaceFromSearch(place),
                                    );
                                  },
                                ),
                        ),
                      ),
                  ],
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

}

