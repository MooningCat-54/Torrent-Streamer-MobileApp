import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/download_service.dart';
import '../theme.dart';

/// Şube (branch) sırası app_router.dart ile aynı olmalı.
const _tabs = <({String title, IconData icon})>[
  (title: 'Ana Sayfa', icon: Icons.home_outlined),
  (title: 'Keşfet', icon: Icons.explore_outlined),
  (title: 'İndirilenler', icon: Icons.download_outlined),
  (title: 'Kütüphane', icon: Icons.folder_outlined),
  (title: 'Kaydedilenler', icon: Icons.bookmark_border),
  (title: 'Geçmiş', icon: Icons.history),
  (title: 'Eklentiler', icon: Icons.inventory_2_outlined),
  (title: 'Ara', icon: Icons.search),
];
const _addonsIndex = 6;
const _searchIndex = 7;

/// Sidebar.jsx karşılığı: Drawer + AppBar. activeTab state'i yerine
/// StatefulNavigationShell.currentIndex kullanılır.
class AppShell extends StatefulWidget {
  final StatefulNavigationShell shell;
  const AppShell({super.key, required this.shell});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  StreamSubscription? _sub;
  int _activeDownloads = 0;

  @override
  void initState() {
    super.initState();
    _sub = DownloadService.instance.stream.listen((list) {
      final n = list.where((d) => !d.isFinished && !d.isPaused).length;
      if (n != _activeDownloads && mounted) setState(() => _activeDownloads = n);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _go(int index) {
    Navigator.of(context).pop(); // çekmeceyi kapat
    widget.shell.goBranch(index, initialLocation: index == widget.shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final idx = widget.shell.currentIndex;
    return Scaffold(
      appBar: AppBar(
        title: Text(_tabs[idx].title, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (idx != _searchIndex)
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: 'Ara',
              onPressed: () => widget.shell.goBranch(_searchIndex),
            ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: AppColors.card,
        child: SafeArea(
          child: Column(children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Row(children: [
                Icon(Icons.movie_outlined, color: AppColors.accent),
                SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('STREAMER', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
                  Text('TORRENT ENGINE', style: TextStyle(fontSize: 10, color: AppColors.muted)),
                ]),
              ]),
            ),
            Expanded(
              child: ListView(children: [
                for (var i = 0; i < _addonsIndex; i++)
                  _item(i, trailing: i == 2 && _activeDownloads > 0 ? _badge(_activeDownloads) : null),
                const Divider(color: AppColors.border),
                ListTile(
                  leading: const Icon(Icons.tv, color: AppColors.muted),
                  title: const Text('TV Kumandası', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go('/remote');
                  },
                ),
              ]),
            ),
            const Divider(color: AppColors.border, height: 1),
            Padding(padding: const EdgeInsets.all(8), child: _item(_addonsIndex, subtitle: 'Stremio Addons')),
          ]),
        ),
      ),
      body: widget.shell,
    );
  }

  Widget _item(int i, {Widget? trailing, String? subtitle}) {
    final active = widget.shell.currentIndex == i;
    return ListTile(
      selected: active,
      selectedTileColor: AppColors.accent,
      selectedColor: Colors.white,
      iconColor: AppColors.muted,
      textColor: AppColors.muted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(_tabs[i].icon),
      title: Text(_tabs[i].title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle: subtitle == null ? null : Text(subtitle, style: const TextStyle(fontSize: 10)),
      trailing: trailing,
      onTap: () => _go(i),
    );
  }

  Widget _badge(int n) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
        child: Text('$n', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
      );
}
