class StopPhoto {
  final int? id;
  final int itineraryItemId; // Reference to the stop
  final String photoPath; // Local file path
  final DateTime createdAt; // When the photo was taken/added
  final String? caption; // Optional caption/note

  StopPhoto({
    this.id,
    required this.itineraryItemId,
    required this.photoPath,
    DateTime? createdAt,
    this.caption,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'itineraryItemId': itineraryItemId,
      'photoPath': photoPath,
      'createdAt': createdAt.toIso8601String(),
      'caption': caption,
    };
  }

  factory StopPhoto.fromMap(Map<String, dynamic> map) {
    return StopPhoto(
      id: map['id'] as int?,
      itineraryItemId: map['itineraryItemId'] as int,
      photoPath: map['photoPath'] as String,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
      caption: map['caption'] as String?,
    );
  }

  StopPhoto copyWith({
    int? id,
    int? itineraryItemId,
    String? photoPath,
    DateTime? createdAt,
    String? caption,
  }) {
    return StopPhoto(
      id: id ?? this.id,
      itineraryItemId: itineraryItemId ?? this.itineraryItemId,
      photoPath: photoPath ?? this.photoPath,
      createdAt: createdAt ?? this.createdAt,
      caption: caption ?? this.caption,
    );
  }
}

