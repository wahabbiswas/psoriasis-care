import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class PublicTip {
  final String id;
  final String title;
  final String content;
  final String titleBn;
  final String bodyBn;
  final String titleEn;
  final String bodyEn;
  final String category;
  final String author;
  final String date; // ISO YYYY-MM-DD (optional)
  final String source; // "auto", "manual", "author", or ""
  final String createdByUid;

  const PublicTip({
    required this.id,
    required this.title,
    required this.content,
    this.titleBn = '',
    this.bodyBn = '',
    this.titleEn = '',
    this.bodyEn = '',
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

  bool get hasEnglishTranslation =>
      titleEn.trim().isNotEmpty || bodyEn.trim().isNotEmpty;

  String get effectiveTitleBn =>
      titleBn.trim().isNotEmpty ? titleBn.trim() : title.trim();

  String get effectiveBodyBn =>
      bodyBn.trim().isNotEmpty ? bodyBn.trim() : content.trim();

  /// Returns English title only when explicitly provided; otherwise falls back
  /// safely to the original Bengali title (never auto-translates on read).
  String localizedTitle(bool isEnglish) {
    if (isEnglish && titleEn.trim().isNotEmpty) {
      return titleEn.trim();
    }
    if (effectiveTitleBn.isNotEmpty) {
      return effectiveTitleBn;
    }
    return titleEn.trim();
  }

  /// Returns English body only when explicitly provided; otherwise falls back
  /// safely to the original Bengali body (never auto-translates on read).
  String localizedBody(bool isEnglish) {
    if (isEnglish && bodyEn.trim().isNotEmpty) {
      return bodyEn.trim();
    }
    if (effectiveBodyBn.isNotEmpty) {
      return effectiveBodyBn;
    }
    return bodyEn.trim();
  }

  /// Display label distinguishing automated daily tips from admin/author tips.
  String get sourceLabel => isAuto ? 'স্বয়ংক্রিয়' : 'লেখকের টিপস';

  String localizedSourceLabel(bool isEnglish) {
    if (isEnglish) {
      return isAuto ? 'Daily Auto' : 'Admin Extra';
    }
    return isAuto ? 'স্বয়ংক্রিয়' : 'অ্যাডমিন টিপস';
  }

  PublicTip copyWith({
    String? id,
    String? title,
    String? content,
    String? titleBn,
    String? bodyBn,
    String? titleEn,
    String? bodyEn,
    String? category,
    String? author,
    String? date,
    String? source,
    String? createdByUid,
  }) {
    final nextTitleBn = titleBn ?? (title ?? this.titleBn);
    final nextBodyBn = bodyBn ?? (content ?? this.bodyBn);
    final nextTitle = title ?? (titleBn ?? this.title);
    final nextContent = content ?? (bodyBn ?? this.content);
    return PublicTip(
      id: id ?? this.id,
      title: nextTitle,
      content: nextContent,
      titleBn: nextTitleBn,
      bodyBn: nextBodyBn,
      titleEn: titleEn ?? this.titleEn,
      bodyEn: bodyEn ?? this.bodyEn,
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
    final rawTitleBn = (json['title_bn'] ?? rawTitle).toString().trim();
    final rawBodyBn = (json['body_bn'] ?? rawContent).toString().trim();
    final rawTitleEn = (json['title_en'] ?? '').toString().trim();
    final rawBodyEn = (json['body_en'] ?? '').toString().trim();
    final rawCategory = (json['category'] ?? '').toString().trim();
    final rawId = (json['id'] ?? '').toString().trim();
    final rawSource = (json['source'] ?? '').toString().trim().toLowerCase();
    final rawUid = (json['createdByUid'] ?? '').toString().trim();
    final effectiveTitle = rawTitleBn.isNotEmpty ? rawTitleBn : rawTitleEn;
    final effectiveBody = rawBodyBn.isNotEmpty ? rawBodyBn : rawBodyEn;
    return PublicTip(
      id: rawId.isNotEmpty ? rawId : 'tip_$fallbackIndex',
      title: effectiveTitle,
      content: effectiveBody,
      titleBn: rawTitleBn,
      bodyBn: rawBodyBn,
      titleEn: rawTitleEn,
      bodyEn: rawBodyEn,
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
      dateStr = (data['createdAt'] as Timestamp)
          .toDate()
          .toIso8601String()
          .split('T')
          .first;
    }

    final rawTitle = (data['title'] ?? '').toString().trim();
    final rawContent = (data['content'] ?? data['body'] ?? '').toString().trim();
    final rawTitleBn = (data['title_bn'] ?? rawTitle).toString().trim();
    final rawBodyBn = (data['body_bn'] ?? rawContent).toString().trim();
    final rawTitleEn = (data['title_en'] ?? '').toString().trim();
    final rawBodyEn = (data['body_en'] ?? '').toString().trim();
    final rawCategory = (data['category'] ?? '').toString().trim();
    final rawSource = (data['source'] ?? 'manual').toString().trim().toLowerCase();
    final effectiveTitle = rawTitleBn.isNotEmpty ? rawTitleBn : rawTitleEn;
    final effectiveBody = rawBodyBn.isNotEmpty ? rawBodyBn : rawBodyEn;
    return PublicTip(
      id: docId,
      title: effectiveTitle,
      content: effectiveBody,
      titleBn: rawTitleBn,
      bodyBn: rawBodyBn,
      titleEn: rawTitleEn,
      bodyEn: rawBodyEn,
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
    final normalizedSource =
        (source == 'auto' || source == 'author') ? source : 'manual';
    final bnTitle = effectiveTitleBn;
    final bnBody = effectiveBodyBn;
    final enTitle = titleEn.trim();
    final enBody = bodyEn.trim();
    return <String, dynamic>{
      // Legacy keys kept for backward compatibility with older app versions
      // and existing Firestore rules.
      'title': bnTitle.isNotEmpty ? bnTitle : enTitle,
      'content': bnBody.isNotEmpty ? bnBody : enBody,
      'title_bn': bnTitle,
      'body_bn': bnBody,
      'title_en': enTitle,
      'body_en': enBody,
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
    final bnTitle = effectiveTitleBn;
    final bnBody = effectiveBodyBn;
    final enTitle = titleEn.trim();
    final enBody = bodyEn.trim();
    return {
      'id': id,
      'category': category,
      'title': bnTitle.isNotEmpty ? bnTitle : enTitle,
      'content': bnBody.isNotEmpty ? bnBody : enBody,
      if (bnTitle.isNotEmpty) 'title_bn': bnTitle,
      if (bnBody.isNotEmpty) 'body_bn': bnBody,
      if (enTitle.isNotEmpty) 'title_en': enTitle,
      if (enBody.isNotEmpty) 'body_en': enBody,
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
