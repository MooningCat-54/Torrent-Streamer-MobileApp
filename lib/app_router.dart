import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'navigation.dart';
import 'screens/addons_screen.dart';
import 'screens/bookmarks_screen.dart';
import 'screens/discover_screen.dart';
import 'screens/downloads_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/media_details_screen.dart';
import 'screens/remote_screen.dart';
import 'screens/search_screen.dart';
import 'state/remote_controller.dart';
import 'widgets/app_shell.dart';

GoRouter buildRouter() {
  StatefulShellBranch branch(String path, Widget Function(BuildContext) b) => StatefulShellBranch(
        routes: [GoRoute(path: path, builder: (c, s) => b(c))],
      );

  return GoRouter(
    initialLocation: '/home',
    routes: [
      // Sidebar sekmeleri (activeTab state'i) -> StatefulShellRoute. Sıra app_shell.dart ile aynı.
      StatefulShellRoute.indexedStack(
        builder: (c, s, shell) => AppShell(shell: shell),
        branches: [
          branch('/home', (c) => HomeScreen(onSelect: (i) => openMedia(c, i))),
          branch('/discover', (c) => DiscoverScreen(onSelect: (i) => openMedia(c, i))),
          branch('/downloads', (c) => const DownloadsScreen()),
          branch('/library', (c) => LibraryScreen(onSelect: (i) => openMedia(c, i))),
          branch('/bookmarks', (c) => BookmarksScreen(onSelect: (i) => openMedia(c, i))),
          branch('/history', (c) => const HistoryScreen()),
          branch('/addons', (c) => const AddonsScreen()),
          branch('/search', (c) => SearchScreen(onSelect: (i) => openMedia(c, i))),
        ],
      ),

      // Tam ekran detay (Sidebar'ın dışında).
      GoRoute(
        path: '/media',
        builder: (c, s) => MediaDetailsScreen(
          key: ValueKey(s.uri.toString()),
          args: MediaArgs.fromQuery(s.uri.queryParameters),
        ),
      ),

      // Telefon kumandası: RemoteController (socket) bu iki rota boyunca yaşar.
      ShellRoute(
        builder: (c, s, child) => ChangeNotifierProvider(create: (_) => RemoteController(), child: child),
        routes: [
          GoRoute(path: '/remote', builder: (c, s) => const RemoteScreen()),
          GoRoute(
            path: '/remote/media',
            builder: (c, s) => MediaDetailsScreen(
              key: ValueKey(s.uri.toString()),
              args: MediaArgs.fromQuery(s.uri.queryParameters),
              isRemote: true,
            ),
          ),
        ],
      ),
    ],
  );
}
