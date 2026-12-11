import 'dart:async';
import 'package:dio/dio.dart';
import '../config.dart';
import '../models.dart';
import 'api_service.dart';

/// services/downloadService.js karşılığı; torrents.py / stream.py ile uyumlu.
class DownloadService {
  DownloadService._();
  static final DownloadService instance = DownloadService._();

  Dio get _dio => ApiService.instance.dio;
  List<DownloadItem> latest = const [];
  Timer? _timer;

  late final StreamController<List<DownloadItem>> _controller =
      StreamController<List<DownloadItem>>.broadcast(onListen: _start, onCancel: _stop);

  /// subscribeDownloads karşılığı: dinleyici varken 2 sn'de bir yoklar,
  /// hatalar stream'e error olarak düşer.
  Stream<List<DownloadItem>> get stream => _controller.stream;

  void _start() {
    _poll();
    _timer ??= Timer.periodic(const Duration(seconds: 2), (_) => _poll());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _poll() async {
    try {
      final res = await _dio.get('/api/downloads');
      final data = res.data;
      final raw = data is List ? data : (data is Map ? (data['downloads'] ?? data['torrents']) : null);
      latest = asMaps(raw).map(DownloadItem.fromJson).toList();
      if (!_controller.isClosed) _controller.add(latest);
    } catch (e) {
      if (!_controller.isClosed) _controller.addError(ApiService.errorText(e));
    }
  }

  Future<String> addTorrent(
    String hashOrMagnet, {
    required String title,
    String poster = '',
    String subtitleUrl = '',
    required String mediaId,
    int? fileIdx,
  }) async {
    try {
      final res = await _dio.post('/api/torrents/add', data: {
        'magnet': hashOrMagnet,
        'title': title,
        'poster': poster,
        'subtitleUrl': subtitleUrl,
        'mediaId': mediaId,
        if (fileIdx != null) 'fileIdx': fileIdx,
      });
      final hash = (res.data is Map ? res.data['infoHash'] : null)?.toString();
      if (hash == null || hash.isEmpty) throw ApiException('Sunucu infoHash döndürmedi.');
      _poll();
      return hash.toLowerCase();
    } on DioException catch (e) {
      throw ApiException(ApiService.errorText(e));
    }
  }

  Future<void> removeTorrent(String infoHash, {bool deleteFiles = true}) async {
    try {
      await _dio.post('/api/torrents/remove', data: {'infoHash': infoHash, 'deleteFiles': deleteFiles});
      _poll();
    } on DioException catch (e) {
      throw ApiException(ApiService.errorText(e));
    }
  }

  Future<void> setPaused(String infoHash, bool paused) async {
    try {
      await _dio.post('/api/torrents/pause', data: {'infoHash': infoHash, 'paused': paused});
      _poll();
    } on DioException catch (e) {
      throw ApiException(ApiService.errorText(e));
    }
  }

  static String streamUrl(String infoHash, int? fileIdx) =>
      '${AppConfig.baseUrl}/api/torrents/$infoHash/stream${fileIdx != null ? '?fileIdx=$fileIdx' : ''}';
}
