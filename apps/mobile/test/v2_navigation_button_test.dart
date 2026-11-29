// Regresi sesi 18: tombol/baris navigasi menampilkan loading selama aksinya
// berjalan supaya perpindahan yang lambat (preload profil, kategori, model)
// tidak terlihat seperti tombol mati.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_button.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_navigation_button.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('V2NavigationButton menampilkan loading selama handler async', (
    tester,
  ) async {
    final selesai = Completer<void>();
    var taps = 0;
    await tester.pumpWidget(
      _host(
        V2NavigationButton(
          label: 'Tambah meja',
          onPressed: () {
            taps++;
            return selesai.future;
          },
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('Tambah meja'));
    await tester.pump();
    expect(taps, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Selama loading tombol tidak bisa ditekan lagi.
    await tester.tap(find.text('Tambah meja'), warnIfMissed: false);
    await tester.pump();
    expect(taps, 1);

    selesai.complete();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('V2NavigationButton menerima handler sinkron', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(V2NavigationButton(label: 'Foto tanaman', onPressed: () => taps++)),
    );
    await tester.tap(find.text('Foto tanaman'));
    await tester.pump();
    expect(taps, 1);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('V2NavigationButton tanpa handler tampil nonaktif', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const V2NavigationButton(label: 'Tambah barang')),
    );
    final button = tester.widget<V2Button>(find.byType(V2Button));
    expect(button.onPressed, isNull);
    expect(button.state, V2ButtonState.normal);
  });

  testWidgets('V2NavigationListItem menampilkan spinner selama aksi async', (
    tester,
  ) async {
    final selesai = Completer<void>();
    await tester.pumpWidget(
      _host(
        V2NavigationListItem(
          title: 'Akun saya',
          subtitle: 'Lihat & ubah profil',
          onTap: () => selesai.future,
        ),
      ),
    );
    expect(find.text('Akun saya'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.text('Akun saya'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    selesai.complete();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
