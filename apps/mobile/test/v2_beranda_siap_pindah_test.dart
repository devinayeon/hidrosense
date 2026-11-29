// Regresi sesi 19 (permintaan client 29 Nov 2026):
// (1) kartu "Siap pindah" hanya muncul saat ada semaian siap pindah;
// (2) mengetuknya membuka Tanam → Semaian dengan filter "Siap pindah" aktif.
//
// Bukti gagal di kode lama: kartu selalu tampil (tidak ada parameter
// `siapPindahCount`) dan ketukan tidak meneruskan status filter semaian.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_beranda_page.dart';

void main() {
  testWidgets('kartu "Siap pindah" tidak muncul saat count 0', (tester) async {
    tester.view.physicalSize = const Size(480, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: V2BerandaPage(siapPindahCount: 0)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Siap pindah'), findsNothing);
    // Kartu lain tetap tampil.
    expect(find.text('Lubang terisi'), findsOneWidget);
  });

  testWidgets('kartu "Siap pindah" tampil saat ada semaian siap pindah', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: V2BerandaPage(siapPindahCount: 2)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Siap pindah'), findsOneWidget);
  });

  testWidgets('ketukan membuka Tanam → Semaian dengan filter "Siap pindah"', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final segmen = <int>[];
    final status = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: V2BerandaPage(
          siapPindahCount: 1,
          tanamTabBuilder: (s, st, _) {
            segmen.add(s);
            status.add(st);
            return Center(child: Text('segmen:$s status:$st'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Belum berpindah tab: isi Tanam belum dibangun.
    expect(segmen, isEmpty);

    await tester.ensureVisible(find.text('Siap pindah'));
    await tester.tap(find.text('Siap pindah'));
    await tester.pumpAndSettle();

    expect(segmen.last, 0);
    expect(status.last, 1);
    expect(find.text('segmen:0 status:1'), findsOneWidget);
  });
}
