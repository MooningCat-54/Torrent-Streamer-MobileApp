import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'app_router.dart';
import 'state/bookmarks_provider.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StreamerApp());
}

class StreamerApp extends StatefulWidget {
  const StreamerApp({super.key});
  @override
  State<StreamerApp> createState() => _StreamerAppState();
}

class _StreamerAppState extends State<StreamerApp> {
  late final GoRouter _router = buildRouter();

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (_) => BookmarksProvider(),
        child: MaterialApp.router(
          title: 'Streamer',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          routerConfig: _router,
        ),
      );
}
