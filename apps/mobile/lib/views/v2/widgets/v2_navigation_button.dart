import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/v2_tokens.dart';
import 'v2_button.dart';
import 'v2_icon.dart';
import 'v2_list_item.dart';

/// [V2Button] yang menampilkan loading selama aksinya berjalan.
///
/// Pintu masuk navigasi kadang menunggu dulu (memuat profil, kategori, katalog
/// obat, atau model deteksi) sebelum layar tujuan muncul. Tanpa penanda, tombol
/// tampak diam dan pengguna menekannya berkali-kali. Selama [onPressed] belum
/// selesai — termasuk `Future` yang dikembalikan handler sinkron — tombol
/// menampilkan spinner dan tidak bisa ditekan lagi.
class V2NavigationButton extends StatefulWidget {
  const V2NavigationButton({
    super.key,
    required this.label,
    this.onPressed,
    this.type = V2ButtonType.primary,
    this.expand = true,
  });

  final String label;

  /// Boleh `Future<void>` atau sinkron; yang penting selesai saat kerja nyata
  /// selesai supaya spinner tidak menghilang terlalu cepat.
  final FutureOr<void> Function()? onPressed;
  final V2ButtonType type;
  final bool expand;

  @override
  State<V2NavigationButton> createState() => _V2NavigationButtonState();
}

class _V2NavigationButtonState extends State<V2NavigationButton> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await Future.sync(() => widget.onPressed?.call());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final handler = widget.onPressed;
    return V2Button(
      label: widget.label,
      type: widget.type,
      expand: widget.expand,
      state: _busy ? V2ButtonState.loading : V2ButtonState.normal,
      onPressed: handler == null ? null : _run,
    );
  }
}

/// [V2ListItem] yang menampilkan spinner di ujung kanan selama aksinya berjalan.
///
/// Dipakai baris "Akun saya" di tab Lainnya/Profil, yang bisa menunggu profil
/// termuat sebelum layar tujuan terbuka.
class V2NavigationListItem extends StatefulWidget {
  const V2NavigationListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconTone = V2ListItemIconTone.blue,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final V2IconName? icon;
  final V2ListItemIconTone iconTone;
  final FutureOr<void> Function()? onTap;

  @override
  State<V2NavigationListItem> createState() => _V2NavigationListItemState();
}

class _V2NavigationListItemState extends State<V2NavigationListItem> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await Future.sync(() => widget.onTap?.call());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return V2ListItem(
      title: widget.title,
      subtitle: widget.subtitle,
      icon: widget.icon,
      iconTone: widget.iconTone,
      onTap: widget.onTap == null || _busy ? null : _run,
      trailing: _busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(V2Colors.blue500),
              ),
            )
          : null,
    );
  }
}
