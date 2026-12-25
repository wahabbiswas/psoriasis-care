import 'dart:convert';

class PublicTip {
  final String id;
  final String title;
  final String content;
  final String category;
  final String author;
  final String date; // ISO YYYY-MM-DD (optional)
  final String source; // "auto", "manual", "author", or ""

  const PublicTip({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    this.author = '',
    this.date = '',
    this.source = '',
  });

  bool get isAuto => source.trim().toLowerCase() == 'auto';

  bool get isManual {
    final s = source.trim().toLowerCase();
    return s == 'manual' || s == 'author';
  }

  /// Display label distinguishing automated daily tips from author tips.
  String get sourceLabel => isAuto ? 'স্বয়ংক্রিয়' : 'লেখকের টিপস';

  factory PublicTip.fromJson(
    Map<String, dynamic> json, {
    int fallbackIndex = 0,
  }) {
    final rawTitle = (json['title'] ?? '').toString().trim();
    final rawContent = (json['content'] ?? json['body'] ?? '').toString().trim();
    final rawCategory = (json['category'] ?? '').toString().trim();
    final rawId = (json['id'] ?? '').toString().trim();
    final rawSource = (json['source'] ?? '').toString().trim().toLowerCase();
    return PublicTip(
      id: rawId.isNotEmpty ? rawId : 'tip_$fallbackIndex',
      title: rawTitle,
      content: rawContent,
      category: rawCategory.isNotEmpty ? rawCategory : 'ত্বকের যত্ন',
      author: (json['author'] ?? '').toString().trim(),
      date: (json['date'] ?? json['updated_at'] ?? '').toString().trim(),
      source: rawSource,
    );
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
    };
  }

  /// Formats this tip as pretty-printed UTF-8 JSON for manual publishing.
  String toFormattedJson() {
    return const JsonEncoder.withIndent('  ').convert(toJson());
  }
}
