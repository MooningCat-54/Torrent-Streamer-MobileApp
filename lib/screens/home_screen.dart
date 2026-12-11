import 'package:flutter/material.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/media_card.dart';

class HomeScreen extends StatefulWidget {
  final void Function(MediaItem) onSelect;
  final bool enableBookmarks;
  const HomeScreen({super.key, required this.onSelect, this.enableBookmarks = true});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Addon> addons = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final all = await ApiService.instance.getAddons();
      if (!mounted) return;
      setState(() => addons = all.where((a) => a.catalogs.isNotEmpty).toList());
    } catch (e) {
      debugPrint('Eklentiler çekilemedi: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: Text('Eklenti katalogları yükleniyor...', style: TextStyle(color: AppColors.muted)));
    }
    if (addons.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Hiç Katalog Eklentisi Yok', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('İçerikleri görmek için Cinemeta veya benzeri bir katalog eklentisi kurmalısınız.',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 13)),
          ]),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        for (final addon in addons)
          for (var i = 0; i < addon.catalogs.length; i++)
            _CatalogRow(
              key: ValueKey('${addon.id}-$i'),
              addon: addon,
              catalog: addon.catalogs[i],
              onSelect: widget.onSelect,
              enableBookmarks: widget.enableBookmarks,
            ),
      ],
    );
  }
}

class _CatalogRow extends StatefulWidget {
  final Addon addon;
  final CatalogDef catalog;
  final void Function(MediaItem) onSelect;
  final bool enableBookmarks;
  const _CatalogRow({super.key, required this.addon, required this.catalog, required this.onSelect, required this.enableBookmarks});
  @override
  State<_CatalogRow> createState() => _CatalogRowState();
}

class _CatalogRowState extends State<_CatalogRow> {
  List<MediaItem> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      final r = await ApiService.instance.getCatalog(widget.addon.id, widget.catalog.type, widget.catalog.id);
      if (mounted) setState(() => items = r.where((e) => e.id.isNotEmpty).toList());
    } catch (e) {
      debugPrint('${widget.catalog.name} yüklenemedi: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.catalog;
    final isMovie = c.type == 'movie';
    final title = c.name.isNotEmpty ? c.name : (isMovie ? 'Filmler' : 'Diziler');

    if (!loading && items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Icon(isMovie ? Icons.movie_outlined : Icons.live_tv, size: 16, color: AppColors.accent),
            const SizedBox(width: 8),
            Flexible(child: Text(title, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold))),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(99)),
              child: Text(widget.addon.name, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 275,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: loading ? 6 : items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 140,
              child: loading
                  ? Container(decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(16)))
                  : MediaTile(item: items[i], onSelect: widget.onSelect, enableBookmarks: widget.enableBookmarks),
            ),
          ),
        ),
      ]),
    );
  }
}
