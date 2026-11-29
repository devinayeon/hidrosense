# Hasil — Kartu siklus Beranda ke Detail meja + notifikasi HP nyata (sesi 20)

Tanggal: 29 November 2026 · Branch: `wild-fe`
Rencana: `mcdocs/perbaikan-detail-meja-notifikasi-plan.md` · Tasks:
`mcdocs/perbaikan-detail-meja-notifikasi-tasks.md`

Perubahan **front-end saja** (`apps/mobile/`). Backend tidak disentuh.

## Ringkasan

| # | Permintaan | Hasil |
|---|---|---|
| 1 | Kartu "Siklus berjalan" di Beranda, kalau diklik arahkan ke detail mejanya langsung, bukan tampilan contoh siklus | Ketukan kartu hero sekarang membuka **Detail meja** meja yang ditampilkan (`detailMejaRoute(tableId)`). Halaman contoh 2.7 hanya dibuka dari galeri/pratinjau. Bila belum ada meja aktif, kartu membuka tab Tanam → segmen Meja (daftar meja). |
| 2 | Notifikasi benar-benar bisa tampil di tray notifikasi HP | Pengingat "Semaian HSS 15" dan "Stok menipis" dikirim ke tray Android lewat satu kanal `Pengingat`, dengan id tetap per baris. Izin notifikasi kini diminta sekali dari Beranda pada login nyata (frame 1.10), karena jalur login nyata tidak pernah menampilkannya. |

## Rincian perubahan berkas

### 1. Kartu hero → Detail meja

- `apps/mobile/lib/viewmodels/v2_beranda_viewmodel.dart`
  - `V2BerandaData.heroTableId` baru: id meja terpilih (null saat belum ada
    meja aktif), diisi dari `v2PilihMejaHero(...)`.
- `apps/mobile/lib/views/v2/pages/v2_beranda_page.dart`
  - Parameter baru `onOpenHeroTable` (VoidCallback?).
  - `_openCycle` dipecah menjadi `_openHero()`:
    - ada `onOpenHeroTable` → panggil (Detail meja);
    - tidak ada + tab Tanam tersambung → tab Tanam segmen Meja;
    - tidak ada + galeri → `_openCycleDetail()` (frame 2.7 tetap bisa
      dipratinjau).
  - `V2BerandaHero.onTap` → `_openHero`.
- `apps/mobile/lib/views/v2/pages/v2_beranda_connected_page.dart`
  - Mengirim `onOpenHeroTable` yang mendorong
    `detailMejaRoute(tableId: data.heroTableId)`. Detail meja membaca ulang
    dari provider lewat `tableId` (pintu masuk bersama BUG-39), jadi tidak
    menyalin objek yang bisa basi.

### 2. Notifikasi tray HP

- `apps/mobile/lib/data/services/reminder_notification_service.dart` (baru)
  - `ReminderNotice` (id, judul, isi), `ReminderNoticeSink`, dan
    `LocalReminderNotifier`.
  - Kanal Android `pengingat` ("Pengingat"), hanya Android, hanya bila izin
    diberikan, `onlyAlertOnce` supaya pembaruan isi tidak berbunyi ulang.
  - Id baris dipetakan ke id Android tetap lewat `reminderNotificationId`
    (FNV-1a 31-bit). Baris yang hilang dari daftar (sudah dibaca/selesai)
    dibatalkan supaya tray tidak menyimpan pengingat basi.
- `apps/mobile/lib/viewmodels/v2_reminder_viewmodel.dart` (baru)
  - `reminderNoticeSinkProvider` (diganti sink palsu di tes, pola sama dengan
    `weatherNoticeSinkProvider`).
- `apps/mobile/lib/views/v2/connected/v2_beranda_notifikasi.dart`
  - `v2BerandaNotifikasiProvider`: satu sumber daftar notifikasi nyata (sesi +
    izin + status baca) untuk halaman "2.4" dan tray.
  - `v2SystemReminders(groups)`: hanya baris **belum dibaca** yang dikirim.
  - `v2ReminderDeliveryProvider`: `ref.listen` daftar notifikasi
    (`fireImmediately`) lalu kirim ke sink selama Beranda hidup.
- `apps/mobile/lib/views/v2/pages/v2_beranda_connected_page.dart`
  - Memakai `v2BerandaNotifikasiProvider` dan memasang
    `v2ReminderDeliveryProvider`.
  - `_sapaIzinNotifikasi()`: di **Android**, setelah frame pertama, minta izin
    lewat frame 1.10 bila belum diberikan, belum ditolak permanen, dan belum
    pernah ditanya (penanda `notifikasi/izin-diminta` di `LocalKvStore`).
    Setelah halaman izin ditutup, daftar notifikasi dihitung ulang supaya
    pengingat yang tadi ditahan langsung dikirim.
- `apps/mobile/lib/views/v2/pages/v2_notification_permission_page.dart`
  - Parameter `onContinue` supaya jalur nyata menutup halaman dan kembali ke
    Beranda tersambung (jalur pratinjau tetap ke `V2HomePage`).
- `apps/mobile/lib/data/services/notification_permission_service.dart`
  - `isPermanentlyDenied()`; `_isSupported()` menangkap semua error kanal
    (termasuk pengujian tanpa binding Flutter), bukan hanya `Exception`.

## Bukti uji

| Perintah | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test --concurrency=1` | **1029/1029 lulus**, tanpa gagal |
| `dart format` | berkas yang disentuh bersih (0 churn) |

Uji baru:

- `test/v2_beranda_hero_open_table_test.dart` (3 kasus): ketukan hero memanggil
  `onOpenHeroTable` dan **tidak** membuka `V2CycleDetailPage`; tanpa meja aktif
  di Beranda tersambung hero membuka tab Tanam segmen Meja; galeri tetap
  membuka halaman contoh 2.7.
- `test/v2_reminder_system_notification_test.dart` (5 kasus):
  `v2SystemReminders` hanya mengirim baris belum dibaca; daftar kosong tidak
  mengirim apa pun; id tray stabil/positif/beda; notifier tidak melempar saat
  plugin native tidak ada; provider pengiriman mengirim saat dipasang lalu
  menyusut saat satu baris hilang dari daftar.

### Bukti gagal di kode lama

Worktree bersih di `HEAD` `4439da2` (`/tmp/opencode/hidrosense-old20`), lalu
dihapus:

| Uji | Kode lama |
|---|---|
| `v2_beranda_hero_open_table_test.dart` | **Tidak bisa dikompilasi.** `No named parameter with the name 'onOpenHeroTable'` — ketukan hero selalu ke frame 2.7. |
| `v2_reminder_system_notification_test.dart` | **Tidak bisa dikompilasi.** `ReminderNotice`, `LocalReminderNotifier`, `reminderNotificationId`, `v2BerandaNotifikasiProvider`, `v2ReminderDeliveryProvider` belum ada; tidak ada jalur ke tray sistem. |

## Catatan

- **Kanal notifikasi terpisah.** Pengingat memakai kanal `Pengingat`; saran
  cuaca tetap di kanal `Saran cuaca BMKG` (`LocalWeatherNotifier`). Keduanya
  id tetap dan `onlyAlertOnce`.
- **Ketukan notifikasi tray belum membuka tab tertentu.** Notifikasi tampil
  dengan judul/isi yang benar, tetapi mengetuknya hanya membuka aplikasi
  (belum ada `payload`/`onDidReceiveNotificationResponse`). Bisa ditambahkan
  bila client meminta deep link.
- **Izin sekali.** "Nanti" pada frame 1.10 dihormati; pengguna membuka izin
  lewat pengaturan (frame 11.3) bila berubah pikiran. Izin yang sudah ditolak
  permanen tidak disapa ulang.
- **Halaman 2.7 Detail siklus** tetap ada untuk galeri/pratinjau desain; kartu
  hero di aplikasi nyata tidak lagi membukanya.
- **Uji tray nyata butuh HP.** Widget/unit test membuktikan logika dan
  pengiriman ke sink, bukan tampilan di tray Android.

## Uji manual di HP

Belum dilakukan. Langkahnya ada di `qa/manual_checklist.md`
(MC-FIX-83a..d), status `FIXED di kode, belum diuji ulang di HP`.