class DayPlan {
  final int? id;
  final String title;
  final DateTime date;

  DayPlan({
    this.id,
    required this.title,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'date': date.toIso8601String(),
    };
  }

  factory DayPlan.fromMap(Map<String, dynamic> map) {
    return DayPlan(
      id: map['id'] as int?,
      title: map['title'] as String,
      date: DateTime.parse(map['date'] as String),
    );
  }

  DayPlan copyWith({
    int? id,
    String? title,
    DateTime? date,
  }) {
    return DayPlan(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
    );
  }
}

