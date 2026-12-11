import 'dart:async';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../models.dart';
import '../navigation.dart';
import '../services/api_service.dart';
import '../services/download_service.dart';
import '../state/bookmarks_provider.dart';
import '../state/remote_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class _SelectedStream {
  final String? infoHash, url;
  final String title;
  final int? fileIdx;
  final bool isDirectUrl;
  final String subtitleUrl;
  const _SelectedStream({this.infoHash, this.url, required this.title, this.fileIdx, this.isDirectUrl = false, this.subtitleUrl = ''});
  _SelectedStream copyWith({String? subtitleUrl}) => _SelectedStream(
      infoHash: infoHash, url: url, title: title, fileIdx: fileIdx, isDirectUrl: isDirectUrl, subtitleUrl: subtitleUrl ?? this.subtitleUrl);
}

/// MediaDetails.jsx karşılığı. <video> yerine video_player kullanılır.
class MediaDetailsScreen extends StatefulWidget {
  final MediaArgs args;
  final bool isRemote;
  const MediaDetailsScreen({super.key, required this.args, this.isRemote = false});
  @override
  State<MediaDetailsScreen> createState() => _MediaDetailsScreenState();
}

class _MediaDetailsScreenState extends State<MediaDetailsScreen> {
  MediaArgs get a => widget.args;

  late final bool isLocal =
      a.local || a.id.contains('/') || a.id.contains('\\'); // isLocalLibraryFile
  bool get _direct => a.directStreamHash != null || a.directStreamUrl != null || isLocal;

  MediaMeta? remoteDetails;
  List<StreamSource> streams = [];
  List<SubtitleOption> subtitles = [];
  late String selectedSubtitle = a.subtitleUrl ?? '';
  late bool loadingDetails = !_direct;
  late bool loadingStreams = !_direct;
  String statusText = '';
  _SelectedStream? selected;
  int season = 1, episode = 1;

  VideoPlayerController? _video;
  int _playToken = 0, _streamsToken = 0, _attempts = 0;
  Timer? _retry;
  StreamSubscription? _dlSub;

  @override
  void initState() {
    super.initState();
    if (a.directStreamHash != null) {
      selected = _SelectedStream(infoHash: a.directStreamHash, title: a.title ?? '', fileIdx: a.fileIdx, subtitleUrl: a.subtitleUrl ?? '');
    } else if (a.directStreamUrl != null) {
      selected = _SelectedStream(url: a.directStreamUrl, title: a.title ?? '', isDirectUrl: true, subtitleUrl: a.subtitleUrl ?? '');
    }
    if (!_direct) {
      _loadMeta();
    } else if (!widget.isRemote) {
      if (a.directStreamHash != null) _watchDownload(a.directStreamHash!);
      WidgetsBinding.instance.addPostFrameCallback((_) => _startPlayback());
    }
  }

  @override
  void dispose() {
    _retry?.cancel();
    _dlSub?.cancel();
    _video?.dispose();
    super.dispose();
  }

  // ---------------- META / STREAMS / SUBTITLES ----------------

  MediaMeta? get details => _direct
      ? MediaMeta(
          name: (a.title?.isNotEmpty ?? false) ? a.title! : 'Yerel Medya',
          poster: a.poster ?? '',
          description: isLocal ? 'Diskteki yerel dosya.' : a.directStreamUrl != null ? 'Doğrudan medya akışı.' : 'Aktif WebTorrent akışı.',
          rating: 'Local',
        )
      : remoteDetails;

  List<int> get _seasons => ((remoteDetails?.videos ?? []).map((v) => v.season).toSet().toList()..sort());
  List<EpisodeInfo> get _episodes =>
      ((remoteDetails?.videos ?? []).where((v) => v.season == season).toList()..sort((x, y) => x.episode.compareTo(y.episode)));
  int get _activeEpisode => _episodes.any((e) => e.episode == episode) ? episode : (_episodes.isNotEmpty ? _episodes.first.episode : 1);
  String get _episodeKey => a.type == 'series' ? '${a.id}:$season:$_activeEpisode' : a.id;

  Future<void> _loadMeta() async {
    setState(() => loadingDetails = true);
    try {
      final meta = await ApiService.instance.getMeta(a.type, a.id);
      if (!mounted) return;
      setState(() {
        remoteDetails = meta;
        if (a.type == 'series' && meta.videos.isNotEmpty) {
          season = meta.videos.map((v) => v.season).reduce(math.min);
        }
      });
    } catch (e) {
      debugPrint('Meta çekilemedi: $e');
    } finally {
      if (mounted) setState(() => loadingDetails = false);
    }
    if (mounted && remoteDetails != null) _loadStreamsAndSubs();
  }

  Future<void> _loadStreamsAndSubs() async {
    final tok = ++_streamsToken;
    setState(() {
      loadingStreams = true;
      streams = [];
      subtitles = [];
      if ((a.subtitleUrl ?? '').isEmpty) selectedSubtitle = '';
    });
    final key = _episodeKey;
    try {
      final s = await ApiService.instance.getStreams(a.type, key);
      if (mounted && tok == _streamsToken) setState(() => streams = s);
    } catch (e) {
      debugPrint('Akış çekilemedi: $e');
    }
    try {
      final subs = await ApiService.instance.getSubtitles(a.type, key);
      if (mounted && tok == _streamsToken) setState(() => subtitles = subs);
    } catch (e) {
      debugPrint('Altyazı çekilemedi: $e');
    }
    if (mounted && tok == _streamsToken) setState(() => loadingStreams = false);
  }

  // ---------------- KAYNAK SEÇİMİ ----------------

  Map<String, dynamic> _mediaContext(StreamSource st) => {
        'id': a.id,
        'name': details?.name ?? a.title,
        'poster': (details?.poster.isNotEmpty ?? false) ? details!.poster : a.poster,
        'type': a.type,
        'fileIdx': st.fileIdx,
        'mediaId': _episodeKey,
        'subtitleUrl': selectedSubtitle.isEmpty ? null : selectedSubtitle,
      };

  Future<void> _selectStream(StreamSource st) async {
    _retry?.cancel();
    final hashOrMagnet = st.magnetUrl ?? st.infoHash ?? st.url;
    if (hashOrMagnet == null || hashOrMagnet.isEmpty) {
      showToast(context, 'Bu kaynağın geçerli bir magnet veya hash adresi bulunamadı.');
      return;
    }
    final ctx = _mediaContext(st);
    try {
      // DIRECT URL
      if (st.url != null && !st.url!.startsWith('magnet:') && !RegExp(r'^[a-fA-F0-9]{40}$').hasMatch(st.url!)) {
        if (widget.isRemote) {
          _sendToTv({...ctx, 'url': st.url}, null);
        } else {
          setState(() {
            statusText = '';
            selected = _SelectedStream(url: st.url, title: a.title ?? '', isDirectUrl: true, subtitleUrl: selectedSubtitle);
          });
          _attempts = 0;
          _startPlayback();
        }
        return;
      }

      setState(() => statusText = 'Yerel torrent motoruna bağlanılıyor...');
      final hash = await DownloadService.instance.addTorrent(
        hashOrMagnet,
        title: '${details?.name ?? 'Medya'} ${a.type == 'series' ? 'S$season' 'E$_activeEpisode' : ''}'.trim(),
        poster: details?.poster ?? a.poster ?? '',
        subtitleUrl: selectedSubtitle,
        mediaId: _episodeKey,
        fileIdx: st.fileIdx,
      );
      if (!mounted) return;

      if (widget.isRemote) {
        setState(() => statusText = '');
        _sendToTv({...ctx, 'infoHash': hash, 'magnet': hashOrMagnet, 'subtitleUrl': selectedSubtitle}, hash);
      } else {
        setState(() {
          statusText = 'Torrent metadata ve eşler bekleniyor...';
          selected = _SelectedStream(infoHash: hash, title: a.title ?? '', fileIdx: st.fileIdx, subtitleUrl: selectedSubtitle);
        });
        _watchDownload(hash);
        _attempts = 0;
        _startPlayback();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => statusText = '');
      showToast(context, 'Yayın başlatılamadı: ${ApiService.errorText(e)}');
    }
  }

  void _sendToTv(Map<String, dynamic> ctx, String? hash) {
    final err = context.read<RemoteController>().playOnTv(ctx, hash);
    if (err != null) {
      showToast(context, err);
    } else {
      _back(); // setSelectedMedia(null)
    }
  }

  // ---------------- İNDİRME DURUMU ----------------

  void _watchDownload(String hash) {
    _dlSub?.cancel();
    final target = hash.toLowerCase();
    _dlSub = DownloadService.instance.stream.listen((list) {
      if (!mounted || (_video?.value.isInitialized ?? false)) return;
      for (final d in list) {
        if (d.infoHash == target) {
          setState(() => statusText = '${d.state} (%${d.progressText}) • ${d.downloadSpeed} • ${d.numPeers} eş');
          return;
        }
      }
    }, onError: (_) {});
  }

  // ---------------- OYNATICI ----------------

  Future<ClosedCaptionFile> _loadCaptions(String url) async {
    try {
      final text = await ApiService.instance.fetchSubtitleText(url);
      return text.trimLeft().startsWith('WEBVTT') ? WebVTTCaptionFile(text) : SubRipCaptionFile(text);
    } catch (_) {
      return SubRipCaptionFile('');
    }
  }

  String? _resolveUrl() {
    if (isLocal) return ApiService.localMediaUrl(a.id);
    final s = selected;
    if (s == null) return null;
    if (s.isDirectUrl) return s.url;
    final clean = (s.infoHash ?? '').split('/').first.replaceAll(RegExp(r'[^a-fA-F0-9]'), '').toLowerCase();
    if (clean.length != 40) return null;
    return DownloadService.streamUrl(clean, s.fileIdx);
  }

  Future<void> _startPlayback() async {
    if (widget.isRemote || !mounted) return;
    final token = ++_playToken;
    _retry?.cancel();
    final url = _resolveUrl();
    if (url == null) return;

    final old = _video;
    if (old != null) {
      setState(() => _video = null);
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }

    final sub = selected?.subtitleUrl ?? '';
    final c = VideoPlayerController.networkUrl(
      Uri.parse(url),
      closedCaptionFile: sub.isEmpty ? null : _loadCaptions(sub),
    );
    try {
      await c.initialize();
      if (!mounted || token != _playToken) {
        await c.dispose();
        return;
      }
      setState(() {
        _video = c;
        statusText = '';
      });
      await c.play();
    } catch (e) {
      await c.dispose();
      if (!mounted || token != _playToken) return;
      // Torrent henüz hazır değil: <video onError> + 2 sn retry karşılığı.
      if (!isLocal && !(selected?.isDirectUrl ?? false) && _attempts++ < 150) {
        _retry = Timer(const Duration(seconds: 2), _startPlayback);
      } else {
        setState(() => statusText = 'Oynatılamadı: ${ApiService.errorText(e)}');
      }
    }
  }

  void _onSubtitleChanged(String? v) {
    final value = v ?? '';
    setState(() {
      selectedSubtitle = value;
      selected = selected?.copyWith(subtitleUrl: value);
    });
    _video?.setClosedCaptionFile(value.isEmpty ? null : _loadCaptions(value));
  }

  void _back() => context.canPop() ? context.pop() : context.go('/home');

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    if (loadingDetails) {
      return const Scaffold(body: LoadingBox('İçerik Stremio Ağında Aranıyor...'));
    }
    final d = details;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(leading: BackButton(onPressed: _back)),
        body: EmptyBox(
          icon: Icons.error_outline,
          title: 'İçerik Detayları Bulunamadı',
          subtitle: 'Hiçbir eklenti bu içeriğin detaylarını sağlayamadı.',
          action: FilledButton(onPressed: _back, child: const Text('Geri Dön')),
        ),
      );
    }

    final bm = widget.isRemote ? null : context.watch<BookmarksProvider>();
    final bookmarked = bm?.isBookmarked(a.id) ?? false;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Listeye Dön', onPressed: _back),
        title: Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        actions: [
          if (bm != null)
            TextButton.icon(
              onPressed: () => bm.toggle(MediaItem(
                id: a.id,
                name: d.name,
                poster: d.poster,
                rating: d.rating.isEmpty ? 'N/A' : d.rating,
                year: d.year,
                type: a.type,
                localPath: isLocal ? '/media-stream/${a.id}' : null,
              )),
              icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border, size: 18, color: bookmarked ? AppColors.accent : Colors.white),
              label: Text(bookmarked ? 'Kaydedildi' : 'Kaydet', style: TextStyle(fontSize: 12, color: bookmarked ? AppColors.accent : Colors.white)),
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _infoPanel(d),
        if (!widget.isRemote && (selected != null || isLocal)) ...[const SizedBox(height: 16), _playerPanel()],
        if (!isLocal) ...[
          const SizedBox(height: 16),
          _subtitlePanel(),
          const SizedBox(height: 16),
          _streamsPanel(),
        ],
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _infoPanel(MediaMeta d) {
    return Panel(
      radius: 24,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 110,
              height: 160,
              child: d.poster.isEmpty
                  ? Container(color: AppColors.bg, child: const Icon(Icons.movie_outlined, color: AppColors.muted))
                  : CachedNetworkImage(imageUrl: d.poster, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(color: AppColors.bg)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.star.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.star.withValues(alpha: 0.3)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.star, size: 13, color: AppColors.star),
                    const SizedBox(width: 3),
                    Text(d.rating.isEmpty ? 'N/A' : d.rating, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.star)),
                  ]),
                ),
                if (d.year.isNotEmpty) Text(d.year, style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.bold)),
                if (d.runtime.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                    child: Text(d.runtime, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.accent)),
                  ),
              ]),
              const SizedBox(height: 8),
              Text(d.description.isEmpty ? 'Açıklama bulunmuyor.' : d.description,
                  maxLines: 6, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, height: 1.5, color: Color(0xFFD1D5DB))),
            ]),
          ),
        ]),
        if (a.type == 'series' && !isLocal && _seasons.isNotEmpty) ...[
          const Divider(height: 28, color: AppColors.border),
          Wrap(spacing: 8, runSpacing: 8, children: [
            SelectBox<int>(
              value: _seasons.contains(season) ? season : null,
              items: [for (final s in _seasons) DropdownMenuItem(value: s, child: Text('$s. Sezon'))],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  season = v;
                  final eps = _episodes;
                  episode = eps.isNotEmpty ? eps.first.episode : 1;
                });
                _loadStreamsAndSubs();
              },
            ),
            SelectBox<int>(
              value: _episodes.any((e) => e.episode == _activeEpisode) ? _activeEpisode : null,
              items: [
                for (final e in _episodes)
                  DropdownMenuItem(
                    value: e.episode,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text('Bölüm ${e.episode}${e.title.isNotEmpty ? ' - ${e.title}' : ''}', overflow: TextOverflow.ellipsis),
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() => episode = v);
                _loadStreamsAndSubs();
              },
            ),
          ]),
        ],
      ]),
    );
  }

  Widget _playerPanel() {
    final c = _video;
    return Panel(
      borderColor: AppColors.accent.withValues(alpha: 0.5),
      radius: 24,
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        Row(children: [
          const Icon(Icons.play_arrow, size: 16, color: AppColors.accent),
          const SizedBox(width: 6),
          const Text('Oynatılıyor...', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          if (statusText.isNotEmpty) ...[
            const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent)),
            const SizedBox(width: 6),
            Flexible(child: Text(statusText, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFFD1D5DB), fontFamily: 'monospace'))),
          ],
        ]),
        const SizedBox(height: 10),
        AspectRatio(
          aspectRatio: 16 / 9,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              color: Colors.black,
              child: (c == null || !c.value.isInitialized)
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: c,
                      builder: (_, v, __) => Stack(children: [
                        Center(child: AspectRatio(aspectRatio: v.aspectRatio, child: VideoPlayer(c))),
                        Positioned(left: 12, right: 12, bottom: 48, child: Center(child: ClosedCaption(text: v.caption.text))),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            color: Colors.black54,
                            child: Row(children: [
                              IconButton(icon: const Icon(Icons.replay_10), onPressed: () => c.seekTo(_clampPos(v.position - const Duration(seconds: 10)))),
                              IconButton(
                                icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow),
                                onPressed: () => v.isPlaying ? c.pause() : c.play(),
                              ),
                              IconButton(icon: const Icon(Icons.forward_10), onPressed: () => c.seekTo(_clampPos(v.position + const Duration(seconds: 10)))),
                              Expanded(child: VideoProgressIndicator(c, allowScrubbing: true, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12))),
                            ]),
                          ),
                        ),
                      ]),
                    ),
            ),
          ),
        ),
      ]),
    );
  }

  Duration _clampPos(Duration d) => d < Duration.zero ? Duration.zero : d;

  Widget _subtitlePanel() {
    final opts = <String, String>{'': '🚫 Altyazı Kapalı'};
    for (final s in subtitles) {
      opts.putIfAbsent(s.url, () => '${s.lang}${s.id.isNotEmpty ? ' - ${s.id.substring(0, math.min(8, s.id.length))}' : ''}');
    }
    final hasInitial = a.directStreamHash != null && (a.subtitleUrl ?? '').isNotEmpty;
    if (hasInitial) opts.putIfAbsent(a.subtitleUrl!, () => '🇹🇷 İndirirken Seçilen Altyazı');
    final disabled = a.directStreamHash == null && (loadingStreams || subtitles.isEmpty);

    return Panel(
      radius: 24,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.chat_bubble_outline, size: 16, color: AppColors.accent),
          SizedBox(width: 8),
          Text('Altyazı Seçimi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: SelectBox<String>(
            value: opts.containsKey(selectedSubtitle) ? selectedSubtitle : '',
            items: [for (final e in opts.entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))],
            onChanged: disabled ? null : _onSubtitleChanged,
          ),
        ),
        if (hasInitial)
          const Padding(padding: EdgeInsets.only(top: 8), child: Text('✓ Bu indirme için seçilmiş altyazı mevcut.', style: TextStyle(fontSize: 10, color: AppColors.ok, fontWeight: FontWeight.w500))),
        if (a.directStreamHash == null && subtitles.isEmpty && !loadingStreams)
          const Padding(padding: EdgeInsets.only(top: 8), child: Text('Bu içerik için altyazı bulunamadı.', style: TextStyle(fontSize: 10, color: AppColors.muted))),
      ]),
    );
  }

  Widget _streamsPanel() {
    Widget body;
    if (a.directStreamHash != null) {
      body = const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: Text('Bu içerik İndirilenler bölümünden açıldı.', style: TextStyle(fontSize: 12, color: AppColors.muted))),
      );
    } else if (loadingStreams) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: Column(children: [
          Icon(Icons.movie_outlined, color: AppColors.accent),
          SizedBox(height: 8),
          Text('Eklentiler taranıyor...', style: TextStyle(fontSize: 12, color: AppColors.muted)),
        ])),
      );
    } else if (streams.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: Column(children: [
          Icon(Icons.error_outline, color: AppColors.muted),
          SizedBox(height: 8),
          Text('Hiçbir eklentide kaynak bulunamadı.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
        ])),
      );
    } else {
      body = Column(children: [for (final st in streams) _streamTile(st)]);
    }

    return Panel(
      radius: 24,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Row(children: [
            Icon(Icons.download_outlined, size: 16, color: AppColors.accent),
            SizedBox(width: 8),
            Text('Eklenti Kaynakları', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          ]),
          Text('(${streams.length})', style: const TextStyle(fontSize: 11, color: AppColors.muted, fontFamily: 'monospace')),
        ]),
        const Divider(height: 24, color: AppColors.border),
        body,
      ]),
    );
  }

  Widget _streamTile(StreamSource st) {
    final quality = st.quality ?? st.name?.split('\n').first;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _selectStream(st),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.bg.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(st.sourceAddon ?? st.name ?? 'Eklenti', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
              if (quality != null && quality.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4), border: Border.all(color: AppColors.accent.withValues(alpha: 0.3))),
                  child: Text(quality.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: AppColors.accent)),
                ),
            ]),
            const SizedBox(height: 6),
            Text(st.title ?? 'İsimsiz Kaynak', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            const Divider(height: 18, color: AppColors.border),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                const Icon(Icons.people_outline, size: 13, color: AppColors.ok),
                const SizedBox(width: 4),
                Text('${st.seeds ?? '?'} Seeder', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.ok, fontFamily: 'monospace')),
              ]),
              Row(children: [
                Icon(widget.isRemote ? Icons.tv : Icons.play_arrow, size: 13, color: AppColors.accent),
                const SizedBox(width: 4),
                Text(widget.isRemote ? "TV'ye Gönder" : 'Oynat', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.accent)),
              ]),
            ]),
          ]),
        ),
      ),
    );
  }
}
