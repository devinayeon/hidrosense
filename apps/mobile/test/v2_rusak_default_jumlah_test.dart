// Regresi: form "Catat rusak" untuk kerusakan baru harus mulai dari jumlah 1,
// bukan 2. Kode lama mengisi 2 sehingga petani harus menekan minus dulu.
//
// Bukti gagal di kode lama: `_jumlah` memakai `widget.kerusakan?.jumlah ?? 2`,
// jadi tes bawaan 1 gagal (V2QtyField bernilai 2).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_meja_data.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_tanaman_rusak_page.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_stepper.dart';

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(480, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('catat rusak baru mulai dari jumlah 1', (tester) async {
    await _pump(
      tester,
      V2CatatRusakPage(
        meja: designMejaA2,
        clock: () => DateTime.utc(2026, 11, 23, 4),
      ),
    );

    final field = tester.widget<V2QtyField>(find.byType(V2QtyField));
    expect(
      field.value,
      1,
      reason: 'bawaan jumlah kerusakan baru harus 1, bukan 2',
    );
  });

  testWidgets('ubah kerusakan tetap memakai jumlah catatan', (tester) async {
    await _pump(tester, V2CatatRusakPage.ubah());

    final field = tester.widget<V2QtyField>(find.byType(V2QtyField));
    expect(field.value, designKerusakanPenyakit.jumlah);
  });
}
