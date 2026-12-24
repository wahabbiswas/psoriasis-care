class Medication {
  final int? id;
  final String name;
  final String type;
  final String dosage;
  final int hour;
  final int minute;
  final List<int> daysOfWeek; // 1=Mon..7=Sun, empty or all 7 = daily
  final bool isActive;
  final String notes;
  final DateTime createdAt;

  const Medication({
    this.id,
    required this.name,
    required this.type,
    required this.dosage,
    required this.hour,
    required this.minute,
    required this.daysOfWeek,
    this.isActive = true,
    this.notes = '',
    required this.createdAt,
  });

  bool get isDaily => daysOfWeek.isEmpty || daysOfWeek.length == 7;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type,
      'dosage': dosage,
      'hour': hour,
      'minute': minute,
      'days_of_week': daysOfWeek.join(','),
      'is_active': isActive ? 1 : 0,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Medication.fromMap(Map<String, dynamic> map) {
    final daysRaw = (map['days_of_week'] as String? ?? '').trim();
    final days = daysRaw.isEmpty
        ? <int>[]
        : daysRaw
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .where((d) => d >= 1 && d <= 7)
            .toList();

    return Medication(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      type: map['type'] as String? ?? 'মলম / ক্রিম',
      dosage: map['dosage'] as String? ?? '',
      hour: (map['hour'] as num? ?? 9).toInt(),
      minute: (map['minute'] as num? ?? 0).toInt(),
      daysOfWeek: days,
      isActive: (map['is_active'] as num? ?? 1).toInt() == 1,
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Medication copyWith({
    int? id,
    String? name,
    String? type,
    String? dosage,
    int? hour,
    int? minute,
    List<int>? daysOfWeek,
    bool? isActive,
    String? notes,
    DateTime? createdAt,
  }) {
    return Medication(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      dosage: dosage ?? this.dosage,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
