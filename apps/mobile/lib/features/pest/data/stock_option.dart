/// Satu barang inventaris yang bisa dipakai saat menerima rekomendasi obat.
class StockOption {
  const StockOption({
    required this.id,
    required this.name,
    required this.unit,
    this.katalogId,
    this.balance,
  });

  final String id;
  final String name;
  final String unit;

  /// Obat katalog yang ditautkan ke barang ini; null untuk nutrisi atau obat
  /// tanpa tautan.
  final String? katalogId;

  /// Saldo stok desimal (mis. `2` atau `2.5`); null bila tidak diketahui.
  final String? balance;

  /// True bila saldo tercatat nol.
  bool get habis =>
      balance != null && RegExp(r'^0(?:\.0+)?$').hasMatch(balance!);
}

/// Kalimat stok untuk ditampilkan, mis. `Stok: 2 botol` atau `Stok habis`.
/// Kosong bila saldo tidak diketahui.
String labelStokObat(StockOption o) {
  if (o.balance == null) return '';
  return o.habis ? 'Stok habis' : 'Stok: ${o.balance} ${o.unit}';
}
