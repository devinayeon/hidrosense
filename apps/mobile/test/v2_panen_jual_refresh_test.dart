// Regresi: sisa berat di Detail panen harus mengikuti penjualan yang dicatat.
//
// Dua jalur diuji:
// 1. Catat penjualan dari halaman Detail panen itu sendiri memakai provider
//    penjualan + store sungguhan (autoDispose), seperti di HP.
// 2. Angka terjual tetap benar walau stok batch gagal dimuat, karena daftar
//    penjualan sudah tersedia. Kode lama hanya memakai stok batch, jadi
//    menampilkan "Terjual 0 kg".
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/data/models/harvest_record.dart';
import 'package:hidrosense_mobile/data/services/api_client.dart';
import 'package:hidrosense_mobile/viewmodels/panen_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/penjualan_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/session_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/v2_sync_queue.dart';
import 'package:hidrosense_mobile/views/v2/connected/v2_panen_connected.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_option_row.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_select_field.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/harvest_fixture.dart';
import 'support/sales_fixture.dart';

const _user = SessionUser(
  id: '1',
  name: 'Mitra',
  username: 'mitra',
  role: 'petani',
  permissions: [
    'budidaya:read',
    'budidaya:write',
    'panen:read',
    'panen:write',
    'penjualan:read',
    'penjualan:write',
    'penyemaian:read',
    'inventaris:read',
  ],
);

ApiClient _api() {
  final api = ApiClient(
    MockClient(
      (_) async => http.Response(
        '{"data":[],"meta":{"page":1,"limit":20,"total":0,"total_pages":0}}',
        200,
      ),
    ),
    baseUri: Uri.parse('https://example.test/api/v1'),
  )..setTokens(accessToken: 'a', refreshToken: 'r');
  return api;
}

Future<PanenViewModel> _panen(List<HarvestRecord> records) async {
  final repo = await loadedRepo();
  repo.records = records;
  final vm = PanenViewModel(
    repo,
    (_) async {},
    canWrite: true,
    canReadBatches: true,
    userId: '1',
    autoLoad: false,
  );
  await vm.refresh();
  return vm;
}

Future<void> _pump(
  WidgetTester tester, {
  required PanenViewModel panen,
  required PenjualanViewModel penjualan,
}) async {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final api = _api();
  addTearDown(api.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        panenViewModelProvider.overrideWith((ref) => panen),
        penjualanViewModelProvider.overrideWith((ref) => penjualan),
        sessionProvider.overrideWith(
          (ref) => SessionViewModel(
            api,
            initialState: const SessionState(user: _user),
          ),
        ),
      ],
      child: MaterialApp(
        home: V2PanenConnectedDetailPage(
          item: v2PanenItemFromRecord(panen.current.records.first),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sisa detail panen berkurang setelah catat penjualan', (
    tester,
  ) async {
    final harvest = await loadedRepo();
    harvest.records = [saleHarvest()];
    final sales = FakeSalesRepository(_api());
    final panen = await _panen([saleHarvest()]);

    final api = _api();
    addTearDown(api.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          harvestRepositoryProvider.overrideWithValue(harvest),
          salesRepositoryProvider.overrideWithValue(sales),
          v2SyncQueueProvider.overrideWith(
            (ref) => V2SyncQueue(
              openStore: () async => null,
              serverOrigin: 'https://example.test',
              userId: '1',
            ),
          ),
          panenViewModelProvider.overrideWith((ref) => panen),
          sessionProvider.overrideWith(
            (ref) => SessionViewModel(
              api,
              initialState: const SessionState(user: _user),
            ),
          ),
        ],
        child: MaterialApp(
          home: V2PanenConnectedDetailPage(
            item: v2PanenItemFromRecord(harvest.records.first),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Terjual 0 kg. Sisa 100 kg.'), findsOneWidget);

    await tester.tap(find.text('Catat penjualan'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Warung Sari');
    await tester.enterText(find.byType(TextField).at(1), '10');
    await tester.enterText(find.byType(TextField).at(2), '5.000');
    await tester.tap(find.byType(V2SelectField).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(V2OptionRow).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catat'));
    await tester.pumpAndSettle();

    expect(
      find.text('Terjual 10 kg. Sisa 90 kg.'),
      findsOneWidget,
      reason: 'sisa harus berkurang setelah penjualan tersimpan',
    );
  });

  testWidgets('terjual dihitung dari penjualan walau stok batch kosong', (
    tester,
  ) async {
    // Daftar panen gagal dimuat → `batches` kosong; daftar penjualan tetap ada.
    final rusak = await loadedRepo();
    rusak.readError = const FormatException('panen gagal dimuat');
    final sales = FakeSalesRepository(_api())
      ..records = [
        saleRecord(
          details: [
            saleDetailJson(harvestId: '1', quantity: '40.00', saleable: '100'),
          ],
        ),
      ];
    final penjualan = PenjualanViewModel(
      sales,
      rusak,
      autoLoad: false,
      userId: '1',
    );
    await penjualan.refresh();
    expect(penjualan.current.batches, isEmpty);

    final panen = await _panen([saleHarvest()]);
    await _pump(tester, panen: panen, penjualan: penjualan);

    expect(
      find.text('Terjual 40 kg. Sisa 60 kg.'),
      findsOneWidget,
      reason: 'angka terjual tidak boleh hilang saat stok batch belum termuat',
    );
  });
}
