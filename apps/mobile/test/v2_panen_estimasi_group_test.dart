// Regresi: daftar estimasi panen mengikuti pola riwayat rotasi obat —
// dikelompokkan per meja dan bisa diurutkan (permintaan client 29 Nov 2026).
//
// Bukti gagal di kode lama: belum ada `kelompokkanEstimasiPerMeja`/
// `urutkanEstimasi`, dan daftar estimasi tampil datar tanpa header meja.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_panen_data.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_detail_tanaman_page.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_panen_list_page.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_stock_item.dart';

const _a2 = V2PanenEstimasi(
  meja: 'Meja A2',
  varietas: 'Romaine',
  jumlahTanaman: 20,
  hariLagi: 5,
);

const _b7siap = V2PanenEstimasi(
  meja: 'Meja B7',
  varietas: 'Butterhead',
  jumlahTanaman: 10,
  hariLagi: 0,
);

const _b7lain = V2PanenEstimasi(
  meja: 'Meja B7',
  varietas: 'Zukini',
  jumlahTanaman: 12,
  hariLagi: 3,
);

Future<void> _pump(WidgetTester tester, List<V2PanenEstimasi> estimasi) async {
  tester.view.physicalSize = const Size(480, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: V2PanenTabView(
          estimasi: estimasi,
          riwayat: const <V2PanenItem>[],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('kelompokkanEstimasiPerMeja', () {
    test('mengelompokkan per meja dan menjaga urutan kemunculan', () {
      final hasil = kelompokkanEstimasiPerMeja([_b7siap, _a2, _b7lain]);

      expect(hasil.map((grup) => grup.meja), ['Meja B7', 'Meja A2']);
      expect(hasil.first.items, hasLength(2));
      expect(hasil.first.items.map((item) => item.varietas), [
        'Butterhead',
        'Zukini',
      ]);
    });
  });

  group('urutkanEstimasi', () {
    test('terdekatPanen: siap panen dulu lalu hari terdekat', () {
      final hasil = urutkanEstimasi([
        _a2,
        _b7lain,
        _b7siap,
      ], V2UrutEstimasi.terdekatPanen);

      expect(hasil.map((item) => item.kunci), [
        _b7siap.kunci,
        _b7lain.kunci,
        _a2.kunci,
      ]);
    });

    test('meja: nama meja A-Z, di dalam meja hari terdekat', () {
      final hasil = urutkanEstimasi([
        _b7lain,
        _a2,
        _b7siap,
      ], V2UrutEstimasi.meja);

      expect(hasil.map((item) => item.meja), ['Meja A2', 'Meja B7', 'Meja B7']);
      expect(hasil[1].kunci, _b7siap.kunci);
      expect(hasil[2].kunci, _b7lain.kunci);
    });
  });

  testWidgets('daftar estimasi tampil berkelompok per meja', (tester) async {
    await _pump(tester, <V2PanenEstimasi>[_b7siap, _a2]);

    expect(find.text('Meja B7'), findsOneWidget);
    expect(find.text('Meja A2'), findsOneWidget);
    // Header meja muncul sebelum barisnya.
    final header = tester.getTopLeft(find.text('Meja B7')).dy;
    final barisPertama = tester.getTopLeft(find.byType(V2StockItem).first).dy;
    expect(header, lessThan(barisPertama));
  });

  testWidgets('chip "Nama meja" mengurutkan kelompok A-Z', (tester) async {
    await _pump(tester, <V2PanenEstimasi>[_b7siap, _a2]);

    // Bawaan "Terdekat panen": B7 (siap) lebih dulu.
    expect(
      tester.getTopLeft(find.text('Meja B7')).dy,
      lessThan(tester.getTopLeft(find.text('Meja A2')).dy),
    );

    // Chip pengurut menggulir horizontal (tidak lagi turun baris), jadi geser
    // dulu "Nama meja" ke dalam layar sebelum ditekan.
    await tester.ensureVisible(find.text('Nama meja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nama meja'));
    await tester.pumpAndSettle();

    // Sesudah diurutkan per meja: A2 lebih dulu.
    expect(
      tester.getTopLeft(find.text('Meja A2')).dy,
      lessThan(tester.getTopLeft(find.text('Meja B7')).dy),
    );
  });

  testWidgets('galeri tanpa alur nyata membuka Detail tanaman contoh', (
    tester,
  ) async {
    await _pump(tester, <V2PanenEstimasi>[
      const V2PanenEstimasi(
        meja: 'Meja B1',
        varietas: 'Romaine',
        jumlahTanaman: 240,
        hariLagi: 0,
      ),
    ]);

    await tester.tap(find.byType(V2StockItem).first);
    await tester.pumpAndSettle();

    expect(find.byType(V2DetailTanamanPage), findsOneWidget);
    expect(find.text('Detail tanaman'), findsOneWidget);
  });
}
