import 'package:flutter/material.dart';

import 'v2_meja_connected.dart';
import 'v2_panen_connected.dart';
import 'v2_semaian_connected.dart';

/// Tab Tanam dengan tiga segmen desain (Semaian/Meja/Panen) yang semuanya
/// membaca dan menulis ke backend.
///
/// Galeri tetap memakai tiap `*TabView` sendiri per frame; halaman beranda
/// tersambung memakai pembungkus ini supaya ketiga segmen bisa dibuka.
class V2TanamConnectedTab extends StatefulWidget {
  const V2TanamConnectedTab({
    super.key,
    this.initialSegmen = 0,
    this.initialSemaianStatus = 0,
    this.onOpenSemaian,
  });

  /// Segmen yang dibuka lebih dulu: 0 Semaian, 1 Meja, 2 Panen.
  final int initialSegmen;

  /// Saringan segmen Semaian yang terpilih lebih dulu (0 Semua, 1 Siap pindah,
  /// 2 Selesai); dipakai kartu "Siap pindah" Beranda.
  final int initialSemaianStatus;

  /// Kembali ke dashboard lalu membuka segmen Semaian, tanpa push route baru.
  final VoidCallback? onOpenSemaian;

  @override
  State<V2TanamConnectedTab> createState() => _V2TanamConnectedTabState();
}

class _V2TanamConnectedTabState extends State<V2TanamConnectedTab> {
  late int _segmen = widget.initialSegmen;

  void _pilihSegmen(int index) {
    if (index == _segmen) return;
    setState(() => _segmen = index);
  }

  @override
  Widget build(BuildContext context) {
    return switch (_segmen) {
      1 => V2MejaConnectedTab(
        onSegmentChanged: _pilihSegmen,
        onOpenSemaian: widget.onOpenSemaian,
      ),
      2 => V2PanenConnectedTab(onSegmentChanged: _pilihSegmen),
      _ => V2SemaianConnectedTab(
        initialStatusIndex: widget.initialSemaianStatus,
        onSegmentChanged: _pilihSegmen,
      ),
    };
  }
}
