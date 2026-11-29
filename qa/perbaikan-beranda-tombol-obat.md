# Hasil — Beranda tidak reload saat resume, loading tombol navigasi, status semaian, stok obat di rekomendasi, skeleton Detail tanaman (sesi 18)

Tanggal: 29 November 2026 · Branch: `wild-fe`
Rencana: `mcdocs/perbaikan-beranda-tombol-obat-plan.md` · Tasks:
`mcdocs/perbaikan-beranda-tombol-obat-tasks.md`

Perubahan **front-end saja** (`apps/mobile/`). Backend tidak disentuh.

## Ringkasan

| # | Permintaan | Hasil |
|---|---|---|
| 1 | Beranda memuat ulang sendiri setelah laci notifikasi dibuka/tutup | Pemicunya `AppLifecycleListener.onResume`, yang juga jalan pada `inactive → resumed`. Diganti `AppResumeRefresher`: hanya memuat ulang setelah aplikasi benar-benar `paused`, dan paling sering sekali per 60 detik. |
| 2 | Status loading pada tombol navigasi yang lambat | Widget baru `V2NavigationButton` (dan `V2NavigationListItem` untuk "Akun saya") menampilkan spinner selama aksi async berjalan, termasuk preload sebelum layar tujuan. Dipasang di 9 pintu masuk yang diminta. |
| 3 | Menu Ubah semaian: hapus isian status | Kolom "Status", sheet "Pilih status", dialog "Tandai selesai?", dan pengiriman `status` dihapus. Menyimpan hanya mengubah jumlah benih dan keterangan. |
| 4 | Stok obat pada pilihan saat menerima rekomendasi | Daftar "Potong dari stok" di lembar Terima menampilkan sisa saldo tiap obat/nutrisi ("Stok: 2 botol" / "Stok habis") supaya pengguna tahu saldo barang yang akan dipotong; setelah dipilih, jumlah yang diisi juga diikuti baris saldo. |
| 5 | Detail tanaman dari dashboard Panen masih spinner | Placeholder `CircularProgressIndicator` diganti skeleton (`V2DetailTanamanSkeleton`); pesan "Batch ini sudah tidak ada di meja." tetap untuk data yang hilang. |

## Rincian perubahan berkas

### 1. Beranda tidak reload saat resume

- `apps/mobile/lib/core/app_resume.dart` (baru) — `AppResumeRefresher`:
  - `onPause` menandai aplikasi benar-benar di latar.
  - `onResume` hanya memanggil `onRefresh` bila sebelumnya `paused` (laci
    notifikasi, dialog izin, control center yang hanya `inactive`/`hidden`
    diabaikan).
  - `_lastRefresh` diinisialisasi saat listener dibuat dan diperbarui tiap
    muat ulang; jeda minimal `minInterval` = 60 detik (bisa diatur untuk uji).
  - `onResume` opsional tetap dipanggil tiap kembali dari latar tanpa batas
    waktu untuk efek ringan (menjadwal ulang timer tengah malam).
- `apps/mobile/lib/viewmodels/connected_nursery_viewmodel.dart` — ganti
  `AppLifecycleListener(onResume: refresh)` dengan `AppResumeRefresher`.
- `apps/mobile/lib/viewmodels/panen_viewmodel.dart` — sama; `onResume`
  menjadwal ulang timer tengah malam.
- `apps/mobile/lib/viewmodels/damage_viewmodel.dart` — sama.
- Import `package:flutter/widgets.dart` yang tak terpakai lagi dibuang dari
  `panen_viewmodel.dart` dan `damage_viewmodel.dart`.

### 2. Loading tombol navigasi

- `apps/mobile/lib/views/v2/widgets/v2_navigation_button.dart` (baru):
  - `V2NavigationButton`: membungkus `V2Button`, `state: loading` selama
    `onPressed` (async atau sinkron) belum selesai, dan menahan ketukan ganda.
  - `V2NavigationListItem`: membungkus `V2ListItem`, menampilkan spinner di
    ujung kanan selama `onTap` async berjalan.
- Dipasang di:
  - `v2_semaian_list_page.dart` — "Tambah semaian".
  - `v2_meja_list_page.dart` — "Tambah meja".
  - `v2_panen_list_page.dart` — "Catat panen"/"Lihat semaian".
  - `v2_inventaris_list_page.dart` — "Tambah barang".
  - `v2_rawat_list_page.dart` — "Foto tanaman" dan "Riwayat rotasi".
  - `v2_akun_tab_page.dart` — baris "Akun saya" (Ubah profil).
  - `v2_employee_list_page.dart` — "Tambah pegawai".
  - `v2_penjualan_list_page.dart` — "Catat penjualan".
  - `v2_panen_detail_page.dart` dan `v2_meja_detail_page.dart` — "Catat
    penjualan"/"Catat panen" yang juga membuka layar lambat.
- Handler lama (`VoidCallback?`) tetap dipakai; handler null tetap memberi
  tombol nonaktif atau jatuh ke no-op seperti sebelumnya supaya galeri tidak
  berubah tampilan.

### 3. Status semaian dihapus

- `apps/mobile/lib/views/v2/pages/v2_semaian_edit_page.dart`
  - Hapus `V2SelectField(label: 'Status')`, `_pickStatus()`,
    `_konfirmasiSelesai()`, state `_selesai`, dan `previewTandaiSelesai`.
  - `_simpan()` tidak lagi mengirim `selesai:`.
  - Teks bantuan menjadi "Tanggal, bahan, dan status tidak bisa diubah."
  - Import `v2_bottom_sheet.dart`, `v2_option_row.dart`, dan
    `v2_select_field.dart` dibuang.
- `apps/mobile/lib/views/v2/connected/v2_semaian_connected.dart` — berhenti
  mengirim `status: 'selesai'` sebagai `SowingDraft.status`.
- `apps/mobile/lib/views/v2/pages/v2_gallery_page.dart` — baris galeri "Tandai
  selesai (5.28)" dihapus karena frame itu sudah tidak ada.

### 4. Stok obat pada pilihan lembar terima

Revisi client 29 Nov 2026: info stok bukan di kartu rekomendasi, melainkan di
daftar obat/nutrisi yang bisa dipotong saat pengguna menerima rekomendasi
(opsi "Potong dari stok"), supaya pengguna tahu sisa stok barang yang dipilih.

- `apps/mobile/lib/features/pest/data/stock_option.dart` (baru) — `StockOption`
  pindah ke sini, ditambah `balance` (saldo desimal) serta turunan `habis`.
  Pembantu `labelStokObat(option)` — `Stok: 2 botol` / `Stok habis` / kosong.
- `apps/mobile/lib/features/pest/presentation/widgets/decision_sheets.dart`
  - `StockOption` lama dihapus (di-reexport dari `stock_option.dart`) supaya
    pemanggil lama tetap jalan.
  - `stockOptionsDari` mengisi `balance` dari `InventoryRecord`.
  - `_AcceptSheet`: tiap pilihan di dropdown "Potong dari stok" memakai baris
    dua tingkat (`_opsiStok`) — nama + satuan, lalu sisa saldo; barang habis
    berwarna merah. Kolom terpilih tetap satu baris (`selectedItemBuilder`).
  - Setelah barang dipilih, di bawah isian "Jumlah" ditampilkan saldo barang
    itu agar pengguna tidak memotong lebih dari sisa.
- `apps/mobile/lib/features/pest/presentation/widgets/recommendation_card.dart`
  dan `rotation_plan_view.dart` tidak lagi membawa `stock`; info stok di
  kartu/urutan rotasi dikembalikan seperti semula.

### 5. Skeleton Detail tanaman

- `apps/mobile/lib/views/v2/components/v2_detail_tanaman_skeleton.dart` (baru) —
  rangka kartu ringkasan biru, kartu info, dan baris "Tanaman rusak" memakai
  `V2Skeleton`.
- `apps/mobile/lib/views/v2/connected/v2_meja_connected.dart` —
  `_placeholder(menunggu: true)` menampilkan `V2DetailTanamanSkeleton`, bukan
  `CircularProgressIndicator`.

## Bukti uji

| Perintah | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test --concurrency=1` | **1011/1011 lulus**, tanpa gagal |
| `dart format` | berkas yang disentuh bersih (0 churn) |

Uji baru:

- `test/app_resume_test.dart` (1 kasus): laci notifikasi (`inactive → resumed`)
  tidak memuat ulang; kembali dari latar (`paused → resumed`) memuat ulang;
  resume kedua dalam 60 detik ditahan; setelah 60 detik memuat ulang lagi.
- `test/v2_navigation_button_test.dart` (4 kasus): loading selama handler async;
  ketukan ganda ditahan; handler sinkron; tombol tanpa handler nonaktif;
  spinner baris `V2NavigationListItem`.
- `test/v2_semaian_edit_tanpa_status_test.dart` (1 kasus): tidak ada isian
  "Status"/"Pilih status"; simpan hanya mengubah jumlah dan keterangan; status
  semaian tidak berubah.
- `test/pest_widgets_test.dart` (+4 kasus, revisi): daftar pilihan "Potong dari
  stok" menampilkan "Stok: 250 ml"/"Stok: 2 botol"; barang tanpa saldo tetap
  bisa dipilih tanpa baris stok; barang habis berlabel "Stok habis"; unit
  `labelStokObat`.
- `test/v2_panen_estimasi_connected_test.dart` (+1 kasus): Detail tanaman
  menampilkan skeleton (bukan spinner) selagi batch belum termuat, lalu berganti
  ke Detail tanaman setelah data tiba.

Uji lama yang diperbarui:

- `test/growth_mutation_regression_test.dart` dan
  `test/nursery_remediation_test.dart`: kini menegaskan laci notifikasi tidak
  memuat ulang, dan resume sungguhan setelah >60 detik tetap memuat ulang.

### Bukti gagal di kode lama

Worktree bersih di HEAD `bc6da13` (`/tmp/opencode/hs-old18`, salinan
`.dart_tool`), dijalankan lalu dihapus:

| Uji | Kode lama |
|---|---|
| `growth_mutation_regression_test.dart` (kasus resume) | **Gagal.** Kode lama memuat ulang pada `inactive → resumed`, jadi hitungan baca melebihi harapan. |
| `nursery_remediation_test.dart` (kasus resume) | **Gagal.** `reads` bertambah saat laci notifikasi dibuka/tutup. |
| `v2_semaian_edit_tanpa_status_test.dart` | **Gagal.** Isian "Status" masih ditemukan di form Ubah semaian. |
| `app_resume_test.dart`, `v2_navigation_button_test.dart`, kasus stok di `pest_widgets_test.dart`, kasus skeleton di `v2_panen_estimasi_connected_test.dart` | **Tidak bisa dikompilasi.** `AppResumeRefresher`, `V2NavigationButton`, `StockOption.balance`/`labelStokObat`, dan `V2DetailTanamanSkeleton` belum ada. |

Revisi item 4 (stok di daftar pilihan lembar terima), worktree bersih di HEAD
`d39b568` (`/tmp/opencode/hs-rev18`), dijalankan lalu dihapus:

| Uji | Kode lama |
|---|---|
| `pest_widgets_test.dart` → "daftar pilihan menampilkan sisa saldo tiap obat/nutrisi" | **Gagal.** Dropdown "Potong dari stok" belum menampilkan baris saldo. |
| `pest_widgets_test.dart` → "barang habis diberi label Stok habis di daftar" | **Gagal.** Tidak ada label "Stok habis" di pilihan. |

## Catatan

- **Batas resume.** Resume hanya memuat ulang bila aplikasi sempat `paused`;
  membuka/menutup laci notifikasi tidak lagi menyentuh data. Tarik-turun dan
  tombol muat ulang di Beranda tetap bekerja seperti biasa.
- **Jeda 60 detik.** Bukan cache data baru: data tetap dari server, hanya
  frekuensi muat ulang saat bolak-balik aplikasi yang dibatasi. Timer tengah
  malam tidak terpengaruh.
- **Loading tombol** berhenti saat handler selesai. Untuk navigasi yang
  menunggu layar tujuan ditutup (mis. `await Navigator.push`), spinner hanya
  terlihat selama preload karena tombol tertutup layar tujuan.
- **Stok obat** tampil di daftar "Potong dari stok" (lembar Terima) hanya bila
  pengguna punya akses inventaris (`stockOptions` terisi). Barang tanpa saldo
  tetap bisa dipilih tanpa baris stok; barang habis ditandai "Stok habis" agar
  tidak memotong barang kosong.
- **Status semaian** tidak bisa diubah dari aplikasi lagi; perubahan status
  menjadi urusan backend/alur lain.

## Uji manual di HP

Belum dilakukan. Langkahnya ada di `qa/manual_checklist.md`
(MC-FIX-81a..e), status `FIXED di kode, belum diuji ulang di HP`.