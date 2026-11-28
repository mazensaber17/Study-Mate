import '../api/api_manager.dart';
import '../api/end_points.dart';
import '../model/news_model.dart';
import '../utils/local_storage.dart';

class NewsRepository {
  NewsRepository(this.apiManager);

  final ApiManager apiManager;

  List<NewsModel> getCachedNews() {
    return AppLocalStorage.cachedNews;
  }

  Future<List<NewsModel>> getNews() async {
    final response = await apiManager.getData(endPoint: EndPoints.general);
    final statusCode = response.statusCode ?? 500;
    if (statusCode < 200 || statusCode >= 300) {
      throw Exception('News request failed with status $statusCode');
    }

    final body = response.data;
    final items = _newsItems(body);
    if (items == null) {
      throw const FormatException('Invalid news response format');
    }

    final news = items
        .whereType<Map>()
        .map((item) => NewsModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
    await AppLocalStorage.saveNews(news);
    return news;
  }

  /// Supports the response envelopes used by the feed service and its
  /// development mock (`items`, `data`, `articles`, or a direct list).
  List? _newsItems(dynamic body) {
    if (body is List) return body;
    if (body is! Map) return null;

    final map = Map<String, dynamic>.from(body);
    for (final key in const ['items', 'data', 'articles', 'news']) {
      final value = map[key];
      if (value is List) return value;
      if (value is Map) {
        final nested = Map<String, dynamic>.from(value);
        final nestedItems = nested['items'] ?? nested['articles'];
        if (nestedItems is List) return nestedItems;
      }
    }
    return null;
  }
}
