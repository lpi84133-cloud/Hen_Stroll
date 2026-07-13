import 'package:flutter_test/flutter_test.dart';

import 'package:henstrollgame/main.dart';

void main() {
  testWidgets('App builds', (WidgetTester tester) async {
    await tester.pumpWidget(const HenStrollApp());
    expect(find.byType(HenStrollApp), findsOneWidget);
  });
}
