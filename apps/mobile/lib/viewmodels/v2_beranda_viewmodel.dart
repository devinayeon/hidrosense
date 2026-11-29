import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/business_date.dart';
import '../data/models/inventory_record.dart';
import '../data/models/nursery_record.dart';
import '../data/models/table_record.dart';
import '../data/models/transfer_record.dart';
import '../models/weather_model.dart';
import 'connected_inventory_viewmodel.dart';
import 'connected_nursery_viewmodel.dart';
import 'connected_table_viewmodel.dart';
import 'panen_viewmodel.dart';
import 'session_viewmodel.dart';
import 'v2_transfers_viewmodel.dart';
import 'weather_viewmodel.dart';

/// Data nyata untuk beranda v2 (frame 2.1–2.6).
///
/// Hanya berisi angka dan teks yang mengisi susunan desain; pemetaan ke
/// keadaan frame (memuat / BMKG gagal) dilakukan di halaman penghubung supaya
/// provider ini tetap murni dan mudah diuji.
class V2BerandaData {
  const V2BerandaData({
    this.loading = false,
    this.weatherUnavailable = false,
    this.readySeedlingCount = 0,
    this.readySeedlingSubtitle = 'Belum ada semaian siap pindah',
    this.lowStockCount = '0',
    this.filledHoles = '0',
    this.heroTitle = 'Belum ada siklus',
    this.heroSubtitle = 'Mulai dari semai benih',
    this.heroValue = 0,
    this.heroTotal = v2BerandaUmurPanenHst,
    this.heroTableId,
    this.weatherTitle,
    this.weatherSubtitle,
  });

  /// Salah satu sumber masih memuat dan belum punya data sama sekali.
  final bool loading;

  /// Layanan BMKG mengembalikan galat (frame 2.6).
  final bool weatherUnavailable;

  /// Jumlah semaian aktif yang siap pindah.
  final int readySeedlingCount;

  /// Subjudul baris "Siap pindah", mis. `2 semaian, HSS 15`.
  final String readySeedlingSubtitle;

  /// Jumlah barang dengan stok di bawah minimum (termasuk yang habis), lintas
  /// jenis — sama dengan isi daftar yang dibuka kartu di Beranda.
  final String lowStockCount;

  /// Total lubang terisi dari semua meja aktif.
  final String filledHoles;

  /// Judul kartu hero siklus berjalan (nama meja terpilih).
  final String heroTitle;

  /// Subjudul kartu hero siklus berjalan: data tanaman meja terpilih
  /// (`terisi/lubang`, mis. `0/250`).
  final String heroSubtitle;

  /// HST (hari setelah tanam) tanaman paling lama di meja terpilih.
  final int heroValue;

  /// Total hari siklus dalam HST (umur panen, bawaan 45).
  final int heroTotal;

  /// Id meja yang ditampilkan kartu hero; null saat belum ada meja aktif.
  ///
  /// Dipakai Beranda tersambung untuk membuka Detail meja saat kartu diketuk
  /// (permintaan client 29 Nov 2026), menggantikan halaman contoh 2.7.
  final String? heroTableId;

  /// Judul kartu cuaca, mis. `Berawan, 29°C`. Null saat cuaca tak tersedia.
  final String? weatherTitle;

  /// Subjudul kartu cuaca, mis. `Curah hujan 0 mm`.
  final String? weatherSubtitle;
}

final v2BerandaDataProvider = Provider.autoDispose<V2BerandaData>((ref) {
  final user = ref.watch(sessionProvider.select((state) => state.user));
  if (user == null) return const V2BerandaData();

  final canReadNursery = user.permissions.contains('penyemaian:read');
  final nursery = canReadNursery
      ? ref.watch(connectedNurseryProvider)
      : const ConnectedNurseryState();

  final canReadInventory = user.permissions.contains('inventaris:read');
  final inventory = canReadInventory
      ? ref.watch(connectedInventoryProvider)
      : const ConnectedInventoryState();

  final canReadTables = user.permissions.contains('budidaya:read');
  final tables = canReadTables
      ? ref.watch(connectedTableProvider)
      : const TableState();

  // Batch pemindahan dipakai membaca HST tanaman di meja terpilih. Endpoint
  // `/pemindahan` butuh izin yang sama dengan meja (`budidaya:read`), jadi
  // hanya dibaca saat pengguna berhak; gagal baca jadi daftar kosong.
  final transfers = canReadTables
      ? ref.watch(v2AllTransfersProvider).valueOrNull ??
            const <TransferRecord>[]
      : const <TransferRecord>[];

  final canReadWeather = user.permissions.contains('cuaca:read');
  final weather = canReadWeather
      ? ref.watch(weatherViewModelProvider)
      : const WeatherState();

  final ready = nursery.records.where((item) => item.canTransfer).toList();
  final lowStock = berandaLowStockCount(inventory.activeRecords);
  final activeTables = tables.records.where((table) => table.isActive).toList();
  final filledHoles = activeTables.fold<int>(
    0,
    (sum, table) => sum + table.activePlants,
  );

  // Kartu "Siklus berjalan" mengikuti meja paling full (rasio terisi/lubang
  // tertinggi, seri diputus id meja) dan menampilkan HST tanaman paling lama
  // (permintaan client 29 Nov 2026). Tanpa meja aktif, kartu tetap kosong.
  final heroTable = v2PilihMejaHero(activeTables);

  final String heroTitle;
  final String heroSubtitle;
  final int heroValue;
  final String? heroTableId;
  if (heroTable != null) {
    heroTitle = heroTable.displayName;
    heroSubtitle = '${heroTable.activePlants}/${heroTable.holeCount}';
    heroValue = v2HstTerlamaDari(transfers, heroTable.id);
    heroTableId = heroTable.id;
  } else {
    heroTitle = 'Belum ada siklus';
    heroSubtitle = 'Mulai dari semai benih';
    heroValue = 0;
    heroTableId = null;
  }

  return V2BerandaData(
    loading: nursery.loading || inventory.isInitialLoading,
    weatherUnavailable: canReadWeather && weather.errorMessage != null,
    readySeedlingCount: ready.length,
    readySeedlingSubtitle: _readySubtitle(ready),
    lowStockCount: '$lowStock',
    filledHoles: '$filledHoles',
    heroTitle: heroTitle,
    heroSubtitle: heroSubtitle,
    heroValue: heroValue,
    heroTotal: v2BerandaUmurPanenHst,
    heroTableId: heroTableId,
    weatherTitle: _weatherTitle(weather.data),
    weatherSubtitle: _weatherSubtitle(weather.data),
  );
});

/// Umur panen HST bawaan untuk cincin siklus Beranda.
///
/// Sama dengan `v2MejaUmurPanenHst` di komponen meja: cincin penuh tepat saat
/// panen (HST 45).
const int v2BerandaUmurPanenHst = 45;

/// Meja untuk kartu "Siklus berjalan": paling full lebih dulu (rasio
/// terisi/lubang tertinggi), seri diputus oleh id meja terkecil
/// (permintaan client 29 Nov 2026).
TableRecord? v2PilihMejaHero(Iterable<TableRecord> tables) {
  final daftar = tables.toList()
    ..sort((a, b) {
      final rasio = b.occupancyRatio.compareTo(a.occupancyRatio);
      if (rasio != 0) return rasio;
      return _bandingIdMeja(a.id, b.id);
    });
  return daftar.isEmpty ? null : daftar.first;
}

/// Id meja dibandingkan sebagai angka bila keduanya angka, jika tidak teks.
int _bandingIdMeja(String a, String b) {
  final angkaA = int.tryParse(a);
  final angkaB = int.tryParse(b);
  if (angkaA != null && angkaB != null) return angkaA.compareTo(angkaB);
  return a.compareTo(b);
}

/// HST tanaman paling lama di [tableId] dari batch yang masih punya tanaman
/// aktif; dihitung dari tanggal pindah vs [hariIni] seperti Detail tanaman.
int v2HstTerlamaDari(
  Iterable<TransferRecord> transfers,
  String tableId, {
  DateTime? hariIni,
}) {
  final acuan = hariIni ?? jakartaToday();
  var terpanjang = 0;
  for (final transfer in transfers) {
    if (transfer.tableId != tableId || transfer.activePlants <= 0) continue;
    final pindah = DateTime.tryParse(transfer.transferDate);
    if (pindah == null) continue;
    final hst = _selisihHari(pindah, acuan);
    if (hst > terpanjang) terpanjang = hst;
  }
  return terpanjang;
}

/// Selisih hari tanggal saja, dalam UTC, supaya jam tidak menggeser HST.
int _selisihHari(DateTime awal, DateTime akhir) {
  final a = DateTime.utc(awal.year, awal.month, awal.day);
  final b = DateTime.utc(akhir.year, akhir.month, akhir.day);
  return b.difference(a).inDays;
}

/// Menghangatkan viewmodel panen selagi Beranda hidup.
///
/// Segmen Panen di tab Tanam memakai `panenViewModelProvider` yang sama, jadi
/// daftar estimasi dan riwayat sudah dimuat saat pertama dibuka, tanpa keadaan
/// memuat seperti Meja/Semaian. Provider ini tidak pernah berganti nilai, jadi
/// Beranda tidak dibangun ulang saat status panen berubah.
final v2PanenWarmupProvider = Provider.autoDispose<void>((ref) {
  final user = ref.watch(sessionProvider.select((state) => state.user));
  final canRead = user?.permissions.contains('panen:read') ?? false;
  if (canRead) ref.watch(panenViewModelProvider);
});

String _readySubtitle(List<SowingRecord> ready) {
  if (ready.isEmpty) return 'Belum ada semaian siap pindah';
  final hss = ready.first.hssText;
  return ready.length == 1
      ? '1 semaian, $hss'
      : '${ready.length} semaian, $hss';
}

String? _weatherTitle(WeatherData? data) {
  if (data == null) return null;
  return '${data.estimasiHujan}, ${data.suhu}°C';
}

String? _weatherSubtitle(WeatherData? data) {
  if (data == null) return null;
  return 'Curah hujan ${data.curahHujan}';
}

/// Barang yang dihitung kartu "Stok menipis" di Beranda.
///
/// Cakupannya sama dengan daftar yang dibuka kartu itu (saringan "Menipis" =
/// bukan aman): semua jenis barang yang **di bawah** stok minimum atau sudah
/// habis. Dengan begitu angka kartu selalu sama dengan jumlah baris daftar
/// (BUG-06); barang yang tepat di angka minimum tidak dihitung (BUG-03).
bool isBerandaLowStock(InventoryRecord item) => item.isLow || item.isOutOfStock;

/// Jumlah barang "Stok menipis" untuk kartu Beranda.
int berandaLowStockCount(Iterable<InventoryRecord> records) =>
    records.where(isBerandaLowStock).length;
