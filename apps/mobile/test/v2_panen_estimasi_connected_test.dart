// Regresi: di alur nyata (tab Tanam → Panen → Estimasi), mengetuk baris
// estimasi harus membuka data batch itu, bukan Detail meja contoh "Meja A2".
//
// - Baris belum siap panen membuka Detail meja batch lewat `bukaDetailMeja`.
// - Baris siap panen membuka form "Catat panen" nyata dengan batch terpilih.
//
// Bukti gagal di kode lama: `V2PanenConnectedTab` belum meneruskan
// `onTapEstimasi`, sehingga ketukan jatuh ke `V2MejaDetailPage(designMejaA2)`.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/data/models/nursery_record.dart';
import 'package:hidrosense_mobile/data/models/transfer_record.dart';
import 'package:hidrosense_mobile/data/services/api_client.dart';
import 'package:hidrosense_mobile/viewmodels/session_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/v2_sync_queue.dart';
import 'package:hidrosense_mobile/views/v2/connected/v2_meja_connected.dart';
import 'package:hidrosense_mobile/views/v2/connected/v2_panen_connected.dart';
import 'package:hidrosense_mobile/views/v2/widgets/v2_stock_item.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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
Future<void> _pump(WidgetTester tester, {required int sisaHari}) async {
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
        v2AllTransfersProvider.overrideWith(
          (ref) async => const <TransferRecord>[],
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
  testWidgets('baris belum siap membuka Detail meja batch itu', (tester) async {
    await _pump(tester, sisaHari: 20);

    // Baris estimasi memakai kode meja nyata (Meja B7), bukan "Meja A2".
    expect(find.text('Meja B7'), findsOneWidget);
    expect(find.text('Meja A2'), findsNothing);

    await tester.tap(find.text('Meja B7'));
    await tester.pumpAndSettle();

    // Detail meja nyata batch terbuka: meja B7 dengan 30 tanaman terisi.
    expect(find.text('Terisi 30'), findsOneWidget);
    expect(
      find.text('Meja A2'),
      findsNothing,
      reason: 'detail harus meja batch, bukan Meja A2 contoh',
    );
  });

  testWidgets('baris Estimasi memakai tanaman sebagai judul, meja sebagai subjudul', (
    tester,
  ) async {
    await _pump(tester, sisaHari: 20);

    final baris = tester.widget<V2StockItem>(find.byType(V2StockItem).first);
    // Permintaan client 29 Nov 2026: identitas baris adalah tanaman, meja turun
    // jadi subjudul. Sebelumnya terbalik (judul meja, subjudul tanaman).
    expect(baris.subtitle, 'Meja B7', reason: 'meja harus jadi subjudul');
    expect(
      baris.title,
      isNot('Meja B7'),
      reason: 'judul baris tidak boleh kode meja',
    );
    expect(
      baris.title,
      contains('30'),
      reason: 'judul baris harus label tanaman beserta jumlahnya',
    );
  });

  testWidgets('baris siap panen membuka form Catat panen nyata', (
    tester,
  ) async {
    await _pump(tester, sisaHari: 0);

    expect(find.text('Meja B7'), findsOneWidget);
    await tester.tap(find.text('Meja B7'));
    await tester.pumpAndSettle();

    // Form "Catat panen" nyata, batch yang diketuk langsung terpilih.
    expect(find.text('Catat panen'), findsWidgets);
    expect(find.text('Berat total (kg)'), findsOneWidget);
    expect(find.textContaining('Meja B7'), findsOneWidget);
    expect(find.textContaining('Pilih tanaman'), findsNothing);
    expect(
      find.textContaining('Meja A2'),
      findsNothing,
      reason: 'batch terpilih harus batch yang diketuk, bukan Meja A2 contoh',
    );
  });
}
