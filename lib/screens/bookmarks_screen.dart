import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../state/bookmarks_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/media_card.dart';

class BookmarksScreen extends StatelessWidget {
  final void Function(MediaItem) onSelect;
  const BookmarksScreen({super.key, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final bm = context.watch<BookmarksProvider>();
    final items = bm.items;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
          child: Text('${items.length} İçerik', style: const TextStyle(fontSize: 12, color: AppColors.muted, fontFamily: 'monospace')),
        ),
      ),
      const SizedBox(height: 12),
      if (bm.storageError.isNotEmpty) ErrorBox(bm.storageError),
      if (items.isEmpty)
        Panel(
          child: Column(children: [
            const SizedBox(height: 12),
            const Icon(Icons.bookmark_border, size: 40, color: AppColors.muted),
            const SizedBox(height: 12),
            const Text('Henüz kaydedilmiş bir film veya dizi yok.', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 6),
            const Text('İçerik kartlarının üzerindeki yer işareti (kaydet) butonuna tıklayarak izleme listenize ekleyebilirsiniz.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.go('/discover'), // onBrowse
              icon: const Icon(Icons.explore_outlined, size: 18),
              label: const Text("Keşfet'e git"),
              style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
            ),
            const SizedBox(height: 12),
          ]),
        )
      else
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: kMediaGridDelegate,
          itemCount: items.length,
          itemBuilder: (_, i) => MediaCard(
            item: items[i],
            onTap: () => onSelect(items[i]),
            isBookmarked: true,
            onToggleBookmark: () => bm.toggle(items[i]),
          ),
        ),
    ]);
  }
}
