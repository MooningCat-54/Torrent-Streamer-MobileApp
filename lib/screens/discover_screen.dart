import 'package:flutter/material.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/media_card.dart';

class DiscoverScreen extends StatefulWidget {
  final void Function(MediaItem) onSelect;
  const DiscoverScreen({super.key, required this.onSelect});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _api = ApiService.instance;
  final _scroll = ScrollController();

  List<Addon> addons = [];
  String addonId = '', type = '', catalogId = '';
  List<MediaItem> items = [];
  bool loading = true, loadingMore = false, hasMore = true;
  int skip = 0;
  int _reqId = 0; // catalogRequestId
  String addonError = '', catalogError = '';

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadAddons();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Addon? get _active {
    for (final a in addons) {
      if (a.id == addonId) return a;
    }
    return addons.isEmpty ? null : addons.first;
  }

  List<String> get _types => _active == null ? [] : _active!.catalogs.map((c) => c.type).toSet().toList();

  List<CatalogDef> get _catalogs {
    if (_active == null) return [];
    final seen = <String>{};
    return _active!.catalogs.where((c) => c.type == type && seen.add(c.id)).toList();
  }

  Future<void> _loadAddons() async {
    setState(() {
      loading = true;
      addonError = '';
    });
    try {
      final all = await _api.getAddons();
      final withCatalogs = all.where((a) => a.catalogs.isNotEmpty).toList();
      if (!mounted) return;
      addons = withCatalogs;
      if (withCatalogs.isEmpty) {
        setState(() => loading = false);
        return;
      }
      final first = withCatalogs.first;
      addonId = first.id;
      type = first.catalogs.first.type;
      catalogId = first.catalogs.first.id;
      _resetAndFetch();
    } catch (e) {
      if (mounted) {
        setState(() {
          addonError = ApiService.errorText(e);
          loading = false;
        });
      }
    }
  }

  void _resetAndFetch() {
    _reqId++;
    setState(() {
      items = [];
      skip = 0;
      hasMore = true;
      catalogError = '';
    });
    _fetch(0, true);
  }

  Future<void> _fetch(int skipVal, bool initial) async {
    final rid = ++_reqId;
    setState(() {
      if (initial) {
        loading = true;
      } else {
        loadingMore = true;
      }
      catalogError = '';
    });
    try {
      final incoming = await _api.getCatalog(addonId, type, catalogId, skip: skipVal);
      if (!mounted || rid != _reqId) return;
      if (incoming.isEmpty) {
        setState(() => hasMore = false);
        return;
      }
      final existing = items.map((e) => e.id).toSet();
      final pageIds = <String>{};
      final unique = incoming.where((i) => i.id.isNotEmpty && !existing.contains(i.id) && pageIds.add(i.id)).toList();
      setState(() {
        if (!initial && unique.isEmpty) hasMore = false;
        items = initial ? unique : [...items, ...unique];
      });
      // Ekran dolmadıysa (IntersectionObserver gibi) sonraki sayfayı iste.
      WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
    } catch (e) {
      if (mounted && rid == _reqId) {
        setState(() {
          catalogError = ApiService.errorText(e);
          hasMore = false;
        });
      }
    } finally {
      if (mounted && rid == _reqId) {
        setState(() {
          loading = false;
          loadingMore = false;
        });
      }
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 300 && hasMore && !loading && !loadingMore && catalogError.isEmpty) {
      skip += 20; // Stremio sayfalaması
      _fetch(skip, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (addons.isEmpty && !loading) {
      return EmptyBox(
        icon: Icons.error_outline,
        title: addonError.isNotEmpty ? 'Kataloglar yüklenemedi' : 'Katalog Eklentisi Yok',
        subtitle: addonError.isNotEmpty ? addonError : 'Keşfet sayfasını kullanmak için Eklentiler menüsünden bir katalog kurmalısınız.',
        action: addonError.isNotEmpty ? FilledButton.icon(onPressed: _loadAddons, icon: const Icon(Icons.refresh), label: const Text('Yeniden dene')) : null,
      );
    }

    final cats = _catalogs;
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(
            child: Panel(
              child: Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                const Icon(Icons.filter_list, size: 16, color: AppColors.accent),
                SelectBox<String>(
                  value: addons.any((a) => a.id == addonId) ? addonId : null,
                  items: [for (final a in addons) DropdownMenuItem(value: a.id, child: Text(a.name))],
                  onChanged: (v) {
                    if (v == null) return;
                    final a = addons.firstWhere((x) => x.id == v);
                    addonId = v;
                    type = a.catalogs.first.type;
                    catalogId = a.catalogs.first.id;
                    _resetAndFetch();
                  },
                ),
                SelectBox<String>(
                  value: _types.contains(type) ? type : null,
                  items: [for (final t in _types) DropdownMenuItem(value: t, child: Text(t))],
                  onChanged: (v) {
                    if (v == null) return;
                    type = v;
                    catalogId = _active!.catalogs.firstWhere((c) => c.type == v).id;
                    _resetAndFetch();
                  },
                ),
                SelectBox<String>(
                  value: cats.any((c) => c.id == catalogId) ? catalogId : null,
                  items: [for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.label))],
                  onChanged: (v) {
                    if (v == null) return;
                    catalogId = v;
                    _resetAndFetch();
                  },
                ),
              ]),
            ),
          ),
        ),
        if (catalogError.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: ErrorBox(
                'Katalog yüklenemedi: $catalogError',
                action: TextButton.icon(
                  onPressed: () {
                    setState(() => hasMore = true);
                    _fetch(skip, skip == 0);
                  },
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Yeniden dene'),
                ),
              ),
            ),
          ),
        if (loading)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: kMediaGridDelegate,
              delegate: SliverChildBuilderDelegate(
                (_, __) => Container(decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16))),
                childCount: 12,
              ),
            ),
          )
        else if (items.isEmpty && catalogError.isEmpty)
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(16), child: Panel(child: Center(child: Text('Bu kategoride içerik bulunamadı.', style: TextStyle(color: AppColors.muted, fontSize: 12))))))
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: kMediaGridDelegate,
              delegate: SliverChildBuilderDelegate(
                (_, i) => MediaTile(item: items[i], onSelect: widget.onSelect),
                childCount: items.length,
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 64,
            child: loadingMore
                ? const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent)),
                    SizedBox(width: 8),
                    Text('Yükleniyor...', style: TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold)),
                  ]))
                : null,
          ),
        ),
      ],
    );
  }
}
