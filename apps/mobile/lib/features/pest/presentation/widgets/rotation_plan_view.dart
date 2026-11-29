import 'package:flutter/material.dart';

import '../../../../views/v2/theme/v2_tokens.dart';
import '../../data/pest_models.dart';
import '../../data/stock_option.dart';

/// Urutan obat bergantian beserta sisa jatah semprot tiap cara kerja.
///
/// [stock] (opsional) menambahkan info stok inventaris pada langkah yang bahan
/// aktifnya cocok dengan barang obat. Langkah tanpa kecocokan dibiarkan apa
/// adanya supaya tidak ada klaim stok yang salah.
class RotationPlanView extends StatelessWidget {
  const RotationPlanView({
    super.key,
    required this.plan,
    this.stock = const [],
  });

  final RotationPlan plan;
  final List<StockOption> stock;

  static String detail(RotationStep step) {
    if (step.moaCode == null) return 'Tanpa batas semprot';
    final remaining = step.remaining;
    final moa = 'MoA ${step.moaCode}';
    return remaining == null ? moa : '$moa · sisa ${remaining}x';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: const Text('Urutan rotasi', style: V2Type.bodyStrong),
        ),
        for (final step in plan.steps) ...[
          const SizedBox(height: V2Space.sm),
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: V2Space.xl,
                  child: Text('${step.order}.', style: V2Type.body),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(step.activeIngredient, style: V2Type.body),
                      Text(detail(step), style: V2Type.caption),
                      ..._stokBaris(step),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: V2Space.sm),
        const Text('Maks. 2x per 30 hari.', style: V2Type.caption),
      ],
    );
  }

  List<Widget> _stokBaris(RotationStep step) {
    final opsi = stokUntukBahan(stock, step.activeIngredient);
    if (opsi == null) return const [];
    final label = labelStokObat(opsi);
    if (label.isEmpty) return const [];
    return [
      Text(
        label,
        style: V2Type.caption.copyWith(
          color: opsi.habis ? V2Colors.red700 : V2Colors.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    ];
  }
}
