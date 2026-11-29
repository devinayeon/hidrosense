import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/services/reminder_notification_service.dart';

/// Tujuan pengiriman pengingat Beranda ke tray notifikasi sistem.
///
/// Dipisah sebagai provider supaya pengujian bisa menggantinya dengan sink
/// palsu tanpa menyentuh plugin native (pola sama dengan
/// `weatherNoticeSinkProvider`).
final reminderNoticeSinkProvider = Provider<ReminderNoticeSink>(
  (ref) => LocalReminderNotifier(),
);
