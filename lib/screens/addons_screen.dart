import 'package:flutter/material.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AddonsScreen extends StatefulWidget {
  const AddonsScreen({super.key});
  @override
  State<AddonsScreen> createState() => _AddonsScreenState();
}

class _AddonsScreenState extends State<AddonsScreen> {
  final _api = ApiService.instance;
  final _ctrl = TextEditingController();
  List<Addon> addons = [];
  bool loading = true, installing = false;
  String removingId = '', error = '';
  Map<String, dynamic>? installResult;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => loading = true);
    try {
      final list = await _api.getAddons();
      if (mounted) setState(() {
        addons = list;
        error = '';
      });
    } catch (e) {
      if (mounted) setState(() => error = ApiService.errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _install() async {
    final url = _ctrl.text.trim();
    if (url.isEmpty) return;
    setState(() {
      installing = true;
      error = '';
      installResult = null;
    });
    try {
      final res = await _api.installAddon(url);
      final addon = res['addon'] is Map ? Map<String, dynamic>.from(res['addon']) : <String, dynamic>{};
      final ver = res['verification'] is Map ? Map<String, dynamic>.from(res['verification']) : <String, dynamic>{};
      if (mounted) setState(() => installResult = {'name': addon['name'], ...ver});
      _ctrl.clear();
      await _fetch();
    } catch (e) {
      if (mounted) setState(() => error = ApiService.errorText(e));
    } finally {
      if (mounted) setState(() => installing = false);
    }
  }

  Future<void> _remove(Addon a) async {
    if (!await confirmDialog(context, '"${a.name}" eklentisini kaldırmak istiyor musunuz?')) return;
    setState(() {
      removingId = a.id;
      error = '';
    });
    try {
      await _api.removeAddon(a.id);
      if (mounted) setState(() => addons = addons.where((x) => x.id != a.id).toList());
    } catch (e) {
      if (mounted) setState(() => error = ApiService.errorText(e));
    } finally {
      if (mounted) setState(() => removingId = '');
    }
  }

  Color _resultColor(String? s) {
    if (s == 'ok') return const Color(0xFFA7F3D0);
    if (s == 'partial' || s == 'no_results' || s == 'unsupported') return const Color(0xFFFDE68A);
    return const Color(0xFFFECACA);
  }

  @override
  Widget build(BuildContext context) {
    final r = installResult;
    final rColor = _resultColor(r?['status']?.toString());
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Eklenti eklenirken desteklediği içerik ve yayın işlevleri otomatik kontrol edilir.',
          style: TextStyle(fontSize: 12, color: AppColors.muted)),
      const SizedBox(height: 16),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.add, size: 16, color: AppColors.accent),
            SizedBox(width: 8),
            Text('Manifest URL ile Eklenti Kur', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              hintText: 'stremio://.../manifest.json veya https://...',
              hintStyle: const TextStyle(color: AppColors.muted, fontSize: 12),
              prefixIcon: const Icon(Icons.link, size: 18, color: AppColors.muted),
              filled: true,
              fillColor: AppColors.bg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: installing || _ctrl.text.trim().isEmpty ? null : _install,
              style: FilledButton.styleFrom(backgroundColor: AppColors.accent, padding: const EdgeInsets.symmetric(vertical: 14)),
              child: Text(installing ? 'Kuruluyor...' : 'Eklentiyi Kur'),
            ),
          ),
          if (error.isNotEmpty) ...[const SizedBox(height: 12), ErrorBox(error)],
          if (r != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: rColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: rColor.withValues(alpha: 0.3)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${r['name']} eklendi: ${r['message'] ?? ''}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: rColor)),
                for (final c in asMaps(r['checks']))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('${c['name']}: ${c['message']}', style: TextStyle(fontSize: 12, color: rColor.withValues(alpha: 0.8))),
                  ),
              ]),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 20),
      Text('Kurulu Eklentileriniz (${addons.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      const SizedBox(height: 12),
      if (loading)
        const Text('Eklentiler yükleniyor...', style: TextStyle(color: AppColors.muted, fontSize: 13))
      else if (addons.isEmpty)
        const Panel(child: Center(child: Padding(padding: EdgeInsets.all(16), child: Text('Henüz hiç eklenti kurulu değil.', style: TextStyle(color: AppColors.muted, fontSize: 13)))))
      else
        for (final a in addons)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 2),
                      Text(a.version.isEmpty ? '1.0.0' : a.version, style: const TextStyle(fontSize: 10, color: AppColors.muted, fontFamily: 'monospace')),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(99)),
                    child: const Text('Kurulu', style: TextStyle(fontSize: 10, color: AppColors.muted)),
                  ),
                ]),
                const SizedBox(height: 10),
                Text(a.description.isEmpty ? 'Açıklama bulunmuyor.' : a.description,
                    maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final res in a.resources)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(6)),
                      child: Text(res.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                ]),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: removingId == a.id ? null : () => _remove(a),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: Text(removingId == a.id ? 'Kaldırılıyor...' : 'Eklentiyi kaldır'),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: BorderSide(color: Colors.red.withValues(alpha: 0.3))),
                ),
              ]),
            ),
          ),
    ]);
  }
}
