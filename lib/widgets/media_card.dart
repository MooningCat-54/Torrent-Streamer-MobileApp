import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../state/bookmarks_provider.dart';
import '../theme.dart';

const kMediaGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 180,
  mainAxisSpacing: 16,
  crossAxisSpacing: 16,
  childAspectRatio: 0.54,
);

class MediaCard extends StatelessWidget {
  final MediaItem item;
  final VoidCallback onTap;
  final bool isBookmarked;
  final VoidCallback? onToggleBookmark;
  const MediaCard({super.key, required this.item, required this.onTap, this.isBookmarked = false, this.onToggleBookmark});

  String get _typeLabel => item.type == 'series' ? 'DİZİ' : item.type == 'anime' ? 'ANİME' : 'FİLM';

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: Stack(fit: StackFit.expand, children: [
              item.poster.isEmpty
                  ? _placeholder()
                  : CachedNetworkImage(
                      imageUrl: item.poster,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: AppColors.cardAlt),
                      errorWidget: (_, __, ___) => _placeholder(),
                    ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.center,
                    colors: [Color(0xCC08090D), Colors.transparent],
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: _badge(
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.star, size: 12, color: AppColors.star),
                    const SizedBox(width: 3),
                    Text(item.rating.isEmpty ? 'N/A' : item.rating,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.star)),
                  ]),
                  Colors.black.withValues(alpha: 0.8),
                  AppColors.star.withValues(alpha: 0.2),
                ),
              ),
              if (onToggleBookmark != null)
                Positioned(
                  top: 6,
                  right: 6,
                  child: GestureDetector(
                    onTap: onToggleBookmark,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: isBookmarked ? AppColors.accent : Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isBookmarked ? AppColors.accent : Colors.white24),
                      ),
                      child: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              Positioned(
                bottom: 8,
                left: 8,
                child: _badge(
                  Text(_typeLabel,
                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.accent, letterSpacing: 1)),
                  AppColors.accent.withValues(alpha: 0.2),
                  AppColors.accent.withValues(alpha: 0.3),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(item.year.isEmpty ? 'Mevcut' : item.year, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(4)),
                    child: Text(item.addonName ?? 'IMDb',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _placeholder() => Container(
        color: AppColors.cardAlt,
        alignment: Alignment.center,
        child: const Icon(Icons.movie_outlined, color: AppColors.muted, size: 36),
      );

  Widget _badge(Widget child, Color bg, Color border) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: border)),
        child: child,
      );
}

/// Provider'daki kaydedilenlerle bağlanmış kart (isBookmarked / onToggleBookmark prop'ları).
class MediaTile extends StatelessWidget {
  final MediaItem item;
  final void Function(MediaItem) onSelect;
  final bool enableBookmarks;
  const MediaTile({super.key, required this.item, required this.onSelect, this.enableBookmarks = true});

  @override
  Widget build(BuildContext context) {
    final bm = enableBookmarks ? context.watch<BookmarksProvider>() : null;
    return MediaCard(
      item: item,
      onTap: () => onSelect(item),
      isBookmarked: bm?.isBookmarked(item.id) ?? false,
      onToggleBookmark: bm == null ? null : () => bm.toggle(item),
    );
  }
}
