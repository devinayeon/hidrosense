# Hasil — Perbaikan Panen, Perawatan, dan Sheet Pilih (sesi 16)

Tanggal: 29 November 2026 · Branch: `wild-fe`
Rencana: `mcdocs/perbaikan-panen-rawat-stok-plan.md` · Tasks:
`mcdocs/perbaikan-panen-rawat-stok-tasks.md`

Perubahan **front-end saja** (`apps/mobile/`). Backend tidak disentuh.

## Ringkasan

| # | Permintaan client | Hasil |
|---|---|---|
| 1 | Tab Tanam → Panen menampilkan keadaan memuat lebih dulu, sedangkan Meja dan Semaian langsung tampil | Beranda kini menghangatkan `panenViewModelProvider` lewat `v2PanenWarmupProvider`, jadi daftar estimasi + riwayat sudah dimuat sebelum segmen Panen dibuka → **langsung tampil** seperti Meja/Semaian. |
| 2 | Tab Tanam → Panen → Estimasi salah menampilkan **meja** sebagai identitas baris, harus **tanaman** | Judul baris kini **tanaman** (`Romaine, 40`), meja turun jadi **subjudul** (`Meja A2`). Menyimpang dari frame 7.1 (yang menampilkan meja) sesuai konfirmasi client. |
| 3 | Menu Perawatan memuat ulang tiap kali kembali dari menu lain | `damageProvider` dan `pestScansProvider` dibuat **menetap** (bukan `autoDispose`), seperti `connectedTableProvider`/`panenViewModelProvider`. Kembali ke Perawatan memakai data yang sudah dimuat; tarik-turun/`refresh()` tetap memuat ulang. |
| 4 | Stok → Tambah barang → jenis **Obat**: sheet "Pilih obat" tidak bisa digulir dan tombol tidak terlihat | Komponen baru `V2PilihSheet` (tinggi dibatasi 60% layar + daftar digulir + tombol aksi selalu terlihat). Dipakai sheet **obat**, **jenis barang**, **bahan** (semaian), dan **panen** (penjualan). |

## Akar masalah

1. **Panen tidak dihangatkan.** Segmen tab Tanam diganti langsung (`switch`,
   bukan `IndexedStack`) sehingga widget Panen dibuat ulang. `panenViewModelProvider`
   sudah menetap sejak sesi 15, tetapi belum ada yang membacanya sebelum segmen
   Panen dibuka, jadi pembacaan pertama memicu `autoLoad` → keadaan memuat.
   Pembanding: `connectedTableProvider` (Meja) menetap; `connectedNurseryProvider`
   (Semaian) dijaga hidup oleh `v2BerandaDataProvider` selama Beranda terbuka.
2. **Judul baris Estimasi tertukar.** `_isiEstimasi()` di
   `v2_panen_list_page.dart` memakai `title: item.meja`, `subtitle: item.labelTanaman`
   (mengikuti gambar desain awal, commit `fc2b04c`). Client ingin kebalikannya.
3. **Perawatan tidak di-cache.** `damageProvider` bertipe
   `StateNotifierProvider.autoDispose.family` dan `pestScansProvider` bertipe
   `FutureProvider.autoDispose`; berpindah menu melepas pendengar terakhir lalu
   provider dibuang, sehingga kembali ke tab Rawat memuat ulang dari server.
4. **Sheet pilihan tanpa batas tinggi.** Isi keempat sheet memakai `Column`
   tanpa `maxHeight`. Saat pilihan melebihi tinggi layar (daftar obat katalog
   panjang), `Column` meluber dan tombol aksi ("Pilih"/"Terapkan") terdorong
   keluar layar sehingga obat tidak bisa dipilih.

## Perubahan berkas

- `apps/mobile/lib/viewmodels/v2_beranda_viewmodel.dart`
  - `v2PanenWarmupProvider` (`Provider.autoDispose<void>`) baru: bila pengguna punya
    izin `panen:read`, `ref.watch(panenViewModelProvider)`. Tidak pernah berganti
    nilai, jadi Beranda tidak dibangun ulang saat status panen berubah.
- `apps/mobile/lib/views/v2/pages/v2_beranda_connected_page.dart`
  - `build` mengawasi `v2PanenWarmupProvider` di samping `v2BerandaDataProvider`.
- `apps/mobile/lib/views/v2/pages/v2_panen_list_page.dart`
  - `_isiEstimasi`: `title: item.labelTanaman`, `subtitle: item.meja`.
- `apps/mobile/lib/viewmodels/damage_viewmodel.dart`
  - `damageProvider` jadi `StateNotifierProvider.family` (menetap), bukan
    `autoDispose`.
- `apps/mobile/lib/features/pest/presentation/viewmodels/pest_providers.dart`
  - `pestScansProvider` jadi `FutureProvider<List<ScanEntry>>` (menetap).
- `apps/mobile/lib/views/v2/widgets/v2_bottom_sheet.dart`
  - `V2PilihSheet` baru: `ConstrainedBox(maxHeight: 60% layar)` +
    `V2BottomSheet(flexible: true)` + `ListView.separated(shrinkWrap: true)`.
- `apps/mobile/lib/views/v2/pages/v2_inventaris_form_page.dart` (`_pickObat`)
- `apps/mobile/lib/views/v2/pages/v2_inventaris_list_page.dart` (`_openJenisSheet`)
- `apps/mobile/lib/views/v2/pages/v2_semaian_form_page.dart` (`_pickBahan`)
- `apps/mobile/lib/views/v2/pages/v2_penjualan_form_page.dart` (`_pickPanen`)
  - Keempatnya memakai `V2PilihSheet`.
- Uji baru:
  - `test/v2_panen_warmup_beranda_test.dart` (1 kasus)
  - `test/v2_panen_estimasi_connected_test.dart` (+1 kasus: judul/subjudul)
  - `test/v2_rawat_cache_test.dart` (2 kasus)
  - `test/v2_pilih_sheet_scroll_test.dart` (2 kasus)

## Bukti uji

| Perintah | Hasil |
|---|---|
| `flutter analyze lib test` | `No issues found!` |
| `flutter test --concurrency=1` | **988 lulus / 988**, tanpa gagal |
| `graphify update .` | 9491 node, 16560 edge, 329 komunitas |

### Kasus baru dan bukti gagal di kode lama

1. **Beranda menghangatkan Panen** (`v2_panen_warmup_beranda_test.dart`). Beranda
   (`AppGate`) dibuka dengan API tiruan, **tanpa** mengetuk Tanam → Panen; uji
   menuntut `panenViewModelProvider.recordsLoaded` dan `transfersLoaded` sudah
   `true`. Dibuktikan **gagal** dengan melepas `ref.watch(v2PanenWarmupProvider)`
   dari Beranda (keduanya tetap `false`).
2. **Judul baris Estimasi** (`v2_panen_estimasi_connected_test.dart`). Di alur
   nyata, `V2StockItem` pertama harus punya `subtitle: 'Meja B7'` dan `title`
   berisi label tanaman beserta jumlahnya (`contains('30')`). Kode lama
   (`title: item.meja`) → `subtitle` jadi label tanaman dan `title` jadi
   `'Meja B7'` → **gagal**.
3. **Provider Perawatan menetap** (`v2_rawat_cache_test.dart`). Untuk tiap
   provider: buka pendengar, tutup pendengar terakhir, baca lagi.
   - `damageProvider('1')`: kode lama `autoDispose` menghasilkan instance baru
     → `identical` **gagal**; sekarang sama.
   - `pestScansProvider`: penutup pendengar lalu baca lagi tidak memanggil
     `/pindaian` kedua kali (kode lama memanggil ulang) → **gagal** di kode lama.
   Dibuktikan **gagal** dengan mengembalikan `.autoDispose` pada keduanya.
4. **Sheet pilihan panjang** (`v2_pilih_sheet_scroll_test.dart`).
   - Komponen `V2PilihSheet`: 40 pilihan, tombol aksi tetap di dalam layar,
     daftar digulir sampai pilihan terakhir lalu dipilih.
   - Alur nyata "Pilih obat" (form inventaris jenis Obat, 40 obat): tidak ada
     galat luber (`takeException` null), tombol "Pilih" di dalam layar, daftar
     digulir ke "Obat Uji 39", dipilih, sheet tertutup dan terpakai di kolom Obat.
     Dibuktikan **gagal** dengan mengembalikan `_pickObat` ke `Column` lama
     (muncul galat luber + tombol di luar layar).

Uji lama yang menyentuh jalur ini tetap lulus: `v2_inventaris_form_fixes_test.dart`,
`v2_semaian_bahan_bug38_test.dart`, `v2_penjualan_d39_test.dart`,
`v2_panen_estimasi_navigation_test.dart`, `v2_rawat_pindaian_test.dart`,
`damage_viewmodel_test.dart`, `growth_mutation_regression_test.dart`,
`v2_perawatan_perbaikan_test.dart`, `v2_beranda_tanam_segment_reset_test.dart`.

## Uji manual di HP

Belum dilakukan. Langkah uji ada di `qa/manual_checklist.md` (MC-FIX-79a..d),
status `FIXED di kode, belum diuji ulang di HP`.

## Catatan

- **Pemanas Panen aman.** `v2PanenWarmupProvider` mengembalikan `void` dan tidak
  pernah berganti nilai, jadi Beranda tidak ikut dibangun ulang saat status panen
  berubah. Tanpa izin `panen:read` provider tidak membaca viewmodel panen.
- **Provider Perawatan menetap vs data basi.** Semua tulis kerusakan lewat VM yang
  sama; penyegaran tetap berjalan pada tarik-turun, `onResume`
  (`AppLifecycleListener`), dan timer tengah malam. Perubahan dibatalkan
  (`invalidate`) saat halaman pindai/riwayat rotasi ditutup masih berlaku.
- **Menetap tidak mengubah perilaku invalidasi.** Uji
  `growth_mutation_regression_test.dart` (jumlah muat tetap 3 setelah
  `<close listener> + invalidate + pump`) tetap lulus, jadi melepas `autoDispose`
  tidak memicu hitung ulang yang tidak diinginkan.
- **Baris Estimasi menyimpang dari frame 7.1.** Frame desain menampilkan meja
  sebagai identitas baris; client mengonfirmasi kebalikannya (tanaman jadi judul).
  Perubahan ini juga menuntut `find.text('Meja B7')` tetap menemukan baris di uji
  lama, karena meja masih tampil sebagai subjudul.
- **Sheet "Jenis barang"** ikut memakai `V2PilihSheet` walau pilihannya selalu 5
  (tidak pernah meluber), supaya satu pola dipakai semua sheet pilihan.
- **Format hanya pada berkas yang disentuh.** `dart format` seluruh repo sengaja
  **tidak** dijalankan agar tidak menghasilkan 80+ perubahan format yang tak
  terkait.
- **Data rusak:** tidak ada. Semua perubahan murni tampilan/logika tampil; tidak
  ada data tersimpan yang perlu diperbaiki (O-09).
