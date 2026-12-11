import 'package:dio/dio.dart';
import '../config.dart';
import '../models.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// services/api.js karşılığı. Yollar FastAPI router'larıyla (addons.py, library.py,
/// stream.py, torrents.py) birebir uyumludur.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  final Dio dio = Dio(BaseOptions(
    baseUrl: AppConfig.baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 60),
  ));

  static String errorText(Object e) {
    if (e is ApiException) return e.message;
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map) {
        final m = d['detail'] ?? d['message'] ?? d['error'];
        if (m != null) return m.toString();
      }
      return e.message ?? 'Bağlantı hatası';
    }
    return e.toString();
  }

  Future<Map<String, dynamic>> _call(Future<Response<dynamic>> Function() req, String fallback) async {
    try {
      final res = await req();
      final data = res.data;
      if (data is Map && data['success'] == true) return Map<String, dynamic>.from(data);
      throw ApiException(data is Map && data['error'] != null ? data['error'].toString() : fallback);
    } on DioException catch (e) {
      throw ApiException(errorText(e));
    }
  }

  Future<List<Addon>> getAddons() async {
    final d = await _call(() => dio.get('/api/addons'), 'Eklenti listesi alınamadı.');
    if (d['addons'] is! List) {
      throw ApiException('Eklenti listesi sunucudan beklenen biçimde alınamadı.');
    }
    return asMaps(d['addons']).map(Addon.fromJson).toList();
  }

  Future<Map<String, dynamic>> installAddon(String manifestUrl) => _call(
        () => dio.post('/api/addons/install', data: {'manifestUrl': manifestUrl}),
        'Eklenti kurulamadı.',
      );

  Future<void> removeAddon(String id) async {
    try {
      await dio.delete('/api/addons/${Uri.encodeComponent(id)}');
    } on DioException catch (e) {
      throw ApiException(errorText(e));
    }
  }

  Future<List<MediaItem>> getCatalog(String addonId, String type, String catalogId, {int skip = 0}) async {
    final d = await _call(
      () => dio.get(
        '/api/addons/${Uri.encodeComponent(addonId)}/catalog/${Uri.encodeComponent(type)}/${Uri.encodeComponent(catalogId)}',
        queryParameters: {'skip': skip},
      ),
      'Katalog içerikleri alınamadı.',
    );
    if (d['items'] is! List) throw ApiException('Katalog yanıtı geçersiz içerik listesi döndürdü.');
    return asMaps(d['items']).map(MediaItem.fromJson).toList();
  }

  Future<List<MediaItem>> searchMedia(String type, String query) async {
    final d = await _call(
      () => dio.get('/api/addons/search', queryParameters: {'type': type, 'q': query}),
      'Arama başarısız.',
    );
    return asMaps(d['results']).map(MediaItem.fromJson).toList();
  }

  Future<MediaMeta> getMeta(String type, String id) async {
    final d = await _call(
      () => dio.get('/api/stremio/meta/$type/${Uri.encodeComponent(id)}'),
      'Detaylar alınamadı.',
    );
    return MediaMeta.fromJson(Map<String, dynamic>.from(d['meta'] as Map));
  }

  Future<List<StreamSource>> getStreams(String type, String id) async {
    final d = await _call(
      () => dio.get('/api/stremio/streams/$type/${Uri.encodeComponent(id)}'),
      'Kaynaklar alınamadı.',
    );
    return asMaps(d['streams']).map(StreamSource.fromJson).toList();
  }

  Future<List<SubtitleOption>> getSubtitles(String type, String id) async {
    final d = await _call(
      () => dio.get('/api/stremio/subtitles/$type/${Uri.encodeComponent(id)}'),
      'Altyazılar alınamadı.',
    );
    return asMaps(d['subtitles']).map(SubtitleOption.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> getLibraryFiles() async {
    final d = await _call(() => dio.get('/api/library/files'), 'Kütüphane taranamadı.');
    return asMaps(d['files']);
  }

  Future<String> fetchSubtitleText(String url) async {
    final path = url.startsWith('/api/') ? url : '/api/stremio/subtitle-proxy?url=${Uri.encodeComponent(url)}';
    final res = await dio.get<String>(path, options: Options(responseType: ResponseType.plain));
    return res.data ?? '';
  }

  /// /media-stream/<relativePath>
  static String localMediaUrl(String id) {
    if (id.startsWith('/media-stream')) return '${AppConfig.baseUrl}$id';
    final encoded = id.split('/').map(Uri.encodeComponent).join('/');
    return '${AppConfig.baseUrl}/media-stream/$encoded';
  }
}
