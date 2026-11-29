// Regresi sesi 16: sheet pilihan (obat, bahan, panen, jenis barang) harus
// bisa digulir dengan tombol aksi tetap terlihat saat pilihannya banyak.
//
// Dulu isi sheet memakai `Column` tanpa batas tinggi, jadi daftar yang panjang
// meluber dan tombol "Pilih" terdorong keluar layar — obat tidak bisa dipilih.
//
// Bukti gagal di kode lama: membuka "Pilih obat" dengan 40 pilihan memunculkan
// galat luber (RenderFlex overflowed) dan tombol aksi berada di luar layar.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_inventaris_data.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_inventaris_form_page.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_bottom_sheet.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_button.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_option_row.dart';

const Size _layar = Size(390, 700);

void _siapkanLayar(WidgetTester tester) {
  tester.view.physicalSize = _layar;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('V2PilihSheet: daftar panjang digulir, aksi tetap terlihat', (
    tester,
  ) async {
    _siapkanLayar(tester);
    final dipilih = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: V2PilihSheet(
            title: 'Pilih obat',
            actions: V2Button(
              label: 'Pilih',
              onPressed: () => dipilih.add('aksi'),
            ),
            itemCount: 40,
            itemBuilder: (_, index) => V2OptionRow(
              label: 'Obat ${index.toString().padLeft(2, '0')}',
              onTap: () => dipilih.add('obat-$index'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull, reason: 'isi sheet tidak meluber');
    final tombol = find.widgetWithText(V2Button, 'Pilih');
    expect(tombol, findsOneWidget);
    final rect = tester.getRect(tombol);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(_layar.height));

    // Pilihan terjauh belum tampak; digulir dulu baru bisa diketuk.
    expect(find.text('Obat 39'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Obat 39'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Obat 39'));
    await tester.pumpAndSettle();
    expect(dipilih, contains('obat-39'));

    // Aksi masih bisa diketuk setelah menggulir.
    await tester.tap(tombol);
    expect(dipilih, contains('aksi'));
  });

  testWidgets('"Pilih obat" panjang bisa digulir dan tombol Pilih terlihat', (
    tester,
  ) async {
    _siapkanLayar(tester);
    final obat = [
      for (var index = 0; index < 40; index++)
        V2ObatPilihan(
          id: 'o$index',
          nama: 'Obat Uji ${index.toString().padLeft(2, '0')}',
        ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: V2InventarisFormPage(
          initialJenis: V2JenisBarang.obat,
          previewObatSheet: true,
          obatPilihan: obat,
          onSubmit: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(V2PilihSheet), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'isi sheet tidak meluber');

    final tombol = find.widgetWithText(V2Button, 'Pilih');
    expect(tombol, findsOneWidget);
    final rect = tester.getRect(tombol);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(
      rect.bottom,
      lessThanOrEqualTo(_layar.height),
      reason: 'tombol aksi harus berada di dalam layar',
    );

    await tester.scrollUntilVisible(
      find.text('Obat Uji 39'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Obat Uji 39'));
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();

    // Sheet tertutup dan pilihan terpakai di kolom Obat.
    expect(find.byType(V2PilihSheet), findsNothing);
    expect(find.text('Obat Uji 39'), findsOneWidget);
  });
}
