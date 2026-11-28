// Regresi: baris Estimasi harus membuka batch/meja yang diketuk, bukan data
// contoh Meja A2. Dulu `_bukaEstimasi` selalu membuka `V2MejaDetailPage` dengan
// `designMejaA2`/`designMejaA3`, jadi baris apa pun menampilkan Meja A2 contoh.
//
// Bukti gagal di kode lama: `V2PanenTabView` belum punya `onTapEstimasi`, dan
// ketukan baris membuka halaman Detail meja contoh.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/data/models/transfer_record.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_panen_data.dart';
import 'package:hidrosense_mobile/views/v2/connected/v2_panen_connected.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_meja_detail_page.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_panen_list_page.dart';

import 'support/harvest_fixture.dart';

V2PanenEstimasi _estimasi({required bool siap}) => V2PanenEstimasi(
  meja: 'Meja B7',
  varietas: 'Butterhead',
  jumlahTanaman: 30,
  hariLagi: siap ? 0 : 20,
  transferId: '9',
  tableId: '7',
  transferDate: DateTime(2026, 11, 1),
);

Future<V2PanenEstimasi?> _ketuk(
  WidgetTester tester, {
  required bool siap,
}) async {
  V2PanenEstimasi? diketuk;
  tester.view.physicalSize = const Size(480, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: V2PanenTabView(
          estimasi: <V2PanenEstimasi>[_estimasi(siap: siap)],
          riwayat: const <V2PanenItem>[],
          onTapEstimasi: (item) => diketuk = item,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Meja B7'));
  await tester.pumpAndSettle();
  return diketuk;
}

void main() {
  testWidgets('ketuk baris estimasi belum siap tidak membuka Meja A2 contoh', (
    tester,
  ) async {
    final diketuk = await _ketuk(tester, siap: false);

    expect(diketuk?.transferId, '9');
    expect(
      find.byType(V2MejaDetailPage),
      findsNothing,
      reason: 'alur nyata tidak boleh memakai Detail meja contoh',
    );
  });

  testWidgets('ketuk baris estimasi siap panen ikut diteruskan ke alur nyata', (
    tester,
  ) async {
    final diketuk = await _ketuk(tester, siap: true);

    expect(diketuk?.transferId, '9');
  });

  test('estimasi dari batch membawa identitas meja backend', () {
    final transfer = TransferRecord.fromJson(harvestTransferJson(id: '9'));
    final estimasi = v2PanenEstimasiFromTransfer(transfer);

    expect(estimasi.transferId, '9');
    expect(
      estimasi.tableId,
      '1',
      reason: 'tableId dipakai membuka Detail meja batch yang benar',
    );
  });
}
