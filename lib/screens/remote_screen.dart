import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../navigation.dart';
import '../state/remote_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

class RemoteScreen extends StatelessWidget {
  const RemoteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.watch<RemoteController>();
    final (label, color) = r.tvConnected
        ? ('TV bağlı', AppColors.ok)
        : r.socketConnected
            ? ('TV bekleniyor', AppColors.warn)
            : ('Sunucuya bağlanıyor', AppColors.danger);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('TV Kumandası', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          Text('Telefonunuzdan içerik seçin ve TV’de oynatın', style: TextStyle(fontSize: 10, color: AppColors.muted)),
        ]),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
          ),
        ],
      ),
      body: Column(children: [
        if (r.activeTvMedia.isNotEmpty)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.tv, size: 20, color: AppColors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    const TextSpan(text: 'TV’ye gönderildi: '),
                    TextSpan(text: r.activeTvMedia, style: const TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ]),
          ),
        if (r.error.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), child: ErrorBox(r.error)),
        Expanded(
          child: HomeScreen(
            enableBookmarks: false,
            onSelect: (item) => openMedia(context, item, remote: true),
          ),
        ),
      ]),
      bottomNavigationBar: _controls(context, r),
    );
  }

  Widget _controls(BuildContext context, RemoteController r) {
    Widget btn(IconData icon, String tip, VoidCallback onTap, {bool primary = false}) {
      final size = primary ? 64.0 : 56.0;
      return Opacity(
        opacity: r.tvConnected ? 1 : 0.4,
        child: Material(
          color: primary ? AppColors.accent : AppColors.bg,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: r.tvConnected ? onTap : null,
            child: Container(
              width: size,
              height: size,
              decoration: primary ? null : BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
              child: Tooltip(message: tip, child: Icon(icon, size: primary ? 28 : 22)),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(color: AppColors.card, border: Border(top: BorderSide(color: AppColors.border))),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(
                child: Text(
                  r.activeTvMedia.isNotEmpty ? 'TV’de: ${r.activeTvMedia}' : 'Oynatılacak içeriği seçin',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500),
                ),
              ),
              if (r.tvConnected) const Text('HAZIR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.ok)),
            ]),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              btn(Icons.replay_10, '10 saniye geri sar', () => r.sendCommand('SEEK', -10)),
              const SizedBox(width: 16),
              btn(Icons.play_arrow, 'Oynat', () => r.sendCommand('PLAY'), primary: true),
              const SizedBox(width: 16),
              btn(Icons.pause, 'Duraklat', () => r.sendCommand('PAUSE')),
              const SizedBox(width: 16),
              btn(Icons.forward_10, '10 saniye ileri sar', () => r.sendCommand('SEEK', 10)),
            ]),
          ]),
        ),
      ),
    );
  }
}
