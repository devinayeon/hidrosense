// Regresi sesi 16: segmen Panen di tab Tanam harus langsung tampil, tidak
// menampilkan keadaan memuat lebih dulu seperti Meja/Semaian.
//
// Caranya: Beranda mengawasi `v2PanenWarmupProvider`, jadi `panenViewModelProvider`
// sudah dimuat sebelum segmen Panen pernah dibuka. Tes ini membuka Beranda saja
// (tanpa mengetuk Tanam → Panen) lalu memeriksa viewmodel panen sudah terisi.
//
// Bukti gagal di kode lama: tanpa pemanas, `recordsLoaded`/`transfersLoaded`
// masih `false` karena belum ada yang membaca viewmodel panen.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/data/services/api_client.dart';
import 'package:hidrosense_mobile/viewmodels/panen_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/session_viewmodel.dart';
import 'package:hidrosense_mobile/views/pages/app_gate.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_beranda_connected_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/harvest_fixture.dart';

const _user = SessionUser(
  id: '1',
  name: 'Mitra',
  username: 'mitra',
  role: 'petani',
  permissions: [
    'panen:read',
    'panen:write',
    'budidaya:read',
    'budidaya:write',
    'penyemaian:read',
    'inventaris:read',
  ],
);

void main() {
  testWidgets('Beranda memuat viewmodel panen sebelum segmen Panen dibuka', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = ApiClient(
      MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/panen') || path.endsWith('/pemindahan')) {
          return harvestPage(const <Object>[]);
        }
        return http.Response(
          jsonEncode({
            'data': <Object>[],
            'meta': {'page': 1, 'total': 0, 'total_pages': 0},
          }),
          200,
        );
      }),
      baseUri: Uri.parse('https://example.test/api/v1'),
    );
    api.setTokens(accessToken: 'access', refreshToken: 'refresh');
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
        ],
        child: const MaterialApp(home: AppGate()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(V2BerandaConnectedPage), findsOneWidget);

    // Tidak ada Tanam → Panen yang dibuka; semua muat berasal dari Beranda.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(V2BerandaConnectedPage)),
    );
    final state = container.read(panenViewModelProvider);
    expect(
      state.recordsLoaded,
      isTrue,
      reason: 'riwayat panen harus sudah dimuat sebelum segmen Panen dibuka',
    );
    expect(
      state.transfersLoaded,
      isTrue,
      reason: 'daftar estimasi harus sudah dimuat sebelum segmen Panen dibuka',
    );
  });
}
