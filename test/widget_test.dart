import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:flutter_application_2/main.dart';

void main() {
  testWidgets('Ana Giriş sekmesi, sade normal mod ve Engelsiz/Sesli adım modu çalışır',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FacultyNavigatorApp());
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();

    // Galeri yerine Ana Giriş sekmesi görünür
    expect(find.text('D Blok'), findsOneWidget);
    expect(find.text('C Blok'), findsOneWidget);
    expect(find.text('B Blok'), findsOneWidget);
    expect(find.text('A Blok'), findsOneWidget);
    expect(find.text('Ana Giriş'), findsOneWidget);
    expect(find.text('Galeri'), findsNothing);

    // Ana Giriş sekmesine geç
    await tester.tap(find.text('Ana Giriş'));
    await tester.pump();
    expect(find.text('Ana Giriş, Dekanlık ve İdari Birimler'), findsOneWidget);

    // Başlangıç: Fakülte Ana Girişi (-1. Kat), Hedef: D-111 Amfi
    await tester.tap(find.text('Neredesiniz'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Fakülte Ana');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fakülte Ana Girişi (-1. Kat)').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nereye gitmek istiyorsunuz'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'D-111');
    await tester.pumpAndSettle();
    await tester.tap(find.text('D-111 Amfi').first);
    await tester.pumpAndSettle();

    // Normal modda adım adım kart gizli, yalnızca çizgi + özet + çizgi sonu geçiş butonu var
    expect(find.textContaining('Adım 1/'), findsNothing);
    expect(find.text('Sesli tarif'), findsOneWidget);
    // Çizgi sonundaki "D Blok" geçiş butonu harita üzerinde görünür (üst sekme + harita butonu = 2)
    expect(find.text('D Blok'), findsNWidgets(2));

    // Engelsiz modu açıldığında adım adım kart devreye girer
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    expect(find.textContaining('Adım 1/'), findsOneWidget);
  });
}
