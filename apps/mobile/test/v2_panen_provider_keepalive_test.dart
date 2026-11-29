// Regresi: viewmodel panen harus bertahan selama sesi aplikasi.
//
// Dulu `panenViewModelProvider` memakai `autoDispose`. Berpindah segmen Tanam
// (Panen → Semaian/Meja → Panen) membuang viewmodel, lalu kembali ke Panen
// membuat viewmodel baru yang memuat ulang seluruh riwayat + daftar pemindahan
// dari server. Tes ini menutup pendengar terakhir lalu membaca lagi: kode lama
// menghasilkan instance baru, kode baru memakai instance yang sama.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/viewmodels/panen_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/session_viewmodel.dart';
import 'package:hidrosense_mobile/viewmodels/v2_sync_queue.dart';

import 'support/harvest_fixture.dart';

void main() {
  testWidgets('viewmodel panen bertahan saat tab dibuka kembali', (
    tester,
  ) async {
    final repo = await loadedRepo();
    final api = harvestApi((_) async => harvestPage([]));
    addTearDown(api.close);
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        harvestRepositoryProvider.overrideWithValue(repo),
        v2SyncQueueProvider.overrideWith(
          (ref) => V2SyncQueue(
            openStore: () async => null,
            serverOrigin: 'example.test',
            userId: '1',
          ),
        ),
        sessionProvider.overrideWith(
          (ref) => SessionViewModel(
            api,
            initialState: const SessionState(user: harvestUser),
          ),
        ),
      ],
    );

    final listener = container.listen(panenViewModelProvider, (_, _) {});
    final pertama = container.read(panenViewModelProvider.notifier);
    listener.close();
    await tester.pump();
    final kedua = container.read(panenViewModelProvider.notifier);
    container.dispose();

    expect(
      identical(pertama, kedua),
      isTrue,
      reason:
          'provider harus menetap, bukan membuat viewmodel baru tiap dibuka',
    );
  });
}
