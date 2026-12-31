import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class PublicTip {
  final String id;
  final String title;
  final String content;
  final String category;
  final String author;
  final String date; // ISO YYYY-MM-DD (optional)
  final String source; // "auto", "manual", "author", or ""
  final String createdByUid;

  const PublicTip({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    this.author = '',
    this.date = '',
    this.source = '',
    this.createdByUid = '',
  });

  bool get isAuto => source.trim().toLowerCase() == 'auto';

  bool get isManual {
    final s = source.trim().toLowerCase();
    return s == 'manual' || s == 'author';
  }

  /// Display label distinguishing automated daily tips from author tips.
  String get sourceLabel => isAuto ? 'স্বয়ংক্রিয়' : 'লেখকের টিপস';

  PublicTip copyWith({
    String? id,
    String? title,
    String? content,
    String? category,
    String? author,
    String? date,
    String? source,
    String? createdByUid,
  }) {
    return PublicTip(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      author: author ?? this.author,
      date: date ?? this.date,
      source: source ?? this.source,
      createdByUid: createdByUid ?? this.createdByUid,
    );
  }

  factory PublicTip.fromJson(
    Map<String, dynamic> json, {
    int fallbackIndex = 0,
  }) {
    final rawTitle = (json['title'] ?? '').toString().trim();
    final rawContent = (json['content'] ?? json['body'] ?? '').toString().trim();
    final rawCategory = (json['category'] ?? '').toString().trim();
    final rawId = (json['id'] ?? '').toString().trim();
    final rawSource = (json['source'] ?? '').toString().trim().toLowerCase();
    final rawUid = (json['createdByUid'] ?? '').toString().trim();
    return PublicTip(
      id: rawId.isNotEmpty ? rawId : 'tip_$fallbackIndex',
      title: rawTitle,
      content: rawContent,
      category: rawCategory.isNotEmpty ? rawCategory : 'ত্বকের যত্ন',
      author: (json['author'] ?? '').toString().trim(),
      date: (json['date'] ?? json['updated_at'] ?? '').toString().trim(),
      source: rawSource,
      createdByUid: rawUid,
    );
  }

  factory PublicTip.fromFirestore(String docId, Map<String, dynamic> data) {
    String dateStr = '';
    final rawDate = data['date'];
    if (rawDate is Timestamp) {
      dateStr = rawDate.toDate().toIso8601String().split('T').first;
    } else if (rawDate != null) {
      dateStr = rawDate.toString().trim();
    } else if (data['createdAt'] is Timestamp) {
      dateStr =
          (data['createdAt'] as Timestamp).toDate().toIso8601String().split('T').first;
    }

    final rawCategory = (data['category'] ?? '').toString().trim();
    final rawSource = (data['source'] ?? 'manual').toString().trim().toLowerCase();
    return PublicTip(
      id: docId,
      title: (data['title'] ?? '').toString().trim(),
      content: (data['content'] ?? '').toString().trim(),
      category: rawCategory.isNotEmpty ? rawCategory : 'ত্বকের যত্ন',
      author: (data['author'] ?? '').toString().trim(),
      date: dateStr,
      source: rawSource.isNotEmpty ? rawSource : 'manual',
      createdByUid: (data['createdByUid'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toFirestoreMap({
    required String uid,
    bool isNew = false,
  }) {
    final normalizedSource = (source == 'auto' || source == 'author') ? source : 'manual';
    return <String, dynamic>{
      'title': title.trim(),
      'content': content.trim(),
      'category': category.trim().isNotEmpty ? category.trim() : 'ত্বকের যত্ন',
      'author': author.trim(),
      'source': normalizedSource,
      'date': date.trim(),
      'createdByUid': createdByUid.isNotEmpty ? createdByUid : uid,
      'updatedAt': FieldValue.serverTimestamp(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'title': title,
      'content': content,
      'author': author,
      if (source.isNotEmpty) 'source': source,
      'date': date,
      if (createdByUid.isNotEmpty) 'createdByUid': createdByUid,
    };
  }

  /// Formats this tip as pretty-printed UTF-8 JSON for manual publishing.
  String toFormattedJson() {
    return const JsonEncoder.withIndent('  ').convert(toJson());
  }
}
