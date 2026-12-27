import 'package:flutter_test/flutter_test.dart';
import 'package:projectpam/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('NusaMartApp dapat ditampilkan', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const NusaMartApp());

    expect(find.byType(NusaMartApp), findsOneWidget);

    // Lewati timer splash + cek sesi; tanpa sesi tersimpan aplikasi
    // diarahkan ke halaman login (F01).
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(find.text('Masuk ke NusaMart'), findsWidgets);
  });
}
