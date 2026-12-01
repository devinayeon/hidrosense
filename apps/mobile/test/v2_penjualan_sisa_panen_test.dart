// Regresi: sisa panen di form "Catat penjualan" harus ikut turun setelah
// penjualan dicatat, sama seperti angka di menu Panen.
//
// Kode lama membekukan daftar panen saat layar Penjualan dimuat, jadi setelah
// mencatat penjualan dan membuka form lagi, sheet "Pilih panen" masih
// menampilkan sisa sebelum penjualan itu walau server sudah memotongnya.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/viewmodels/penjualan_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/v2_penjualan_store.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_penjualan_list_page.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_option_row.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_select_field.dart';
import 'package:http/http.dart' as http;

import 'support/harvest_fixture.dart';
import 'support/sales_fixture.dart';

/// Layar Penjualan dengan store nyata di atas repositori palsu; satu panen
/// dengan berat layak 100 kg (label "Panen 20 Sep, sisa 100 kg").
({V2PenjualanApiStore store, FakeSalesRepository sales}) _setup() {
  final api = salesApi((_) async => http.Response('{}', 500));
  final sales = FakeSalesRepository(api);
  final harvests = FakeHarvestRepository(api)..records = [saleHarvest()];
  final viewModel = PenjualanViewModel(
    sales,
    harvests,
    autoLoad: false,
    userId: '1',
  );
  addTearDown(viewModel.dispose);
  addTearDown(api.close);
  return (
    store: V2PenjualanApiStore(viewModel, loadRetryDelay: Duration.zero),
    sales: sales,
  );
}

Future<void> _bukaForm(WidgetTester tester) async {
  await tester.tap(find.text('Catat penjualan'));
  await tester.pumpAndSettle();
}

Future<void> _bukaSheetPanen(WidgetTester tester) async {
  await tester.tap(find.byType(V2SelectField).at(1));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sisa panen di form turun setelah penjualan dicatat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final setup = _setup();
    await tester.pumpWidget(
      MaterialApp(home: V2PenjualanListPage(store: setup.store)),
    );
    await tester.pumpAndSettle();

    // Catat penjualan 10 kg dari panen 20 Sep.
    await _bukaForm(tester);
    await tester.enterText(find.byType(TextField).at(0), 'Warung Sari');
    await tester.enterText(find.byType(TextField).at(1), '10');
    await tester.enterText(find.byType(TextField).at(2), '5.000');
    await _bukaSheetPanen(tester);
    expect(
      find.widgetWithText(V2OptionRow, 'Panen 20 Sep, sisa 100 kg'),
      findsOneWidget,
      reason: 'sisa awal sebelum ada penjualan',
    );
    await tester.tap(find.byType(V2OptionRow).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catat'));
    await tester.pumpAndSettle();

    expect(setup.sales.drafts, hasLength(1));

    // Buka form lagi: sisa harus sudah terpotong 10 kg.
    await _bukaForm(tester);
    await _bukaSheetPanen(tester);
    expect(
      find.widgetWithText(V2OptionRow, 'Panen 20 Sep, sisa 90 kg'),
      findsOneWidget,
      reason: 'sisa panen harus mengikuti penjualan yang baru dicatat',
    );
    expect(
      find.widgetWithText(V2OptionRow, 'Panen 20 Sep, sisa 100 kg'),
      findsNothing,
    );
  });
}
