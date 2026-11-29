# Hasil — Sinkron disembunyikan, pop-up rusak palsu, daftar estimasi panen (sesi 17)

Tanggal: 29 November 2026 · Branch: `wild-fe`
Rencana: `mcdocs/perbaikan-sinkron-panen-rusak-plan.md` · Tasks:
`mcdocs/perbaikan-sinkron-panen-rusak-tasks.md`

Perubahan **front-end saja** (`apps/mobile/`). Backend tidak disentuh. Fitur
sinkron hanya disembunyikan dari UI; kode halaman, antrean, dan pengulangnya
tetap ada dan tetap diuji langsung.

## Ringkasan

| # | Permintaan | Hasil |
|---|---|---|
| 1 | Fitur sinkron tidak dipakai untuk sekarang | Baris menu "Sinkron" di tab Lainnya (petani) dan Profil (pegawai) dihapus, begitu juga banner offline/menunggu sinkron di Beranda. Halaman `V2SinkronPage` dan alur antreannya tetap ada, hanya pintu masuknya hilang. |
| 2 | Pop-up "Perubahan tersimpan" palsu saat keluar dari Detail kerusakan | `V2DetailKerusakanPage` menandai perubahan (`_berubah`) dan hanya mengembalikan laporan saat benar-benar diubah; keluar tanpa ubah mengembalikan `null`, jadi daftar tidak memunculkan toast. |
| 3 | Daftar estimasi panen mengikuti pola riwayat rotasi obat | Estimasi dikelompokkan per nama meja (header meja), ada pengurut `Terdekat panen` (bawaan) dan `Nama meja`, dan setiap ketukan kartu menuju **Detail tanaman** batch itu (bukan Detail meja / form Catat panen). |

## Rincian perubahan berkas

### 1. Sinkron disembunyikan

- `apps/mobile/lib/views/v2/pages/v2_akun_tab_page.dart`
  - Hapus `V2ListItem` "Sinkron" dari cabang petani dan pegawai.
  - Hapus properti `syncLabel`, `syncBadge`, `onOpenSync`; hapus import
    `v2_badge.dart` yang jadi tak terpakai; sesuaikan komentar kelas.
- `apps/mobile/lib/views/v2/pages/v2_beranda_page.dart`
  - Hapus blok banner offline/menunggu sinkron dari `_content()`.
  - Hapus `_openSync`, `_showSyncBanner`, `_syncBannerMessage`, `_queuedSync`.
  - Berhenti meneruskan `syncLabel`/`syncBadge`/`onOpenSync` ke `V2AkunTabView`.
  - Hapus import `v2_sinkron_data.dart` dan `v2_banner.dart`.
  - Properti publik `syncLabel`/`syncBadge`/`syncLink`/`syncReplayer` tetap ada
    karena masih diisi `v2_beranda_connected_page.dart`; hanya tampilannya yang
    tidak dipakai lagi.

### 2. Pop-up rusak palsu

- `apps/mobile/lib/views/v2/pages/v2_tanaman_rusak_page.dart`
  - `_V2DetailKerusakanPageState`: tambah `bool _berubah = false`.
  - `_ubah()` menyalakan `_berubah = true` setelah form ubah berhasil.
  - `_tutup()` menjadi `Navigator.of(context).pop(_berubah ? _kerusakan : null)`.
  - `_V2TanamanRusakPageState._bukaDetail` sudah no-op saat hasil `null`, jadi
    tidak perlu diubah.

### 3. Daftar estimasi panen

- `apps/mobile/lib/views/v2/components/v2_panen_data.dart`
  - `enum V2UrutEstimasi { terdekatPanen, meja }`.
  - `labelUrutEstimasi()` → `Terdekat panen` / `Nama meja`.
  - `urutkanEstimasi(items, urutan)`: `terdekatPanen` = siap panen dulu lalu hari
    terdekat; `meja` = nama meja A–Z, di dalam meja hari terdekat.
  - `V2KelompokEstimasi` + `kelompokkanEstimasiPerMeja(items)`: kelompok per
    nama meja, urutan grup mengikuti kemunculan pertama.
- `apps/mobile/lib/views/v2/pages/v2_panen_list_page.dart`
  - State `_urut` (bawaan `terdekatPanen`).
  - `_pengurut()`: label "Urutkan" + dua `V2Chip`.
  - `_isiEstimasi()`: render `Text(grup.label)` sebagai header meja lalu
    `V2GroupList` per grup. Baris memakai `title = labelTanaman`,
    `subtitle = labelRincian`, `quantity = labelHari`, badge "Siap panen".
  - `_bukaEstimasi()` (jatuh ke galeri): membuka `V2DetailTanamanPage` batch itu.
- `apps/mobile/lib/views/v2/connected/v2_meja_connected.dart`
  - Pembantu tulis bersama (dipindah dari state Detail meja): `v2IdKerusakan`,
    `v2SimpanCatatanTransfer`, `v2CatatKerusakan`, `v2UbahKerusakan`,
    `v2SelesaiRusak`, `v2CariRusak`.
  - `_V2MejaConnectedDetailPageState` kini memanggil pembantu itu.
  - Halaman baru `V2DetailTanamanConnectedPage` + rute `detailTanamanRoute` /
    `bukaDetailTanaman(tableId, transferId, preview)`. Membaca meja dari
    `connectedTableProvider` + `v2AllTransfersProvider` + `v2AllSowingsProvider`
    + `connectedInventoryProvider` + `damageProvider(tableId)`, lalu menyambung
    `onSimpanCatatan`/`onCatatRusak`/`onUbahRusak`.
- `apps/mobile/lib/views/v2/connected/v2_panen_connected.dart`
  - `V2PanenConnectedTab._bukaEstimasi`: semua baris memanggil
    `bukaDetailTanaman` (bukan `bukaDetailMeja` atau form Catat panen).

## Bukti uji

| Perintah | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test --concurrency=1` | **1000/1000 lulus**, tanpa gagal |
| `dart format` | 12 berkas yang disentuh bersih (0 churn) |

Uji baru:

- `test/v2_sinkron_disembunyikan_test.dart` (3 kasus): baris Sinkron hilang di
  petani & pegawai; banner Beranda offline hilang.
- `test/v2_panen_estimasi_group_test.dart` (6 kasus): kelompok per meja + urutan
  kemunculan; urut `terdekatPanen`/`meja`; header meja di layar; chip
  `Nama meja` mengubah urutan; jatuh ke galeri membuka Detail tanaman.

Uji lama yang diperbarui:

- `test/v2_panen_estimasi_connected_test.dart`: dari Detail meja ("Terisi 30") /
  form Catat panen → keduanya kini mengharapkan `V2DetailTanamanPage`.
- `test/v2_panen_estimasi_navigation_test.dart`: komentar disesuaikan; asersi
  penerusan batch tetap.
- `test/v2_tanaman_rusak_perbaikan_test.dart`: tambah 2 kasus toast (tanpa ubah →
  tanpa toast; sesudah ubah → toast).

### Bukti gagal di kode lama

Worktree bersih di HEAD `d732d87` (`/tmp/opencode/hs-old17`, salinan
`.dart_tool`), dijalankan lalu dihapus:

| Uji baru | Kode lama |
|---|---|
| 3 kasus `v2_sinkron_disembunyikan_test.dart` | **Gagal.** Baris "Sinkron" ditemukan di petani & pegawai; banner "…menunggu sinkron" ditemukan. |
| "keluar tanpa mengubah tidak memunculkan toast" | **Gagal.** Toast "Perubahan tersimpan" muncul (1 widget) walau tidak ada perubahan. |
| "keluar sesudah mengubah tetap memunculkan toast" | Lulus (perilaku lama memang begitu). |
| `v2_panen_estimasi_connected_test.dart`: kartu belum siap / siap → Detail tanaman | **Gagal.** 0 `V2DetailTanamanPage`; kode lama membuka Detail meja / form Catat panen. |
| "baris Estimasi memakai tanaman sebagai judul" | **Gagal.** Subjudul masih "Meja B7" (judul tanaman belum dipakai). |
| `v2_panen_estimasi_group_test.dart` | **Tidak bisa dikompilasi.** `kelompokkanEstimasiPerMeja`, `urutkanEstimasi`, `V2UrutEstimasi` belum ada. |

## Catatan

- **Batas fitur sinkron.** Hanya tampilan yang hilang. `V2SinkronPage`,
  `V2SyncQueue`, `V2SyncReplayer`, dan ujinya tetap utuh. Beranda tersambung
  masih mengisi `syncLink`/`syncLabel`/`syncBadge` (tidak dipakai lagi), supaya
  tidak ada perubahan kontrak yang lebih luas dari yang diminta.
- **Pengurut = kontrol urutan, bukan filter.** Grup meja sudah menjadi header,
  jadi tidak ada dropdown filter meja terpisah. Chip `Nama meja` mengurutkan
  grup A–Z; chip `Terdekat panen` mengembalikan urutan bawaan.
- **Subjudul baris estimasi.** Karena meja naik ke header kelompok, subjudul
  baris diisi `labelRincian` (rincian batch) seperti baris riwayat rotasi obat
  yang tidak mengulang tanggalnya; meja tidak diulang di tiap baris.
- **Form Catat panen tidak berubah.** Hanya jalur ketukan kartu estimasi yang
  beralih ke Detail tanaman; tombol footer "Catat panen" tetap membuka form.

## Uji manual di HP

Belum dilakukan. Langkahnya ada di `qa/manual_checklist.md`
(MC-FIX-80a..d), status `FIXED di kode, belum diuji ulang di HP`.
