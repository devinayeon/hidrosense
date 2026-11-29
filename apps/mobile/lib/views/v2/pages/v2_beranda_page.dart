import 'dart:async';

import 'package:flutter/material.dart';

import '../components/v2_akun_employee.dart';
import '../components/v2_akun_employee_store.dart';
import '../components/v2_inventaris_data.dart';
import '../components/v2_penjualan_store.dart';
import '../components/v2_rawat_data.dart';
import '../components/v2_semaian_data.dart';
import '../components/v2_beranda_hero.dart';
import '../components/v2_beranda_skeleton.dart';
import '../components/v2_beranda_stats.dart';
import '../theme/v2_tokens.dart';
import '../../../viewmodels/v2_penjualan_store.dart';
import '../../../viewmodels/v2_sync_queue.dart';
import '../../../viewmodels/v2_sync_replayer.dart';
import '../v2_roles.dart';
import '../widgets/v2_app_bar.dart';
import '../widgets/v2_checklist.dart';
import '../widgets/v2_dialog.dart';
import '../widgets/v2_icon.dart';
import '../widgets/v2_icon_button.dart';
import '../widgets/v2_list_item.dart';
import '../widgets/v2_refresh_button.dart';
import '../widgets/v2_tab_bar.dart';
import 'v2_akun_tab_page.dart';
import 'v2_cuaca_page.dart';
import 'v2_cycle_detail_page.dart';
import 'v2_employee_list_page.dart';
import 'v2_inventaris_detail_page.dart';
import 'v2_inventaris_form_page.dart';
import 'v2_inventaris_list_page.dart';
import 'v2_meja_detail_page.dart';
import 'v2_notifications_page.dart';
import 'v2_penjualan_list_page.dart';
import 'v2_rawat_foto_page.dart';
import 'v2_rawat_list_page.dart';
import 'v2_semaian_detail_page.dart';
import 'v2_semaian_form_page.dart';
import 'v2_semaian_list_page.dart';
import 'v2_sinkron_page.dart';

/// Peran pengguna dipakai lewat `v2_roles.dart`; di-ekspor ulang di sini supaya
/// pemanggil lama (`app_gate.dart`) tetap menemukannya di halaman beranda.
export '../v2_roles.dart' show V2BerandaRole;

/// Keadaan beranda yang punya frame sendiri di page 02.
enum V2BerandaState {
  /// Frame 2.1/2.2: data siap.
  ready,

  /// Frame 2.3: rangka kartu sebelum 2.1 tampil.
  loading,

  /// Frame 2.5: perangkat sedang offline, ada antrean sinkron.
  offline,

  /// Frame 2.6: layanan BMKG gagal, kartu cuaca menawarkan coba lagi.
  weatherUnavailable,
}

/// Beranda dari frame `2.1 Beranda (Petani)` sampai `2.6 BMKG tidak tersedia`.
///
/// Susunan siap: sapaan + bel (buka 2.4), kartu hero siklus (buka 2.7), baris
/// "Siap pindah", dua petak statistik, lalu kartu cuaca (khusus Petani).
/// Keadaan memuat, offline, dan BMKG gagal memakai susunan yang sama dengan
/// penyesuaian sesuai catatan alur tiap frame.
///
/// Tab terakhir juga memuat alur page 03 "Akun": Petani membuka "Lainnya"
/// (frame 3.1) dengan menu kelola akun pegawai, Pegawai membuka "Profil"
/// (frame 3.2) yang hanya bisa dibaca. Tab lain masih placeholder.
class V2BerandaPage extends StatefulWidget {
  const V2BerandaPage({
    super.key,
    this.userName = 'Budi',
    this.fullName = 'Budi Santoso',
    this.username = 'sari.dewi',
    this.phone = '0812 3456 7890',
    this.address = 'Jl. Melati 12, Malang',
    this.role = V2BerandaRole.petani,
    this.state = V2BerandaState.ready,
    this.siapPindahSubtitle = '1 semaian, HSS 17',
    this.siapPindahCount = 1,
    this.lowStock = '2',
    this.filledHoles = '400',
    this.heroTitle = _tableName,
    this.heroSubtitle = '23/60',
    this.heroValue = 23,
    this.heroTotal = 45,
    this.weatherTitle = 'Berawan, 29°C',
    this.weatherSubtitle = 'Hujan 14.00',
    this.initialEmployees = designEmployees,
    this.employeeStore,
    this.penjualanStore,
    this.syncQueue,
    this.syncReplayer,
    this.saleRepairer,
    this.syncLabel = 'Terakhir 09.40',
    this.syncBadge,
    this.syncLink,
    this.tanamTab,
    this.tanamTabBuilder,
    this.stokTabBuilder,
    this.rawatTab,
    this.onLowStock,
    this.onFilledHoles,
    this.notificationGroups,
    this.onNotificationRead,
    this.onNotificationMarkAllRead,
    this.onSiapPindah,
    this.onOpenCycleTable,
    this.onOpenHeroTable,
    this.onOpenWeather,
    this.onOpenProfile,
    this.onLogOut,
    this.onRefresh,
    this.notificationsRefresh,
  });

  /// Frame `2.3 Beranda memuat`.
  const V2BerandaPage.loading({
    super.key,
    this.userName = 'Budi',
    this.fullName = 'Budi Santoso',
    this.username = 'sari.dewi',
    this.phone = '0812 3456 7890',
    this.address = 'Jl. Melati 12, Malang',
    this.role = V2BerandaRole.petani,
    this.initialEmployees = designEmployees,
    this.onLowStock,
    this.onFilledHoles,
    this.notificationGroups,
    this.onNotificationRead,
    this.onNotificationMarkAllRead,
    this.onOpenWeather,
    this.onOpenProfile,
    this.onLogOut,
    this.notificationsRefresh,
  }) : employeeStore = null,
       penjualanStore = null,
       syncQueue = null,
       syncReplayer = null,
       saleRepairer = null,
       syncLabel = 'Terakhir 09.40',
       syncBadge = null,
       syncLink = null,
       tanamTab = null,
       tanamTabBuilder = null,
       stokTabBuilder = null,
       rawatTab = null,
       state = V2BerandaState.loading,
       siapPindahSubtitle = '1 semaian, HSS 17',
       siapPindahCount = 1,
       lowStock = '2',
       filledHoles = '400',
       heroTitle = _tableName,
       heroSubtitle = '23/60',
       heroValue = 23,
       heroTotal = 45,
       onSiapPindah = null,
       onOpenCycleTable = null,
       onOpenHeroTable = null,
       weatherTitle = 'Berawan, 29°C',
       onRefresh = null,
       weatherSubtitle = 'Hujan 14.00';

  /// Frame `2.5 Offline dan antrean sinkron`.
  const V2BerandaPage.offline({
    super.key,
    this.userName = 'Budi',
    this.fullName = 'Budi Santoso',
    this.username = 'sari.dewi',
    this.phone = '0812 3456 7890',
    this.address = 'Jl. Melati 12, Malang',
    this.role = V2BerandaRole.petani,
    this.initialEmployees = designEmployees,
    this.onLowStock,
    this.onFilledHoles,
    this.notificationGroups,
    this.onNotificationRead,
    this.onNotificationMarkAllRead,
    this.onOpenWeather,
    this.onOpenProfile,
    this.onLogOut,
    this.notificationsRefresh,
  }) : employeeStore = null,
       penjualanStore = null,
       syncQueue = null,
       syncReplayer = null,
       saleRepairer = null,
       syncLabel = 'Terakhir 09.40',
       syncBadge = null,
       syncLink = null,
       tanamTab = null,
       tanamTabBuilder = null,
       stokTabBuilder = null,
       rawatTab = null,
       state = V2BerandaState.offline,
       siapPindahSubtitle = '2 semaian, HSS 15',
       siapPindahCount = 2,
       lowStock = '3',
       filledHoles = '184',
       heroTitle = _tableName,
       heroSubtitle = '23/60',
       heroValue = 23,
       heroTotal = 45,
       onSiapPindah = null,
       onOpenCycleTable = null,
       onOpenHeroTable = null,
       weatherTitle = 'Berawan, 29°C',
       onRefresh = null,
       weatherSubtitle = 'Hujan 14.00';

  /// Frame `2.6 BMKG tidak tersedia`.
  const V2BerandaPage.weatherUnavailable({
    super.key,
    this.userName = 'Budi',
    this.fullName = 'Budi Santoso',
    this.username = 'sari.dewi',
    this.phone = '0812 3456 7890',
    this.address = 'Jl. Melati 12, Malang',
    this.role = V2BerandaRole.petani,
    this.initialEmployees = designEmployees,
    this.onLowStock,
    this.onFilledHoles,
    this.notificationGroups,
    this.onNotificationRead,
    this.onNotificationMarkAllRead,
    this.onOpenWeather,
    this.onOpenProfile,
    this.onLogOut,
    this.notificationsRefresh,
  }) : employeeStore = null,
       penjualanStore = null,
       syncQueue = null,
       syncReplayer = null,
       saleRepairer = null,
       syncLabel = 'Terakhir 09.40',
       syncBadge = null,
       syncLink = null,
       tanamTab = null,
       tanamTabBuilder = null,
       stokTabBuilder = null,
       rawatTab = null,
       state = V2BerandaState.weatherUnavailable,
       siapPindahSubtitle = '2 semaian, HSS 15',
       siapPindahCount = 2,
       lowStock = '3',
       filledHoles = '184',
       heroTitle = _tableName,
       heroSubtitle = '23/60',
       heroValue = 23,
       heroTotal = 45,
       onSiapPindah = null,
       onOpenCycleTable = null,
       onOpenHeroTable = null,
       weatherTitle = 'Berawan, 29°C',
       onRefresh = null,
       weatherSubtitle = 'Hujan 14.00';

  final String userName;

  /// Nama lengkap untuk kartu Profil di tab "Lainnya"/"Profil".
  final String fullName;
  final String username;
  final String phone;
  final String address;
  final V2BerandaRole role;
  final V2BerandaState state;
  final String siapPindahSubtitle;

  /// Jumlah semaian siap pindah; 0 menyembunyikan kartu "Siap pindah"
  /// (permintaan client 29 Nov 2026). Bawaan 1 untuk galeri.
  final int siapPindahCount;

  final String lowStock;
  final String filledHoles;
  final String heroTitle;
  final String heroSubtitle;
  final int heroValue;
  final int heroTotal;

  /// Teks kartu cuaca (frame 2.1/2.2); diisi data BMKG saat beranda tersambung.
  final String weatherTitle;
  final String weatherSubtitle;

  /// Daftar akun pegawai (alur 03). Disimpan di sini supaya tetap utuh saat
  /// berpindah tab, lalu diteruskan ke halaman daftar/ubah.
  final List<V2Employee> initialEmployees;

  /// Backend akun pegawai; null berarti galeri memakai [initialEmployees].
  final V2EmployeeStore? employeeStore;

  /// Backend penjualan; null berarti galeri memakai data contoh.
  final V2PenjualanStore? penjualanStore;

  /// Antrean sinkron nyata; null berarti galeri memakai data contoh 11.4.
  final V2SyncQueue? syncQueue;

  /// Pengirim ulang antrean; null berarti halaman 11 memakai simulasi.
  final V2SyncReplayer? syncReplayer;

  /// Penyiap form perbaikan penjualan (11.9) dari baris antrean nyata.
  final V2PenjualanRepairer? saleRepairer;

  /// Subjudul baris Sinkron di tab akun.
  final String syncLabel;

  /// Sambungan ke jam sinkron nyata; null di galeri (jam contoh desain).
  final V2SyncLink? syncLink;

  /// Lencana jumlah antrean di baris Sinkron; null berarti tanpa lencana.
  final String? syncBadge;

  /// Isi tab Tanam/Stok/Rawat versi backend; null berarti fixture galeri.
  ///
  /// Hanya halaman penghubung (`V2BerandaConnectedPage`) yang mengisinya,
  /// sehingga galeri tetap memakai data contoh per frame.
  final Widget? tanamTab;

  /// Versi tab Tanam yang bisa dibuka langsung ke segmen tertentu (0 Semaian,
  /// 1 Meja, 2 Panen). Dipakai kartu "Lubang terisi" membuka Tanam → Meja.
  ///
  /// [semaianStatus] meneruskan saringan segmen Semaian yang harus terpilih
  /// (0 Semua, 1 Siap pindah, 2 Selesai) supaya kartu "Siap pindah" membuka
  /// daftar dengan filter itu langsung aktif (permintaan client 29 Nov 2026).
  ///
  /// [onOpenSemaian] diberikan ke halaman turunan supaya tombol "Lihat semaian"
  /// bisa kembali ke dashboard lalu membuka segmen Semaian, tanpa menumpuk
  /// route baru di atas shell (BUG-FE navigasi).
  final Widget Function(
    int segmen,
    int semaianStatus,
    VoidCallback onOpenSemaian,
  )?
  tanamTabBuilder;

  /// Isi tab Stok versi backend; menerima jenis dan indeks keadaan terpilih
  /// supaya kartu "stok menipis" bisa langsung membuka Benih + Menipis.
  final Widget Function(V2JenisBarang? jenis, int statusIndex)? stokTabBuilder;

  final Widget? rawatTab;

  final VoidCallback? onLowStock;

  /// Membuka Tanam → Meja saat kartu "Lubang terisi" ditekan.
  final VoidCallback? onFilledHoles;

  /// Isi halaman "2.4 Notifikasi"; null berarti data contoh galeri.
  final List<V2NotificationGroup>? notificationGroups;

  /// Menyimpan satu notifikasi sebagai sudah dibaca (D-23).
  final ValueChanged<String>? onNotificationRead;

  /// Menyimpan semua notifikasi yang belum dibaca sebagai sudah dibaca.
  final ValueChanged<List<String>>? onNotificationMarkAllRead;

  /// Membuka daftar semaian siap pindah; null berarti halaman contoh galeri.
  final VoidCallback? onSiapPindah;

  /// Membuka meja siklus berjalan dari detail siklus; null berarti contoh.
  final VoidCallback? onOpenCycleTable;

  /// Membuka Detail meja saat kartu "Siklus berjalan" diketuk (permintaan
  /// client 29 Nov 2026). Null berarti galeri: kartu tetap membuka halaman
  /// contoh 2.7.
  final VoidCallback? onOpenHeroTable;

  /// Membuka halaman cuaca; null berarti halaman contoh galeri.
  final VoidCallback? onOpenWeather;

  /// Membuka detail profil sendiri dari menu "Akun saya".
  final VoidCallback? onOpenProfile;

  /// Menutup sesi (frame 3.3); diisi oleh `AppGate`.
  final Future<void> Function()? onLogOut;

  /// Menyegarkan data backend untuk konten Beranda dan tab Lainnya; null
  /// berarti galeri tanpa tarik-turun/tombol muat ulang.
  final Future<void> Function()? onRefresh;

  /// Mengambil ulang grup notifikasi dari backend saat halaman Notifikasi
  /// ditarik/tombol muat ulang ditekan; null berarti galeri tanpa refresh.
  final Future<List<V2NotificationGroup>> Function()? notificationsRefresh;

  static const String _tableName = 'Meja A2';

  @override
  State<V2BerandaPage> createState() => _V2BerandaPageState();
}

class _V2BerandaPageState extends State<V2BerandaPage> {
  late V2BerandaState _state = widget.state;
  late List<V2Employee> _employees = widget.initialEmployees;
  late List<V2SemaianItem> _semaian = designSemaian;
  late List<V2InventarisItem> _inventaris = designInventaris;
  late List<V2RawatItem> _riwayatRawat = designRawatRiwayat;
  late bool _rawatOffline = false;
  String? _rawatToast;
  Timer? _rawatToastTimer;
  int _activeTab = 0;

  /// Saringan awal tab Stok saat dibuka lewat kartu "stok menipis".
  ///
  /// Dinaikkan setiap permintaan supaya tab Stok dibangun ulang dengan
  /// saringan baru meskipun pengguna sudah pernah membuka tab itu.
  int _stokPermintaan = 0;
  V2JenisBarang? _stokJenis;
  int _stokStatus = 0;

  /// Segmen awal tab Tanam saat dibuka lewat kartu "Lubang terisi" (1 = Meja).
  int _tanamSegmen = 0;

  /// Saringan awal segmen Semaian saat dibuka lewat kartu "Siap pindah"
  /// (1 = Siap pindah). 0 = Semua.
  int _semaianStatus = 0;

  @override
  void dispose() {
    _rawatToastTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(V2BerandaPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) _state = widget.state;
    if (oldWidget.role != widget.role) {
      _activeTab = 0;
      _tanamSegmen = 0;
    }
  }

  bool get _petani => widget.role == V2BerandaRole.petani;

  /// Index tab "Lainnya" (Petani) atau "Profil" (Pegawai): tab terakhir.
  int get _akunIndex => v2TabsFor(widget.role).length - 1;

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _onTabTap(int index) {
    if (index == _akunIndex ||
        index == 0 ||
        index == v2TanamTabIndex ||
        index == v2StokTabIndex ||
        (index == v2RawatTabIndex && _petani)) {
      setState(() {
        _activeTab = index;
        // Ketukan langsung ke tab Tanam selalu mulai dari Semaian, bukan
        // segmen Meja yang dipakai kartu "Lubang terisi" sebelumnya (BUG-25).
        if (index == v2TanamTabIndex) {
          _tanamSegmen = 0;
          _semaianStatus = 0;
        }
        // Ketukan langsung ke tab Stok menampilkan semua barang lagi, bukan
        // saringan "Benih + Menipis" yang dipakai kartu Beranda.
        if (index == v2StokTabIndex) _resetStokFilter();
      });
      return;
    }
    _notice('Tab ${index + 1} alur v2 belum tersedia di halaman ini.');
  }

  /// Membuka tab Stok dengan saringan "Menipis" untuk semua jenis, sama dengan
  /// cakupan angka kartu "Stok menipis" di Beranda.
  void _openLowStock() {
    widget.onLowStock?.call();
    setState(() {
      _activeTab = v2StokTabIndex;
      // Semua jenis: kartu menghitung lintas jenis, jadi daftarnya pun begitu
      // supaya angka kartu sama dengan jumlah baris yang muncul (BUG-06).
      _stokJenis = null;
      _stokStatus = 1;
      _stokPermintaan++;
    });
  }

  void _resetStokFilter() {
    _stokJenis = null;
    _stokStatus = 0;
    _stokPermintaan++;
  }

  /// Membuka tab Tanam langsung ke segmen Meja saat kartu "Lubang terisi"
  /// ditekan (sebelumnya kartu ini mati).
  void _openFilledHoles() {
    widget.onFilledHoles?.call();
    setState(() {
      _activeTab = v2TanamTabIndex;
      _tanamSegmen = 1;
      _semaianStatus = 0;
    });
  }

  /// Membuka tab Tanam bagian Semaian dengan filter "Siap pindah" aktif saat
  /// kartu "Siap pindah" ditekan (permintaan client 29 Nov 2026).
  void _openSiapPindah() {
    setState(() {
      _activeTab = v2TanamTabIndex;
      _tanamSegmen = 0;
      _semaianStatus = 1;
    });
  }

  /// Kembali ke tab Tanam bagian Semaian tanpa push route baru. Dipakai tombol
  /// "Lihat semaian" dari Detail meja setelah seluruh route di atas dashboard
  /// ditutup (BUG-FE navigasi).
  void _openSemaianTab() {
    if (!mounted) return;
    setState(() {
      _activeTab = v2TanamTabIndex;
      _tanamSegmen = 0;
      _semaianStatus = 0;
    });
  }

  /// Buka alur foto tanaman 9.5 dari tab Rawat; hasilnya menyisip paling atas.
  Future<void> _fotoTanamanRawat() async {
    await Navigator.of(context).push<V2RawatItem>(
      V2RawatFotoPage.route(
        onSaved: (item) {
          if (!mounted) return;
          setState(() {
            _riwayatRawat = <V2RawatItem>[item, ..._riwayatRawat];
            _rawatOffline = _rawatOffline || item.antrean;
            // Frame 9.11 memunculkan toast setelah foto disimpan di HP.
            _rawatToast = item.foto ? 'Foto tersimpan di HP' : null;
          });
          _rawatToastTimer?.cancel();
          if (_rawatToast == null) return;
          _rawatToastTimer = Timer(const Duration(seconds: 3), () {
            if (mounted) setState(() => _rawatToast = null);
          });
        },
      ),
    );
  }

  void _openEmployees() {
    Navigator.of(context).push(
      V2EmployeeListPage.route(
        initialEmployees: _employees,
        onChanged: (employees) => setState(() => _employees = employees),
        store: widget.employeeStore,
      ),
    );
  }

  void _openSales() {
    Navigator.of(context).push(
      V2PenjualanListPage.route(
        store: widget.penjualanStore,
        syncQueue: widget.syncQueue,
        saleRepairer: widget.saleRepairer,
      ),
    );
  }

  /// Buka form 4.10 dari tab Stok; barang baru menyisip paling atas.
  Future<void> _openTambahBarang() async {
    final item = await Navigator.of(
      context,
    ).push<V2InventarisItem>(V2InventarisFormPage.route());
    if (!mounted || item == null) return;
    setState(() => _inventaris = [item, ..._inventaris]);
    _notice('Barang ditambahkan');
  }

  /// Buka detail 4.17 dari tab Stok; hasilnya menggantikan baris lama dan arsip
  /// yang baru selesai memberi tahu "X diarsipkan" (frame 4.27).
  Future<void> _openDetailBarang(V2InventarisItem item) async {
    final updated = await Navigator.of(
      context,
    ).push<V2InventarisItem>(V2InventarisDetailPage.route(item));
    if (!mounted || updated == null) return;
    setState(() {
      _inventaris = [
        for (final baris in _inventaris)
          if (baris.id == updated.id) updated else baris,
      ];
    });
    if (updated.arsip && !item.arsip) _notice('${updated.nama} diarsipkan');
  }

  /// Buka form 5.7 dari tab Tanam; semaian baru menyisip paling atas.
  Future<void> _openTambahSemaian() async {
    final item = await Navigator.of(
      context,
    ).push<V2SemaianItem>(V2SemaianFormPage.route());
    if (!mounted || item == null) return;
    setState(() => _semaian = [item, ..._semaian]);
    _notice('Semaian ditambahkan');
  }

  /// Buka detail 5.15 dari tab Tanam lewat ketukan baris.
  Future<void> _openDetailSemaian(V2SemaianItem item) async {
    final updated = await Navigator.of(
      context,
    ).push<V2SemaianItem>(V2SemaianDetailPage.route(item));
    if (!mounted || updated == null) return;
    setState(() {
      _semaian = [
        for (final baris in _semaian)
          if (baris.id == updated.id) updated else baris,
      ];
    });
  }

  Future<void> _confirmLogOut() async {
    final confirmed = await showV2Dialog(
      context,
      title: 'Keluar dari akun?',
      body: 'Anda perlu masuk lagi.',
      primaryLabel: 'Keluar',
      secondaryLabel: 'Batal',
    );
    if (confirmed != true || !mounted) return;
    final onLogOut = widget.onLogOut;
    if (onLogOut == null) {
      _notice('Keluar akun belum terhubung di pratinjau ini.');
      return;
    }
    await onLogOut();
  }

  /// Buka halaman notifikasi, lalu buka tujuan baris yang ditekan.
  ///
  /// Halaman mengembalikan [V2NotificationTarget] baris yang diketuk; Beranda
  /// yang tahu indeks tab, jadi perpindahan terjadi di sini (BUG-30).
  Future<void> _openNotifications() async {
    final target = await Navigator.of(context).push<V2NotificationTarget>(
      V2NotificationsPage.route(
        groups: widget.notificationGroups,
        onMarkRead: widget.onNotificationRead,
        onMarkAllRead: widget.onNotificationMarkAllRead,
        onRefresh: widget.notificationsRefresh,
      ),
    );
    if (!mounted || target == null) return;
    switch (target) {
      case V2NotificationTarget.semaian:
        setState(() {
          _activeTab = v2TanamTabIndex;
          _tanamSegmen = 0;
        });
      case V2NotificationTarget.stok:
        _openLowStock();
      case V2NotificationTarget.none:
        break;
    }
  }

  /// Ketukan kartu "Siklus berjalan": buka Detail meja meja terpilih.
  ///
  /// Beranda tersambung mengisi [onOpenHeroTable] dengan id meja nyata
  /// (permintaan client 29 Nov 2026), jadi halaman contoh 2.7 tidak dibuka dari
  /// kartu ini lagi. Tanpa callback:
  /// - Beranda tersambung tanpa meja aktif → tab Tanam segmen Meja (daftar
  ///   meja), bukan halaman siklus contoh;
  /// - galeri/pratinjau → halaman contoh 2.7 tetap bisa dipratinjau.
  void _openHero() {
    final openTable = widget.onOpenHeroTable;
    if (openTable != null) {
      openTable();
      return;
    }
    if (widget.tanamTabBuilder != null || widget.tanamTab != null) {
      _openFilledHoles();
      return;
    }
    _openCycleDetail();
  }

  /// Halaman contoh `2.7 Detail siklus` untuk galeri/pratinjau desain.
  void _openCycleDetail() {
    // Saat BMKG gagal, beranda menampilkan kartu "Coba lagi"; detail siklus
    // tidak boleh menampilkan cuaca contoh yang seolah tersedia. Pegawai tidak
    // punya izin `cuaca:read`, jadi baris cuaca disembunyikan agar tidak
    // menabrak 403 (keputusan SA: sembunyikan route terlarang).
    final cuacaTersedia =
        _petani && _state != V2BerandaState.weatherUnavailable;
    Navigator.of(context).push(
      V2CycleDetailPage.route(
        tableName: widget.heroTitle,
        value: widget.heroValue,
        total: widget.heroTotal,
        weatherTitle: cuacaTersedia ? widget.weatherTitle : null,
        weatherSubtitle: cuacaTersedia ? widget.weatherSubtitle : null,
        onOpenWeather: !cuacaTersedia
            ? null
            : widget.onOpenWeather ??
                  () => Navigator.of(context).push(V2CuacaPage.route()),
        onOpenTable:
            widget.onOpenCycleTable ??
            () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => V2MejaDetailPage.biasa()),
            ),
      ),
    );
  }

  void _retryWeather() => setState(() => _state = V2BerandaState.ready);

  @override
  Widget build(BuildContext context) {
    final tabs = v2TabsFor(widget.role);
    final akun = _activeTab == _akunIndex;
    final tanam = _activeTab == v2TanamTabIndex;
    final stok = _activeTab == v2StokTabIndex;
    final rawat = _petani && _activeTab == v2RawatTabIndex;
    return Theme(
      data: V2Theme.light,
      child: Scaffold(
        backgroundColor: V2Colors.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: akun
                    ? V2AkunTabView(
                        role: widget.role,
                        userName: widget.fullName,
                        username: widget.username,
                        phone: widget.phone,
                        address: widget.address,
                        onOpenEmployees: _petani ? _openEmployees : null,
                        onOpenProfile: widget.onOpenProfile,
                        onOpenSales: _petani ? _openSales : null,
                        onLogOut: _confirmLogOut,
                        onRefresh: widget.onRefresh,
                      )
                    : tanam
                    ? KeyedSubtree(
                        key: ValueKey('tanam-$_tanamSegmen-$_semaianStatus'),
                        child:
                            widget.tanamTabBuilder?.call(
                              _tanamSegmen,
                              _semaianStatus,
                              _openSemaianTab,
                            ) ??
                            widget.tanamTab ??
                            V2SemaianTabView(
                              items: _semaian,
                              onAdd: _openTambahSemaian,
                              onTapItem: _openDetailSemaian,
                            ),
                      )
                    : stok
                    ? KeyedSubtree(
                        key: ValueKey('stok-$_stokPermintaan'),
                        child:
                            widget.stokTabBuilder?.call(
                              _stokJenis,
                              _stokStatus,
                            ) ??
                            V2InventarisTabView(
                              items: _inventaris,
                              initialJenis: _stokJenis,
                              initialStatusIndex: _stokStatus,
                              onAdd: _openTambahBarang,
                              onTapItem: _openDetailBarang,
                            ),
                      )
                    : rawat
                    ? (widget.rawatTab ??
                          V2RawatTabView(
                            riwayat: _riwayatRawat,
                            offline: _rawatOffline,
                            toast: _rawatToast,
                            onFotoTanaman: _fotoTanamanRawat,
                          ))
                    : _refreshable(
                        SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            V2Space.xl,
                            V2Space.lg,
                            V2Space.xl,
                            V2Space.lg,
                          ),
                          child: _content(),
                        ),
                      ),
              ),
              V2TabBar(items: tabs, activeIndex: _activeTab, onTap: _onTabTap),
            ],
          ),
        ),
      ),
    );
  }

  /// Tarik-turun hanya aktif bila ada sumber data nyata.
  Widget _refreshable(Widget child) {
    final refresh = widget.onRefresh;
    if (refresh == null) return child;
    return RefreshIndicator(onRefresh: refresh, child: child);
  }

  Widget _content() {
    if (_state == V2BerandaState.loading) {
      return V2BerandaSkeleton(withWeather: _petani);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        V2ScreenHeader(
          title: 'Halo, ${widget.userName}',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.onRefresh != null)
                V2RefreshButton(onRefresh: widget.onRefresh),
              V2IconButton(
                icon: V2IconName.bell,
                onPressed: _openNotifications,
                semanticLabel: 'Notifikasi',
              ),
            ],
          ),
        ),
        const SizedBox(height: V2Space.lg),
        V2BerandaHero(
          title: widget.heroTitle,
          subtitle: widget.heroSubtitle,
          value: widget.heroValue,
          total: widget.heroTotal,
          onTap: _openHero,
        ),
        const SizedBox(height: V2Space.lg),
        // Kartu hanya muncul saat ada semaian siap pindah (permintaan client
        // 29 Nov 2026); 0 berarti tidak ada yang perlu ditindak.
        if (widget.siapPindahCount > 0) ...[
          V2ListItem(
            icon: V2IconName.sprout,
            title: 'Siap pindah',
            subtitle: widget.siapPindahSubtitle,
            onTap: () {
              if (widget.onSiapPindah != null) {
                widget.onSiapPindah!();
                return;
              }
              if (widget.tanamTabBuilder != null || widget.tanamTab != null) {
                _openSiapPindah();
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute<V2SemaianItem>(
                  builder: (_) => V2SemaianDetailPage.siapPindah(),
                ),
              );
            },
          ),
          const SizedBox(height: V2Space.lg),
        ],
        V2BerandaStats(
          lowStock: widget.lowStock,
          filledHoles: widget.filledHoles,
          onLowStock: _openLowStock,
          onFilledHoles: _openFilledHoles,
        ),
        if (_petani) ...[
          const SizedBox(height: V2Space.lg),
          if (_state == V2BerandaState.weatherUnavailable)
            V2WeatherCard(
              title: 'Cuaca BMKG',
              subtitle: 'Tidak tersedia',
              state: V2WeatherCardState.unavailable,
              onRetry: _retryWeather,
            )
          else
            V2WeatherCard(
              title: widget.weatherTitle,
              subtitle: widget.weatherSubtitle,
              // Pintu masuk yang sama dengan hero/detail siklus: aplikasi nyata
              // memakai `onOpenWeather` (halaman Cuaca connected, BMKG nyata).
              // Sebelumnya kartu ini membuka halaman contoh desain sehingga
              // tanggal prakiraan tertinggal (16/17/18 Nov) dan lokasinya beda
              // dari pintu lain (BUG-26).
              onTap:
                  widget.onOpenWeather ??
                  () => Navigator.of(context).push(V2CuacaPage.route()),
            ),
        ],
      ],
    );
  }
}
