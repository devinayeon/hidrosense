# Hasil — Filter urutkan Panen, kartu "Siap pindah", dan kartu siklus HST Beranda (sesi 19)

Tanggal: 29 November 2026 · Branch: `wild-fe`
Rencana: `mcdocs/perbaikan-beranda-panen-filter-plan.md` · Tasks:
`mcdocs/perbaikan-beranda-panen-filter-tasks.md`

Perubahan **front-end saja** (`apps/mobile/`). Backend tidak disentuh.

## Ringkasan

| # | Permintaan | Hasil |
|---|---|---|
| 1 | Chip "Urutkan" di Dashboard Panen tidak boleh turun baris | `_pengurut()` diubah dari `Wrap` menjadi `Row`: label "Urutkan" tetap di kiri dan chip pengurut digulir horizontal di sebelah kanannya. |
| 2 | Kartu "Siap pindah" di Beranda masih dummy | Kartu disembunyikan saat tidak ada semaian siap pindah (`siapPindahCount == 0`). Saat ada, ketukan membuka Tanam → Semaian dengan filter "Siap pindah" langsung terpilih. |
| 3 | Kartu "Siklus berjalan" memakai data dummy | Subjudul diganti `terisi/lubang` meja paling full; cincin memakai HST tanaman paling lama di meja itu (satuan `HST`, total 45 umur panen). Pemilihan meja: rasio terisi/lubang tertinggi, seri diputus id meja. |

## Rincian perubahan berkas

### 1. Filter "Urutkan" Panen

- `apps/mobile/lib/views/v2/pages/v2_panen_list_page.dart`
  - `_pengurut()`: `Wrap` diganti `Row` dengan label "Urutkan" tetap di kiri,
    lalu `Expanded(SingleChildScrollView(scrollDirection: horizontal))` berisi
    chip `Terdekat panen`/`Nama meja`. Chip tidak pernah turun baris; area chip
    bisa digeser bila layar sempit.

### 2. Kartu "Siap pindah" Beranda

- `apps/mobile/lib/viewmodels/v2_transfers_viewmodel.dart` (baru)
  - `v2AllTransfersProvider` dan `v2AllSowingsProvider` pindah dari lapisan
    View (`views/v2/connected/v2_meja_connected.dart`) ke ViewModel supaya
    `v2BerandaDataProvider` bisa membaca HST tanpa ViewModel mengimpor View.
- `apps/mobile/lib/views/v2/connected/v2_meja_connected.dart`,
  `v2_panen_connected.dart`, `v2_semaian_connected.dart`
  - Mengimpor provider dari lokasi barunya.
- `apps/mobile/lib/views/v2/pages/v2_beranda_page.dart`
  - Parameter baru `siapPindahCount` (bawaan 1 untuk galeri).
  - Kartu `V2ListItem` "Siap pindah" hanya dibangun bila `siapPindahCount > 0`.
  - `tanamTabBuilder` diperluas menjadi
    `(segmen, semaianStatus, onOpenSemaian)` sehingga status filter semaian
    bisa diteruskan.
  - `_openSiapPindah()` membuka tab Tanam segmen Semaian (0) dengan
    `_semaianStatus = 1`. Ketukan langsung ke tab Tanam, kartu "Lubang terisi",
    dan tombol "Lihat semaian" mengembalikan status ke 0.
  - `KeyedSubtree` tab Tanam memuat segmen dan status semaian.
- `apps/mobile/lib/views/v2/connected/v2_tanam_connected.dart`
  - Parameter `initialSemaianStatus` diteruskan ke
    `V2SemaianConnectedTab(initialStatusIndex: ...)`.
- `apps/mobile/lib/views/v2/pages/v2_beranda_connected_page.dart`
  - Mengirim `siapPindahCount: data.readySeedlingCount` dan `initialSemaianStatus`
    ke tab Tanam.

### 3. Kartu "Siklus berjalan" HST

- `apps/mobile/lib/viewmodels/v2_beranda_viewmodel.dart`
  - `heroSubtitle` = `activePlants/holeCount` meja terpilih.
  - `heroValue` = HST tanaman paling lama di meja itu (dari
    `v2AllTransfersProvider`, dihitung dari `transferDate` vs hari ini).
  - `heroTotal` = `v2BerandaUmurPanenHst` (45, umur panen HST).
  - Helper `v2PilihMejaHero`: urut rasio terisi/lubang menurun, seri diputus id
    meja (angka lebih dulu, lalu teks).
  - Helper `v2HstTerlamaDari`: HST maksimum batch aktif di meja itu.
- `apps/mobile/lib/views/v2/components/v2_beranda_hero.dart`
  - Cincin memakai `unit: 'HST'` dan `windowEnd: 0` (tanpa jendela semai);
    bawaan `total` 45.
- `apps/mobile/lib/views/v2/pages/v2_beranda_page.dart`
  - Nilai bawaan galeri disesuaikan ke format baru (`23/60`, total 45).

## Bukti uji

| Perintah | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test --concurrency=1` | **1021/1021 lulus**, tanpa gagal |
| `dart format` | berkas yang disentuh bersih (0 churn) |

Uji baru:

- `test/v2_panen_urutkan_scroll_test.dart` (1 kasus): pada lebar 300 label
  "Urutkan" dan kedua chip berada di satu baris (dy sama), chip tidak di dalam
  `Wrap`, dan berada di penggulung horizontal.
- `test/v2_beranda_siap_pindah_test.dart` (3 kasus): kartu hilang saat
  `siapPindahCount: 0`; tampil saat > 0; ketukan membuka Tanam segmen 0 dengan
  status semaian 1.
- `test/v2_beranda_hero_hst_test.dart` (6 kasus): `v2PilihMejaHero` memilih rasio
  tertinggi, seri diputus id angka, kosong → null; `v2HstTerlamaDari` mengambil
  HST terpanjang batch aktif meja itu dan 0 tanpa batch aktif; kartu hero
  menampilkan `terisi/lubang` dan cincin `HST` (bukan `HSS`).

Uji lama yang diperbarui:

- `test/v2_panen_estimasi_group_test.dart`: sebelum mengetuk chip "Nama meja",
  baris chip digeser dulu (`ensureVisible`) karena chip kini menggulir
  horizontal, bukan turun baris.
- `test/v2_beranda_filled_holes_test.dart` dan
  `test/v2_beranda_tanam_segment_reset_test.dart`: menyesuaikan tanda tangan
  `tanamTabBuilder` yang baru (3 parameter).
- Enam uji meja/panen/semaian tersambung: impor provider dipindah ke
  `viewmodels/v2_transfers_viewmodel.dart`.

### Bukti gagal di kode lama

Worktree bersih di HEAD `e346511` (`/tmp/opencode/hidrosense-old`), dijalankan
lalu dihapus:

| Uji | Kode lama |
|---|---|
| `v2_panen_urutkan_scroll_test.dart` | **Gagal.** `Wrap` menurunkan chip "Nama meja" ke baris kedua (dy 250 vs label 216). |
| `v2_beranda_hero_hst_test.dart` (kasus widget) | **Gagal.** Cincin masih menampilkan satuan `HSS`, bukan `HST`. |
| Kasus kartu "Siap pindah" | **Tidak bisa dikompilasi.** Parameter `siapPindahCount` dan status semaian pada `tanamTabBuilder` belum ada. |
| Kasus helper `v2PilihMejaHero`/`v2HstTerlamaDari` | **Tidak bisa dikompilasi.** Helper belum ada di kode lama. |

## Catatan

- **Pemilihan meja hero.** "Paling full" = rasio `activePlants/holeCount`
  tertinggi; bila seri, id meja terkecil dipilih (id angka dibandingkan sebagai
  angka, mis. `9` sebelum `10`).
- **Data HST.** Hanya batch dengan `activePlants > 0` yang dihitung. Bila meja
  terpilih belum punya batch, cincin menampilkan `HST 0` — bukan angka dummy.
- **Tanpa meja aktif.** Kartu tetap "Belum ada siklus" / "Mulai dari semai
  benih".
- **Filter Siap pindah.** Status diteruskan tiap kali tab Tanam dibangun ulang
  (`KeyedSubtree` memuat segmen + status). Mengetuk tab Tanam langsung atau
  membuka Segmen lain mengembalikan filter ke "Semua".
- **Halaman 2.7 Detail siklus tidak diubah.** Itu frame terpisah yang masih
  memakai tampilan HSS penuh (semai → panen). Permintaan sesi ini hanya untuk
  kartu "Siklus berjalan" di Beranda.

## Uji manual di HP

Belum dilakukan. Langkahnya ada di `qa/manual_checklist.md`
(MC-FIX-82a..c), status `FIXED di kode, belum diuji ulang di HP`.