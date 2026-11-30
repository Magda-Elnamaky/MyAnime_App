import 'package:dio/dio.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'anime.dart';

class AnimePage {
  final List<Anime> items;
  final bool hasNext;
  final int? count;

  const AnimePage({required this.items, required this.hasNext, this.count});
}

class AnimeService {
  static const String _fields =
      'canonicalTitle,description,averageRating,posterImage';

  static Future<AnimePage> getAnime({
    required int offset,
    String search = '',
    bool upcoming = false,
  }) async {
    final params = <String, dynamic>{
      'page[limit]': 20,
      'page[offset]': offset,
      'fields[anime]': _fields,
    };
    if (search.trim().isNotEmpty) params['filter[text]'] = search.trim();
    if (upcoming && search.trim().isEmpty) params['filter[status]'] = 'upcoming';

    try {
      final response = await ApiClient.dio.get('/anime', queryParameters: params);
      return _parsePage(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Failed to read data from the server.');
    }
  }

  static Future<List<Anime>> getByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    try {
      final response = await ApiClient.dio.get(
        '/anime',
        queryParameters: {
          'filter[id]': ids.join(','),
          'fields[anime]': _fields,
          'page[limit]': 20,
        },
      );
      final page = _parsePage(response.data);
      return page.items;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Failed to read favourites.');
    }
  }

  static AnimePage _parsePage(dynamic body) {
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Unexpected response from the server.');
    }
    final rawData = body['data'];
    final items = <Anime>[];
    if (rawData is List) {
      for (final item in rawData) {
        if (item is Map<String, dynamic>) {
          try {
            items.add(Anime.fromJson(item));
          } catch (_) {
            // Ignore a single malformed record, not the whole page.
          }
        }
      }
    }
    final links = body['links'];
    final hasNext = links is Map && links['next'] != null &&
        links['next'].toString().isNotEmpty;
    final meta = body['meta'];
    final count = meta is Map && meta['count'] is num
        ? (meta['count'] as num).toInt()
        : null;
    return AnimePage(items: items, hasNext: hasNext, count: count);
  }
}
