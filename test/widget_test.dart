// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
import 'package:flutter_test/flutter_test.dart';
import 'package:torrent_streamer_mobile/main.dart';

void main() {
  testWidgets('uygulama açılır', (tester) async {
    await tester.pumpWidget(const StreamerApp());
    expect(find.byType(StreamerApp), findsOneWidget);
  });
}
