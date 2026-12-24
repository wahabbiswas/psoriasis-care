class ProgressPhoto {
  final int? id;
  final String date; // ISO YYYY-MM-DD
  final String imagePath;
  final String bodyArea;
  final int severityScore; // 0-10
  final String note;
  final DateTime createdAt;

  const ProgressPhoto({
    this.id,
    required this.date,
    required this.imagePath,
    required this.bodyArea,
    required this.severityScore,
    this.note = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'image_path': imagePath,
      'body_area': bodyArea,
      'severity_score': severityScore,
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ProgressPhoto.fromMap(Map<String, dynamic> map) {
    return ProgressPhoto(
      id: map['id'] as int?,
      date: map['date'] as String? ?? '',
      imagePath: map['image_path'] as String? ?? '',
      bodyArea: map['body_area'] as String? ?? 'অন্যান্য',
      severityScore: (map['severity_score'] as num? ?? 5).toInt(),
      note: map['note'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  ProgressPhoto copyWith({
    int? id,
    String? date,
    String? imagePath,
    String? bodyArea,
    int? severityScore,
    String? note,
    DateTime? createdAt,
  }) {
    return ProgressPhoto(
      id: id ?? this.id,
      date: date ?? this.date,
      imagePath: imagePath ?? this.imagePath,
      bodyArea: bodyArea ?? this.bodyArea,
      severityScore: severityScore ?? this.severityScore,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
