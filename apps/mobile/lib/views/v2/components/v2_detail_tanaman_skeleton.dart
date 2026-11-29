import 'package:flutter/material.dart';

import '../theme/v2_tokens.dart';
import '../widgets/v2_skeleton.dart';

/// Rangka Detail tanaman sebelum data batch termuat.
///
/// Mengikuti susunan halaman siap: kartu ringkasan biru, kartu info dua baris,
/// lalu baris "Tanaman rusak". Dipakai [V2DetailTanamanConnectedPage] supaya
/// layar tidak menampilkan spinner berputar di tengah.
class V2DetailTanamanSkeleton extends StatelessWidget {
  const V2DetailTanamanSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        V2Space.xl,
        V2Space.sm,
        V2Space.xl,
        V2Space.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const V2Skeleton.block(height: 188, radius: V2Radius.sheet),
          const SizedBox(height: V2Space.lg),
          const V2Skeleton.block(height: 132, radius: V2Radius.card),
          const SizedBox(height: V2Space.lg),
          const V2Skeleton.block(height: 80, radius: V2Radius.card),
        ],
      ),
    );
  }
}
