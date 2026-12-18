import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nekozeni/app.dart';
import 'package:nekozeni/data/services/local_storage_service.dart';
import 'package:nekozeni/ui/state/nekozeni_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('NekoZeni app renders Dashboard and navigates across tabs',
      (WidgetTester tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});

    final controller = NekoZeniController(
      storage: LocalStorageService(forceMemoryOrPrefs: true),
    );
    await controller.init();

    await tester.pumpWidget(NekoZeniApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('NEKO'), findsOneWidget);
    expect(find.text('ZENI'), findsOneWidget);
    expect(find.text('TOTAL SALDO AKTIF'), findsOneWidget);

    // Navigate to Riwayat tab
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Transaksi'), findsOneWidget);

    // Navigate to Statistik tab
    await tester.tap(find.text('Statistik'));
    await tester.pumpAndSettle();
    expect(find.text('Statistik & ML Insight'), findsOneWidget);

    // Navigate to Tagihan tab
    await tester.tap(find.text('Tagihan'));
    await tester.pumpAndSettle();
    expect(find.text('Tagihan Rutin & Menu'), findsOneWidget);

    // Open Quick Add Sheet via center FAB
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Catat Cepat'), findsOneWidget);
    expect(find.text('ML Aktif'), findsOneWidget);
  });
}
