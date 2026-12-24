class TriggerEntry {
  final int? id;
  final String date; // ISO YYYY-MM-DD
  final String category;
  final String triggerName;
  final int flareIntensity; // 1-10
  final int durationHours;
  final String notes;
  final DateTime createdAt;

  const TriggerEntry({
    this.id,
    required this.date,
    required this.category,
    required this.triggerName,
    required this.flareIntensity,
    this.durationHours = 0,
    this.notes = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'category': category,
      'trigger_name': triggerName,
      'flare_intensity': flareIntensity,
      'duration_hours': durationHours,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory TriggerEntry.fromMap(Map<String, dynamic> map) {
    return TriggerEntry(
      id: map['id'] as int?,
      date: map['date'] as String? ?? '',
      category: map['category'] as String? ?? 'অন্যান্য',
      triggerName: map['trigger_name'] as String? ?? '',
      flareIntensity: (map['flare_intensity'] as num? ?? 5).toInt(),
      durationHours: (map['duration_hours'] as num? ?? 0).toInt(),
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
