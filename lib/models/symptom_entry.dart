class SymptomEntry {
  final int? id;
  final String date; // ISO YYYY-MM-DD
  final int itch; // 0-10
  final int redness; // 0-10
  final int scaling; // 0-10
  final int pain; // 0-10
  final int sleepQuality; // 0-10 (higher = better sleep)
  final int stressLevel; // 0-10 (higher = more stress)
  final List<String> affectedAreas;
  final String notes;
  final DateTime createdAt;

  const SymptomEntry({
    this.id,
    required this.date,
    required this.itch,
    required this.redness,
    required this.scaling,
    required this.pain,
    required this.sleepQuality,
    required this.stressLevel,
    required this.affectedAreas,
    this.notes = '',
    required this.createdAt,
  });

  double get overallSeverity => (itch + redness + scaling + pain) / 4.0;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'itch': itch,
      'redness': redness,
      'scaling': scaling,
      'pain': pain,
      'sleep_quality': sleepQuality,
      'stress_level': stressLevel,
      'affected_areas': affectedAreas.join('||'),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SymptomEntry.fromMap(Map<String, dynamic> map) {
    final areasRaw = (map['affected_areas'] as String? ?? '').trim();
    return SymptomEntry(
      id: map['id'] as int?,
      date: map['date'] as String? ?? '',
      itch: (map['itch'] as num? ?? 0).toInt(),
      redness: (map['redness'] as num? ?? 0).toInt(),
      scaling: (map['scaling'] as num? ?? 0).toInt(),
      pain: (map['pain'] as num? ?? 0).toInt(),
      sleepQuality: (map['sleep_quality'] as num? ?? 7).toInt(),
      stressLevel: (map['stress_level'] as num? ?? 3).toInt(),
      affectedAreas:
          areasRaw.isEmpty ? [] : areasRaw.split('||').where((e) => e.isNotEmpty).toList(),
      notes: map['notes'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
