import 'package:flutter/material.dart';
import '../widgets/common.dart';

/// Sidebar'da 'history' sekmesi vardı ama History.jsx yüklenmedi; yer tutucu.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const EmptyBox(icon: Icons.history, title: 'Geçmiş', subtitle: 'History.jsx gönderilince buraya taşınacak.');
}
