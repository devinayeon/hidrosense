// Regresi sesi 17: fitur sinkron disembunyikan sementara (permintaan client
// 29 Nov 2026). Pintu masuknya hilang dari UI: baris menu "Sinkron" di tab
// Lainnya/Profil dan banner offline/menunggu sinkron di Beranda.
//
// Kode halaman sinkron tetap ada dan tetap dipakai langsung oleh ujinya sendiri.
//
// Bukti gagal di kode lama: `V2AkunTabView` menampilkan `V2ListItem` "Sinkron"
// untuk petani maupun pegawai, dan `V2BerandaPage` (keadaan offline)
// menampilkan banner "Offline. 3 data menunggu sinkron.".
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_akun_tab_page.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_beranda_page.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(420, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tab Lainnya (petani) tidak lagi punya baris Sinkron', (
    tester,
  ) async {
    await _pump(tester, const V2AkunTabView(role: V2BerandaRole.petani));

    expect(find.text('Sinkron'), findsNothing);
    // Menu lain tetap utuh.
    expect(find.text('Penjualan'), findsOneWidget);
  });

  testWidgets('tab Profil (pegawai) tidak lagi punya baris Sinkron', (
    tester,
  ) async {
    await _pump(tester, const V2AkunTabView(role: V2BerandaRole.pegawai));

    expect(find.text('Sinkron'), findsNothing);
    expect(find.text('Akun saya'), findsOneWidget);
  });

  testWidgets('Beranda offline tidak lagi menampilkan banner sinkron', (
    tester,
  ) async {
    await _pump(tester, const V2BerandaPage.offline());

    expect(find.textContaining('menunggu sinkron'), findsNothing);
    expect(find.textContaining('Offline'), findsNothing);
  });
}
