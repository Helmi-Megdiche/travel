class FavoritePlace {
  final int? id;
  final String name;
  final double latitude;
  final double longitude;
  final String? category; // e.g., "Restaurant", "Museum", "Visit", "Rest"
  final String? note; // Optional note/description
  final String? address; // Full address if available
  final DateTime createdAt; // When it was favorited

  FavoritePlace({
    this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.category,
    this.note,
    this.address,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'category': category,
      'note': note,
      'address': address,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory FavoritePlace.fromMap(Map<String, dynamic> map) {
    return FavoritePlace(
      id: map['id'] as int?,
      name: map['name'] as String,
      latitude: map['latitude'] as double,
      longitude: map['longitude'] as double,
      category: map['category'] as String?,
      note: map['note'] as String?,
      address: map['address'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
    );
  }

  FavoritePlace copyWith({
    int? id,
    String? name,
    double? latitude,
    double? longitude,
    String? category,
    String? note,
    String? address,
    DateTime? createdAt,
  }) {
    return FavoritePlace(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      category: category ?? this.category,
      note: note ?? this.note,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

