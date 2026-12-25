class PublicTip {
  final String id;
  final String title;
  final String content;
  final String category;
  final String author;
  final String date; // ISO YYYY-MM-DD (optional)

  const PublicTip({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    this.author = '',
    this.date = '',
  });

  factory PublicTip.fromJson(Map<String, dynamic> json, {int fallbackIndex = 0}) {
    final rawTitle = (json['title'] ?? '').toString().trim();
    final rawContent = (json['content'] ?? json['body'] ?? '').toString().trim();
    final rawCategory = (json['category'] ?? '').toString().trim();
    final rawId = (json['id'] ?? '').toString().trim();
    return PublicTip(
      id: rawId.isNotEmpty ? rawId : 'tip_$fallbackIndex',
      title: rawTitle,
      content: rawContent,
      category: rawCategory.isNotEmpty ? rawCategory : 'ত্বকের যত্ন',
      author: (json['author'] ?? '').toString().trim(),
      date: (json['date'] ?? json['updated_at'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'category': category,
      'author': author,
      'date': date,
    };
  }
}
