class PersonalNote {
  final int? id;
  final String title;
  final String content;
  final String category;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PersonalNote({
    this.id,
    required this.title,
    required this.content,
    required this.category,
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  PersonalNote copyWith({
    int? id,
    String? title,
    String? content,
    String? category,
    bool? isPinned,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PersonalNote(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'content': content,
      'category': category,
      'is_pinned': isPinned ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory PersonalNote.fromMap(Map<String, dynamic> map) {
    final created =
        DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now();
    final updated =
        DateTime.tryParse(map['updated_at'] as String? ?? '') ?? created;
    final rawPinned = map['is_pinned'];
    final pinned = rawPinned == true || (rawPinned is num && rawPinned.toInt() == 1);

    return PersonalNote(
      id: (map['id'] as num?)?.toInt(),
      title: (map['title'] as String? ?? '').trim(),
      content: (map['content'] as String? ?? '').trim(),
      category: (map['category'] as String? ?? 'অন্যান্য').trim().isEmpty
          ? 'অন্যান্য'
          : (map['category'] as String? ?? 'অন্যান্য').trim(),
      isPinned: pinned,
      createdAt: created,
      updatedAt: updated,
    );
  }
}
