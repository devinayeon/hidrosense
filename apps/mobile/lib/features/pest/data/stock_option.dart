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

  /// True bila ada saldo yang bisa ditampilkan.
  bool get punyaStok => balance != null && !habis;
}

/// Barang inventaris yang tertaut ke katalog obat [katalogId].
///
/// Barang yang masih bersaldo didahulukan supaya stok habis tidak menutupi
/// barang lain yang tersedia.
StockOption? stokUntukKatalog(List<StockOption> stock, String katalogId) {
  StockOption? cadangan;
  for (final o in stock) {
    if (o.katalogId != katalogId) continue;
    cadangan ??= o;
    if (o.punyaStok) return o;
  }
  return cadangan;
}

/// Barang inventaris yang namanya cocok dengan bahan aktif [bahanAktif].
///
/// Rencana rotasi hanya membawa nama bahan aktif (tanpa `id_katalog`), jadi
/// pencocokan memakai nama barang: "Imidakloprid" cocok dengan
/// "Imidakloprid 200 SL". Hanya langkah yang cocok yang diberi info stok.
StockOption? stokUntukBahan(List<StockOption> stock, String bahanAktif) {
  final cari = bahanAktif.trim().toLowerCase();
  if (cari.isEmpty) return null;
  StockOption? cadangan;
  for (final o in stock) {
    if (!o.name.toLowerCase().contains(cari)) continue;
    cadangan ??= o;
    if (o.punyaStok) return o;
  }
  return cadangan;
}

/// Kalimat stok untuk ditampilkan, mis. `Stok: 2 botol` atau `Stok habis`.
/// Kosong bila saldo tidak diketahui.
String labelStokObat(StockOption o) {
  if (o.balance == null) return '';
  return o.habis ? 'Stok habis' : 'Stok: ${o.balance} ${o.unit}';
}
