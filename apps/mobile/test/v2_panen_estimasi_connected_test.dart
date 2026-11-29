// Regresi: di alur nyata (tab Tanam → Panen → Estimasi), mengetuk kartu
// estimasi harus membuka **Detail tanaman** batch itu (permintaan client
// 29 Nov 2026), bukan Detail meja — dan kartu dikelompokkan per meja.
//
// Bukti gagal di kode lama: `V2PanenConnectedTab` meneruskan ketukan ke
// `bukaDetailMeja` (baris belum siap) / form "Catat panen" (baris siap), dan
// daftar estimasi belum dikelompokkan per meja.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/data/models/nursery_record.dart';
import 'package:hidrosense_mobile/data/models/transfer_record.dart';
import 'package:hidrosense_mobile/data/services/api_client.dart';
import 'package:hidrosense_mobile/viewmodels/session_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/v2_sync_queue.dart';
import 'package:hidrosense_mobile/views/v2/components/v2_detail_tanaman_skeleton.dart';
import 'package:hidrosense_mobile/views/v2/connected/v2_meja_connected.dart';
import 'package:hidrosense_mobile/views/v2/connected/v2_panen_connected.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_detail_tanaman_page.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_meja_detail_page.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_stock_item.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/harvest_fixture.dart';

http.Response _json(Object body) => http.Response(jsonEncode(body), 200);

Map<String, dynamic> _page(List<Object> rows, {int limit = 100}) => {
  'data': rows,
  'meta': {
    'page': 1,
    'limit': limit,
    'total': rows.length,
    'total_pages': rows.isEmpty ? 0 : 1,
  },
};

const _user = SessionUser(
  id: '1',
  name: 'Mitra',
  username: 'mitra',
  role: 'petani',
  permissions: [
    'budidaya:read',
    'budidaya:write',
    'penyemaian:read',
    'inventaris:read',
    'panen:read',
    'panen:write',
  ],
);

/// Batch di meja backend "1" (kode B7); [sisaHari] menentukan siap panen.
Future<void> _pump(
  WidgetTester tester, {
  required int sisaHari,
  Future<List<TransferRecord>>? transfersFuture,
}) async {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final api = ApiClient(
    MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/pemindahan')) {
        return _json(
          _page([
            {
              'id_pemindahan': '9',
              'id_meja': '1',
              'id_penyemaian': '1',
              'tanggal_pemindahan': '2026-11-01',
              'tanggal_semai': '2026-10-10',
              'jumlah_tanaman': 30,
              'tanaman_aktif': 30,
              'hss': 60,
              'hst': 45,
              'estimasi_panen': '2026-12-01',
              'sisa_hari_panen': sisaHari,
            },
          ]),
        );
      }
      if (path.endsWith('/meja-tanam')) {
        return _json(
          _page([
            {
              'id_meja': '1',
              'kode_meja': 'B7',
              'jumlah_lubang': 200,
              'status_meja': 'tersedia',
              'tanaman_aktif': 30,
              'kapasitas_tersedia': 170,
            },
          ], limit: 50),
        );
      }
      return _json(_page(const <Object>[]));
    }),
    baseUri: Uri.parse('https://example.test/api/v1'),
  );
  api.setTokens(accessToken: 'a', refreshToken: 'r');
  addTearDown(api.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        sessionProvider.overrideWith(
          (ref) => SessionViewModel(
            api,
            initialState: const SessionState(user: _user),
          ),
        ),
        // Detail tanaman membaca batch dari provider ini; samakan dengan batch
        // estimasi (id "9" di meja "1").
        v2AllTransfersProvider.overrideWith(
          (ref) =>
              transfersFuture ??
              Future.value([
                TransferRecord.fromJson(
                  harvestTransferJson(id: '9', active: 30),
                ),
              ]),
        ),
        v2AllSowingsProvider.overrideWith(
          (ref) async => const <SowingRecord>[],
        ),
        v2SyncQueueProvider.overrideWith(
          (ref) => V2SyncQueue(
            openStore: () async => null,
            serverOrigin: 'example.test',
            userId: '1',
          ),
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: V2PanenConnectedTab())),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('kartu estimasi dikelompokkan per meja', (tester) async {
    await _pump(tester, sisaHari: 20);

    // Header kelompok memakai kode meja nyata (Meja B7), bukan "Meja A2".
    expect(find.text('Meja B7'), findsOneWidget);
    expect(find.text('Meja A2'), findsNothing);
  });

  testWidgets('ketuk kartu estimasi belum siap membuka Detail tanaman', (
    tester,
  ) async {
    await _pump(tester, sisaHari: 20);

    await tester.tap(find.byType(V2StockItem).first);
    await tester.pumpAndSettle();

    expect(find.byType(V2DetailTanamanPage), findsOneWidget);
    expect(find.text('Detail tanaman'), findsOneWidget);
    expect(
      find.byType(V2MejaDetailPage),
      findsNothing,
      reason: 'ketukan kartu tidak lagi lewat Detail meja',
    );
    expect(
      find.text('Meja A2'),
      findsNothing,
      reason: 'detail harus batch yang diketuk, bukan Meja A2 contoh',
    );
  });

  testWidgets('ketuk kartu estimasi siap panen juga membuka Detail tanaman', (
    tester,
  ) async {
    await _pump(tester, sisaHari: 0);

    await tester.tap(find.byType(V2StockItem).first);
    await tester.pumpAndSettle();

    expect(find.byType(V2DetailTanamanPage), findsOneWidget);
    expect(
      find.text('Berat total (kg)'),
      findsNothing,
      reason: 'ketukan kartu bukan lagi shortcut form Catat panen',
    );
  });

  testWidgets(
    'baris Estimasi memakai tanaman sebagai judul yang berisi jumlah',
    (tester) async {
      await _pump(tester, sisaHari: 20);

      final baris = tester.widget<V2StockItem>(find.byType(V2StockItem).first);
      // Permintaan client 29 Nov 2026: identitas baris adalah tanaman; meja naik
      // jadi header kelompok, jadi subjudul baris mengisi rincian batch.
      expect(baris.title, contains('30'));
      expect(
        baris.subtitle,
        isNot('Meja B7'),
        reason: 'meja tidak diulang di subjudul karena sudah jadi header',
      );
    },
  );

  testWidgets(
    'Detail tanaman menampilkan skeleton, bukan spinner, saat batch belum termuat',
    (tester) async {
      final tertunda = Completer<List<TransferRecord>>();
      await _pump(tester, sisaHari: 20, transfersFuture: tertunda.future);

      await tester.tap(find.byType(V2StockItem).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(V2DetailTanamanSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Detail tanaman'), findsOneWidget);

      tertunda.complete([
        TransferRecord.fromJson(harvestTransferJson(id: '9', active: 30)),
      ]);
      await tester.pumpAndSettle();

      expect(find.byType(V2DetailTanamanSkeleton), findsNothing);
      expect(find.byType(V2DetailTanamanPage), findsOneWidget);
    },
  );
}
