// Regresi sesi 20 (permintaan client 29 Nov 2026): kartu "Siklus berjalan" di
// Beranda harus membuka Detail meja meja terpilih, bukan halaman contoh
// "Detail siklus" (frame 2.7) lagi.
//
// Bukti gagal di kode lama: `V2BerandaPage` belum punya `onOpenHeroTable`, jadi
// uji ini tidak bisa dikompilasi dan ketukan hero selalu ke frame 2.7.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_beranda_hero.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_beranda_page.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_cycle_detail_page.dart';

Future<void> _pump(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(480, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: page));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ketukan kartu hero memanggil onOpenHeroTable (Detail meja)', (
    tester,
  ) async {
    var dibuka = 0;
    await _pump(tester, V2BerandaPage(onOpenHeroTable: () => dibuka++));

    await tester.tap(find.byType(V2BerandaHero));
    await tester.pumpAndSettle();

    expect(dibuka, 1);
    expect(
      find.byType(V2CycleDetailPage),
      findsNothing,
      reason: 'kartu hero tidak boleh lagi membuka halaman contoh 2.7',
    );
  });

  testWidgets('tanpa meja aktif di Beranda tersambung: hero membuka Meja', (
    tester,
  ) async {
    final segmen = <int>[];
    await _pump(
      tester,
      V2BerandaPage(
        tanamTabBuilder: (s, _, _) {
          segmen.add(s);
          return Center(child: Text('segmen:$s'));
        },
      ),
    );

    await tester.tap(find.byType(V2BerandaHero));
    await tester.pumpAndSettle();

    expect(segmen.last, 1, reason: 'tanpa id meja, buka daftar meja');
    expect(find.text('segmen:1'), findsOneWidget);
  });

  testWidgets('galeri tanpa tab tersambung tetap membuka halaman contoh 2.7', (
    tester,
  ) async {
    await _pump(tester, const V2BerandaPage());

    await tester.tap(find.byType(V2BerandaHero));
    await tester.pumpAndSettle();

    expect(find.byType(V2CycleDetailPage), findsOneWidget);
  });
}
