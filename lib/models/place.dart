class Place {
  final int? id;
  final String name;
  final String type;
  final double latitude;
  final double longitude;
  final bool isFavorite;

  Place({
    this.id,
    required this.name,
    required this.type,
    required this.latitude,
    required this.longitude,
    this.isFavorite = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'latitude': latitude,
      'longitude': longitude,
      'isFavorite': isFavorite ? 1 : 0,
    };
  }

  factory Place.fromMap(Map<String, dynamic> map) {
    return Place(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      latitude: map['latitude'] as double,
      longitude: map['longitude'] as double,
      isFavorite: (map['isFavorite'] as int) == 1,
    );
  }

  Place copyWith({
    int? id,
    String? name,
    String? type,
    double? latitude,
    double? longitude,
    bool? isFavorite,
  }) {
    return Place(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

