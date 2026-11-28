class NewsModel {
  const NewsModel({
    required this.id,
    required this.title,
    required this.snippet,
    required this.url,
    required this.publishedAt,
  });

  factory NewsModel.fromJson(Map<String, dynamic> json) {
    String stringValue(List<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value != null) return value.toString();
      }
      return '';
    }

    return NewsModel(
      id: stringValue(const ['id', '_id', 'guid']),
      title: stringValue(const ['title', 'headline', 'name']),
      snippet: stringValue(const ['snippet', 'description', 'summary', 'content']),
      url: stringValue(const ['url', 'link']),
      publishedAt: DateTime.tryParse(
        stringValue(const ['published_at', 'publishedAt', 'pubDate', 'date']),
      ),
    );
  }

  final String id;
  final String title;
  final String snippet;
  final String url;
  final DateTime? publishedAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'snippet': snippet,
      'url': url,
      'published_at': publishedAt?.toIso8601String(),
    };
  }
}
