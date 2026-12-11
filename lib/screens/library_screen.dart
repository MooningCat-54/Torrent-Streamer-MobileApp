import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models.dart';
import '../navigation.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/media_card.dart';

class LibraryScreen extends StatefulWidget {
  /// Bookmark/diğer akışlar için; yerel dosyalar kendi rotasına gider.
  final void Function(MediaItem) onSelect;
  const LibraryScreen({super.key, required this.onSelect});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<MediaItem> files = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => loading = true);
    try {
      final raw = await ApiService.instance.getLibraryFiles();
      files = raw
          .map((f) => MediaItem(
                id: '${f['relativePath']}',
                name: '${f['fileName']}',
                rating: '${f['sizeMB']} MB',
                year: 'Yerel',
                type: 'movie',
                localPath: '/media-stream/${f['relativePath']}',
              ))
          .toList();
    } catch (e) {
      debugPrint('Kütüphane taranamadı: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _open(MediaItem item) {
    context.push(MediaArgs(id: item.id, type: 'movie', local: true, title: item.name).location('/media'));
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(children: [
          const Expanded(
            child: Text('downloads/ klasöründeki yerel dosyalar.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
          OutlinedButton.icon(
            onPressed: _fetch,
            icon: loading
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent))
                : const Icon(Icons.refresh, size: 16),
            label: const Text('Yenile'),
          ),
        ]),
      ),
      Expanded(
        child: loading
            ? const LoadingBox('Diskteki medya dosyaları taranıyor...')
            : files.isEmpty
                ? const EmptyBox(icon: Icons.storage, title: 'İndirilenler klasöründe oynatılabilir medya dosyası bulunamadı.')
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    gridDelegate: kMediaGridDelegate,
                    itemCount: files.length,
                    itemBuilder: (_, i) => MediaTile(item: files[i], onSelect: _open),
                  ),
      ),
    ]);
  }
}
