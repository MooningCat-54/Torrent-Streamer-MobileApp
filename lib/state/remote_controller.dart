import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../config.dart';

/// RemoteScreen.jsx içindeki socket.io + TV durumu mantığı.
class RemoteController extends ChangeNotifier {
  io.Socket? _socket;
  bool socketConnected = false;
  bool tvConnected = false;
  String activeTvMedia = '';
  String error = '';

  RemoteController() {
    final s = io.io(AppConfig.baseUrl, io.OptionBuilder().setTransports(['websocket']).build());
    _socket = s;
    s.onConnect((_) {
      socketConnected = true;
      s.emit('join-room', 'remote-room');
      notifyListeners();
    });
    s.onDisconnect((_) {
      socketConnected = false;
      tvConnected = false;
      notifyListeners();
    });
    s.on('tv-status', (data) {
      tvConnected = data is Map && data['connected'] == true;
      notifyListeners();
    });
  }

  /// Başarılıysa null, değilse hata metni döner (handlePlayOnTv karşılığı).
  String? playOnTv(Map<String, dynamic> m, String? infoHash) {
    final hash = infoHash ?? m['infoHash'] as String?;
    if (m['url'] == null && m['localPath'] == null && m['magnet'] == null && hash == null) {
      return _fail('Bu medya için TV’de açılabilecek bir yayın adresi bulunamadı.');
    }
    final title = (m['name'] ?? m['title'] ?? 'Medya').toString();
    if (!socketConnected || !tvConnected) {
      return _fail('TV bağlı değil. Önce TV ekranını açıp uygulamayı çalıştırın.');
    }
    _socket?.emit('send-to-tv', {
      'infoHash': hash,
      'id': m['id'],
      'magnet': m['magnet'],
      'url': m['url'],
      'localPath': m['localPath'],
      'title': title,
      'poster': m['poster'] ?? '',
      'type': m['type'] ?? 'movie',
      'fileIdx': m['fileIdx'],
      'mediaId': m['mediaId'] ?? m['id'] ?? '',
      'subtitleUrl': m['subtitleUrl'],
    });
    activeTvMedia = title;
    error = '';
    notifyListeners();
    return null;
  }

  String _fail(String msg) {
    error = msg;
    notifyListeners();
    return msg;
  }

  void sendCommand(String type, [num value = 0]) {
    _socket?.emit('tv-command', {'type': type, 'value': value});
  }

  @override
  void dispose() {
    _socket?.dispose();
    _socket = null;
    super.dispose();
  }
}
