# TAKARKUY Mobile

**TAKARKUY** (Tata Kelola Anggaran dan Resep, Kuy!) adalah aplikasi untuk membantu pengguna merencanakan menu makanan yang sehat, hemat, dan minim limbah makanan. Berbeda dari aplikasi resep konvensional, TAKARKUY memulai perencanaan dari anggaran dan stok bahan yang sudah tersedia, kemudian menyusun rekomendasi menu untuk hari-hari berikutnya.

**Tautan APK:** [Download](https://drive.google.com/drive/folders/1PHByLB1w436oRDfisw9OZWzvvfuKgvq0?usp=sharing)\
**Aplikasi web:** [alfredo-nathaniel-takarkuy.pws.cs.ui.ac.id](https://alfredo-nathaniel-takarkuy.pws.cs.ui.ac.id)\
**Desain:** [Figma](https://www.figma.com/design/EwuNvVKhBjAzQH1OYC6Cs7/Untitled?node-id=0-1&t=b5W2dmy5bpgVoPdF-1)\
**Video Promosi:** [Youtube](https://youtu.be/Xs3A8yEGhLc)\
**File Tes Struk Belanja:** [Struk]([https://youtu.be/Xs3A8yEGhLc](https://drive.google.com/drive/folders/1RYOWdrWFjpkpGFtOAALVlSm5-ZYVcHYS))

## Anggota Kelompok

| Nama | NPM |
| --- | --- |
| Alfredo Nathaniel Putra Harsono | 2506656412 |
| Alena Aura Deviyana | 2506656394 |
| Aiko Zahwa | 2506617140 |
| Attar Rais Hakam | 2506656495 |
| Rajendra Akbar Mahdiansyah | 2506596874 |

## Latar Belakang dan Proposisi Nilai

### Visi

TAKARKUY bertujuan mendukung pola konsumsi pangan yang terencana, efisien secara finansial, dan ramah lingkungan. Aplikasi ini ingin membuat pola makan sehat yang terjangkau lebih mudah diakses oleh masyarakat Indonesia tanpa menyisakan bahan makanan yang terbuang.

### Masalah yang Diselesaikan

- **Limbah makanan rumah tangga:** bahan makanan terlupakan, kedaluwarsa, atau membusuk karena pengguna tidak tahu kapan harus mengolahnya.
- **Anggaran belanja tidak efisien:** pengguna kesulitan membagi anggaran makan harian atau mingguan secara realistis.
- **Nutrisi terabaikan demi berhemat:** penghematan sering dilakukan dengan mengorbankan kualitas gizi.
- **Resep kurang fleksibel:** banyak aplikasi resep mengharuskan pengguna membeli bahan baru yang mahal atau tidak sesuai dengan kebiasaan memasak lokal.

### Target Pengguna

- Mahasiswa dan anak kos yang membutuhkan menu bergizi dengan anggaran terbatas.
- Keluarga muda yang ingin mengoptimalkan pengeluaran dapur dan isi kulkas.
- Konsumen yang peduli lingkungan dan ingin mengurangi limbah makanan.

### Alasan Versi Mobile

Kegiatan berbelanja, mengecek isi kulkas, dan memasak umumnya dilakukan jauh dari laptop. Versi mobile membawa fitur TAKARKUY ke tempat kegiatan tersebut berlangsung: memotret struk langsung di kasir, melihat daftar belanja di pasar, dan mengikuti langkah resep di dapur.

## Daftar Modul dan Pembagian Kerja

Setiap anggota memegang satu modul, mulai dari tampilan Flutter hingga *endpoint* API di proyek Django. Cakupan di bawah ini sesuai dengan fitur yang sudah tersedia di aplikasi mobile.

### Modul 1: Landing Page & Smart Budget Meal Planner

**PIC:** Alfredo Nathaniel Putra Harsono

- **Landing page:** layar pertama bagi tamu yang memperkenalkan TAKARKUY dan mengarahkan pengguna untuk masuk atau mendaftar.
- **Planner:** pengguna mengisi anggaran, durasi 1–7 hari, jumlah orang, waktu makan, target gizi, dan bahan yang dihindari. Hasilnya berupa jadwal menu per hari, daftar belanja dengan estimasi harga, total belanja dibandingkan dengan anggaran, dan estimasi gizi harian.
- **Rencana Saya:** daftar rencana tersimpan dan draf, beserta aksi menyimpan, mengubah judul dan tanggal mulai, serta menghapus rencana.

**CRUD:**

- **Create:** membuat dan menyimpan rencana.
- **Read:** melihat daftar dan detail rencana.
- **Update:** mengubah judul dan tanggal mulai rencana.
- **Delete:** menghapus rencana.

### Modul 2: Smart Pantry

**PIC:** Rajendra Akbar Mahdiansyah

- **Input bahan:** memotret struk dengan kamera ponsel atau memasukkan bahan secara manual. Hasil pindai dapat diperiksa dan diedit sebelum disimpan.
- **Virtual Pantry:** daftar stok yang dikelompokkan per lokasi simpan, dilengkapi pencarian, urutan, serta filter hampir kedaluwarsa, sudah kedaluwarsa, dan tanpa tanggal.

**CRUD:**

- **Create:** menambah bahan.
- **Read:** melihat stok dan perkiraan tanggal kedaluwarsa.
- **Update:** mengubah nama, jumlah, satuan, kategori, lokasi simpan, dan tanggal kedaluwarsa.
- **Delete:** menghapus bahan.

### Modul 3: User Account & Food Preference

**PIC:** Attar Rais Hakam

- **Autentikasi:** daftar, masuk, dan keluar menggunakan akun yang sama dengan versi web.
- **Profil:** nama, *username*, *email*, dan avatar.
- **Preferensi makanan:** target gizi, waktu makan, jumlah orang, alergi, dan bahan yang dihindari. Data ini menjadi nilai awal Modul 1 dan penyaring resep Modul 4.

**CRUD:**

- **Create:** mendaftarkan akun.
- **Read:** melihat akun dan preferensi.
- **Update:** mengubah profil, kata sandi, dan preferensi.
- **Delete:** belum termasuk cakupan.

### Modul 4: Recipe Book

**PIC:** Alena Aura Deviyana

- **Recipe book:** mencari resep berdasarkan nama atau bahan, dengan filter waktu makan dan favorit. Detail resep berisi bahan, gizi, estimasi harga, dan cara memasak; takaran menyesuaikan jumlah porsi.
- **Favorit:** menyimpan dan menghapus resep favorit dari halaman daftar maupun detail resep.

**CRUD:**

- **Create:** menyimpan resep ke favorit.
- **Read:** mencari dan melihat resep, detail resep, serta resep favorit.
- **Update:** belum termasuk cakupan.
- **Delete:** menghapus resep dari favorit.

### Modul 5: Dashboard, Resep Saya & Market Locator

**PIC:** Aiko Zahwa

- **Dashboard:** layar utama setelah masuk yang berisi menu hari ini, jadwal 7 hari ke depan, pintasan ke fitur utama, bahan yang hampir kedaluwarsa, dan rekomendasi resep.
- **Resep Saya:** membuat dan menyimpan resep pribadi (nama, waktu makan, porsi, bahan, langkah, dan estimasi harga).
- **Market locator:** memakai lokasi ponsel untuk menampilkan pasar tradisional terdekat.

**CRUD:**

- **Create:** menambah resep pribadi.
- **Read:** melihat Dashboard dan Resep Saya.
- **Update:** mengubah resep pribadi.
- **Delete:** menghapus resep pribadi.

## Tampilan Aplikasi

Tangkapan layar diambil pada ukuran layar ponsel (390 × 844) dan dikelompokkan sesuai modul.

### Modul 1: Landing Page & Smart Budget Meal Planner

| Landing page | Daftar rencana | Buat rencana | Detail rencana |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/landing.jpg" width="180" alt="Landing page dengan ajakan mulai"> | <img src="docs/screenshots/planner.jpg" width="180" alt="Daftar rencana tersimpan dan draf"> | <img src="docs/screenshots/planner-buat.jpg" width="180" alt="Formulir anggaran, durasi, jumlah orang, dan target gizi"> | <img src="docs/screenshots/planner-detail.jpg" width="180" alt="Total belanja dibandingkan anggaran dan jadwal menu per hari"> |

### Modul 2: Smart Pantry

| Stok Pantry | Pindai struk | Input manual |
| :---: | :---: | :---: |
| <img src="docs/screenshots/pantry.jpg" width="180" alt="Daftar stok per lokasi simpan dengan perkiraan kedaluwarsa"> | <img src="docs/screenshots/pantry-pindai-struk.jpg" width="180" alt="Layar pindai struk belanja"> | <img src="docs/screenshots/pantry-input-manual.jpg" width="180" alt="Formulir menambah bahan tanpa struk"> |

### Modul 3: User Account & Food Preference

| Masuk | Daftar akun | Akun dan preferensi |
| :---: | :---: | :---: |
| <img src="docs/screenshots/masuk.jpg" width="180" alt="Halaman masuk"> | <img src="docs/screenshots/daftar.jpg" width="180" alt="Formulir pendaftaran akun"> | <img src="docs/screenshots/akun.jpg" width="180" alt="Profil dan preferensi makanan"> |

### Modul 4: Recipe Book

| Buku resep | Detail resep |
| :---: | :---: |
| <img src="docs/screenshots/resep.jpg" width="180" alt="Daftar resep dengan filter waktu makan dan favorit"> | <img src="docs/screenshots/resep-detail.jpg" width="180" alt="Detail resep dengan porsi, status stok, dan estimasi biaya"> |

### Modul 5: Dashboard, Resep Saya & Market Locator

| Dashboard | Resep Saya | Pasar terdekat |
| :---: | :---: | :---: |
| <img src="docs/screenshots/dashboard.jpg" width="180" alt="Dashboard dengan menu hari ini dan bahan hampir kedaluwarsa"> | <img src="docs/screenshots/resepku.jpg" width="180" alt="Daftar resep pribadi"> | <img src="docs/screenshots/pasar-terdekat.jpg" width="180" alt="Pencarian pasar tradisional terdekat"> |

## Peran Pengguna

| Peran | Hak Akses di Aplikasi Mobile |
| --- | --- |
| Tamu (*Guest*) | Membuka *landing page* serta mendaftar atau masuk. |
| Pengguna Terdaftar (*Registered User*) | Mengelola rencana menu, daftar belanja, Virtual Pantry, profil dan preferensi, resep favorit, serta Resep Saya; melihat resep; serta membuka Dashboard dan *market locator*. |

## Alur Integrasi Aplikasi Mobile dan Web

Aplikasi mobile tidak memiliki basis data sendiri. Semua data disimpan di aplikasi web Django yang berjalan di PWS, sehingga akun, rencana, stok, dan resep yang sama dapat diakses dari web maupun ponsel.

```text
Aplikasi Flutter  ──(HTTP request)──▶  Django REST Framework (web di PWS)  ──▶  Database
       ▲                                          │
       └──────────────(respons JSON)──────────────┘
```

1. Pengguna masuk di aplikasi mobile menggunakan akun yang sama dengan versi web. Server membalas dengan sebuah token, dan setiap permintaan berikutnya membawa *header* `Authorization: Token <token>`.
2. Saat sebuah halaman dibuka atau pengguna menyimpan perubahan, aplikasi mengirim permintaan HTTP ke *endpoint* API di web.
3. Django REST Framework memeriksa status masuk dan kepemilikan data, membaca atau mengubah basis data, lalu mengirim balasan dalam format JSON.
4. Aplikasi mengubah JSON tersebut menjadi objek Dart (model) dan menampilkannya di layar.
5. Perubahan dari aplikasi mobile langsung tersimpan di basis data yang sama sehingga ikut terlihat di versi web, begitu pula sebaliknya.

### Daftar Endpoint API

Dokumentasi lengkap yang dibuat otomatis dari kode tersedia di [Swagger](https://alfredo-nathaniel-takarkuy.pws.cs.ui.ac.id/api/docs/) dan [Redoc](https://alfredo-nathaniel-takarkuy.pws.cs.ui.ac.id/api/redoc/).

- **Autentikasi:** menggunakan token DRF seperti pada Tutorial 10. `POST /api/auth/login/` membalas `{"status": true, "username": ..., "token": ...}`, lalu aplikasi mengirim `Authorization: Token <token>` pada setiap permintaan. `POST /api/auth/logout/` mencabut token tersebut (status 204).
- **Hak akses:** semua *endpoint*, kecuali masuk, keluar, dan daftar, mewajibkan pengguna masuk dan hanya mengembalikan data milik pengguna itu sendiri.
- **Format permintaan:** mengikuti semantik HTTP: `PATCH` untuk mengubah sebagian data, `PUT` untuk mengganti seluruh isi, `DELETE` untuk menghapus, dan `POST` untuk membuat data atau menjalankan aksi (masuk, simpan rencana, ganti kata sandi, pindai struk). Isi (*body*) berupa JSON; `version` dan `operation_key` ikut dikirim agar perubahan dari perangkat lain tidak tertimpa. Rute POST lama (`.../update/`, `.../delete/`) masih dilayani server agar APK versi awal tetap berfungsi.
- **Format galat:** setiap galat berbentuk `{"error": "pesan", "code": "kode"}`, ditambah `fields` untuk galat per kolom.

| Modul | Method | Endpoint | Fungsi |
| --- | --- | --- | --- |
| 1 Planner | GET, POST | `/api/planner/plans/` | Daftar rencana; membuat rencana (draf) dari anggaran |
| | GET, DELETE | `/api/planner/plans/<id>/` | Detail rencana (jadwal, daftar belanja, gizi); menghapus rencana |
| | POST | `/api/planner/plans/<id>/save/` | Menyimpan draf atau mengubah judul dan tanggal |
| 2 Pantry | GET, POST | `/api/pantry/items/` | Daftar stok (dengan filter kedaluwarsa); menambah bahan |
| | GET, PATCH, DELETE | `/api/pantry/items/<id>/` | Detail bahan; mengubah bahan; menghapus (membuang) bahan |
| | POST | `/api/pantry/receipt/scan/` | Membaca struk belanja |
| 3 Akun | POST | `/api/auth/login/`, `/api/auth/logout/`, `/api/auth/register/` | Masuk (menerbitkan token), keluar (mencabut token), dan daftar |
| | GET, PATCH | `/api/auth/profile/` | Profil dan preferensi makanan; mengubah profil |
| | PATCH | `/api/auth/preferences/` | Mengubah preferensi makanan dan alergi |
| | POST | `/api/auth/password/` | Mengganti kata sandi |
| 4 Resep | GET | `/api/recipes/`, `/api/recipes/<kode>/` | Mencari resep; detail resep |
| | GET | `/api/recipes/favorites/` | Daftar favorit |
| | PUT, DELETE | `/api/recipes/favorites/<kode>/` | Menandai atau melepas favorit |
| 5 Dashboard | GET | `/api/dashboard/summary/` | Ringkasan Dashboard |
| | GET, POST | `/api/dashboard/recipes/` | Daftar dan pembuatan Resep Saya |
| | GET, PUT, DELETE | `/api/dashboard/recipes/<id>/` | Detail, mengubah, dan menghapus Resep Saya |
| | GET | `/api/dashboard/markets/` | Pasar terdekat (parameter `lat` dan `lon`) |

Untuk memastikan semua *endpoint* aktif, jalankan perintah berikut dari folder proyek web:

```bash
python -m scripts.cek_api https://alfredo-nathaniel-takarkuy.pws.cs.ui.ac.id
```

Skrip tersebut masuk dengan akun Anda (kata sandi dimasukkan saat skrip berjalan), memanggil satu *endpoint* dari setiap modul, lalu menampilkan status masing-masing.

## Arsitektur dan Panduan Menyambungkan Modul

```text
lib/
  main.dart              akar aplikasi: ApiClient, AuthState (token), tema, router
  app/                   kerangka aplikasi (halaman awal)
  core/
    api/                 ApiConfig (alamat server) dan ApiClient (pintu ke API)
    router/              AppRoutes, go_router, dan transisi halaman
    theme/               AppColors dan AppTheme (sama dengan web)
    utils/               Debouncer dan optimistic()
    widgets/             FloatingPillNavBar, AsyncStateView, showAppSnackBar
  features/<modul>/      satu folder per modul: data/ (model, repository), providers/, screens/, widgets/
test/                    mengikuti struktur lib/
```

Aturan bersama agar aplikasi terasa sebagai satu produk:

- **Warna:** gunakan `AppColors` (misalnya `AppColors.green` dan `AppColors.muted`), bukan `Color(0x...)`. AppBar, tombol, input, kartu, dan SnackBar sudah otomatis mengikuti `AppTheme`.
- **Navigasi:** pindah halaman dengan `context.push(AppRoutes.pantry)`. Rute baru didaftarkan di `lib/core/router/app_router.dart` agar ikut mendapatkan transisi bersama.
- **API:** ambil `ApiClient` dengan `context.read<ApiClient>()`, lalu panggil `await api.get('/api/...')` atau `await api.post('/api/...', {...})`. Token login dikirim otomatis. Setiap kegagalan (galat server, koneksi terputus, atau balasan rusak) dilempar sebagai `ApiException` dengan pesan berbahasa Indonesia yang siap ditampilkan.
- **Login:** status masuk tersimpan di `AuthState` (`context.watch<AuthState>().isAuthenticated`). Rute Planner, Pantry, Resep, Dashboard, dan Akun otomatis dialihkan ke halaman Masuk jika pengguna belum masuk. Rute baru yang wajib login ditambahkan ke daftar `protected` di `app_router.dart`.
- **State:** simpan data modul di `ChangeNotifier` (Provider) dengan status memuat, berhasil, dan gagal, lalu tampilkan melalui `AsyncStateView` (lengkap dengan tombol "Coba lagi").
- **Interaksi:** pencarian menggunakan `Debouncer`, sedangkan hapus atau ubah yang langsung terlihat menggunakan `optimistic()` dengan tombol "Batal" di `showAppSnackBar`.

Contoh singkat memuat data di sebuah halaman:

```dart
final api = context.read<ApiClient>();
try {
  final rows = await api.get('/api/planner/plans/') as List;
  plans = rows.map((row) => BudgetPlan.fromJson(row)).toList();
} on ApiException catch (error) {
  showAppSnackBar(context, error.message, error: true);
}
```

**Tes tanpa internet:** jalankan aplikasi dengan `MockClient` dari `package:http/testing.dart` sebagai server tiruan beserta token tes, lalu periksa tampilan dan permintaan yang terjadi.

```dart
final client = MockClient((request) async {
  expect(request.url.path, '/api/planner/plans/');
  expect(request.headers['authorization'], 'Token test-token');
  return http.Response('[]', 200);
});
await tester.pumpWidget(TakarKuyApp(client: client, initialToken: 'test-token'));
```

**Alur kerja setiap anggota:**

1. Bekerja di satu *branch* per modul (`modul-<nama>`).
2. Membuat *commit* `test:` terlebih dahulu, lalu `feat:` atau `fix:`.
3. Memastikan `flutter analyze` dan `flutter test` lolos sebelum *push*.
4. Membuka *pull request* ke `main` yang wajib ditinjau oleh satu anggota lain dan diperiksa oleh CodeRabbit.

## Menjalankan Secara Lokal

**Prasyarat:** Flutter SDK (kanal *stable*, Dart 3.13 atau lebih baru), Git, serta Android Studio dengan emulator Android atau ponsel Android dengan *USB debugging* aktif. Google Chrome dapat dipakai untuk mencoba versi web.

```bash
git clone https://github.com/PBPUY-11-C/TAKARKUY-APK.git
cd TAKARKUY-APK

flutter pub get
flutter devices        # cek emulator, ponsel, atau Chrome yang terdeteksi
flutter run            # jalankan di perangkat yang tersedia
# atau: flutter run -d chrome
```

Periksa kode dan jalankan tes dengan `flutter analyze` dan `flutter test`. Untuk membuat APK, jalankan `flutter build apk --release` (hasilnya tersimpan di `build/app/outputs/flutter-apk/`).

Secara bawaan, aplikasi menggunakan server PWS. Untuk mencoba dengan server Django di laptop, jalankan server web (`python manage.py runserver`), lalu:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
```

Django sudah mengizinkan Flutter dari `localhost` untuk memanggil `/api/` (CORS), sehingga fitur masuk dan data dapat langsung dicoba di Chrome.

## AI Disclosure

### AI di dalam Aplikasi

Aplikasi mobile tidak memanggil layanan AI secara langsung. Fitur **Pindai Struk** di Modul 2 mengirim foto struk ke *endpoint* `POST /api/pantry/receipt/scan/` milik aplikasi web, lalu server membacanya dengan AI lewat **GATER** (gateway berformat OpenAI) memakai model **`gemini-3.8-flash`**; tugas teks seperti pencocokan nama bahan memakai **`deepseek-v4-flash`** (diatur melalui *environment variable* `PANTRY_LLM_PROVIDER`, `PANTRY_LLM_MODEL`, dan `PANTRY_LLM_TEXT_MODEL`). Berbeda dari versi web yang membaca struk dengan Tesseract.js terlebih dahulu dan hanya memakai AI sebagai cadangan, versi mobile langsung memakai AI di server. Karena antrean server AI membuat pembacaan butuh 5–60 detik, aplikasi menunggu hingga 100 detik untuk unggahan struk dan menampilkan progres berpersen. AI tidak pernah menjadi sumber kebenaran:

- Hasil pindai tidak langsung disimpan. Pengguna selalu memeriksa dan mengedit daftar bahan di layar sebelum menyimpannya ke Pantry.
- Kode bahan dari AI dicocokkan ulang dengan katalog; kode yang tidak dikenal dibuang lalu dicocokkan secara lokal tanpa AI.
- Perkiraan masa simpan dari AI diberi label dan diganti dengan acuan resmi bila tersedia.
- Pemanggilan dibatasi kuota harian per akun dan ukuran foto maksimal 10 MB. Foto struk hanya dibaca di memori server dan tidak disimpan.
- Jika AI tidak tersedia (misalnya tanpa API key, kuota habis, atau struk tidak terbaca), aplikasi menampilkan pesan yang jelas dan pengguna tetap dapat menambah bahan melalui input manual.

Prompt, batasan, dan pencatatan pemakaian AI dijelaskan di [DATA_API.md](https://github.com/PBPUY-11-C/TAKARKUY/blob/main/DATA_API.md) pada repositori aplikasi web.

### AI dalam Proses Pengembangan

Setiap anggota memakai asisten AI sebagai alat bantu, bukan pengganti pemahaman. Kode dari AI baru masuk ke `main` setelah dibaca, dijalankan, diuji dengan `flutter analyze` dan `flutter test`, lalu digabung melalui *pull request*.

| Anggota | Alat AI | Dipakai untuk | Yang diperiksa dan diperbaiki manual |
| --- | --- | --- | --- |
| Alfredo (Modul 1) | Claude | Menyusun halaman Planner (form rencana, hasil dengan tab jadwal, belanja, dan gizi, serta tampilan tablet), kerangka aplikasi bersama (tema, *router*, `ApiClient`, dan navigasi), merapikan UI/UX lintas modul, serta membantu pengeditan video promosi. | Menentukan arah desain dan teks lewat beberapa putaran revisi, mencocokkan hasil rencana dengan data di versi web, serta menjalankan tes dan mengecek tampilan di ponsel sebelum *commit*. |
| Rajendra (Modul 2) | ChatGPT | Membantu halaman Stok Dapur yang tersambung ke API, kartu bahan yang bisa digeser untuk dihapus, pencarian, filter, dan urutan stok, form input manual dan pindai struk, panduan pindai struk, serta tes Pantry. | Menguji alur tambah, ubah, dan hapus bahan langsung di ponsel, memperbaiki tata letak yang terpotong, serta menyesuaikan label dan kode bahan dengan data web. |
| Attar (Modul 3) | Claude | Membantu alur masuk dan daftar yang tersambung ke API, sesi token dan opsi "Ingat saya", proteksi rute, pengaturan profil dan preferensi makanan, ganti kata sandi, serta tes akun. | Memastikan halaman yang wajib login tidak bisa dilewati, mengecek validasi form dan konfirmasi sebelum keluar, serta menguji akses API pada APK *release*. |
| Alena (Modul 4) | ChatGPT | Membantu katalog dan detail resep, pengatur porsi dan gizi, resep favorit, kurasi foto hidangan berlisensi, serta tes Modul 4. | Memeriksa takaran dan langkah resep, lisensi foto hidangan, serta tampilan katalog resep di ponsel dan tablet. |
| Aiko (Modul 5) | ChatGPT | Membantu templat *landing page*, CRUD Resep Saya, serta respons tiruan (*mock*) untuk tes Modul 5. | Mengecek alur tambah, ubah, dan hapus resep pribadi serta kesesuaian data Resep Saya dengan versi web. |

**Strategi *prompt* yang kami pakai:**

1. **Beri konteks, bukan hanya perintah.** Kami menyertakan berkas terkait, aturan proyek, dan contoh kode yang sudah ada agar hasil AI mengikuti struktur dan gaya kode kami, misalnya pemakaian `AppColors`, `ApiClient`, dan `AsyncStateView`.
2. **Minta perubahan kecil dan spesifik.** Satu *prompt* untuk satu masalah atau fitur agar hasilnya mudah dibaca dan ditinjau.
3. **Minta tes dan bukti.** AI diminta menulis atau memperbarui tes, lalu kami menjalankan sendiri `flutter analyze` dan `flutter test` sebelum menerima hasilnya.
4. **Tetapkan batasan.** Misalnya: AI tidak boleh mengubah folder modul anggota lain atau kontrak API di proyek web tanpa koordinasi, serta *commit* dan *push* dilakukan sendiri oleh anggota.

**Keterbatasan AI yang kami temui:**

- **Lolos tes belum tentu benar di layar.** Beberapa perubahan tampilan lolos tes otomatis tetapi tetap perlu dicek di emulator dan ponsel, misalnya jarak antarelemen, teks yang terpotong di layar 360–390 px, dan keterbacaan di mode gelap.
- **Konteks yang terbatas.** AI tidak selalu tahu fitur yang sudah dihapus atau diganti anggota lain, sehingga deskripsi modul sempat tidak sesuai dengan kode terbaru dan harus dicocokkan ulang.
- **Kontrak API perlu dicocokkan.** AI kadang menebak nama *field* atau bentuk respons JSON. Model Dart selalu kami cocokkan dengan Swagger dan respons asli dari server sebelum dipakai.
- **Saran yang terlalu luas.** AI kadang mengusulkan perubahan di luar cakupan atau menyentuh modul anggota lain. Perubahan seperti itu kami tolak atau sampaikan kepada pemilik modulnya.

**Cara kami mengendalikannya:** setiap perubahan masuk melalui *pull request* ke `main`, diuji otomatis di CI (`flutter analyze` dan `flutter test`), diperiksa oleh CodeRabbit, dan ditinjau anggota lain sebelum di-*merge*. Tanggung jawab atas kode tetap berada pada anggota yang meng-*commit*-nya.
