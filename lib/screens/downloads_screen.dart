import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models.dart';
import '../navigation.dart';
import '../services/api_service.dart';
import '../services/download_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  final _svc = DownloadService.instance;
  List<DownloadItem> downloads = [];
  bool loading = true;
  String error = '';
  String pending = '';
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    downloads = _svc.latest;
    _sub = _svc.stream.listen((list) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = '';
        downloads = list;
      });
    }, onError: (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = e.toString();
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _remove(DownloadItem d) async {
    if (!await confirmDialog(context, 'Torrent ve indirilen dosyaları kalıcı olarak silmek istiyor musunuz?')) return;
    setState(() => pending = d.infoHash);
    try {
      await _svc.removeTorrent(d.infoHash, deleteFiles: true);
    } catch (e) {
      if (mounted) setState(() => error = 'Torrent ve dosyaları silinemedi: ${ApiService.errorText(e)}');
    } finally {
      if (mounted) setState(() => pending = '');
    }
  }

  Future<void> _togglePause(DownloadItem d) async {
    setState(() => pending = d.infoHash);
    try {
      await _svc.setPaused(d.infoHash, !d.isPaused);
    } catch (e) {
      if (mounted) setState(() => error = 'İndirme durumu değiştirilemedi: ${ApiService.errorText(e)}');
    } finally {
      if (mounted) setState(() => pending = '');
    }
  }

  void _play(DownloadItem d) {
    context.push(MediaArgs(
      id: d.mediaId.isNotEmpty ? d.mediaId : d.infoHash,
      type: d.type,
      directStreamHash: d.infoHash,
      fileIdx: d.fileIdx,
      title: d.title,
      poster: d.poster,
      subtitleUrl: d.subtitleUrl,
    ).location('/media'));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('İndirmeler yerel torrent motoru tarafından yönetilir ve bu sayfadan bağımsız sürer.',
          style: TextStyle(fontSize: 12, color: AppColors.muted)),
      const SizedBox(height: 12),
      if (error.isNotEmpty) ErrorBox('İşlem başarısız: $error'),
      if (loading && downloads.isEmpty)
        const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('İndirmeler yükleniyor...', style: TextStyle(color: AppColors.muted))))
      else if (downloads.isEmpty)
        const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('Aktif torrent yok. Bir içerik seçip indirmeyi başlatın.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted))))
      else
        for (final d in downloads) _tile(d),
    ]);
  }

  Widget _tile(DownloadItem d) {
    final busy = pending == d.infoHash;
    final stateColor = d.isFinished ? AppColors.ok : d.isPaused ? AppColors.muted : AppColors.accent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        padding: const EdgeInsets.all(12),
        radius: 16,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 48,
                height: 64,
                child: d.poster.isEmpty
                    ? Container(color: AppColors.bg, child: const Icon(Icons.movie_outlined, color: AppColors.muted))
                    : CachedNetworkImage(imageUrl: d.poster, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(color: AppColors.bg)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: stateColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                    child: Text(d.state, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: stateColor)),
                  ),
                  const SizedBox(width: 8),
                  Text('%${d.progressText}', style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                ]),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: (d.progress / 100).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: AppColors.bg,
                    color: AppColors.accent,
                  ),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _stat(Icons.arrow_downward, d.downloadSpeed, AppColors.info),
              _stat(Icons.arrow_upward, d.uploadSpeed, AppColors.ok),
              _stat(Icons.people_outline, '${d.numPeers} eş', AppColors.muted),
            ]),
          ),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            IconButton.outlined(
              onPressed: busy ? null : () => _togglePause(d),
              tooltip: d.isPaused ? 'Aktarıma devam et' : 'Aktarımı duraklat',
              icon: Icon(d.isPaused ? Icons.play_arrow : Icons.pause, size: 18),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => _play(d),
              icon: const Icon(Icons.play_arrow, size: 18),
              label: const Text('Oynat'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              onPressed: busy ? null : () => _remove(d),
              tooltip: 'İndirmeyi durdur ve indirilen dosyaları sil',
              style: IconButton.styleFrom(foregroundColor: AppColors.danger),
              icon: const Icon(Icons.delete_outline, size: 18),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _stat(IconData icon, String text, Color color) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color, fontFamily: 'monospace')),
      ]);
}
