import 'package:flutter/material.dart';

import '../components/v2_semaian_data.dart';
import '../theme/v2_tokens.dart';
import '../widgets/v2_action_bar.dart';
import '../widgets/v2_app_bar.dart';
import '../widgets/v2_button.dart';
import '../widgets/v2_dialog.dart';
import '../widgets/v2_text_field.dart';

/// Form "Ubah semaian" (frame 5.25, 5.27, 5.31).
///
/// Hanya dua isian yang bisa diubah: jumlah benih dan keterangan. Tanggal
/// semai, bahan, dan status tidak bisa diubah; pengguna tidak boleh mengubah
/// status semaian sendiri, jadi kolom itu tidak lagi ditampilkan.
///
/// [previewKonflik] menampilkan dialog "Data sudah berubah" (frame 5.31),
/// yaitu saat data diubah di perangkat lain.
class V2SemaianEditPage extends StatefulWidget {
  const V2SemaianEditPage({
    super.key,
    required this.item,
    this.previewKonflik = false,
    this.onSubmit,
  });

  /// Frame `5.25 Ubah semaian (Butterhead)`: 150 benih, Rak 2, Aktif.
  V2SemaianEditPage.butterhead({Key? key})
    : this(key: key, item: designSemaianButterhead);

  /// Frame `5.27 Ubah semaian (Romaine)`: 200 benih, Rak 2, Aktif.
  V2SemaianEditPage.romaine({Key? key})
    : this(key: key, item: designSemaianRomaineSiapPindah);

  /// Frame `5.31 Data sudah berubah`: dialog konfirmasi bentrok data.
  V2SemaianEditPage.konflik({Key? key})
    : this(key: key, item: designSemaianButterhead, previewKonflik: true);

  final V2SemaianItem item;

  /// Membuka dialog "Data sudah berubah" begitu halaman tampil (frame 5.31).
  final bool previewKonflik;

  /// Simpan perubahan semaian ke backend. Bila diisi, tombol "Simpan" membuka
  /// pop-up konfirmasi ulang dan menampilkan spinner sampai proses selesai,
  /// baru form menutup; galat server tampil sebagai pesan dan form tetap
  /// terbuka.
  final Future<void> Function(V2SemaianItem hasil)? onSubmit;

  @override
  State<V2SemaianEditPage> createState() => _V2SemaianEditPageState();
}

class _V2SemaianEditPageState extends State<V2SemaianEditPage> {
  late final TextEditingController _jumlah = TextEditingController(
    text: '${widget.item.jumlahBenih}',
  );
  late final TextEditingController _keterangan = TextEditingController(
    text: widget.item.keterangan ?? '',
  );
  String? _jumlahError;

  @override
  void initState() {
    super.initState();
    if (widget.previewKonflik) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _konfirmasiUlang();
      });
    }
  }

  @override
  void dispose() {
    _jumlah.dispose();
    _keterangan.dispose();
    super.dispose();
  }

  /// Dialog "Data sudah berubah" (frame 5.31).
  Future<void> _konfirmasiUlang() async {
    await showV2Dialog(
      context,
      title: 'Data sudah berubah',
      body:
          'Data ini baru diubah di perangkat lain. Muat ulang untuk melihat '
          'versi terbaru, lalu ubah lagi.',
      primaryLabel: 'Muat ulang',
      secondaryLabel: 'Batal',
    );
  }

  void _simpan() {
    final jumlah = int.tryParse(_jumlah.text.trim());
    if (jumlah == null || jumlah <= 0) {
      setState(() => _jumlahError = 'Isi jumlah benih');
      return;
    }
    _kirim(
      widget.item.copyWith(
        jumlahBenih: jumlah,
        keterangan: _keterangan.text.trim(),
      ),
    );
  }

  /// Kirim perubahan semaian ke backend setelah konfirmasi ulang (Sesi 9).
  ///
  /// Bila [V2SemaianEditPage.onSubmit] diisi (alur nyata), pop-up konfirmasi
  /// menampilkan spinner di tombolnya sampai proses selesai, baru form menutup.
  /// Galat server tampil sebagai pesan dan form tetap terbuka.
  Future<void> _kirim(V2SemaianItem hasil) async {
    final submit = widget.onSubmit;
    if (submit == null) {
      Navigator.of(context).pop(hasil);
      return;
    }
    try {
      final done = await showV2ActionDialog(
        context,
        title: 'Simpan perubahan semaian?',
        body: 'Perubahan semaian akan dikirim ke server.',
        primaryLabel: 'Simpan',
        onConfirm: () => submit(hasil),
      );
      if (!mounted || !done) return;
      Navigator.of(context).pop(hasil);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: V2Theme.light,
      child: Scaffold(
        backgroundColor: V2Colors.canvas,
        bottomNavigationBar: V2ActionBar(
          actions: [V2Button(label: 'Simpan', onPressed: _simpan)],
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              V2AppBar(
                title: 'Ubah semaian',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    V2Space.xl,
                    V2Space.sm,
                    V2Space.xl,
                    V2Space.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      V2TextField(
                        label: 'Jumlah benih',
                        controller: _jumlah,
                        error: _jumlahError,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: V2Space.lg),
                      V2TextField(
                        label: 'Keterangan (opsional)',
                        controller: _keterangan,
                      ),
                      const SizedBox(height: V2Space.lg),
                      Text(
                        'Tanggal, bahan, dan status tidak bisa diubah.',
                        style: V2Type.label.copyWith(color: V2Colors.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
