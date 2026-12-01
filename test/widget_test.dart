import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/main.dart';

void main() {
  testWidgets('Blok bazlı arayüz açılır ve blok/kat geçişi çalışır',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FacultyNavigatorApp());
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();

    // Üst blok seçici ve engelsiz modu doğrula
    expect(find.text('D Blok'), findsOneWidget);
    expect(find.text('C Blok'), findsOneWidget);
    expect(find.text('B Blok'), findsOneWidget);
    expect(find.text('A Blok'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Engelsiz'), findsOneWidget);
    expect(find.text('Bilgisayar Mühendisliği'), findsOneWidget);

    // Galeri sekmesine geçildiğinde İdari Birimler / Ana Giriş bağlamı görünür
    await tester.tap(find.text('Galeri'));
    await tester.pump();
    expect(find.text('Ana Giriş, Dekanlık ve İdari Birimler'), findsOneWidget);
  });
}
