import 'package:flutter_test/flutter_test.dart';
import 'package:projectpam/app.dart';

void main() {
  testWidgets('NusaMartApp dapat ditampilkan', (WidgetTester tester) async {
    await tester.pumpWidget(const NusaMartApp());

    expect(find.byType(NusaMartApp), findsOneWidget);
  });
}
