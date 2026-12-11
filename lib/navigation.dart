import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'models.dart';

/// MediaDetails bileşenine giden prop'lar (mediaId, mediaType, directStreamHash,
/// initialTitle, ...) URL sorgu parametreleri olarak taşınır. Böylece id içindeki
/// "/" ve ":" karakterleri (yerel dosya yolu, "tt123:1:2") rota eşleşmesini bozmaz.
class MediaArgs {
  final String id, type;
  final bool local;
  final String? directStreamHash, directStreamUrl, title, poster, subtitleUrl;
  final int? fileIdx;
  const MediaArgs({
    required this.id,
    this.type = 'movie',
    this.local = false,
    this.directStreamHash,
    this.directStreamUrl,
    this.title,
    this.poster,
    this.subtitleUrl,
    this.fileIdx,
  });

  factory MediaArgs.fromItem(MediaItem i) => MediaArgs(
        id: i.id,
        type: i.type,
        title: i.name,
        poster: i.poster,
        directStreamHash: i.directStreamHash,
        local: i.localPath != null,
      );

  factory MediaArgs.fromQuery(Map<String, String> q) => MediaArgs(
        id: q['id'] ?? '',
        type: q['type'] ?? 'movie',
        local: q['local'] == '1',
        directStreamHash: q['hash'],
        directStreamUrl: q['url'],
        title: q['title'],
        poster: q['poster'],
        subtitleUrl: q['sub'],
        fileIdx: int.tryParse(q['fileIdx'] ?? ''),
      );

  String location(String base) {
    final q = <String, String>{
      'id': id,
      'type': type,
      if (local) 'local': '1',
      if (directStreamHash?.isNotEmpty ?? false) 'hash': directStreamHash!,
      if (directStreamUrl?.isNotEmpty ?? false) 'url': directStreamUrl!,
      if (title?.isNotEmpty ?? false) 'title': title!,
      if (poster?.isNotEmpty ?? false) 'poster': poster!,
      if (subtitleUrl?.isNotEmpty ?? false) 'sub': subtitleUrl!,
      if (fileIdx != null) 'fileIdx': '$fileIdx',
    };
    return Uri(path: base, queryParameters: q).toString();
  }
}

/// onSelectMedia(item) karşılığı. Uzaktan kumanda modunda /remote/media'ya gider.
void openMedia(BuildContext context, MediaItem item, {bool remote = false}) {
  context.push(MediaArgs.fromItem(item).location(remote ? '/remote/media' : '/media'));
}
