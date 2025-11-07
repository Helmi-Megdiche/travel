import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/place_details.dart';

class PlaceDetailsBottomSheet extends StatelessWidget {
  final PlaceDetails place;
  final VoidCallback? onAddToDayPlan;

  const PlaceDetailsBottomSheet({
    Key? key,
    required this.place,
    this.onAddToDayPlan,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Column(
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
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Header with image and name
                    _buildHeader(context),
                    const SizedBox(height: 16),
                    
                    // Distance and category
                    _buildQuickInfo(context),
                    const Divider(height: 32),
                    
                    // Address
                    if (place.address != null) _buildSection(
                      icon: Icons.location_on,
                      title: 'Adresse',
                      content: place.address!,
                    ),
                    
                    // Opening hours
                    if (place.openingHours != null) _buildSection(
                      icon: Icons.access_time,
                      title: 'Horaires',
                      content: place.openingHours!,
                    ),
                    
                    // Contact info
                    if (place.phone != null || place.website != null || place.email != null)
                      _buildContactSection(context),
                    
                    // Practical info badges
                    if (place.badges.isNotEmpty) _buildBadgesSection(),
                    
                    // Restaurant specific
                    if (place.cuisine != null || place.dietaryOptions != null)
                      _buildRestaurantInfo(),
                    
                    // Hotel specific
                    if (place.rooms != null || place.beds != null)
                      _buildHotelInfo(),
                    
                    // Wikipedia description
                    if (place.wikipediaSummary != null) _buildSection(
                      icon: Icons.info,
                      title: 'Description',
                      content: place.wikipediaSummary!,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Add to Day Plan button
                    if (onAddToDayPlan != null)
                      ElevatedButton.icon(
                        onPressed: onAddToDayPlan,
                        icon: const Icon(Icons.add),
                        label: const Text('Ajouter au plan de la journée'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Image or placeholder
        if (place.wikipediaImageUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              place.wikipediaImageUrl!,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _buildImagePlaceholder(),
            ),
          )
        else
          _buildImagePlaceholder(),
        
        const SizedBox(height: 16),
        
        // Name and category
        Row(
          children: [
            if (place.categoryIcon != null)
              Icon(
                _getIconData(place.categoryIcon!),
                color: Theme.of(context).primaryColor,
                size: 28,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (place.category != null)
                    Text(
                      _formatCategory(place.category!),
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
      ],
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        Icons.place,
        size: 64,
        color: Colors.grey[400],
      ),
    );
  }

  Widget _buildQuickInfo(BuildContext context) {
    return Row(
      children: [
        if (place.formattedDistance != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.navigation, size: 16, color: Colors.blue[700]),
                const SizedBox(width: 4),
                Text(
                  place.formattedDistance!,
                  style: TextStyle(
                    color: Colors.blue[700],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        if (place.formattedDistance != null && place.categoryIcon != null)
          const SizedBox(width: 8),
        if (place.categoryIcon != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _getIconData(place.categoryIcon!),
                  size: 16,
                  color: Colors.green[700],
                ),
                const SizedBox(width: 4),
                Text(
                  _formatCategory(place.category ?? 'place'),
                  style: TextStyle(
                    color: Colors.green[700],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.grey[600], size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.contact_phone, color: Colors.grey[600], size: 20),
              const SizedBox(width: 12),
              Text(
                'Contact',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (place.phone != null)
                _buildActionButton(
                  icon: Icons.phone,
                  label: 'Appeler',
                  onTap: () => _launchUrl('tel:${place.phone}'),
                ),
              if (place.website != null)
                _buildActionButton(
                  icon: Icons.language,
                  label: 'Site web',
                  onTap: () => _launchUrl(place.website!),
                ),
              if (place.email != null)
                _buildActionButton(
                  icon: Icons.email,
                  label: 'Email',
                  onTap: () => _launchUrl('mailto:${place.email}'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 8),
            Text(label),
          ],
        ),
      ),
    );
  }

  Widget _buildBadgesSection() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.grey[600], size: 20),
              const SizedBox(width: 12),
              Text(
                'Informations',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: place.badges.map((badge) {
              IconData? icon;
              Color? color;
              switch (badge) {
                case 'WiFi':
                  icon = Icons.wifi;
                  color = Colors.blue;
                  break;
                case 'Parking':
                  icon = Icons.local_parking;
                  color = Colors.orange;
                  break;
                case 'Wheelchair':
                  icon = Icons.accessible;
                  color = Colors.green;
                  break;
                case '24h':
                  icon = Icons.access_time;
                  color = Colors.purple;
                  break;
                case 'Phone':
                  icon = Icons.phone;
                  color = Colors.teal;
                  break;
                case 'Website':
                  icon = Icons.language;
                  color = Colors.indigo;
                  break;
              }
              return Chip(
                avatar: icon != null ? Icon(icon, size: 16, color: color) : null,
                label: Text(badge),
                backgroundColor: color?.withOpacity(0.1),
                labelStyle: TextStyle(color: color, fontWeight: FontWeight.bold),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRestaurantInfo() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.restaurant, color: Colors.grey[600], size: 20),
              const SizedBox(width: 12),
              Text(
                'Restaurant',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (place.cuisine != null)
            _buildInfoRow('Cuisine', place.cuisine!),
          if (place.dietaryOptions != null && place.dietaryOptions!.isNotEmpty)
            _buildInfoRow('Options', place.dietaryOptions!.join(', ')),
          if (place.takeaway == true)
            const Chip(label: Text('À emporter'), avatar: Icon(Icons.shopping_bag, size: 16)),
          if (place.delivery == true)
            const Chip(label: Text('Livraison'), avatar: Icon(Icons.delivery_dining, size: 16)),
        ],
      ),
    );
  }

  Widget _buildHotelInfo() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hotel, color: Colors.grey[600], size: 20),
              const SizedBox(width: 12),
              Text(
                'Hôtel',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (place.rooms != null) _buildInfoRow('Chambres', place.rooms!),
          if (place.beds != null) _buildInfoRow('Lits', place.beds!),
          if (place.checkIn != null) _buildInfoRow('Check-in', place.checkIn!),
          if (place.checkOut != null) _buildInfoRow('Check-out', place.checkOut!),
          if (place.stars != null)
            Row(
              children: List.generate(5, (index) {
                return Icon(
                  index < place.stars! ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 20,
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'restaurant':
        return Icons.restaurant;
      case 'local_cafe':
        return Icons.local_cafe;
      case 'local_bar':
        return Icons.local_bar;
      case 'hotel':
        return Icons.hotel;
      case 'local_pharmacy':
        return Icons.local_pharmacy;
      case 'account_balance':
        return Icons.account_balance;
      case 'local_hospital':
        return Icons.local_hospital;
      case 'local_gas_station':
        return Icons.local_gas_station;
      case 'shopping_bag':
        return Icons.shopping_bag;
      default:
        return Icons.place;
    }
  }

  String _formatCategory(String category) {
    switch (category) {
      case 'restaurant':
        return 'Restaurant';
      case 'cafe':
        return 'Café';
      case 'hotel':
        return 'Hôtel';
      case 'bar':
        return 'Bar';
      case 'shop':
        return 'Magasin';
      case 'gas':
        return 'Station-service';
      case 'pharmacy':
        return 'Pharmacie';
      case 'bank':
        return 'Banque';
      case 'medical':
        return 'Médical';
      default:
        return category;
    }
  }
}

