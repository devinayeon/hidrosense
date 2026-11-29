// Regresi sesi 18: form "Ubah semaian" tidak lagi menampilkan isian status.
// Pengguna tidak boleh mengubah status semaian sendiri, jadi menyimpan form
// hanya boleh mengubah jumlah benih dan keterangan.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_semaian_data.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_semaian_edit_page.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_button.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_text_field.dart';

void main() {
  testWidgets(
    'Ubah semaian: tidak ada isian status, simpan hanya jumlah dan keterangan',
    (tester) async {
      V2SemaianItem? hasil;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    hasil = await Navigator.of(context).push<V2SemaianItem>(
                      MaterialPageRoute(
                        builder: (_) =>
                            V2SemaianEditPage(item: designSemaianButterhead),
                      ),
                    );
                  },
                  child: const Text('buka'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah semaian'), findsOneWidget);
      expect(find.text('Status'), findsNothing);
      expect(find.text('Pilih status'), findsNothing);
      expect(
        find.text('Tanggal, bahan, dan status tidak bisa diubah.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(V2TextField).at(0), '175');
      await tester.enterText(find.byType(V2TextField).at(1), 'catatan baru');
      await tester.tap(find.widgetWithText(V2Button, 'Simpan'));
      await tester.pumpAndSettle();

      expect(hasil, isNotNull);
      expect(hasil!.jumlahBenih, 175);
      expect(hasil!.keterangan, 'catatan baru');
      // Status tetap seperti semula (tidak ikut terkirim/berubah).
      expect(hasil!.selesai, designSemaianButterhead.selesai);
    },
  );
}
