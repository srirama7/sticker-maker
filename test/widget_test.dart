import 'package:flutter_test/flutter_test.dart';
import 'package:gif_to_sticker/app.dart';

void main() {
  testWidgets('App builds without errors', (WidgetTester tester) async {
    await tester.pumpWidget(const StickerMakerApp());
    expect(find.text('Sticker Maker'), findsOneWidget);
  });
}
