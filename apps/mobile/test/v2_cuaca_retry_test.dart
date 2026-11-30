import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/models/weather_model.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_cuaca_page.dart';

WeatherData _weather({bool stale = false}) => WeatherData(
  lokasi: 'Sabrang',
  kota: 'Sabrang, Ambulu, Jember',
  sumber: 'Sumber: BMKG',
  suhu: 30,
  statusSuhu: 'Hangat',
  kelembapan: 70,
  statusKelembapan: 'Normal',
  curahHujan: '0 mm',
  estimasiHujan: 'Cerah',
  kecepatanAngin: 5,
  arahAngin: 'Dari arah Utara',
  prakiraanHarian: const [],
  lastUpdated: 'Hari Ini • 29 Nov 2026',
  stale: stale,
);

class _RetryHarness extends StatefulWidget {
  const _RetryHarness();

  @override
  State<_RetryHarness> createState() => _RetryHarnessState();
}

class _RetryHarnessState extends State<_RetryHarness> {
  var _failed = true;

  @override
  Widget build(BuildContext context) {
    return V2CuacaPage(
      data: _failed ? null : _weather(),
      bmkgGagal: _failed,
      onRetry: () async => setState(() => _failed = false),
    );
  }
}

void main() {
  testWidgets('retry yang gagal tetap menampilkan galat BMKG', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: V2CuacaPage(
          bmkgGagal: true,
          onRetry: () async {
            // Meniru fetch yang selesai tanpa data: parent tetap mengirim
            // bmkgGagal=true pada rebuild berikutnya.
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cuaca BMKG tidak tersedia'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Cuaca BMKG tidak tersedia'), findsOneWidget);
    expect(find.text('29°C'), findsNothing);
  });

  testWidgets('retry yang berhasil menampilkan data baru', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _RetryHarness()));
    await tester.pumpAndSettle();

    expect(find.text('Cuaca BMKG tidak tersedia'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Cuaca BMKG tidak tersedia'), findsNothing);
    expect(find.text('30°C'), findsOneWidget);
  });

  testWidgets('data stale menampilkan peringatan dan waktu cache', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: V2CuacaPage(data: _weather(stale: true))),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Data prakiraan terakhir'), findsOneWidget);
    expect(find.textContaining('Data terakhir'), findsOneWidget);
  });
}
