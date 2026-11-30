import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/data/services/api_client.dart';
import 'package:hidrosense_mobile/models/weather_location.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_cuaca_lokasi_sheet.dart';

void main() {
  const provinces = [WeatherRegion(id: '35', name: 'Jawa Timur')];

  Future<void> triggerLocate(
    WidgetTester tester,
    ApiException error,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: V2CuacaLokasiSheet(
            current: WeatherLocation.partner,
            loadRegions: (_, _) async => provinces,
            locateDevice: () async => throw error,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Gunakan lokasi saya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gunakan lokasi saya'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    '404 NOT_FOUND tidak disalahartikan sebagai lokasi tidak dikenali',
    (tester) async {
      await triggerLocate(
        tester,
        const ApiException(404, 'NOT_FOUND', 'Endpoint tidak ditemukan.'),
      );
      expect(find.textContaining('tidak dikenali'), findsNothing);
      expect(find.textContaining('belum bisa dicari'), findsOneWidget);
    },
  );

  testWidgets(
    '404 LOCATION_NOT_FOUND tetap menampilkan pesan lokasi tidak dikenali',
    (tester) async {
      await triggerLocate(
        tester,
        const ApiException(
          404,
          'LOCATION_NOT_FOUND',
          'Lokasi tidak dikenali.',
        ),
      );
      expect(find.textContaining('Lokasi Anda tidak dikenali'), findsOneWidget);
    },
  );
}
