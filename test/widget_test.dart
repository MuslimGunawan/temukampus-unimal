import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:temu_kampus/main.dart';

void main() {
  testWidgets('TemuKampusApp smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TemuKampusApp());
    // Splash screen tampil pertama kali
    expect(find.text('TemuKampus'), findsOneWidget);
    // Tunggu animasi intro selesai lalu masuk ke halaman Login/Daftar
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Selamat Datang!'), findsOneWidget);
  });
}
