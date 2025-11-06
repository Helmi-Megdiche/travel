class JournalEntry {
  final int? id;
  final String title;
  final String content;
  final String date;
  final String location;
  final String? photoPath;

  JournalEntry({
    this.id,
    required this.title,
    required this.content,
    required this.date,
    required this.location,
    this.photoPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'date': date,
      'location': location,
      'photoPath': photoPath,
    };
  }

  factory JournalEntry.fromMap(Map<String, dynamic> map) {
    return JournalEntry(
      id: map['id'] as int?,
      title: map['title'] as String,
      content: map['content'] as String,
      date: map['date'] as String,
      location: map['location'] as String,
      photoPath: map['photoPath'] as String?,
    );
  }

  JournalEntry copyWith({
    int? id,
    String? title,
    String? content,
    String? date,
    String? location,
    String? photoPath,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      date: date ?? this.date,
      location: location ?? this.location,
      photoPath: photoPath ?? this.photoPath,
    );
  }
}

