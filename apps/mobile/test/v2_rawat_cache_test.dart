// Regresi sesi 16: menu Perawatan tidak boleh memuat ulang tiap kali dibuka
// kembali dari menu lain.
//
// Dulu `damageProvider` dan `pestScansProvider` memakai `autoDispose`, jadi
// berpindah menu membuang state dan kembali ke Perawatan memicu muat ulang dari
// server. Tes ini menutup pendengar terakhir lalu membacanya lagi: kode lama
// membuat instance baru / memanggil server lagi, kode baru memakai yang sudah ada.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/features/pest/data/pest_repository.dart';
import 'package:hidrosense_mobile/features/pest/presentation/viewmodels/pest_providers.dart';
import 'package:hidrosense_mobile/viewmodels/damage_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/session_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/v2_sync_queue.dart';
import 'package:http/http.dart' as http;

import 'support/damage_fixture.dart';

http.Response _json(Object body) => http.Response(jsonEncode(body), 200);

http.Response _pindaiKosong() => _json({
  'data': <Object>[],
  'meta': {'page': 1, 'limit': 20, 'total': 0, 'total_pages': 0},
});

void main() {
  testWidgets('viewmodel kerusakan bertahan saat kembali ke menu Perawatan', (
    tester,
  ) async {
    final api = apiFor((_) async => throw StateError('request tak diharapkan'));
    addTearDown(api.close);

    final container = ProviderContainer(
      overrides: [
        sessionProvider.overrideWith(
          (ref) => SessionViewModel(
            api,
            initialState: const SessionState(user: farmer),
          ),
        ),
        damageRepositoryProvider.overrideWith(
          (ref) => FakeDamageRepository(api),
        ),
        v2SyncQueueProvider.overrideWith(
          (ref) => V2SyncQueue(
            openStore: () async => null,
            serverOrigin: 'example.test',
            userId: '1',
          ),
        ),
      ],
    );

    final dengar = container.listen(damageProvider('1'), (_, _) {});
    final pertama = container.read(damageProvider('1').notifier);
    // Pindah menu: pendengar terakhir hilang.
    dengar.close();
    await tester.pump();
    final kedua = container.read(damageProvider('1').notifier);

    expect(
      identical(pertama, kedua),
      isTrue,
      reason: 'kembali ke Perawatan harus memakai viewmodel yang sudah dimuat',
    );

    container.dispose();
  });

  testWidgets('daftar pindaian bertahan saat kembali ke menu Perawatan', (
    tester,
  ) async {
    var panggilan = 0;
    final api = apiFor((request) async {
      if (request.url.path.endsWith('/pindaian')) panggilan++;
      return _pindaiKosong();
    });
    addTearDown(api.close);

    final container = ProviderContainer(
      overrides: [
        pestRepositoryProvider.overrideWithValue(PestRepository(api)),
      ],
    );
    addTearDown(container.dispose);

    final dengar = container.listen(pestScansProvider, (_, _) {});
    await container.read(pestScansProvider.future);
    expect(panggilan, 1);

    // Pindah menu: pendengar terakhir hilang.
    dengar.close();
    await tester.pump();

    await container.read(pestScansProvider.future);
    expect(
      panggilan,
      1,
      reason: 'kembali ke Perawatan tidak boleh memuat ulang daftar pindaian',
    );
  });
}
