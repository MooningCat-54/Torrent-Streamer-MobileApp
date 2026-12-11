import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';

class BookmarksProvider extends ChangeNotifier {
  static const _key = 'bookmarks';
  List<MediaItem> _items = [];
  String storageError = '';

  BookmarksProvider() {
    _load();
  }

  List<MediaItem> get items => List.unmodifiable(_items);
  bool isBookmarked(String id) => _items.any((b) => b.id == id);

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        _items = asMaps(jsonDecode(raw)).map(MediaItem.fromJson).toList();
      }
      storageError = '';
    } catch (e) {
      storageError = 'Kaydedilenler okunamadı: $e';
    }
    notifyListeners();
  }

  Future<void> toggle(MediaItem item) async {
    if (isBookmarked(item.id)) {
      _items = _items.where((b) => b.id != item.id).toList();
    } else {
      _items = [item, ..._items];
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(_items.map((e) => e.toJson()).toList()));
      storageError = '';
    } catch (e) {
      storageError = 'Kaydedilenler yazılamadı: $e';
      notifyListeners();
    }
  }
}
