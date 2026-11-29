import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/inventory_record.dart';
import '../../../data/models/nursery_record.dart';
import '../../../data/services/reminder_notification_service.dart';
import '../../../viewmodels/connected_inventory_viewmodel.dart';
import '../../../viewmodels/connected_nursery_viewmodel.dart';
import '../../../viewmodels/session_viewmodel.dart';
import '../../../viewmodels/v2_beranda_viewmodel.dart';
import '../../../viewmodels/v2_notification_read.dart';
import '../../../viewmodels/v2_reminder_viewmodel.dart';
import '../pages/v2_notifications_page.dart';
import '../widgets/v2_icon.dart';

/// Notifikasi nyata halaman "2.4 Notifikasi" yang dibuka dari Beranda.
///
/// Setiap pengingat yang masih berlaku diberi id stabil supaya status "sudah
/// dibaca" bisa disimpan per pengguna ([sudahDibaca]):
/// - semaian aktif yang genap HSS 15 (siap pindah), satu baris per batch;
/// - satu ringkasan barang yang di bawah stok minimum (termasuk yang habis).
///
/// `target` menunjuk tab Beranda yang relevan supaya ketukan membuka tujuan
/// yang benar (BUG-30). Daftar kosong berarti tidak ada yang perlu
/// diberitahukan, sehingga pemanggil bisa menampilkan halaman tanpa baris palsu.
List<V2NotificationGroup> v2BerandaNotifikasi({
  required List<SowingRecord> nursery,
  required List<InventoryRecord> inventaris,
  Set<String> sudahDibaca = const <String>{},
}) {
  final siapPindah = nursery.where((item) => item.canTransfer).toList();
  final stokMenipis = inventaris.where(isBerandaLowStock).toList();
  final items = <V2Notification>[
    for (final semai in siapPindah)
      V2Notification(
        id: 'semaian-${semai.id}',
        title: 'Semaian HSS 15',
        subtitle: '${semai.batchName} siap pindah ke meja (${semai.hssText})',
        read: sudahDibaca.contains('semaian-${semai.id}'),
        target: V2NotificationTarget.semaian,
      ),
    if (stokMenipis.isNotEmpty)
      V2Notification(
        id: 'stok-menipis',
        title: 'Stok menipis',
        subtitle: '${stokMenipis.length} barang di bawah minimum stok',
        icon: V2IconName.box,
        read: sudahDibaca.contains('stok-menipis'),
        target: V2NotificationTarget.stok,
      ),
  ];
  if (items.isEmpty) return const <V2NotificationGroup>[];
  return <V2NotificationGroup>[
    V2NotificationGroup(label: 'Baru', items: items),
  ];
}

/// Grup notifikasi Beranda nyata untuk pengguna yang sedang masuk.
///
/// Satu sumber untuk halaman "2.4 Notifikasi" dan pengiriman ke tray sistem,
/// jadi daftar di aplikasi dan notifikasi HP tidak bisa berbeda isi.
final v2BerandaNotifikasiProvider =
    Provider.autoDispose<List<V2NotificationGroup>>((ref) {
      final user = ref.watch(sessionProvider.select((state) => state.user));
      if (user == null) return const <V2NotificationGroup>[];
      final permissions = user.permissions;
      return v2BerandaNotifikasi(
        nursery: permissions.contains('penyemaian:read')
            ? ref.watch(connectedNurseryProvider).records
            : const [],
        inventaris: permissions.contains('inventaris:read')
            ? ref.watch(connectedInventoryProvider).activeRecords
            : const [],
        sudahDibaca: ref.watch(v2NotificationReadProvider),
      );
    });

/// Baris notifikasi yang belum dibaca, siap dikirim ke tray sistem.
List<ReminderNotice> v2SystemReminders(Iterable<V2NotificationGroup> groups) =>
    [
      for (final group in groups)
        for (final item in group.items)
          if (!item.read)
            ReminderNotice(id: item.id, title: item.title, body: item.subtitle),
    ];

/// Mengirim pengingat Beranda ke tray notifikasi HP selama Beranda hidup.
///
/// Dipasang dengan `ref.watch` oleh Beranda. Setiap daftar notifikasi berubah
/// (data datang atau satu baris dibaca) pengingat dikirim ulang; id tetap dan
/// `onlyAlertOnce` membuat notifikasi menimpa, bukan menumpuk.
final v2ReminderDeliveryProvider = Provider.autoDispose<void>((ref) {
  final sink = ref.watch(reminderNoticeSinkProvider);
  ref.listen<List<V2NotificationGroup>>(
    v2BerandaNotifikasiProvider,
    (_, next) => unawaited(sink.deliver(v2SystemReminders(next))),
    fireImmediately: true,
  );
});
