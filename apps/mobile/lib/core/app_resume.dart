import 'package:flutter/widgets.dart';

/// Menjalankan [onRefresh] saat aplikasi benar-benar kembali dari latar
/// belakang, bukan saat jendela sesaat kehilangan fokus.
///
/// [AppLifecycleListener.onResume] juga terpanggil untuk transisi
/// `inactive → resumed` — misalnya saat pengguna membuka lalu menutup laci
/// notifikasi — sehingga daftar ikut dimuat ulang tanpa sebab. Kelas ini hanya
/// melanjutkan bila aplikasi sempat benar-benar `paused`.
///
/// [onResume] (opsional) tetap dipanggil pada tiap kembali dari latar untuk
/// efek ringan seperti menjadwal ulang timer tengah malam. [onRefresh] dibatasi
/// paling sering sekali per [minInterval] supaya data tidak diambil berulang
/// kali saat pengguna bolak-balik ke aplikasi.
class AppResumeRefresher {
  AppResumeRefresher({
    required this.onRefresh,
    this.onResume,
    DateTime Function()? clock,
    this.minInterval = const Duration(seconds: 60),
  }) : _clock = clock ?? DateTime.now {
    _lastRefresh = _clock();
    _listener = AppLifecycleListener(
      onPause: _markPaused,
      onResume: _handleResume,
    );
  }

  /// Dipanggil saat aplikasi kembali dari latar belakang (dibatasi [minInterval]).
  final VoidCallback onRefresh;

  /// Dipanggil tiap kembali dari latar belakang, tanpa pembatasan waktu.
  final VoidCallback? onResume;

  final DateTime Function() _clock;
  final Duration minInterval;

  late final AppLifecycleListener _listener;
  late DateTime _lastRefresh;
  bool _paused = false;

  void _markPaused() => _paused = true;

  void _handleResume() {
    // Laci notifikasi, dialog izin, dan control center hanya `inactive`:
    // jangan muat ulang data untuk gangguan yang tidak benar-benar menutup app.
    if (!_paused) return;
    _paused = false;
    onResume?.call();
    final now = _clock();
    if (now.difference(_lastRefresh) < minInterval) return;
    _lastRefresh = now;
    onRefresh();
  }

  void dispose() => _listener.dispose();
}
