import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/itinerary_item.dart';
import '../models/stop_photo.dart';
import '../services/day_plan_service.dart';
import '../services/stop_photo_service.dart';
import '../utils/file_helper.dart';

class StopPhotosGalleryScreen extends StatefulWidget {
  final int dayPlanId;
  final int? stopId; // If null, show all stops
  final String? stopName; // For single stop view

  const StopPhotosGalleryScreen({
    Key? key,
    required this.dayPlanId,
    this.stopId,
    this.stopName,
  }) : super(key: key);

  @override
  State<StopPhotosGalleryScreen> createState() => _StopPhotosGalleryScreenState();
}

class _StopPhotosGalleryScreenState extends State<StopPhotosGalleryScreen> {
  final DayPlanService _dayPlanService = DayPlanService();
  final StopPhotoService _photoService = StopPhotoService();
  List<ItineraryItem> _stops = [];
  Map<int, List<StopPhoto>> _photosByStop = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    // Load all stops for this day plan
    final stops = await _dayPlanService.getItineraryItemsByDayPlanId(widget.dayPlanId);
    
    // Filter to single stop if specified
    final filteredStops = widget.stopId != null
        ? stops.where((s) => s.id == widget.stopId).toList()
        : stops;

    // Load photos for each stop
    final photosMap = <int, List<StopPhoto>>{};
    for (final stop in filteredStops) {
      if (stop.id != null) {
        final photos = await _photoService.getPhotosByStopId(stop.id!);
        if (photos.isNotEmpty) {
          photosMap[stop.id!] = photos;
        }
      }
    }

    setState(() {
      _stops = filteredStops;
      _photosByStop = photosMap;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.stopName ?? 'Galerie de souvenirs'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _photosByStop.isEmpty
              ? _buildEmptyState()
              : widget.stopId != null
                  ? _buildSingleStopGallery()
                  : _buildAllStopsGallery(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.photo_library_outlined, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'Aucune photo pour le moment',
            style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildSingleStopGallery() {
    final photos = _photosByStop[widget.stopId] ?? [];
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: photos.length,
      itemBuilder: (context, index) {
        final photo = photos[index];
        return GestureDetector(
          onTap: () => _showPhotoDetail(photo, photos, index),
          child: Container(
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
    );
  }

  Widget _buildAllStopsGallery() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _stops.length,
      itemBuilder: (context, index) {
        final stop = _stops[index];
        final photos = stop.id != null ? _photosByStop[stop.id] : null;
        
        if (photos == null || photos.isEmpty) {
          return const SizedBox.shrink();
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.blue.shade400, Colors.blue.shade600],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stop.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (stop.category != null)
                            Text(
                              stop.category!,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      '${photos.length} photo${photos.length > 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: photos.length,
                  itemBuilder: (context, photoIndex) {
                    final photo = photos[photoIndex];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StopPhotosGalleryScreen(
                              dayPlanId: widget.dayPlanId,
                              stopId: stop.id,
                              stopName: stop.name,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        width: 120,
                        height: 120,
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
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _showPhotoDetail(StopPhoto photo, List<StopPhoto> allPhotos, int currentIndex) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            PageView.builder(
              itemCount: allPhotos.length,
              controller: PageController(initialPage: currentIndex),
              itemBuilder: (context, index) {
                final p = allPhotos[index];
                return InteractiveViewer(
                  child: kIsWeb
                      ? Image.network(
                          p.photoPath,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.black,
                              child: const Center(
                                child: Icon(Icons.broken_image, color: Colors.white, size: 50),
                              ),
                            );
                          },
                        )
                      : Image.file(
                          FileHelper.createFile(p.photoPath)!,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.black,
                              child: const Center(
                                child: Icon(Icons.broken_image, color: Colors.white, size: 50),
                              ),
                            );
                          },
                        ),
                );
              },
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 70,
              child: IconButton(
                icon: const Icon(Icons.delete, color: Colors.white),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Supprimer la photo'),
                      content: const Text('Êtes-vous sûr de vouloir supprimer cette photo ?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Annuler'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );

                  if (confirmed == true && mounted) {
                    await _photoService.deletePhoto(photo.id!);
                    Navigator.pop(context); // Close photo detail
                    _loadData(); // Reload photos
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Photo supprimée')),
                      );
                    }
                  }
                },
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

