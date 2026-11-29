# Hasil — Perbaikan Panen, Tanaman Rusak, dan Detail Panen (sesi 15)

Tanggal: 29 November 2026 · Branch: `wild-fe`
Rencana: `mcdocs/perbaikan-panen-rusak-penjualan-plan.md` · Tasks:
`mcdocs/perbaikan-panen-rusak-penjualan-tasks.md`

Perubahan **front-end saja** (`apps/mobile/`). Backend tidak disentuh.

## Ringkasan

| # | Permintaan client | Hasil |
|---|---|---|
| 1 | Detail tanaman → Tanaman rusak → Catat rusak: angka jumlah bawaan **2**, seharusnya **1** | Bawaan kerusakan baru kini `1`. Saat mengubah kerusakan lama, jumlah catatan tetap dipakai. |
| 2 | Tab Tanam → Panen: daftar terasa lambat muncul, terutama saat pindah segmen lalu kembali | `panenViewModelProvider` menetap selama sesi (bukan `autoDispose`), jadi riwayat panen + daftar pemindahan tidak dimuat ulang tiap kembali ke tab Panen. |
| 3 | Tab Tanam → Panen → Estimasi: ketuk baris membuka **Meja A2** dengan data contoh, bukan batch yang diketuk | Ketukan baris estimasi kini diteruskan ke alur nyata: baris **belum siap** membuka **Detail meja nyata** batch itu (`bukaDetailMeja(tableId)`); baris **siap panen** membuka form "Catat panen" nyata dengan batch itu langsung terpilih. |
| 4 | Detail panen → Catat penjualan: angka terjual/sisa kadang belum berubah tanpa muat ulang | Angka terjual dihitung langsung dari **rincian penjualan** yang sudah dimuat (`state.items`), dengan stok batch sebagai cadangan. Begitu penjualan tersimpan, detail ikut berubah. |

## Akar masalah

1. **Bawaan jumlah rusak.** `_V2CatatRusakPageState._jumlah` memakai
   `widget.kerusakan?.jumlah ?? 2`. Untuk kerusakan baru (bukan ubah) nilainya
   jatuh ke `2`, jadi petani harus menekan minus dulu.
2. **Panen dimuat ulang tiap segmen.** `panenViewModelProvider` bertipe
   `StateNotifierProvider.autoDispose`, sedangkan segmen tab Tanam diganti
   langsung (`switch`, bukan `IndexedStack`). Pindah Panen → Semaian/Meja →
   Panen melepas widget Panen, provider ikut dibuang, lalu kembali ke Panen
   membuat viewmodel baru yang memuat ulang seluruh riwayat panen **dan** daftar
   pemindahan dari server. Pembanding: `connectedTableProvider` (Meja) provider
   menetap, jadi Meja tidak memuat ulang.
3. **Baris estimasi memakai data contoh.** `_V2PanenTabViewState._bukaEstimasi`
   selalu membuka `V2MejaDetailPage` dengan `designMejaA2`/`designMejaA3` (atau
   pratinjau form tanpa `onSubmit`). `V2PanenTabView` belum punya callback untuk
   meneruskan ketukan ke alur nyata, dan `V2PanenEstimasi` belum membawa
   `tableId` batch.
4. **Terjual bergantung pada stok batch saja.** `v2TerjualDariBatch`
   menghitung `berat layak − stok tersedia` dari `penjualanViewModelProvider.batches`.
   Bila daftar panen (sumber batch) gagal dimuat sesaat sedangkan daftar
   penjualan berhasil, `batches` kosong → angka terjual jatuh ke 0 walau
   penjualan sudah tercatat.

## Perubahan berkas

- `apps/mobile/lib/views/v2/pages/v2_tanaman_rusak_page.dart`
  - `_jumlah` bawaan `?? 1` untuk kerusakan baru.
- `apps/mobile/lib/viewmodels/panen_viewmodel.dart`
  - `panenViewModelProvider` jadi `StateNotifierProvider` biasa (menetap),
    seperti `connectedTableProvider`.
  - Izin dibaca aman dari sesi (`canRead`, bawaan `false`); `autoLoad` dan
    timer tengah malam/`AppLifecycleListener` hanya aktif saat boleh membaca,
    supaya pergantian pengguna tidak meninggalkan galat provider.
- `apps/mobile/lib/views/v2/components/v2_panen_data.dart`
  - `V2PanenEstimasi` menambah `tableId` (opsional) sebagai identitas meja
    backend batch.
- `apps/mobile/lib/views/v2/connected/v2_panen_connected.dart`
  - `v2PanenEstimasiFromTransfer` mengisi `tableId` dari `transfer.tableId`.
  - `V2PanenConnectedTab` meneruskan `onTapEstimasi`; `_bukaEstimasi` baru:
    baris siap → `_catatPanen` satu pilihan; baris belum siap →
    `bukaDetailMeja(Navigator, tableId)` (pintu masuk bersama BUG-39). Batch
    tanpa `tableId` (belum tersinkron) hanya diberi pesan, tidak membuka data
    contoh.
  - `_catatPanen` meneruskan `initialTanaman` saat pilihan hanya satu.
  - `v2TerjualDariPenjualan(record, items, batches)` baru; `_denganTerjual`
    memakai `items` + `batches`; detail panen menonton
    `penjualanViewModelProvider` penuh.
- `apps/mobile/lib/views/v2/pages/v2_panen_list_page.dart`
  - `V2PanenTabView.onTapEstimasi` baru; `_bukaEstimasi` mendahulukan callback
    nyata, lalu jatuh ke perilaku galeri lama (data contoh) saat callback null.
- `apps/mobile/lib/views/v2/pages/v2_panen_form_page.dart`
  - Parameter `initialTanaman` (opsional) pada konstruktor + `route`; `_jumlah`
    jatuh ke jumlah tanaman terpilih.
- Uji baru:
  - `test/v2_rusak_default_jumlah_test.dart` (2 kasus)
  - `test/v2_panen_provider_keepalive_test.dart` (1 kasus)
  - `test/v2_panen_estimasi_navigation_test.dart` (3 kasus)
  - `test/v2_panen_estimasi_connected_test.dart` (2 kasus)
  - `test/v2_panen_jual_refresh_test.dart` (2 kasus, diperluas)
- Uji lama disesuaikan: `test/v2_tanaman_rusak_perbaikan_test.dart` (laporan
  baru kini "1 tanaman" mengikuti bawaan baru).

## Bukti uji

| Perintah | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test --concurrency=1` | **982 lulus / 982**, tanpa gagal |
| `graphify update .` | 9460 node, 16499 edge, 327 komunitas |

### Kasus baru dan bukti gagal di kode lama

1. **Bawaan rusak = 1** (`v2_rusak_default_jumlah_test.dart`). Kode lama
   `?? 2` → `V2QtyField.value == 2`; uji menuntut `1` → **gagal** (sudah
   dibuktikan dengan mengembalikan bawaan `2`). Kasus kedua menjaga "ubah"
   tetap memakai `designKerusakanPenyakit.jumlah`.
2. **Viewmodel Panen menetap** (`v2_panen_provider_keepalive_test.dart`).
   Penutup pendengar terakhir lalu baca lagi: kode lama `autoDispose`
   menghasilkan instance baru → `identical` **gagal**; sekarang sama
   (sudah dibuktikan dengan mengembalikan `.autoDispose`).
3. **Ketuk baris estimasi** (`v2_panen_estimasi_navigation_test.dart`). Di kode
   lama `V2PanenTabView` belum punya `onTapEstimasi`, jadi ketukan jatuh ke
   `V2MejaDetailPage` contoh; uji menuntut callback nyata dipanggil dan
   `V2MejaDetailPage` **tidak** muncul.
4. **Alur nyata membuka batch yang diketuk**
   (`v2_panen_estimasi_connected_test.dart`). `V2PanenConnectedTab` dijalankan
   dengan API tiruan: batch di meja B7, sisa 20 hari → ketuk "Meja B7" membuka
   Detail meja nyata ("Terisi 30"), dan sisa 0 hari → membuka form "Catat
   panen" dengan "Meja B7" **langsung terpilih**. Di kode lama (tanpa
   `onTapEstimasi`) alur jatuh ke Meja A2 contoh → **gagal** (sudah dibuktikan).
5. **Terjual dari penjualan walau stok batch kosong**
   (`v2_panen_jual_refresh_test.dart`). Daftar panen dibuat gagal dimuat
   (`batches` kosong) sedangkan satu penjualan 40 kg sudah ada. Kode lama
   hanya memakai stok batch → "Terjual 0 kg"; uji menuntut "Terjual 40 kg.
   Sisa 60 kg." → **gagal** (sudah dibuktikan). Kasus kedua mencatat penjualan
   10 kg dari halaman Detail panen lewat provider + store sungguhan dan
   memastikan sisa turun ke 90 kg.

Uji lama yang menyentuh alur ini tetap lulus: `v2_panen_jual_bug42_43_test.dart`,
`v2_panen_perbaikan_test.dart`, `v2_panen_picker_bug33_test.dart`,
`v2_qty_ketik_bug37_test.dart`, `harvest_viewmodel_test.dart`.

## Uji manual di HP

Belum dilakukan. Langkah uji ada di `qa/manual_checklist.md` (MC-FIX-78a..d),
status `FIXED di kode, belum diuji ulang di HP`.

## Catatan

- **BUG-43 sudah ada sebelum sesi ini.** Perbaikan detail panen yang berubah
  setelah penjualan sudah dikerjakan di `wild-fe` (commit `29fa3b2`). Sesi ini
  menambah penguatan: angka terjual tidak lagi hilang saat stok batch gagal
  dimuat, karena dihitung dari rincian penjualan (`state.items`). Uji
  `test/v2_panen_jual_refresh_test.dart` yang menutup jalur ini **gagal** pada
  kode yang hanya memakai stok batch.
- **Provider Panen menetap.** Sama seperti `connectedTableProvider`, provider
  ini ikut bangun ulang saat `sessionProvider` berubah, jadi tidak ada data
  pengguna lama yang terbawa. Tanpa izin baca, tidak ada muat otomatis dan
  tidak ada galat yang dilempar.
- **Galeri tidak berubah.** Pratinjau desain (`onTapEstimasi == null`) tetap
  memakai `designMejaA2`/`designMejaA3` dan form contoh, supaya frame galeri
  sama seperti sebelumnya.
- **Data rusak:** tidak ada. Semua perubahan murni tampilan/logika tampil;
  tidak ada data tersimpan yang perlu diperbaiki (O-09).
