// Regresi sesi 19 (permintaan client 29 Nov 2026): kartu "Siklus berjalan" di
// Beranda dulu menampilkan "X hari lagi" dari HSS semaian dan cincin HSS.
// Sekarang: subjudul `terisi/lubang` meja paling full, cincin HST tanaman
// paling lama di meja itu, total 45 (umur panen).
//
// Bukti gagal di kode lama: belum ada `v2PilihMejaHero`/`v2HstTerlamaDari`,
// hero memakai HSS dan "hari lagi", serta cincin satuan HSS total 60.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/data/models/table_record.dart';
import 'package:hidrosense_mobile/data/models/transfer_record.dart';
import 'package:hidrosense_mobile/viewmodels/v2_beranda_viewmodel.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_beranda_hero.dart';

TableRecord _meja(String id, String code, int lubang, int terisi) =>
    TableRecord(
      id: id,
      code: code,
      holeCount: lubang,
      status: terisi >= lubang ? 'penuh' : 'tersedia',
      activePlants: terisi,
      availableCapacity: lubang - terisi,
    );

TransferRecord _pindah(
  String id,
  String tableId,
  String tanggal, {
  int aktif = 10,
}) => TransferRecord(
  id: id,
  tableId: tableId,
  sowingId: '1',
  transferDate: tanggal,
  plantCount: aktif,
  activePlants: aktif,
);

void main() {
  group('v2PilihMejaHero', () {
    test('memilih rasio terisi/lubang tertinggi', () {
      final terpilih = v2PilihMejaHero([
        _meja('1', 'A', 100, 20), // 0.2
        _meja('2', 'B', 100, 90), // 0.9
        _meja('3', 'C', 100, 50), // 0.5
      ]);
      expect(terpilih?.code, 'B');
    });

    test('seri rasio diputus id meja terkecil secara angka', () {
      // Keduanya penuh; id "9" lebih dulu dari "10" (angka, bukan teks).
      final terpilih = v2PilihMejaHero([
        _meja('10', 'J', 50, 50),
        _meja('9', 'I', 50, 50),
      ]);
      expect(terpilih?.id, '9');
    });

    test('kosong menghasilkan null', () {
      expect(v2PilihMejaHero(const <TableRecord>[]), isNull);
    });
  });

  group('v2HstTerlamaDari', () {
    test('mengambil HST terpanjang dari batch aktif di meja itu saja', () {
      final transfers = [
        _pindah('1', '5', '2026-11-01'), // 28 hari
        _pindah('2', '5', '2026-10-20'), // 40 hari
        _pindah('3', '5', '2026-09-01', aktif: 0), // nonaktif, diabaikan
        _pindah('4', '6', '2026-01-01'), // meja lain, diabaikan
      ];
      expect(
        v2HstTerlamaDari(transfers, '5', hariIni: DateTime(2026, 11, 29)),
        40,
      );
    });

    test('tanpa batch aktif menghasilkan 0', () {
      expect(
        v2HstTerlamaDari(
          [_pindah('1', '5', '2026-11-01', aktif: 0)],
          '5',
          hariIni: DateTime(2026, 11, 29),
        ),
        0,
      );
    });
  });

  testWidgets('kartu hero menampilkan data terisi/lubang dan cincin HST', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: V2BerandaHero(
            title: 'Meja A2',
            subtitle: '0/250',
            value: 12,
            total: v2BerandaUmurPanenHst,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Meja A2'), findsOneWidget);
    expect(find.text('0/250'), findsOneWidget);
    // Cincin memakai satuan HST, bukan HSS.
    expect(find.text('HST'), findsOneWidget);
    expect(find.text('HSS'), findsNothing);
    expect(find.text('12'), findsOneWidget);
  });
}
