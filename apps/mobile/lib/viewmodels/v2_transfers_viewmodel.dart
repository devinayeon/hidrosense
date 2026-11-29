import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/nursery_record.dart';
import '../data/models/transfer_record.dart';
import 'connected_nursery_viewmodel.dart';
import 'panen_viewmodel.dart';
import 'session_viewmodel.dart';

/// Seluruh batch pemindahan, dipakai meja dan panen untuk membaca tanaman.
///
/// Gagal baca diperlakukan sebagai daftar kosong: daftar meja tetap tampil
/// walau pengguna tidak punya izin batch, hanya tanpa rincian tanaman.
///
/// Dulu tinggal di lapisan View (`views/v2/connected/v2_meja_connected.dart`).
/// Dipindah ke ViewModel supaya `v2BerandaDataProvider` bisa membacanya tanpa
/// ViewModel mengimpor View (peta MVC satu arah).
final v2AllTransfersProvider = FutureProvider.autoDispose<List<TransferRecord>>(
  (ref) async {
    final user = ref.watch(sessionProvider.select((state) => state.user));
    if (user == null) return const <TransferRecord>[];
    try {
      return await ref.watch(harvestRepositoryProvider).listTransfers();
    } catch (_) {
      return const <TransferRecord>[];
    }
  },
);

/// Seluruh penyemaian untuk menerjemahkan batch menjadi nama benih.
final v2AllSowingsProvider = FutureProvider.autoDispose<List<SowingRecord>>((
  ref,
) async {
  final user = ref.watch(sessionProvider.select((state) => state.user));
  if (user == null) return const <SowingRecord>[];
  try {
    return await ref.watch(nurseryRepositoryProvider).listSowings();
  } catch (_) {
    return const <SowingRecord>[];
  }
});
