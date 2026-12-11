import 'dart:async';
import 'package:flutter/material.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/media_card.dart';

class SearchScreen extends StatefulWidget {
  final void Function(MediaItem) onSelect;
  const SearchScreen({super.key, required this.onSelect});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  String type = 'movie';
  List<MediaItem> results = [];
  bool loading = false, hasSearched = false;
  int _req = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _schedule() {
    _debounce?.cancel();
    if (_ctrl.text.trim().isEmpty) {
      _req++;
      setState(() {
        results = [];
        hasSearched = false;
        loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), _run); // 400ms debounce
  }

  Future<void> _run() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    final rid = ++_req;
    setState(() {
      loading = true;
      hasSearched = true;
    });
    try {
      final r = await ApiService.instance.searchMedia(type, q);
      if (mounted && rid == _req) setState(() => results = r.where((e) => e.id.isNotEmpty).toList());
    } catch (e) {
      debugPrint('Arama hatası: $e');
    } finally {
      if (mounted && rid == _req) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Panel(
          child: Column(children: [
            TextField(
              controller: _ctrl,
              autofocus: true,
              onChanged: (_) => _schedule(),
              decoration: InputDecoration(
                hintText: 'Film, dizi veya anime ara...',
                hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                filled: true,
                fillColor: AppColors.bg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: SelectBox<String>(
                value: type,
                items: const [
                  DropdownMenuItem(value: 'movie', child: Text('Filmler')),
                  DropdownMenuItem(value: 'series', child: Text('Diziler')),
                  DropdownMenuItem(value: 'anime', child: Text('Animeler')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => type = v);
                  _schedule();
                },
              ),
            ),
          ]),
        ),
      ),
      Expanded(child: _body()),
    ]);
  }

  Widget _body() {
    if (loading) return const LoadingBox('Eklentiler taranıyor...');
    if (results.isNotEmpty) {
      return GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        gridDelegate: kMediaGridDelegate,
        itemCount: results.length,
        itemBuilder: (_, i) => MediaTile(item: results[i], onSelect: widget.onSelect),
      );
    }
    if (hasSearched) {
      return const EmptyBox(
        icon: Icons.error_outline,
        title: 'Hiçbir sonuç bulunamadı.',
        subtitle: 'Farklı anahtar kelimeler deneyebilir veya arama türünü değiştirebilirsiniz.',
      );
    }
    return const EmptyBox(icon: Icons.movie_outlined, title: 'Aramak istediğiniz içeriğin adını yazın.');
  }
}
