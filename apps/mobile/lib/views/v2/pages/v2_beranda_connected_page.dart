import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/sync_queue_item.dart';
import '../../../data/services/local_kv_store.dart';
import '../../../data/services/notification_permission_service.dart';
import '../../../features/accounts/data/v2_employee_store.dart';
import '../../../viewmodels/connected_inventory_viewmodel.dart';
import '../../../viewmodels/connected_nursery_viewmodel.dart';
import '../../../viewmodels/connected_table_viewmodel.dart';
import '../../../viewmodels/session_viewmodel.dart';
import '../../../viewmodels/weather_viewmodel.dart';
import '../../../features/accounts/presentation/viewmodels/profile_viewmodel.dart';
import '../../../viewmodels/v2_beranda_viewmodel.dart';
import '../../../viewmodels/v2_penjualan_store.dart';
import '../../../viewmodels/v2_notification_read.dart';
import '../../../viewmodels/v2_sync_queue.dart';
import '../../../viewmodels/v2_sync_status.dart';
import '../components/v2_sinkron_data.dart';
import 'v2_sinkron_page.dart';
import '../connected/v2_beranda_notifikasi.dart';
import '../connected/v2_cuaca_connected.dart';
import '../connected/v2_inventaris_connected.dart';
import '../connected/v2_meja_connected.dart';
import '../connected/v2_rawat_connected.dart';
import '../connected/v2_tanam_connected.dart';
import 'v2_beranda_page.dart';
import 'v2_notification_permission_page.dart';
import 'v2_notifications_page.dart';
import 'v2_profile_detail_page.dart';

/// Beranda v2 yang diisi data nyata (frame 2.1–2.6).
///
/// Angka dan teks diambil dari provider yang sudah ada: semaian siap pindah
/// (penyemaian), stok menipis (inventaris), lubang terisi (meja), profil akun,
/// notifikasi, dan cuaca BMKG. Halaman ini yang dipakai `AppGate`; versi
/// fixture di `v2_beranda_page.dart` tetap dipakai galeri.
class V2BerandaConnectedPage extends ConsumerStatefulWidget {
  const V2BerandaConnectedPage({
    super.key,
    this.userName = 'Budi',
    this.fullName = 'Budi Santoso',
    this.username = 'sari.dewi',
    this.role = V2BerandaRole.petani,
    this.onLogOut,
  });

  final String userName;
  final String fullName;
  final String username;
  final V2BerandaRole role;
  final Future<void> Function()? onLogOut;

  @override
  ConsumerState<V2BerandaConnectedPage> createState() =>
      _V2BerandaConnectedPageState();
}

class _V2BerandaConnectedPageState
    extends ConsumerState<V2BerandaConnectedPage> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      final canReadProfile =
          ref.read(sessionProvider).user?.permissions.contains('profil:read') ??
          false;
      if (canReadProfile) {
        ref.read(profileViewModelProvider.notifier).load();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_sapaIzinNotifikasi());
    });
  }

  /// Minta izin notifikasi sekali setelah login nyata.
  ///
  /// Jalur login nyata langsung diganti `AppGate` ke Beranda, jadi frame 1.10
  /// tidak sempat tampil dari halaman login. Tanpa izin, pengingat tray tidak
  /// akan muncul; sapaan ini yang membuat notifikasi HP benar-benar bisa
  /// tampil. Dilewati di luar Android (dan karenanya di widget test), bila izin
  /// sudah ada, atau bila pengguna sudah menolak permanen.
  Future<void> _sapaIzinNotifikasi() async {
    // `Platform.isAndroid` (bukan `defaultTargetPlatform`) supaya widget test
    // di host tidak ikut membuka dialog izin: di `flutter test`
    // `defaultTargetPlatform` dilaporkan Android.
    if (kIsWeb || !Platform.isAndroid) return;
    if (await NotificationPermissionService.isGranted()) return;
    if (await NotificationPermissionService.isPermanentlyDenied()) return;
    // Sekali saja per pemasangan: "Nanti" dihormati sampai pengguna membuka
    // pengaturan sendiri (frame 11.3).
    final store = await LocalKvStore.open();
    const scope = 'notifikasi';
    const key = 'izin-diminta';
    if (store != null && await store.get(scope, key) == '1') return;
    await store?.set(scope, key, '1');
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      V2NotificationPermissionPage.route(
        onContinue: (context) => Navigator.of(context).maybePop(),
      ),
    );
    // Izin baru saja bisa berubah: hitung ulang daftar supaya pengingat yang
    // tadi ditahan tanpa izin langsung dikirim ke tray.
    if (mounted) ref.invalidate(v2BerandaNotifikasiProvider);
  }

  /// Membuka detail profil sendiri lalu menyegarkan kartu profil di beranda.
  /// Setelah username/password diubah, `clearLocalSession` melepas halaman ini
  /// sebelum push selesai, jadi pemeriksaan `mounted` penting.
  Future<void> _openProfile() async {
    var profile = ref.read(profileViewModelProvider).profile;
    if (profile == null) {
      // Sesi lama bisa belum memuat profil (mis. izin baru setelah layanan
      // diperbarui); coba muat sekali lagi sebelum menyerah.
      await ref.read(profileViewModelProvider.notifier).load();
      if (!mounted) return;
      profile = ref.read(profileViewModelProvider).profile;
      if (profile == null) {
        final message =
            ref.read(profileViewModelProvider).errorMessage ??
            'Profil belum termuat. Coba lagi.';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        return;
      }
    }
    final canDeactivate =
        ref
            .read(sessionProvider)
            .user
            ?.permissions
            .contains('profil:deactivate') ??
        false;
    await Navigator.of(context).push<void>(
      V2ProfileDetailPage.route(profile: profile, canDeactivate: canDeactivate),
    );
    if (!mounted) return;
    await ref.read(profileViewModelProvider.notifier).load();
  }

  /// Menyegarkan semua sumber kartu Beranda sesuai izin pengguna: semaian,
  /// stok, meja, cuaca, dan profil. Dipakai tarik-turun dan tombol di header.
  Future<void> _refresh() async {
    final permissions =
        ref.read(sessionProvider).user?.permissions ?? const <String>[];
    final tasks = <Future<void>>[
      ref.read(connectedTableProvider.notifier).refresh(),
      ref.read(weatherViewModelProvider.notifier).fetchWeatherData(),
    ];
    if (permissions.contains('penyemaian:read')) {
      tasks.add(ref.read(connectedNurseryProvider.notifier).refresh());
    }
    if (permissions.contains('inventaris:read')) {
      tasks.add(ref.read(connectedInventoryProvider.notifier).refresh());
    }
    if (permissions.contains('profil:read')) {
      tasks.add(ref.read(profileViewModelProvider.notifier).load());
    }
    await Future.wait(tasks);
  }

  /// Mengambil ulang sumber notifikasi (semaian + stok) lalu menyusun grup
  /// terbaru untuk halaman Notifikasi.
  Future<List<V2NotificationGroup>> _refreshNotifications() async {
    final permissions =
        ref.read(sessionProvider).user?.permissions ?? const <String>[];
    final tasks = <Future<void>>[];
    if (permissions.contains('penyemaian:read')) {
      tasks.add(ref.read(connectedNurseryProvider.notifier).refresh());
    }
    if (permissions.contains('inventaris:read')) {
      tasks.add(ref.read(connectedInventoryProvider.notifier).refresh());
    }
    await Future.wait(tasks);
    return v2BerandaNotifikasi(
      nursery: permissions.contains('penyemaian:read')
          ? ref.read(connectedNurseryProvider).records
          : const [],
      inventaris: permissions.contains('inventaris:read')
          ? ref.read(connectedInventoryProvider).activeRecords
          : const [],
      sudahDibaca: ref.read(v2NotificationReadProvider),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(v2BerandaDataProvider);
    // Muat viewmodel panen lebih awal supaya segmen Panen langsung tampil.
    ref.watch(v2PanenWarmupProvider);
    final profile = ref.watch(
      profileViewModelProvider.select((state) => state.profile),
    );
    final syncItems = ref.watch(v2SyncQueueProvider);
    final lastSync = ref.watch(v2SyncStatusProvider);
    final syncStatus = ref.read(v2SyncStatusProvider.notifier);
    final replayer = ref.watch(v2SyncReplayerProvider);
    // Satu sumber notifikasi untuk halaman "2.4" dan tray sistem. Provider-nya
    // sudah menjaga sesi kosong dan izin baca tiap sumber.
    final notifikasi = ref.watch(v2BerandaNotifikasiProvider);
    // Kirim pengingat yang belum dibaca ke tray notifikasi HP (Android).
    ref.watch(v2ReminderDeliveryProvider);
    final gagal = syncItems
        .where((item) => item.status == SyncQueueStatus.gagal)
        .length;
    final menunggu = syncItems.length - gagal;
    final state = switch (data) {
      V2BerandaData(loading: true) => V2BerandaState.loading,
      V2BerandaData(weatherUnavailable: true) =>
        V2BerandaState.weatherUnavailable,
      _ => V2BerandaState.ready,
    };

    final phone = profile?.noTelepon?.trim();
    final address = profile?.alamat?.trim();

    return V2BerandaPage(
      userName: widget.userName,
      fullName: profile?.nama ?? widget.fullName,
      username: profile?.username ?? widget.username,
      phone: phone == null || phone.isEmpty ? '-' : phone,
      address: address == null || address.isEmpty ? '-' : address,
      role: widget.role,
      state: state,
      siapPindahSubtitle: data.readySeedlingSubtitle,
      siapPindahCount: data.readySeedlingCount,
      lowStock: data.lowStockCount,
      filledHoles: data.filledHoles,
      // Selama cuaca dimuat tidak ada angka karangan; teks contoh hanya milik galeri.
      weatherTitle: data.weatherTitle ?? 'Memuat cuaca...',
      weatherSubtitle: data.weatherSubtitle ?? 'Prakiraan BMKG',
      heroTitle: data.heroTitle,
      heroSubtitle: data.heroSubtitle,
      heroValue: data.heroValue,
      heroTotal: data.heroTotal,
      // Kartu "Siklus berjalan" langsung membuka Detail meja meja terpilih
      // (permintaan client 29 Nov 2026), bukan halaman contoh 2.7.
      onOpenHeroTable: data.heroTableId == null
          ? null
          : () => Navigator.of(
              context,
            ).push(detailMejaRoute(tableId: data.heroTableId!)),
      employeeStore: ref.watch(v2EmployeeStoreProvider),
      penjualanStore: ref.watch(v2PenjualanStoreProvider),
      syncQueue: ref.watch(v2SyncQueueProvider.notifier),
      syncReplayer: replayer,
      saleRepairer: switch (ref.watch(v2PenjualanStoreProvider)) {
        final V2PenjualanRepairer repairer => repairer,
        _ => null,
      },
      tanamTabBuilder: (segmen, semaianStatus, onOpenSemaian) =>
          V2TanamConnectedTab(
            initialSegmen: segmen,
            initialSemaianStatus: semaianStatus,
            onOpenSemaian: onOpenSemaian,
            key: ValueKey('$segmen-$semaianStatus'),
          ),
      stokTabBuilder: (jenis, status) => V2InventarisConnectedTab(
        key: ValueKey('stok-${jenis?.name}-$status'),
        initialJenis: jenis,
        initialStatusIndex: status,
      ),
      rawatTab: const V2RawatConnectedTab(),
      onOpenWeather: () =>
          Navigator.of(context).push(V2CuacaConnectedPage.route()),
      syncLink: V2SyncLink(
        lastSyncedAt: lastSync,
        refresh: syncStatus.refresh,
        record: () => syncStatus.markSynced(trustLocal: true),
        syncNow: replayer == null
            ? null
            : (onProgress) => v2SyncRound(
                run: () => replayer.run(onProgress: onProgress),
                markSynced: syncStatus.markSynced,
              ),
      ),
      notificationGroups: notifikasi,
      onNotificationRead: (id) =>
          ref.read(v2NotificationReadProvider.notifier).markRead(id),
      onNotificationMarkAllRead: (ids) =>
          ref.read(v2NotificationReadProvider.notifier).markAll(ids),
      syncLabel: syncItems.isEmpty
          ? (lastSync == null
                ? 'Belum pernah sinkron'
                : 'Terakhir ${v2SinkronJam(lastSync)}')
          : '${syncItems.length} data menunggu',
      syncBadge: syncItems.isEmpty
          ? null
          : gagal > 0
          ? 'Gagal $gagal'
          : 'Antrean $menunggu',
      onLogOut: widget.onLogOut,
      onOpenProfile: _openProfile,
      onRefresh: _refresh,
      notificationsRefresh: _refreshNotifications,
    );
  }
}
