import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/v2_tokens.dart';
import 'v2_banner.dart';
import 'v2_icon.dart';

/// Toast melayang yang dipaku di atas layar untuk umpan balik sesudah proses
/// (simpan, arsipkan, catat, dan sejenisnya).
///
/// Dipakai oleh helper `_pesan`, `_notice`, `_showToast`, dan `_snack` supaya
/// pesan sukses/galat tidak lagi muncul sebagai kotak SnackBar di dasar layar.
/// Toast lama diganti bila ada pesan baru. Kartunya lebih besar dari SnackBar
/// bawaan (tinggi minimum 64, teks 16) supaya terbaca sekali lihat.
void showV2TopToast(
  BuildContext context,
  String message, {
  V2ToastTone tone = V2ToastTone.success,
  Duration duration = const Duration(seconds: 3),
}) {
  final overlay =
      Overlay.maybeOf(context, rootOverlay: true) ?? Overlay.maybeOf(context);
  if (overlay == null) return;

  final previous = _activeEntry;
  _activeEntry = null;
  previous?.remove();

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _V2TopToastHost(
      message: message,
      tone: tone,
      duration: duration,
      onFinished: () {
        if (identical(_activeEntry, entry)) _activeEntry = null;
        if (entry.mounted) entry.remove();
      },
      onDisposed: () {
        // Pohon dibongkar tanpa lewat animasi tutup (mis. tes berakhir):
        // pastikan penanda global tidak menunjuk entri mati.
        if (identical(_activeEntry, entry)) _activeEntry = null;
      },
    ),
  );
  _activeEntry = entry;
  overlay.insert(entry);
}

/// Toast galat (merah). Bentuk ringkas supaya pemanggil tidak perlu mengimpor
/// `V2ToastTone` hanya untuk satu pesan.
void showV2ErrorToast(BuildContext context, String message) =>
    showV2TopToast(context, message, tone: V2ToastTone.error);

/// Toast informasi (charcoal).
void showV2InfoToast(BuildContext context, String message) =>
    showV2TopToast(context, message, tone: V2ToastTone.info);

/// Menutup toast atas yang sedang tampil, mis. saat pengguna pindah halaman.
@visibleForTesting
void dismissV2TopToast() {
  final entry = _activeEntry;
  _activeEntry = null;
  if (entry != null && entry.mounted) entry.remove();
}

OverlayEntry? _activeEntry;

class _V2TopToastHost extends StatefulWidget {
  const _V2TopToastHost({
    required this.message,
    required this.tone,
    required this.duration,
    required this.onFinished,
    required this.onDisposed,
  });

  final String message;
  final V2ToastTone tone;
  final Duration duration;

  /// Dipanggil setelah animasi tutup selesai supaya entri overlay dihapus.
  final VoidCallback onFinished;

  /// Dipanggil saat host dibuang, termasuk saat pohon dibongkar paksa.
  final VoidCallback onDisposed;

  @override
  State<_V2TopToastHost> createState() => _V2TopToastHostState();
}

class _V2TopToastHostState extends State<_V2TopToastHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -1),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  Timer? _timer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    _timer?.cancel();
    if (_dismissed || !mounted) return;
    _dismissed = true;
    await _controller.reverse();
    if (!mounted) return;
    widget.onFinished();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    final reduceMotion = media?.disableAnimations ?? false;
    // Toast tidak boleh menghalangi ketukan ke tombol di bawahnya (mis. tombol
    // kembali di AppBar saat toast muncul tepat setelah proses).
    final content = IgnorePointer(
      child: V2TopToast(message: widget.message, tone: widget.tone),
    );
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            V2Space.lg,
            V2Space.sm,
            V2Space.lg,
            0,
          ),
          child: reduceMotion
              ? content
              : SlideTransition(
                  position: _slide,
                  child: FadeTransition(opacity: _controller, child: content),
                ),
        ),
      ),
    );
  }
}

/// Kartu toast atas: ikon + pesan, lebih besar dari SnackBar bawaan.
class V2TopToast extends StatelessWidget {
  const V2TopToast({
    super.key,
    required this.message,
    this.tone = V2ToastTone.success,
  });

  /// Kunci kartu supaya tes bisa memastikan toast atas (bukan SnackBar) yang
  /// tampil.
  static const ValueKey<String> toastKey = ValueKey<String>('v2-top-toast');

  final String message;
  final V2ToastTone tone;

  /// Latar toast. Sukses memakai hijau muda supaya terasa ringan, bukan blok
  /// hijau tua; galat dan info tetap pekat agar tetap menonjol.
  Color get _background => switch (tone) {
    V2ToastTone.success => V2Colors.green100,
    V2ToastTone.error => V2Colors.red700,
    V2ToastTone.info => V2Colors.ink,
  };

  /// Warna ikon dan teks yang kontras dengan latar.
  Color get _foreground => switch (tone) {
    V2ToastTone.success => V2Colors.green700,
    V2ToastTone.error => V2Colors.white,
    V2ToastTone.info => V2Colors.white,
  };

  V2IconName get _icon => switch (tone) {
    V2ToastTone.success => V2IconName.check,
    V2ToastTone.error => V2IconName.close,
    V2ToastTone.info => V2IconName.info,
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        key: toastKey,
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.all(V2Space.lg),
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.circular(V2Radius.card),
          boxShadow: V2Shadow.card,
        ),
        child: Row(
          children: [
            V2Icon(_icon, color: _foreground),
            const SizedBox(width: V2Space.sm),
            Expanded(
              child: Text(
                message,
                // Toast hidup di root Overlay, di luar Material, jadi tanpa
                // `decoration: none` teks mewarisi gaya bawaan WidgetsApp yang
                // bergaris bawah. Dipaku eksplisit agar tidak muncul.
                style: V2Type.bodyStrong.copyWith(
                  color: _foreground,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
