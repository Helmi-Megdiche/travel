class ItineraryItem {
  final int? id;
  final int dayPlanId;
  final String name;
  final double latitude;
  final double longitude;
  final String time; // Format: "HH:mm" (e.g., "14:30")
  final String? note;
  final String? category; // e.g., "Restaurant", "Museum", "Visit", "Rest"

  ItineraryItem({
    this.id,
    required this.dayPlanId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.time,
    this.note,
    this.category,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'dayPlanId': dayPlanId,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'time': time,
      'note': note,
      'category': category,
    };
  }

  factory ItineraryItem.fromMap(Map<String, dynamic> map) {
    return ItineraryItem(
      id: map['id'] as int?,
      dayPlanId: map['dayPlanId'] as int,
      name: map['name'] as String,
      latitude: map['latitude'] as double,
      longitude: map['longitude'] as double,
      time: map['time'] as String,
      note: map['note'] as String?,
      category: map['category'] as String?,
    );
  }

  ItineraryItem copyWith({
    int? id,
    int? dayPlanId,
    String? name,
    double? latitude,
    double? longitude,
    String? time,
    String? note,
    String? category,
  }) {
    return ItineraryItem(
      id: id ?? this.id,
      dayPlanId: dayPlanId ?? this.dayPlanId,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      time: time ?? this.time,
      note: note ?? this.note,
      category: category ?? this.category,
    );
  }
}

