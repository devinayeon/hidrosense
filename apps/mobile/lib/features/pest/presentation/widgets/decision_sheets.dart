import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../views/v2/theme/v2_tokens.dart';
import '../../../../views/v2/widgets/v2_button.dart';
import '../../../../views/v2/widgets/v2_dialog.dart';
import '../../../../data/models/inventory_record.dart';
import '../../../../viewmodels/connected_inventory_viewmodel.dart';
import '../../../../viewmodels/session_viewmodel.dart';
import '../../data/pest_models.dart';
import '../../data/stock_option.dart';
import 'recommendation_card.dart';

export '../../data/stock_option.dart';

/// Barang yang tertaut ke obat yang disarankan ditaruh paling atas; urutan lain tetap.
///
/// Server menolak bahan ber-MoA lain (`MATERIAL_MISMATCH`), jadi pilihan yang sesuai
/// sebaiknya yang pertama terlihat.
List<StockOption> urutkanStok(List<StockOption> stok, String katalogId) => [
  ...stok.where((o) => o.katalogId == katalogId),
  ...stok.where((o) => o.katalogId != katalogId),
];

/// Jenis inventaris yang boleh dipotong saat menerima rekomendasi (D-29).
///
/// Hanya nutrisi dan obat yang dipakai untuk perawatan; benih, media, dan
/// jenis lain tidak ditawarkan supaya stok tanam tidak ikut terpotong.
///
/// Nama jenis mengikuti data nyata (mis. `Nutrisi`, `Obat & Pestisida`), jadi
/// pencocokan memakai kata kunci, bukan nama persis. Keputusan D-31.
const Set<String> jenisPotongStok = <String>{'nutrisi', 'obat'};

bool _jenisCocok(String category) {
  final jenis = category.trim().toLowerCase();
  if (jenis.isEmpty) return false;
  return jenis == 'nutrisi' ||
      jenis.contains('nutrisi') ||
      jenis == 'obat' ||
      jenis.contains('obat') ||
      jenis.contains('pestisida');
}

/// `true` bila jenis inventaris boleh dipotong dari rekomendasi (D-29).
///
/// Nama jenis dari server bisa `Obat & Pestisida`, bukan hanya `obat`.
bool bolehPotongStok(String category) => _jenisCocok(category);

/// `true` bila satu baris inventaris boleh dipotong (D-31).
///
/// Barang yang punya `id_obat` atau `id_katalog` dikenali sebagai obat lewat
/// pengenal stabil, jadi tidak bergantung pada ejaan nama jenis.
bool bolehPotongStokRecord(InventoryRecord item) =>
    item.medicineId != null ||
    item.katalogId != null ||
    _jenisCocok(item.category);

/// Daftar stok yang boleh dipilih dari [records] aktif (D-29/D-31).
List<StockOption> stockOptionsDari(Iterable<InventoryRecord> records) =>
    <StockOption>[
      for (final r in records)
        if (r.active && bolehPotongStokRecord(r))
          StockOption(
            id: r.id,
            name: r.name,
            unit: r.unit,
            katalogId: r.katalogId,
            balance: r.balance,
          ),
    ];

/// Barang aktif dari inventaris yang sudah dimuat aplikasi. Kosong bila pengguna tidak boleh
/// memotong stok (backend mensyaratkan `inventaris:write`) atau belum ada sesi: provider
/// inventaris melempar galat tanpa sesi, dan itu tidak boleh meruntuhkan halaman rekomendasi.
List<StockOption> stockOptions(WidgetRef ref) {
  final permissions =
      ref.watch(sessionProvider.select((s) => s.user?.permissions)) ??
      const <String>[];
  if (!permissions.contains('inventaris:read') ||
      !permissions.contains('inventaris:write')) {
    return const [];
  }
  return stockOptionsDari(ref.watch(connectedInventoryProvider).records);
}

/// Isi lembar terima: catatan dan bahan dari stok (keduanya opsional).
typedef AcceptDecision = ({String? note, StockLineDraft? material});

/// Lembar terima. Kembali null bila dibatalkan.
Future<AcceptDecision?> showAcceptSheet(
  BuildContext context,
  PestRecommendation recommendation, {
  List<StockOption> stock = const [],
}) {
  return showModalBottomSheet<AcceptDecision>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AcceptSheet(recommendation: recommendation, stock: stock),
  );
}

class _AcceptSheet extends StatefulWidget {
  const _AcceptSheet({required this.recommendation, required this.stock});

  final PestRecommendation recommendation;
  final List<StockOption> stock;

  @override
  State<_AcceptSheet> createState() => _AcceptSheetState();
}

class _AcceptSheetState extends State<_AcceptSheet> {
  final _note = TextEditingController();
  final _amount = TextEditingController();
  StockOption? _item;

  @override
  void dispose() {
    _note.dispose();
    _amount.dispose();
    super.dispose();
  }

  /// Bahan boleh kosong; bila barang dipilih, jumlah wajib sah.
  bool get _valid => _item == null || normalizeQuantity(_amount.text) != null;

  /// Satu pilihan stok: nama + satuan, lalu sisa saldo di baris kedua.
  Widget _opsiStok(StockOption o) {
    final label = labelStokObat(o);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${o.name} (${o.unit})',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (label.isNotEmpty)
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: V2Type.caption.copyWith(
              color: o.habis ? V2Colors.red700 : V2Colors.muted,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final daftarStok = urutkanStok(
      widget.stock,
      widget.recommendation.medicine.id,
    );
    final amountError =
        item != null &&
            _amount.text.trim().isNotEmpty &&
            normalizeQuantity(_amount.text) == null
        ? 'Isi angka lebih dari 0, paling banyak 2 desimal.'
        : null;
    return Padding(
      padding: EdgeInsets.only(
        left: V2Space.xl,
        right: V2Space.xl,
        bottom: MediaQuery.of(context).viewInsets.bottom + V2Space.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pakai ${widget.recommendation.medicine.activeIngredient}?',
              style: V2Type.h2,
            ),
            const SizedBox(height: V2Space.sm),
            const Text(
              'Dicatat sebagai perawatan hari ini dan dipakai untuk rotasi berikutnya.',
              style: V2Type.body,
            ),
            if (widget.stock.isNotEmpty) ...[
              const SizedBox(height: V2Space.md),
              DropdownButtonFormField<String?>(
                initialValue: item?.id,
                isExpanded: true,
                itemHeight: 64,
                decoration: const InputDecoration(
                  labelText: 'Potong dari stok (opsional)',
                ),
                // Daftar pilihan memperlihatkan sisa stok tiap obat/nutrisi
                // supaya pengguna tahu saldo barang yang akan dipotong.
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Tidak memakai stok'),
                  ),
                  for (final o in daftarStok)
                    DropdownMenuItem<String?>(value: o.id, child: _opsiStok(o)),
                ],
                // Kolom terpilih tetap satu baris supaya isian tidak melar.
                selectedItemBuilder: (context) => [
                  const Text('Tidak memakai stok'),
                  for (final o in daftarStok)
                    Text(
                      '${o.name} (${o.unit})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
                onChanged: (id) => setState(() {
                  _item = id == null
                      ? null
                      : widget.stock.firstWhere((o) => o.id == id);
                }),
              ),
              if (item != null) ...[
                TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Jumlah (${item.unit})',
                    errorText: amountError,
                  ),
                ),
                if (labelStokObat(item).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: V2Space.xs,
                      left: V2Space.sm,
                    ),
                    child: Text(
                      labelStokObat(item),
                      style: V2Type.caption.copyWith(
                        color: item.habis ? V2Colors.red700 : V2Colors.muted,
                      ),
                    ),
                  ),
              ],
            ] else ...[
              const SizedBox(height: V2Space.md),
              // Bila tidak ada stok nutrisi/obat, jelaskan kenapa pilihan potong
              // stok tidak muncul alih-alih diam saja (D-29).
              const Text(
                'Belum ada stok nutrisi atau obat yang bisa dipotong.',
                style: V2Type.caption,
              ),
            ],
            TextField(
              controller: _note,
              maxLength: 500,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
              ),
            ),
            const SizedBox(height: V2Space.md),
            V2Button(
              label: 'Terima',
              expand: true,
              state: _valid ? V2ButtonState.normal : V2ButtonState.disabled,
              onPressed: _valid
                  ? () {
                      final note = _note.text.trim();
                      final chosen = _item;
                      Navigator.of(context).pop((
                        note: note.isEmpty ? null : note,
                        material: chosen == null
                            ? null
                            : StockLineDraft(
                                inventoryId: chosen.id,
                                amount: normalizeQuantity(_amount.text)!,
                                unit: chosen.unit,
                              ),
                      ));
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu rekomendasi yang membuka lembar terima/tolak lalu memanggil ViewModel.
///
/// Konsumer Riverpod karena "Terima" dengan potong stok mengubah saldo di server:
/// daftar stok, kartu "Stok menipis" di Beranda dan detail barang membaca
/// `connectedInventoryProvider`, jadi provider itu harus dimuat ulang supaya
/// angkanya tidak tertinggal (BUG-23).
class DecidableRecommendationCard extends ConsumerWidget {
  const DecidableRecommendationCard({
    super.key,
    required this.recommendation,
    required this.onAccept,
    required this.onReject,
    this.stock = const [],
    this.collapsible = false,
  });

  final PestRecommendation recommendation;
  final Future<String?> Function(
    String id, {
    String? note,
    List<StockLineDraft> materials,
  })
  onAccept;
  final List<StockOption> stock;
  final Future<String?> Function(
    String id,
    RejectReason? reason, {
    String? note,
  })
  onReject;

  /// Teruskan ke [RecommendationCard]: ringkasan yang bisa dibuka (BUG-32).
  final bool collapsible;

  /// Konfirmasi ulang sebelum menulis keputusan (Sesi 9): pop-up menampilkan
  /// spinner di tombolnya sampai proses selesai, lalu kartu menampilkan galat
  /// bila server menolak.
  Future<String?> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String label,
    required Future<String?> Function() run,
  }) async {
    String? error;
    try {
      final done = await showV2ActionDialog(
        context,
        title: title,
        body: body,
        primaryLabel: label,
        onConfirm: () async {
          error = await run();
        },
      );
      return done ? error : null;
    } catch (e) {
      return '$e';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = recommendation.id;
    return RecommendationCard(
      recommendation: recommendation,
      collapsible: collapsible,
      onAccept: () async {
        final decision = await showAcceptSheet(
          context,
          recommendation,
          stock: stock,
        );
        if (decision == null || !context.mounted) return null;
        final material = decision.material;
        return _confirm(
          context,
          title: 'Terima rekomendasi?',
          body:
              'Perawatan dengan ${recommendation.medicine.activeIngredient} '
              'akan dicatat hari ini dan dipakai untuk rotasi berikutnya.',
          label: 'Terima',
          run: () async {
            final error = await onAccept(
              id,
              note: decision.note,
              materials: material == null ? const [] : [material],
            );
            // Sukses + ada bahan = saldo berkurang di server; muat ulang daftar/saldo.
            if (error == null && material != null) {
              ref.invalidate(connectedInventoryProvider);
            }
            return error;
          },
        );
      },
      onReject: () async {
        final picked = await showRejectSheet(context);
        if (picked == null || !context.mounted) return null;
        return _confirm(
          context,
          title: 'Tolak rekomendasi?',
          body: rejectSummary(picked.reason, picked.note),
          label: 'Tolak',
          run: () => onReject(id, picked.reason, note: picked.note),
        );
      },
    );
  }
}

/// Kalimat konfirmasi sebelum penolakan dikirim. Catatan tanpa pilihan dicatat sebagai "lainnya".
String rejectSummary(RejectReason? reason, String? note) {
  final picked = reason ?? (note == null ? null : RejectReason.lainnya);
  if (picked == null) return 'Saran ditolak tanpa alasan.';
  return 'Alasan "${picked.label}" akan dicatat.';
}

/// Lembar penolakan; alasan boleh dikosongkan. Kembali null bila dibatalkan.
Future<({RejectReason? reason, String? note})?> showRejectSheet(
  BuildContext context,
) {
  return showModalBottomSheet<({RejectReason? reason, String? note})>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _RejectSheet(),
  );
}

class _RejectSheet extends StatefulWidget {
  const _RejectSheet();

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  RejectReason? _reason;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// Hanya "Alasan lain" yang menuntut catatan.
  bool get _valid =>
      !(_reason?.requiresNote ?? false) || _note.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: V2Space.xl,
        right: V2Space.xl,
        bottom: MediaQuery.of(context).viewInsets.bottom + V2Space.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Alasan menolak (opsional)', style: V2Type.h2),
            const SizedBox(height: V2Space.sm),
            RadioGroup<RejectReason>(
              groupValue: _reason,
              onChanged: (value) => setState(() => _reason = value),
              child: Column(
                children: [
                  for (final reason in RejectReason.values)
                    RadioListTile<RejectReason>(
                      contentPadding: EdgeInsets.zero,
                      title: Text(reason.label, style: V2Type.body),
                      value: reason,
                      // Ketuk lagi untuk membatalkan pilihan.
                      toggleable: true,
                    ),
                ],
              ),
            ),
            TextField(
              controller: _note,
              maxLength: 500,
              minLines: 1,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: _reason?.requiresNote == true
                    ? 'Catatan (wajib)'
                    : 'Catatan (opsional)',
              ),
            ),
            const SizedBox(height: V2Space.md),
            V2Button(
              label: 'Tolak saran',
              expand: true,
              state: _valid ? V2ButtonState.normal : V2ButtonState.disabled,
              onPressed: _valid
                  ? () {
                      final note = _note.text.trim();
                      Navigator.of(context).pop((
                        reason: _reason,
                        note: note.isEmpty ? null : note,
                      ));
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
