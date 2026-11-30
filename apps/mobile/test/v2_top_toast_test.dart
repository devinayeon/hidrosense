// Permintaan client 29 Nov 2026: pesan sesudah proses dikonfirmasi harus muncul
// sebagai toast melayang di ATAS layar (lebih besar, hilang otomatis), bukan
// kotak SnackBar di dasar layar.
//
// Bukti gagal di kode lama: tidak ada widget ber-kunci `v2-top-toast`, dan
// umpan balik proses muncul sebagai `SnackBar`.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/views/v2/theme/v2_tokens.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_top_toast.dart';

Future<void> _pumpHost(
  WidgetTester tester,
  void Function(BuildContext context) onPressed,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => onPressed(context),
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('toast atas tampil melayang di atas, bukan SnackBar', (
    tester,
  ) async {
    await _pumpHost(
      tester,
      (context) => showV2TopToast(context, 'Barang ditambahkan.'),
    );
    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byKey(V2TopToast.toastKey), findsOneWidget);
    expect(find.text('Barang ditambahkan.'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    // Dipaku di bagian atas layar, bukan di dasar seperti SnackBar.
    final rect = tester.getRect(find.byKey(V2TopToast.toastKey));
    expect(rect.top, lessThan(120));
  });

  testWidgets('toast galat memakai kartu yang sama', (tester) async {
    await _pumpHost(
      tester,
      (context) => showV2ErrorToast(context, 'Arsip gagal diproses.'),
    );
    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byKey(V2TopToast.toastKey), findsOneWidget);
    expect(find.text('Arsip gagal diproses.'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('pesan baru menggantikan toast lama', (tester) async {
    late BuildContext host;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              host = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    showV2TopToast(host, 'pesan pertama');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('pesan pertama'), findsOneWidget);

    showV2TopToast(host, 'pesan kedua');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('pesan kedua'), findsOneWidget);
    expect(find.text('pesan pertama'), findsNothing);
    expect(find.byKey(V2TopToast.toastKey), findsOneWidget);
  });

  testWidgets('toast atas hilang otomatis', (tester) async {
    await _pumpHost(
      tester,
      (context) => showV2TopToast(context, 'Semaian ditambahkan.'),
    );
    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(V2TopToast.toastKey), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byKey(V2TopToast.toastKey), findsNothing);
  });

  testWidgets('dismissV2TopToast menutup toast yang sedang tampil', (
    tester,
  ) async {
    await _pumpHost(
      tester,
      (context) => showV2TopToast(context, 'Panen dicatat.'),
    );
    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(V2TopToast.toastKey), findsOneWidget);

    dismissV2TopToast();
    await tester.pumpAndSettle();
    expect(find.byKey(V2TopToast.toastKey), findsNothing);
  });

  // Permintaan client 30 Nov 2026: latar toast sukses memakai hijau yang lebih
  // muda, dan teksnya tidak boleh bergaris bawah. Toast hidup di root Overlay
  // (di luar Material), jadi tanpa `decoration: TextDecoration.none` teks
  // mewarisi garis bawah kuning bawaan WidgetsApp.
  testWidgets('toast sukses: latar hijau muda, teks tanpa garis bawah', (
    tester,
  ) async {
    await _pumpHost(
      tester,
      (context) => showV2TopToast(context, 'Barang ditambahkan.'),
    );
    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final container = tester.widget<Container>(find.byKey(V2TopToast.toastKey));
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, V2Colors.green100);
    expect(decoration.color, isNot(V2Colors.green700));

    // Yang benar-benar digambar, bukan sekadar properti widget.
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text('Barang ditambahkan.'),
    );
    expect(paragraph.text.style?.decoration, TextDecoration.none);
    // Teks tetap hijau tua agar kontras dengan latar muda.
    expect(paragraph.text.style?.color, V2Colors.green700);
  });

  testWidgets('toast galat dan info tetap teks terang di latar pekat', (
    tester,
  ) async {
    Future<void> periksa(
      void Function(BuildContext context) tampilkan,
      String pesan,
      Color latar,
    ) async {
      await _pumpHost(tester, tampilkan);
      await tester.tap(find.text('buka'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final container = tester.widget<Container>(
        find.byKey(V2TopToast.toastKey),
      );
      expect((container.decoration! as BoxDecoration).color, latar);
      final paragraph = tester.renderObject<RenderParagraph>(find.text(pesan));
      expect(paragraph.text.style?.color, V2Colors.white);
      expect(paragraph.text.style?.decoration, TextDecoration.none);

      dismissV2TopToast();
      await tester.pumpAndSettle();
    }

    await periksa(
      (context) => showV2ErrorToast(context, 'Arsip gagal diproses.'),
      'Arsip gagal diproses.',
      V2Colors.red700,
    );
    await periksa(
      (context) => showV2InfoToast(context, 'Memakai desa terdekat.'),
      'Memakai desa terdekat.',
      V2Colors.ink,
    );
  });
}
