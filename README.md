<div align="center">

<img src="assets/logo/logo-one.png" alt="Logo HidroSense" width="96" />

# HidroSense

**Sistem Manajemen Budidaya Selada Hidroponik NFT dengan Deteksi Hama On-Device (YOLOv11n) dan Rekomendasi Perawatan Berbasis Cuaca BMKG**

<p>
  <a href="https://github.com/devinayeon/hidrosense/actions/workflows/mobile-ci.yml"><img src="https://github.com/devinayeon/hidrosense/actions/workflows/mobile-ci.yml/badge.svg" alt="Mobile & Backend CI" /></a>
  <img src="https://img.shields.io/badge/Flutter-3.44+-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.44+" />
  <img src="https://img.shields.io/badge/Fastify-5-000000?style=flat-square&logo=fastify&logoColor=white" alt="Fastify 5" />
  <img src="https://img.shields.io/badge/Node.js-%3E%3D22.13-339933?style=flat-square&logo=nodedotjs&logoColor=white" alt="Node.js 22.13+" />
  <img src="https://img.shields.io/badge/YOLOv11n-TFLite%20FP16-FF6F00?style=flat-square&logo=tensorflow&logoColor=white" alt="YOLOv11n TFLite" />
  <img src="https://img.shields.io/badge/SQLite%20%2B%20Turso-Offline--First-1877F2?style=flat-square&logo=sqlite&logoColor=white" alt="SQLite + Turso" />
</p>

<p>
  <a href="#tentang-hidrosense">Ringkasan</a> •
  <a href="#fitur-utama">Fitur Utama</a> •
  <a href="#sistem-cerdas">Sistem Cerdas</a> •
  <a href="#pipeline-ai">Pipeline AI</a> •
  <a href="#teknologi-utama">Teknologi</a> •
  <a href="#mulai-cepat">Mulai Cepat</a> •
  <a href="#pengujian-dan-kualitas">Pengujian</a> •
  <a href="#tim-pengembang">Tim</a>
</p>

<br />

<img src="assets/repo-img/Hidrosense%20Repository.png" alt="Pratinjau Produk HidroSense" width="100%" />

</div>

---

## Tentang HidroSense

**HidroSense** adalah aplikasi mobile *offline-first* untuk mendigitalkan operasional budidaya selada hidroponik sistem **NFT (*Nutrient Film Technique*)** secara terpadu—mulai dari pencatatan inventaris, penyemaian, pemindahan ke meja tanam, pemantauan usia dan kerusakan tanaman, deteksi dini hama lewat kamera, hingga panen dan penjualan.

Aplikasi ini dikembangkan bersama mitra lapangan **Hidro Selada** (Bapak Agus, Sabrang, Ambulu, Kabupaten Jember) yang mengelola **12 meja tanam** berkapasitas **3.000 lubang** (`12 × 250` lubang) dengan siklus tanam bertahap (*staggered*) setiap 10 hari—15 hari penyemaian dan ±45 hari pertumbuhan hingga panen (~700 kg/bulan). Sebelumnya seluruh catatan stok, usia batch tanaman, dokumentasi hama, dan rekap panen dikerjakan secara manual di buku dan galeri ponsel.

### Target Dampak Operasional

| Proses Operasional | Pencatatan Manual | Target dengan HidroSense | Efisiensi Waktu |
| :--- | :--- | :--- | :---: |
| Pencatatan & rekap inventaris (2×/bulan) | ~120 menit/bulan | ~60 menit/bulan | **50%** |
| Monitoring siklus budidaya (12 meja / 3.000 lubang) | ~90–120 menit/sesi | ~45 menit/sesi | **62,5%** |
| Pengecekan kapasitas meja & tanaman rusak | ~90 menit/sesi | ~30 menit/sesi | **66,7%** |
| Dokumentasi hama & penentuan penanganan | ~60 menit/kejadian | ~20 menit/kejadian | **66,7%** |
| Pencatatan & rekap panen–penjualan (2×/bulan) | ~120 menit/bulan | ~60 menit/bulan | **50%** |

---

## Fitur Utama

### 1. Siklus Budidaya NFT Terhubung Batch
- **Penyemaian Bibit:** Catat tanggal semai dan jumlah benih, pantau usia bibit secara otomatis, dan terima notifikasi pengingat ketika bibit mencapai usia siap pindah **15 hari**.
- **Meja Tanam & Pemindahan:** Pantau okupansi lubang tanam (hingga 250 lubang/meja), status fisik meja, serta jejak **HSS (*Hari Setelah Semai*)** setiap batch tanaman hasil pemindahan.
- **Kerusakan Tanaman:** Catat tanaman busuk atau gagal tumbuh per batch sehingga jumlah tanaman aktif dan ketersediaan lubang selalu akurat.
- **Panen & Penjualan:** Pantau estimasi panen (±45 hari sejak pindah tanam), catat jumlah dan bobot panen, lalu kelola transaksi penjualan lengkap dengan perhitungan otomatis sisa hasil panen dan nilai penjualan.

### 2. Inventaris Berbasis Buku Besar (*Stock Ledger*)
- Saldo stok benih, media tanam, nutrisi/pupuk, dan obat hama dihitung dari **akumulasi transaksi masuk dan keluar**, bukan angka statis yang rentan selisih.
- Mendukung pembalikan transaksi (*stock reversal*), batas stok minimum, pengarsipan barang nonaktif, serta keterkaitan dengan penggunaan bahan saat perawatan tanaman.

### 3. Deteksi Hama On-Device & Rotasi Obat
- Pindai daun selada langsung dari kamera atau galeri secara **luring di perangkat** menggunakan model **YOLOv11n TensorFlow Lite**.
- Hasil pindaian terhubung langsung ke batch/meja tanam terkait, menghasilkan rekomendasi penanganan dan **rencana rotasi golongan bahan aktif (IRAC MoA)** untuk menekan resistensi hama.
- Petani memegang keputusan penuh untuk **menerima atau menolak** rekomendasi (beserta alasan) lalu mencatat tindakan perawatan aktual.

### 4. Prakiraan Cuaca BMKG 
- Mengambil kondisi dan prakiraan cuaca resmi **BMKG** berdasarkan lokasi kebun (deteksi GPS otomatis maupun pemilihan kode wilayah `adm4`), lengkap dengan peringatan perawatan berbasis **logika fuzzy**.
- Seluruh pencatatan lapangan tersimpan dan tersinkronisasi otomatis ke server **Turso (libSQL)**.

### Hak Akses Pengguna (RBAC)

| Modul | Petani (Pemilik) | Pegawai |
| :--- | :---: | :---: |
| Inventaris & Mutasi Stok | Baca & Tulis | Baca & Tulis |
| Penyemaian, Meja Tanam, Pemindahan, Kerusakan | Baca & Tulis | Baca & Tulis |
| Panen | Baca & Tulis | Baca & Tulis |
| Penjualan | Baca & Tulis | — |
| Deteksi Hama AI, Rekomendasi & Perawatan | Baca, Tulis & Putuskan | — |
| Prakiraan & Rekomendasi Cuaca BMKG | Baca | — |
| Manajemen Akun Pegawai | Kelola Penuh | — |
| Profil Sendiri | Baca & Ubah | Baca, Ubah & Nonaktifkan |

---

## Sistem Cerdas

HidroSense menggabungkan tiga komponen kecerdasan terapan yang saling melengkapi:

### A. Deteksi Hama On-Device (`YOLOv11n` FP16 TFLite)

Model deteksi objek `yolo11n_lettuce_pests.tflite` (`5,4 MB`, input `640×640`) berjalan sepenuhnya di perangkat melalui `tflite_flutter` tanpa harus mengirim foto ke server. Versi produksi saat ini (`yolo11n-fp16-5c0424e8`) mendeteksi dua kelas hama utama selada hidroponik: **`whitefly` (kutu kebul)** dan **`aphids` (kutu daun)**, sementara *thrips* disiapkan sebagai perluasan kelas berikutnya.

Model dilatih menggunakan **1.627 gambar bersih unik** (`1.131` positif + `496` negatif/OOD dunia nyata, **tanpa data sintetis**, pembagian *zero-leakage*) agar tahan terhadap latar belakang selain daun selada.

| Metrik Evaluasi (Embedded Mobile TFLite `640×640`, *Held-Out Test Split*) | Nilai |
| :--- | ---: |
| **mAP@50** | **99,46%** |
| **mAP@75** | **92,21%** |
| **mAP@50-95** | **73,58%** |
| **Precision / Recall / F1-Score** | **98,97% / 99,16% / 99,06%** |
| **Akurasi Klasifikasi Hama (`whitefly` vs `aphids`)** | **100,00%** |
| **Anti-Halusinasi — FPR OOD Dunia Nyata** *(orang, botol, makanan, benda acak)* | **0,00%** (`0 / 28`) |
| **Anti-Halusinasi — FPR Extended COCO OOD** | **0,56%** (`1 / 180`) |
| **Ambang Produksi Terkalibrasi** | `confidence = 0,50` · `IoU = 0,45` |

### B. Mesin Rotasi Pestisida (*Forward Chaining* + Skema IRAC MoA)

Mesin rekomendasi di `apps/backend/src/features/rotation/` menerapkan **9 aturan *forward chaining*** berbasis **Pengendalian Hama Terpadu (PHT)** dan skema **IRAC *Mode of Action* (MoA)**:

- **Prioritas PHT berdasarkan tingkat serangan:** Ringan mengutamakan cara paling aman (`mekanis → hayati → nabati`), sedang memprioritaskan hayati/nabati sebelum kimia, dan berat memilih kimia dengan MoA paling jarang dipakai.
- **Rotasi cara kerja, bukan sekadar merek:** Maksimal **2 kali aplikasi per keluarga MoA dalam satu siklus 30 hari** per meja tanam, termasuk pemblokiran pasangan **resistensi silang**.
- **Keamanan panen (PHI):** Bahan kimia hanya disarankan jika masa tunggu panen (*Pre-Harvest Interval*) masih muat dalam sisa hari menuju panen meja terkait.
- **Efisiensi multi-hama:** Bila satu foto mendeteksi lebih dari satu hama, obat yang mencakup keduanya dalam tingkat PHT yang sama diprioritaskan agar cukup satu penyemprotan.

### C. Rekomendasi Perawatan Cuaca (Logika Fuzzy Zadeh + BMKG)

Data suhu, kelembapan, dan curah hujan dari **API BMKG** diolah menggunakan **logika fuzzy (operator Zadeh)** di `apps/mobile/lib/core/fuzzy_weather.dart` dan `weather_rules.dart` untuk menghitung **derajat risiko (0–100%)**—misalnya peringatan dini jamur daun saat kelembapan tinggi atau stres panas pada siang hari—serta memicu notifikasi perawatan lokal bila melewati ambang penting.

> [!NOTE]
> Seluruh hasil deteksi hama, saran rotasi obat, dan rekomendasi cuaca berfungsi sebagai **pendukung keputusan (*decision support*)**. HidroSense tidak menjalankan tindakan perawatan secara otomatis; keputusan akhir selalu berada di tangan petani.

---

## Pipeline AI

Pengembangan model deteksi hama di direktori `ml/` mengikuti alur terstruktur sembilan tahap dengan gerbang kelayakan (*promotion gate*) ketat sebelum artefak TFLite disematkan ke aplikasi mobile:

<table>
  <tr>
    <td width="290" align="center" valign="top">
      <img src="assets/pipeline-ai/pipeline.png" alt="Diagram Pipeline AI HidroSense" width="260" />
    </td>
    <td valign="top">
      <ol>
        <li><strong>Pengumpulan &amp; Pembersihan Data</strong> — Menggabungkan gambar <code>whitefly</code>, <code>aphids</code>, daun selada sehat, dan sampel negatif/OOD COCO; membuang anotasi <em>molted skin</em> (<code>176</code> dihapus) serta melakukan deduplikasi berbasis <em>perceptual hashing</em> (<code>ml/prepare_dataset.py</code>, <code>ml/ood_negatives.py</code>).</li>
        <li><strong>Split Anti-Leakage</strong> — Membagi <code>1.627</code> gambar bersih unik ke <code>train</code> (<code>1.256</code>), <code>val</code> (<code>239</code>), dan <code>test</code> (<code>132</code>) secara <em>zero-leakage</em> agar tidak ada gambar identik atau nyaris serupa yang bocor lintas split.</li>
        <li><strong>Penyeimbangan &amp; Augmentasi</strong> — Menerapkan <em>oversampling</em>, simulasi <em>zoom-out</em> jarak kamera ponsel, dan augmentasi visual menggunakan Albumentations (<code>ml/visual_pipeline.py</code>).</li>
        <li><strong>Training Baseline</strong> — Melatih model dasar <strong>YOLOv11n</strong> pada <strong>Kaggle T4 GPU</strong> sebagai tolok ukur performa awal (<code>ml/train.py</code>, <code>ml/kaggle_train_entry.py</code>).</li>
        <li><strong>Training Model Produksi</strong> — Pelatihan penuh <strong>YOLOv11n selama 90 epoch</strong> (konvergensi terbaik pada epoch 79) dengan konfigurasi produksi.</li>
        <li><strong>Kalibrasi Threshold</strong> — Penyetelan ambang deteksi pada split validasi untuk menjaga keseimbangan presisi dan recall (<code>conf = 0,50</code>, <code>IoU = 0,45</code>).</li>
        <li><strong>Ekspor ke TFLite FP16</strong> — Konversi model ke format <strong>TensorFlow Lite FP16</strong> (<code>640×640</code>, ukuran <code>5,4 MB</code>) melalui <code>ml/export_tflite.py</code>.</li>
        <li><strong>Evaluasi &amp; Uji Kelayakan</strong> — Pemeriksaan otomatis <code>mAP</code>, recall multi-skala, uji anti-halusinasi <strong>OOD</strong>, ketahanan pencahayaan/blur kamera ponsel, serta <strong>paritas tensor PyTorch vs TFLite</strong> (<code>ml/evaluate.py</code>). Jika <em>belum lolos</em>, alur kembali ke tahap pengumpulan dan pembersihan data.</li>
        <li><strong>Embed &amp; Integrasi ke Aplikasi Flutter (Offline)</strong> — Model yang <em>lolos</em> beserta <code>labels.txt</code> dan <code>model_metadata.json</code> (dengan checksum SHA-256) disematkan ke <code>apps/mobile/assets/ml/</code> untuk inferensi luring penuh di perangkat.</li>
      </ol>
    </td>
  </tr>
</table>

---

## Teknologi Utama

| Lapisan | Teknologi |
| :--- | :--- |
| **Mobile** | Flutter `3.44+` (Dart `^3.12`), Riverpod, `sqflite`, `tflite_flutter`, `workmanager`, `geolocator`, `flutter_local_notifications`, font Poppins |
| **Backend API** | Node.js `>=22.13`, TypeScript, Fastify 5, Zod 4, `@fastify/helmet`, `@fastify/cors`, Biome |
| **Basis Data** | SQLite lokal (`sqflite` di perangkat, `file:` untuk dev backend) & Turso / `@libsql/client` (26 migrasi SQL berversi) |
| **Machine Learning** | Ultralytics YOLOv11n, Albumentations, LiteRT (`ai-edge-litert`), Pytest |
| **Integrasi Eksternal** | API Prakiraan Cuaca BMKG, Cloudinary (opsional untuk arsip foto pindaian) |
| **CI/CD** | GitHub Actions (`mobile-ci.yml`: typecheck, lint, batas baris, unit & integration test) |

<details>
<summary><b>Ringkasan Modul & Endpoint REST API (<code>/api/v1</code>)</b></summary>

<br />

| Kelompok | Endpoint Utama |
| :--- | :--- |
| **Kesehatan Layanan** | `GET /health/live`, `GET /health/ready` |
| **Autentikasi & Sesi** | `/api/v1/auth/login`, `/api/v1/auth/refresh`, `/api/v1/auth/logout`, `/api/v1/auth/me` |
| **Akun & Profil** | `/api/v1/employees` (CRUD, `/activate`, `/deactivate`), `/api/v1/profile` |
| **Inventaris, Obat & Stok** | `/api/v1/inventaris`, `/api/v1/jenis-inventaris`, `/api/v1/obat`, `/api/v1/obat-katalog`, `/api/v1/stok`, `/api/v1/stok/:id/reverse` |
| **Budidaya NFT** | `/api/v1/penyemaian`, `/api/v1/meja-tanam`, `/api/v1/pemindahan`, `/api/v1/kerusakan` |
| **Panen & Penjualan** | `/api/v1/panen`, `/api/v1/penjualan` |
| **Hama, Rotasi & Foto** | `/api/v1/pindaian`, `/api/v1/rekomendasi-obat` (`/:id/terima`, `/:id/tolak`), `/api/v1/unggahan/tanda-tangan` |
| **Cuaca & Notifikasi** | `/api/v1/weather/regions`, `/api/v1/weather/locate`, `/api/v1/weather/forecast`, `/api/v1/notifications` |
| **Sinkronisasi Luring** | `/api/v1/sync/operations`, `/api/v1/sync/changes`, `/api/v1/sync/status` (idempoten berbasis `Idempotency-Key` & `X-Client-Id`) |

</details>

---

## Mulai Cepat

### Prasyarat

- **Node.js `>= 22.13`** dan `npm`
- **Flutter SDK `3.44+`** (Dart `^3.12`) serta Android SDK / `adb` untuk menjalankan di perangkat atau emulator Android
- **Python `3.10+`** *(opsional, hanya jika ingin menjalankan pipeline pelatihan/evaluasi ML di `ml/`)*

### 1. Clone Repositori

```bash
git clone https://github.com/devinayeon/hidrosense.git
cd hidrosense
```

### 2. Jalankan Backend API

Dari direktori `apps/backend`:

```powershell
cd apps/backend
npm ci
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
npm run db:migrate
npm run db:seed
npm run dev
```

- Server aktif secara bawaan di `http://127.0.0.1:3000` (health check: `/health/live` dan `/health/ready`).
- `npm run db:seed` mengisi data contoh dan mencetak kredensial akun uji khusus pengembangan.
- Untuk panduan backend lebih lanjut (termasuk *database refresh* dan build produksi), lihat [apps/backend/README.md](apps/backend/README.md).

### 3. Jalankan Aplikasi Mobile

Buka terminal baru pada direktori `apps/mobile`:

```powershell
cd apps/mobile
flutter pub get
flutter devices
```

Pilih target perangkat yang digunakan:

```powershell
# Android fisik via USB (aktifkan USB debugging)
adb reverse tcp:3000 tcp:3000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1

# Android Emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1

# Windows Desktop
flutter run -d windows --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1
```


<details>
<summary><b>Konfigurasi Lingkungan Backend (<code>apps/backend/.env</code>) & Akun Petani Pertama</b></summary>

<br />

| Variabel | Keterangan |
| :--- | :--- |
| `DATABASE_URL` | Jalur SQLite lokal (`file:./data/hidrosense.db`) atau URL Turso (`libsql://...`) |
| `DATABASE_AUTH_TOKEN` | Token autentikasi Turso (kosongkan bila memakai file lokal) |
| `NODE_ENV`, `HOST`, `PORT`, `LOG_LEVEL` | Pengaturan runtime server (produksi mewajibkan HTTPS lewat proxy tepercaya) |
| `CORS_ORIGINS` | Daftar *origin* browser dipisah koma (kosongkan untuk menonaktifkan CORS browser) |
| `TRUSTED_PROXIES` / `TRUST_PROXY_HOPS` | Konfigurasi reverse proxy TLS (isi salah satu saja sesuai topologi deploy) |
| `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` | Opsional — isi ketiganya bersama untuk menyimpan foto pindaian hama ke Cloudinary |

**Membuat akun petani pertama tanpa data seeder** (tidak ada password bawaan maupun registrasi publik):

```powershell
cd apps/backend
npm run build
$env:BOOTSTRAP_USERNAME = 'username-petani'
$env:BOOTSTRAP_NAME = 'Nama Petani'
try {
  $env:BOOTSTRAP_PASSWORD = [System.Net.NetworkCredential]::new('', (Read-Host 'Password (12-128 karakter)' -AsSecureString)).Password
  npm run auth:bootstrap
} finally {
  Remove-Item Env:BOOTSTRAP_PASSWORD -ErrorAction SilentlyContinue
  Remove-Item Env:BOOTSTRAP_USERNAME -ErrorAction SilentlyContinue
  Remove-Item Env:BOOTSTRAP_NAME -ErrorAction SilentlyContinue
}
```

</details>

---

## Pengujian dan Kualitas

Jalankan perintah berikut dari direktori root repositori:

| Perintah | Cakupan Pemeriksaan |
| :--- | :--- |
| `npm run setup` | Memasang dependensi backend (`npm --prefix apps/backend ci`) |
| `npm run check:backend` | Typecheck TypeScript, lint Biome, pemeriksaan batas baris, dan seluruh tes backend |
| `npm run check:mobile` | `flutter analyze` dan seluruh unit/widget/integration test mobile |
| `npm run check` | Menjalankan pemeriksaan backend dan mobile secara berurutan |


Untuk menguji pipeline *machine learning* (opsional):

```bash
pip install -r ml/requirements.txt
pytest ml/tests
```

---

## Tim Pengembang

Dikembangkan oleh **Kelompok A9** — Mata Kuliah **Pengembangan Perangkat Lunak**, Program Studi Informatika, **Fakultas Ilmu Komputer (FASILKOM), Universitas Jember** (2026) bekerja sama dengan mitra **Hidro Selada** (Sabrang, Ambulu, Kabupaten Jember).

| Nama | Peran |
| :--- | :--- |
| **Aditya Dwi Ferdiansyah** | Project Manager & UI/UX Designer |
| **Siti Raudatul Jannah** | System Analyst |
| **Mochammad Wildan Alqori'in** | Backend & Frontend Developer |