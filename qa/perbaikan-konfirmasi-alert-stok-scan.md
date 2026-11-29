# Hasil — Tombol batal saat loading, batas stok minimum, alert pop-up atas, overlay scan hama (sesi 21)

Tanggal: 29 November 2026 · Branch: `wild-fe`
Rencana: `mcdocs/perbaikan-konfirmasi-alert-stok-scan-plan.md` · Tasks:
`mcdocs/perbaikan-konfirmasi-alert-stok-scan-tasks.md`

Perubahan **front-end saja** (`apps/mobile/`). Backend tidak disentuh.

## Ringkasan

| # | Permintaan | Hasil |
|---|---|---|
| 1 | Tombol batal di pop-up konfirmasi harus hilang begitu tombol utama ditekan (fase loading) | `showV2ActionDialog` kini menghilangkan tombol batal dari tata letak selama proses berjalan, bukan hanya mematikannya. Dialog baru menutup setelah proses selesai. |
| 2 | Form Stok: stok minimum boleh sama dengan stok awal, tidak boleh lebih | Validasi `_stokMinErrorFor` hanya menolak `>`; pesannya menjadi `Stok minimum tidak boleh lebih dari <batas>.` Aturan sama berlaku di mode tambah (vs stok awal) dan mode ubah (vs stok tersedia). |
| 3 | Alert setelah proses (berhasil/galat) jadi pop-up melayang di atas, lebih besar, hilang otomatis | Komponen baru `v2_top_toast.dart`; seluruh `SnackBar` umpan balik proses dan helper `_pesan`/`_showToast`/`_segarkan`/`_notice`/`_snack` diganti toast atas (sukses hijau, galat merah, info charcoal). |
| 4 | Foto hasil scan hama: hapus seluruh overlay (kotak + label nama + %) | `_PhotoPreviewWithDetections` menjadi `_PhotoPreview` tanpa `CustomPaint`/painter/proyeksi. Foto tampil bersih; rincian hama tetap di kartu hasil di bawah foto. |

## Rincian perubahan berkas

### 1. Tombol batal saat loading

- `apps/mobile/lib/views/v2/widgets/v2_dialog.dart`
  - `_V2ActionDialogBodyState.build`: `secondaryLabel: _running ? null :
    widget.secondaryLabel` — tombol batal **hilang** (bukan tombol mati) selama
    `_running`. `onSecondary` tetap null saat berjalan sebagai sabuk pengaman.
  - Komentar `showV2ActionDialog` diperbarui: "tombol batal dihilangkan, tombol
    kembali ditahan, dialog tidak bisa ditutup lewat barrier".
  - Semua tombol proses (Simpan/Arsipkan/Catat/Tambah/Aktifkan/Nonaktifkan/
    Pindahkan) memakai primitif ini; pop-up konfirmasi tanpa loading
    (`showV2Dialog`) tidak berubah.

### 2. Batas stok minimum

- `apps/mobile/lib/views/v2/pages/v2_inventaris_form_page.dart`
  - `_stokMinErrorFor`: `angka! >= stokAwal` → `angka! > stokAwal`; pesan
    `Stok minimum tidak boleh lebih dari $batasLabel.` (sebelumnya "harus kurang
    dari").
  - Mode tambah mengirim `batasLabel = 'stok awal'`; mode ubah (saat minimum
    diubah) mengirim `stok tersedia`. Minimum == batas kini diterima.
  - `statusStok` (`components/v2_inventaris_data.dart`) memakai `jumlah <
    minimum`, jadi minimum == jumlah tetap dianggap aman — tidak ada perubahan.
  - SnackBar galat simpan pada halaman ini ikut diganti toast atas (lihat item 3).

### 3. Alert pop-up atas

- `apps/mobile/lib/views/v2/widgets/v2_top_toast.dart` (**baru**)
  - `showV2TopToast(context, message, {tone, duration})`: menaruh satu
    `OverlayEntry` di root overlay, **dipaku di atas layar** (`Positioned(top: 0)`
    + `SafeArea`), masuk dengan slide + fade, hilang otomatis setelah 3 detik.
    Toast lama dibuang bila ada pesan baru (satu toast aktif).
  - `showV2ErrorToast` (merah) dan `showV2InfoToast` (charcoal) sebagai bentuk
    ringkas; `dismissV2TopToast` (`@visibleForTesting`) menutup manual.
  - `V2TopToast`: kartu ikon + teks, **tinggi minimum 64**, teks `bodyStrong`
    putih, key `ValueKey('v2-top-toast')`, `Semantics(liveRegion: true)`.
    Warna dari `V2ToastTone` (`v2_banner.dart`): sukses `green700`, galat
    `red700`, info `ink`.
  - Menghormati `disableAnimations` (reduce motion) dan `IgnorePointer` supaya
    tidak menghalangi ketukan ke tombol di bawahnya (mis. tombol kembali AppBar).
- Pemanggil yang dikonversi ke toast atas (impor
  `../widgets/v2_top_toast.dart`):

  | Berkas | Yang diganti |
  |---|---|
  | `views/v2/connected/v2_inventaris_connected.dart` | `_pesan` + `_segarkan` (toast inline) |
  | `views/v2/connected/v2_meja_connected.dart` | `_pesan` |
  | `views/v2/connected/v2_panen_connected.dart` | `_pesan` (galat + info) |
  | `views/v2/connected/v2_semaian_connected.dart` | `_pesan` + `_segarkan` |
  | `views/v2/connected/v2_cuaca_connected.dart` | info desa terdekat |
  | `features/pest/presentation/widgets/recommendation_card.dart` | galat rekomendasi |
  | `views/v2/pages/v2_beranda_page.dart` | `_notice` |
  | `views/v2/pages/v2_beranda_connected_page.dart` | galat |
  | `views/v2/pages/v2_detail_tanaman_page.dart` | `_showToast` + galat |
  | `views/v2/pages/v2_employee_detail_page.dart` | galat (2) |
  | `views/v2/pages/v2_employee_form_page.dart` | galat |
  | `views/v2/pages/v2_employee_list_page.dart` | galat |
  | `views/v2/pages/v2_inventaris_form_page.dart` | galat simpan |
  | `views/v2/pages/v2_meja_detail_page.dart` | `_showToast` + galat (2) |
  | `views/v2/pages/v2_meja_form_page.dart` | galat |
  | `views/v2/pages/v2_panen_edit_page.dart` | galat |
  | `views/v2/pages/v2_panen_form_page.dart` | galat |
  | `views/v2/pages/v2_penjualan_detail_page.dart` | `_showToast` |
  | `views/v2/pages/v2_penjualan_form_page.dart` | galat (2) |
  | `views/v2/pages/v2_penjualan_list_page.dart` | `_showToast` |
  | `views/v2/pages/v2_pindah_meja_page.dart` | galat |
  | `views/v2/pages/v2_profile_detail_page.dart` | galat |
  | `views/v2/pages/v2_profile_form_page.dart` | `_snack` galat |
  | `views/v2/pages/v2_semaian_edit_page.dart` | galat |
  | `views/v2/pages/v2_semaian_form_page.dart` | galat |
  | `views/v2/pages/v2_tanaman_rusak_page.dart` | `_showToast` + `_ubah` galat (timer/toast inline dihapus) |

  Setelah konversi, `grep -rn "showSnackBar\|ScaffoldMessenger" lib` tidak
  menghasilkan apa pun. Beberapa halaman tetap menyimpan toast inline
  (`widget.toast`) hanya untuk pratinjau galeri/desain; induk tersambung tidak
  lagi mengirim `toast`.

### 4. Overlay scan hama

- `apps/mobile/lib/features/pest/presentation/pages/pest_scan_page.dart`
  - `_PhotoPreviewWithDetections` → `_PhotoPreview`: hanya menampilkan foto
    (`Image`), tanpa `CustomPaint`.
  - Dihapus: `_DetectionBoxesPainter`, `projectDetectionToCanvas`, dan impor
    `yolo_decoder.dart` (tidak terpakai lagi).
  - Label semantik foto menjadi `'Foto tanaman hasil scan'` (sebelumnya
    "Foto tanaman dengan N kotak deteksi hama" / "Foto tanaman yang dianalisis").
  - `imageWidth`/`imageHeight` tetap diteruskan dari `state.result` (dipakai
    untuk `BoxFit.contain`), tetapi tidak ada lagi gambar kotak/label di atas
    foto. Rincian hama tetap di kartu hasil: "Nama: N terdeteksi" dan
    "Keyakinan tertinggi X%".

## Bukti uji

| Perintah | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test --concurrency=1` | **1033/1033 lulus**, tanpa gagal |
| `dart format` | berkas yang disentuh bersih (0 churn) |

Uji baru / diperbarui:

- `test/v2_top_toast_test.dart` (**baru**, 5 kasus): toast atas tampil melayang
  di atas (bukan SnackBar, kartu < 120 px dari atas); toast galat memakai kartu
  yang sama; pesan baru menggantikan toast lama; toast hilang otomatis; dan
  `dismissV2TopToast` menutup toast yang sedang tampil.
- `test/v2_confirm_loading_sesi9_test.dart`: ditambah pemeriksaan bahwa tombol
  **"Batal" hilang** (`findsNothing`) setelah tombol konfirmasi ditekan dan
  spinner muncul.
- `test/v2_inventaris_form_fixes_test.dart`: kasus tambah — `melebihi ditolak`
  (pesan baru) dan `sama diterima`; kasus ubah — `sama dengan stok tersedia
  diterima` dan `melebihi stok tersedia ditolak`.
- `test/pest_scan_page_test.dart`: "foto hasil scan tanpa overlay kotak deteksi
  walau ada hama" dan "foto hasil scan tetap tanpa overlay saat nol deteksi";
  uji proyeksi `projectDetectionToCanvas` dihapus bersama kodenya.
- `test/v2_inventaris_arsip_notif_test.dart`: arsip berhasil/galat kini
  memastikan kartu `v2-top-toast` tampil dan **tidak** ada `SnackBar`.

### Bukti gagal di kode lama

Worktree bersih di `HEAD` `16dbd25` (`/tmp/opencode/hsold21`), berkas uji baru
disalin ke sana, lalu dihapus:

| Uji | Kode lama (`16dbd25`) |
|---|---|
| `v2_top_toast_test.dart` | **Tidak bisa dikompilasi.** `lib/views/v2/widgets/v2_top_toast.dart` tidak ada; `showV2TopToast`/`showV2ErrorToast`/`dismissV2TopToast`/`V2TopToast` belum didefinisikan. |
| `v2_confirm_loading_sesi9_test.dart` | **Gagal**: `Expected: no matching candidates` — `Found 1 widget with text "Batal"`. Tombol batal masih tampil saat loading. |
| `v2_inventaris_form_fixes_test.dart` | **Gagal 4 kasus**: pesan `Stok minimum tidak boleh lebih dari stok ...` tidak ditemukan; "sama diterima" gagal karena kode lama menolak minimum sama. |
| `pest_scan_page_test.dart` | **Gagal 2 kasus**: `Found 1 widget with key <'pest-detection-overlay'>` (overlay masih ada); label semantik lama `'Foto tanaman yang dianalisis'`. |
| `v2_inventaris_arsip_notif_test.dart` | **Tidak bisa dikompilasi.** `V2TopToast` belum ada. |

## Catatan

- **Toast menyentuh banyak berkas.** Perubahan menyebar karena permintaan
  berlaku untuk *semua* umpan balik setelah proses, bukan satu layar. Satu
  komponen (`v2_top_toast.dart`) dipakai bersama; tidak ada `SnackBar` yang
  tersisa di `lib`.
- **Toast atas tidak memblokir ketukan.** `IgnorePointer` dipakai supaya toast
  yang muncul tepat setelah proses tidak menutupi tombol kembali / aksi di
  belakangnya.
- **Reduce motion dihormati.** Bila animasi sistem dimatikan, toast muncul tanpa
  slide/fade.
- **Berkas terkait pra-ada** (`android/app/src/main/res/xml/network_security_config.xml`,
  `pubspec.lock`) tidak ikut diubah oleh sesi ini.

## Uji manual di HP

Belum dilakukan. Langkahnya ada di `qa/manual_checklist.md`
(MC-FIX-84a..d), status `FIXED di kode, belum diuji ulang di HP`.
