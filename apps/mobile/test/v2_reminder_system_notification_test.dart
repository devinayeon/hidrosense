// Regresi sesi 20 (permintaan client 29 Nov 2026): notifikasi Beranda harus
// benar-benar dikirim ke tray notifikasi HP, bukan hanya daftar di aplikasi.
//
// Bukti gagal di kode lama: `ReminderNotice`, `LocalReminderNotifier`,
// `v2SystemReminders`, dan `v2ReminderDeliveryProvider` belum ada, jadi uji ini
// tidak bisa dikompilasi dan tidak ada satu pun jalur ke tray sistem.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hidrosense_mobile/data/services/reminder_notification_service.dart';
import 'package:hidrosense_mobile/viewmodels/v2_reminder_viewmodel.dart';
import 'package:hidrosense_mobile/views/v2/connected/v2_beranda_notifikasi.dart';
import 'package:hidrosense_mobile/views/v2/pages/v2_notifications_page.dart';

const V2Notification _semaian = V2Notification(
  id: 'semaian-12',
  title: 'Semaian HSS 15',
  subtitle: 'Batch #12 siap pindah ke meja (15 HSS)',
  target: V2NotificationTarget.semaian,
);

const V2Notification _sudahDibaca = V2Notification(
  id: 'semaian-11',
  title: 'Semaian HSS 15',
  subtitle: '12 Nov, 08.00',
  read: true,
  target: V2NotificationTarget.semaian,
);

const V2Notification _stok = V2Notification(
  id: 'stok-menipis',
  title: 'Stok menipis',
  subtitle: '2 barang di bawah minimum stok',
  target: V2NotificationTarget.stok,
);

const V2NotificationGroup _grupAwal = V2NotificationGroup(
  label: 'Baru',
  items: [_semaian, _sudahDibaca, _stok],
);

const V2NotificationGroup _grupTanpaSemaian = V2NotificationGroup(
  label: 'Baru',
  items: [_stok],
);

/// Grup notifikasi yang bisa diganti di tengah uji.
final _grup = StateProvider<List<V2NotificationGroup>>(
  (ref) => const [_grupAwal],
);

/// Sink palsu: mencatat setiap kiriman tanpa menyentuh plugin native.
class _FakeSink implements ReminderNoticeSink {
  final List<List<ReminderNotice>> deliveries = <List<ReminderNotice>>[];

  @override
  Future<void> deliver(List<ReminderNotice> notices) async {
    deliveries.add(List<ReminderNotice>.unmodifiable(notices));
  }
}

List<String> _ids(List<ReminderNotice> notices) => [
  for (final notice in notices) notice.id,
];

void main() {
  test('hanya baris belum dibaca yang dikirim ke tray', () {
    final notices = v2SystemReminders(const [_grupAwal]);

    expect(_ids(notices), ['semaian-12', 'stok-menipis']);
    expect(notices.first.title, 'Semaian HSS 15');
    expect(notices.first.body, contains('Batch #12'));
  });

  test('daftar kosong tidak menghasilkan pengingat', () {
    expect(v2SystemReminders(const []), isEmpty);
    expect(
      v2SystemReminders(const [
        V2NotificationGroup(label: 'Sebelumnya', items: [_sudahDibaca]),
      ]),
      isEmpty,
    );
  });

  test('id notifikasi tray stabil, positif, dan beda antar baris', () {
    final a = reminderNotificationId('semaian-12');
    expect(reminderNotificationId('semaian-12'), a);
    expect(reminderNotificationId('semaian-13'), isNot(a));
    expect(reminderNotificationId('stok-menipis'), isNot(a));
    expect(a, greaterThanOrEqualTo(0));
    expect(a, lessThanOrEqualTo(0x7fffffff));
  });

  test('notifier tidak melempar saat plugin native tidak tersedia', () async {
    await LocalReminderNotifier().deliver(const [
      ReminderNotice(id: 'semaian-12', title: 'Semaian', body: 'Siap pindah'),
    ]);
  });

  test(
    'pengingat dikirim saat Beranda hidup lalu menyusut saat baris dibaca',
    () async {
      final sink = _FakeSink();
      final container = ProviderContainer(
        overrides: [
          reminderNoticeSinkProvider.overrideWithValue(sink),
          v2BerandaNotifikasiProvider.overrideWith((ref) => ref.watch(_grup)),
        ],
      );
      addTearDown(container.dispose);

      // Beranda memasang penyegar ini; `listen` menjaga provider tetap hidup.
      final sub = container.listen<void>(v2ReminderDeliveryProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();

      // `fireImmediately`: daftar saat ini langsung dikirim.
      expect(sink.deliveries, hasLength(1));
      expect(_ids(sink.deliveries.last), ['semaian-12', 'stok-menipis']);

      // Baris semaian dibaca/selesai: pengiriman berikutnya tidak memuatnya.
      container.read(_grup.notifier).state = const [_grupTanpaSemaian];
      await pumpEventQueue();

      expect(sink.deliveries.length, greaterThanOrEqualTo(2));
      expect(_ids(sink.deliveries.last), ['stok-menipis']);
    },
  );
}
