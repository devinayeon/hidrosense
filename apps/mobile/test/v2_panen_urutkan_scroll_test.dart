// Regresi sesi 19 (permintaan client 29 Nov 2026): chip pengurut di segmen
// Panen dulu memakai `Wrap` sehingga turun ke baris kedua saat layar sempit.
// Sekarang label "Urutkan" tetap satu baris dengan chip, dan chip menggulir
// horizontal.
//
// Bukti gagal di kode lama: pada lebar 300, `Wrap` memindahkan chip "Nama meja"
// ke baris kedua (dy berbeda) dan chip tidak berada di dalam penggulung
// horizontal.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_panen_data.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_panen_list_page.dart';

const _estimasi = <V2PanenEstimasi>[
  V2PanenEstimasi(
    meja: 'Meja A2',
    varietas: 'Romaine',
    jumlahTanaman: 20,
    hariLagi: 5,
  ),
];

void main() {
  testWidgets('chip urutkan tidak turun baris dan menggulir horizontal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(300, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: V2PanenTabView(estimasi: _estimasi, riwayat: <V2PanenItem>[]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final label = find.text('Urutkan');
    final chipTerdekat = find.text('Terdekat panen');
    final chipMeja = find.text('Nama meja');
    expect(label, findsOneWidget);
    expect(chipTerdekat, findsOneWidget);
    expect(chipMeja, findsOneWidget);

    // Semua tetap satu baris (dy sama) walau layar sempit.
    final dy = tester.getTopLeft(label).dy;
    expect(tester.getTopLeft(chipTerdekat).dy, dy);
    expect(tester.getTopLeft(chipMeja).dy, dy);

    // Chip tidak lagi di dalam `Wrap`, tapi di penggulung horizontal.
    expect(
      find.ancestor(of: chipMeja, matching: find.byType(Wrap)),
      findsNothing,
    );
    expect(
      find.ancestor(
        of: chipMeja,
        matching: find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal,
        ),
      ),
      findsWidgets,
    );
  });
}
