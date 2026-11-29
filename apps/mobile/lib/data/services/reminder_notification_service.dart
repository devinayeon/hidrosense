import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'notification_permission_service.dart';

/// Satu pengingat pekerjaan yang dikirim ke tray notifikasi sistem.
class ReminderNotice {
  const ReminderNotice({
    required this.id,
    required this.title,
    required this.body,
  });

  /// Id stabil aplikasi (mis. `semaian-12`), dipetakan ke id Android yang tetap
  /// lewat [reminderNotificationId].
  final String id;
  final String title;
  final String body;
}

/// Tujuan pengiriman pengingat. Diganti di tes.
abstract interface class ReminderNoticeSink {
  /// Kirim [notices] ke tray sistem dan batalkan pengingat yang tidak ada lagi
  /// di daftar (sudah dibaca atau sudah selesai).
  Future<void> deliver(List<ReminderNotice> notices);
}

/// Notifikasi lokal Android untuk pengingat pekerjaan (semaian siap pindah,
/// stok menipis).
///
/// Hanya dikirim bila izin notifikasi sudah diberikan. Id tetap per baris dan
/// `onlyAlertOnce` membuat pembaruan isi tidak berbunyi ulang, sedangkan baris
/// yang hilang dari daftar dibatalkan supaya tray tidak menyimpan pengingat
/// basi. Kegagalan plugin tidak boleh mengganggu Beranda.
class LocalReminderNotifier implements ReminderNoticeSink {
  LocalReminderNotifier({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;
  final Set<int> _shown = <int>{};

  static const _channelId = 'pengingat';
  static const _channelName = 'Pengingat';
  static const _channelDescription =
      'Pengingat semaian siap pindah dan stok menipis. Boleh diabaikan.';

  @override
  Future<void> deliver(List<ReminderNotice> notices) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      if (!await NotificationPermissionService.isGranted()) return;
      await _ensureReady();
      final ids = <int>{};
      for (final notice in notices) {
        final id = reminderNotificationId(notice.id);
        ids.add(id);
        await _plugin.show(
          id: id,
          title: notice.title,
          body: notice.body,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: _channelDescription,
              onlyAlertOnce: true,
            ),
          ),
        );
      }
      for (final stale in _shown.difference(ids)) {
        await _plugin.cancel(id: stale);
      }
      _shown
        ..clear()
        ..addAll(ids);
    } on Exception catch (error) {
      debugPrint('Notifikasi pengingat gagal: $error');
    }
  }

  Future<void> _ensureReady() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }
}

/// Id notifikasi Android yang stabil dari id teks aplikasi.
///
/// FNV-1a 32-bit lalu diambil 31 bit supaya selalu positif. Id yang sama
/// menimpa notifikasi lama, bukan menumpuk.
int reminderNotificationId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
