String _s(Object? v, [String d = '']) => v == null ? d : v.toString();
String? _n(Object? v) {
  final s = _s(v);
  return s.isEmpty ? null : s;
}

int? _i(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(_s(v));
}

List<Map<String, dynamic>> asMaps(Object? v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : <Map<String, dynamic>>[];

class MediaItem {
  final String id, name, poster, rating, year, type;
  final String? addonName, localPath, directStreamHash;
  const MediaItem({
    required this.id,
    required this.name,
    this.poster = '',
    this.rating = '',
    this.year = '',
    this.type = 'movie',
    this.addonName,
    this.localPath,
    this.directStreamHash,
  });

  factory MediaItem.fromJson(Map<String, dynamic> j) => MediaItem(
        id: _s(j['id']),
        name: _s(j['name'] ?? j['title']),
        poster: _s(j['poster']),
        rating: _s(j['rating'] ?? j['imdbRating']),
        year: _s(j['year'] ?? j['releaseInfo']),
        type: _s(j['type'], 'movie'),
        addonName: _n(j['addonName']),
        localPath: _n(j['localPath']),
        directStreamHash: _n(j['directStreamHash']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'poster': poster,
        'rating': rating,
        'year': year,
        'type': type,
        'addonName': addonName,
        'localPath': localPath,
        'directStreamHash': directStreamHash,
      };
}

class CatalogDef {
  final String id, type, name;
  const CatalogDef({required this.id, required this.type, required this.name});
  factory CatalogDef.fromJson(Map<String, dynamic> j) =>
      CatalogDef(id: _s(j['id']), type: _s(j['type']), name: _s(j['name']));
  String get label => name.isNotEmpty ? name : (id.isNotEmpty ? id : 'Katalog');
}

class Addon {
  final String id, name, version, description;
  final List<CatalogDef> catalogs;
  final List<String> resources;
  const Addon({
    required this.id,
    required this.name,
    required this.version,
    required this.description,
    required this.catalogs,
    required this.resources,
  });

  factory Addon.fromJson(Map<String, dynamic> j) {
    final manifest = j['manifest'] is Map ? Map<String, dynamic>.from(j['manifest']) : <String, dynamic>{};
    final res = (j['resources'] ?? manifest['resources']) as List? ?? const [];
    return Addon(
      id: _s(j['id'] ?? manifest['id']),
      name: _s(manifest['name'] ?? j['name'], 'Eklenti'),
      version: _s(j['version'] ?? manifest['version']),
      description: _s(j['description'] ?? manifest['description']),
      catalogs: asMaps(j['catalogs'] ?? manifest['catalogs']).map(CatalogDef.fromJson).toList(),
      resources: res.map((r) => r is Map ? _s(r['name']) : _s(r)).toList(),
    );
  }
}

class DownloadItem {
  final String infoHash, title, poster, state, downloadSpeed, uploadSpeed, mediaId, type;
  final double progress;
  final int numPeers;
  final bool isFinished, isPaused;
  final String? subtitleUrl;
  final int? fileIdx;
  const DownloadItem({
    required this.infoHash,
    required this.title,
    required this.poster,
    required this.state,
    required this.downloadSpeed,
    required this.uploadSpeed,
    required this.mediaId,
    required this.type,
    required this.progress,
    required this.numPeers,
    required this.isFinished,
    required this.isPaused,
    this.subtitleUrl,
    this.fileIdx,
  });

  factory DownloadItem.fromJson(Map<String, dynamic> j) => DownloadItem(
        infoHash: _s(j['infoHash']).toLowerCase(),
        title: _s(j['title'] ?? j['name'], 'İsimsiz'),
        poster: _s(j['poster']),
        state: _s(j['state']),
        downloadSpeed: _s(j['downloadSpeed'], '0 B/s'),
        uploadSpeed: _s(j['uploadSpeed'], '0 B/s'),
        mediaId: _s(j['mediaId']),
        type: _s(j['type'], 'movie'),
        progress: j['progress'] is num ? (j['progress'] as num).toDouble() : double.tryParse(_s(j['progress'])) ?? 0,
        numPeers: _i(j['numPeers']) ?? 0,
        isFinished: j['isFinished'] == true,
        isPaused: j['isPaused'] == true,
        subtitleUrl: _n(j['subtitleUrl']),
        fileIdx: _i(j['fileIdx']),
      );

  String get progressText => progress % 1 == 0 ? progress.toInt().toString() : progress.toStringAsFixed(1);
}

class StreamSource {
  final String? sourceAddon, name, quality, title, url, magnetUrl, infoHash;
  final int? seeds, fileIdx;
  const StreamSource({
    this.sourceAddon,
    this.name,
    this.quality,
    this.title,
    this.url,
    this.magnetUrl,
    this.infoHash,
    this.seeds,
    this.fileIdx,
  });
  factory StreamSource.fromJson(Map<String, dynamic> j) => StreamSource(
        sourceAddon: _n(j['sourceAddon']),
        name: _n(j['name']),
        quality: _n(j['quality']),
        title: _n(j['title']),
        url: _n(j['url']),
        magnetUrl: _n(j['magnetUrl']),
        infoHash: _n(j['infoHash']),
        seeds: _i(j['seeds']),
        fileIdx: j['fileIdx'] is num ? (j['fileIdx'] as num).toInt() : null,
      );
}

class SubtitleOption {
  final String url, lang, id;
  const SubtitleOption({required this.url, required this.lang, required this.id});
  factory SubtitleOption.fromJson(Map<String, dynamic> j) =>
      SubtitleOption(url: _s(j['url']), lang: _s(j['lang']), id: _s(j['id']));
}

class EpisodeInfo {
  final int season, episode;
  final String title;
  const EpisodeInfo({required this.season, required this.episode, required this.title});
  factory EpisodeInfo.fromJson(Map<String, dynamic> j) => EpisodeInfo(
        season: _i(j['season']) ?? 1,
        episode: _i(j['episode']) ?? 1,
        title: _s(j['title'] ?? j['name']),
      );
}

class MediaMeta {
  final String name, poster, description, rating, year, runtime;
  final List<EpisodeInfo> videos;
  const MediaMeta({
    required this.name,
    this.poster = '',
    this.description = '',
    this.rating = '',
    this.year = '',
    this.runtime = '',
    this.videos = const [],
  });
  factory MediaMeta.fromJson(Map<String, dynamic> j) => MediaMeta(
        name: _s(j['name'] ?? j['title']),
        poster: _s(j['poster']),
        description: _s(j['description']),
        rating: _s(j['imdbRating'] ?? j['rating']),
        year: _s(j['year'] ?? j['releaseInfo']),
        runtime: _s(j['runtime']),
        videos: asMaps(j['videos']).map(EpisodeInfo.fromJson).toList(),
      );
}
