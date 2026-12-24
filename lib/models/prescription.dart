class Prescription {
  final int? id;
  final String title;
  final String doctorName;
  final String hospitalName;
  final String visitDate; // ISO YYYY-MM-DD
  final String? nextVisitDate; // ISO YYYY-MM-DD
  final String imagePath;
  final String notes;
  final DateTime createdAt;

  const Prescription({
    this.id,
    required this.title,
    required this.doctorName,
    this.hospitalName = '',
    required this.visitDate,
    this.nextVisitDate,
    required this.imagePath,
    this.notes = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'doctor_name': doctorName,
      'hospital_name': hospitalName,
      'visit_date': visitDate,
      'next_visit_date': nextVisitDate,
      'image_path': imagePath,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Prescription.fromMap(Map<String, dynamic> map) {
    final nextRaw = (map['next_visit_date'] as String?)?.trim();
    return Prescription(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      doctorName: map['doctor_name'] as String? ?? '',
      hospitalName: map['hospital_name'] as String? ?? '',
      visitDate: map['visit_date'] as String? ?? '',
      nextVisitDate: (nextRaw == null || nextRaw.isEmpty) ? null : nextRaw,
      imagePath: map['image_path'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Prescription copyWith({
    int? id,
    String? title,
    String? doctorName,
    String? hospitalName,
    String? visitDate,
    String? nextVisitDate,
    bool clearNextVisit = false,
    String? imagePath,
    String? notes,
    DateTime? createdAt,
  }) {
    return Prescription(
      id: id ?? this.id,
      title: title ?? this.title,
      doctorName: doctorName ?? this.doctorName,
      hospitalName: hospitalName ?? this.hospitalName,
      visitDate: visitDate ?? this.visitDate,
      nextVisitDate: clearNextVisit ? null : (nextVisitDate ?? this.nextVisitDate),
      imagePath: imagePath ?? this.imagePath,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
