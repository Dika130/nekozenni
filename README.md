<p align="center">
  <img src="assets/images/nekozeni_mascot.jpg" alt="NekoZeni Mascot" width="140" />
</p>

<h1 align="center">NekoZeni — Cyber-Neko Personal Expense Tracker</h1>

<p align="center">
  Aplikasi mobile pencatat keuangan pribadi <strong>100% Offline-First</strong> bertema <strong>Kucing Anime Dark Mode Modern Futuristik</strong> (Oren, Abu-abu, Putih) dengan <strong>On-Device Machine Learning</strong>, pengingat tagihan rutin ter-styling, dan export laporan <strong>Excel (.xlsx)</strong>.
</p>

---

## Bahasa Pemrograman & Tech Stack

| Komponen | Bahasa / Teknologi | Keterangan |
| :--- | :--- | :--- |
| **Bahasa Utama** | **Dart (`^3.14.3`)** | Logika aplikasi, UI, state management, dan On-Device ML Engine |
| **Framework Mobile** | **Flutter (`3.50.3` / Material 3)** | Cross-platform Android, iOS, dan Web |
| **Native Android Host** | **Kotlin** & **Gradle (Kotlin DSL)** | Konfigurasi `MainActivity`, desugaring, dan notifikasi Android |
| **Native iOS Host** | **Swift** | Konfigurasi runner iOS |
| **Database Lokal** | **SQLite (`sqflite`)** + `shared_preferences` | Penyimpanan offline relasional di Android/iOS (+ fallback Web) |
| **Machine Learning** | **On-Device Multinomial Naive Bayes + TF-IDF (Pure Dart)** | Klasifikasi kategori otomatis real-time (< 10 ms) & *adaptive self-learning* |
| **Grafik & Visualisasi** | **`fl_chart`** | Donut Chart kategori interaktif & Bar Chart arus kas mingguan |
| **Export Laporan** | **`excel` + `path_provider` + `share_plus`** | Generate file Microsoft Excel asli (`.xlsx`) 3 worksheet |
| **Notifikasi Lokal** | **`flutter_local_notifications` + `timezone`** | Jadwal pengingat H-7/H-3/H-1/Hari-H + custom Android *BigTextStyle* & tombol aksi |
| **Tipografi & Lokalisasi** | **`google_fonts` + `intl`** | Font `Space Grotesk` & `Plus Jakarta Sans`, format Rupiah (`Rp`) & tanggal Indonesia |

---

## Fitur Utama

1. **Dashboard Command Center**
   - Total Saldo aktif, ringkasan Pemasukan & Pengeluaran bulan berjalan, *Budget Energy Bar*, tagihan terdekat, dan transaksi terbaru.
2. **Catat Cepat (< 5 Detik) + On-Device Machine Learning**
   - Input nominal cepat dengan format Rupiah otomatis dan *quick chips* (`+10rb`, `+25rb`, `+50rb`, `+100rb`).
   - **Auto-Klasifikasi Real-Time:** Mengetik catatan (*"Kopi Kenangan"*, *"Ojol ke kantor"*, *"Spotify"*, *"Gaji bulanan"*) langsung menebak kategori & tipe transaksi beserta *confidence score*.
   - **Adaptive Self-Learning:** Belajar otomatis dari setiap koreksi pengguna dan kata kunci kategori kustom.
3. **Manajemen Kategori Lengkap (CRUD + Hapus Aman)**
   - Buat, edit, dan hapus kategori (bawaan maupun kustom) dengan pilihan ikon, warna aksen, dan kata kunci awal ML.
   - Menghapus kategori yang sudah dipakai otomatis memindahkan transaksi terkait ke kategori pengganti dengan aman.
4. **Riwayat Transaksi & Hapus Salah Input (+ Undo)**
   - Dikelompokkan per hari, filter bulan/tipe/kategori, pencarian teks, tap-to-edit, *swipe-to-delete*, serta tombol **Hapus** langsung di Dashboard, Riwayat, maupun popup Edit Transaksi (dilengkapi **Undo**).
5. **Grafik Bulanan & ML Smart Forecast**
   - Donut Chart pengeluaran per kategori, Bar Chart mingguan Pemasukan vs Pengeluaran, proyeksi pengeluaran akhir bulan, dan deteksi anomali lonjakan kategori.
6. **Tagihan Rutin / Langganan & Notifikasi Ter-Styling Cyber-Neko**
   - Kelola langganan Mingguan/Bulanan/Tahunan, jadwal pengingat fleksibel (`H-7`, `H-3`, `H-1`, `Hari-H` + jam), tombol **Tandai Lunas** 1-tap, notifikasi Android berwarna dinamis + tombol aksi, serta tombol **Tes Notif** untuk pratinjau langsung.
7. **Export Excel (`.xlsx`) Multi-Sheet**
   - Menghasilkan workbook Excel asli dengan 3 sheet rapi: `Ringkasan`, `Detail Transaksi`, dan `Tagihan Rutin`.
8. **Gamifikasi Cyber-Neko**
   - **Status & Rank Bulanan (`S / A / B / C / D`)** dengan pesan dinamis sesuai kondisi budget.
   - **Daily Logging Streak** + tombol **Zero-Spend Day Check-in** agar streak tetap terjaga di hari tanpa pengeluaran.

---

## Struktur Proyek

```text
nekozeni/
├── assets/images/            # Maskot & logo NekoZeni
├── lib/
│   ├── domain/
│   │   ├── models/           # Model Category, Transaction, RecurringBill, Settings, ML, Rank
│   │   └── services/         # MlClassifierService & RankStreakService
│   ├── data/
│   │   ├── seed/             # Kategori bawaan & dataset kata kunci ML Bahasa Indonesia
│   │   └── services/         # SQLite, LocalStorage, Styled Notifications, Excel (.xlsx) Export
│   └── ui/
│       ├── core/             # Tema Cyber-Neko (Oren-Abu-Putih), Formatter, Icon Registry, Widgets
│       ├── state/            # NekoZeniController
│       └── features/         # Dashboard, Quick Add, History, Analytics, Bills, Categories, Shell
└── test/                     # Unit test (ML, Rank/Streak, Excel, Delete) & Widget test
```

---

## Cara Menjalankan

### Prasyarat
- **Flutter SDK** (`>= 3.47.0`, diuji pada `3.50.3`) & **Dart SDK** (`^3.14.3`)
- **Java JDK 17** & **Android SDK** (untuk menjalankan di Emulator / build APK Android)

### Perintah
```bash
# 1. Install dependensi
flutter pub get

# 2. Jalankan static analysis & unit/widget test
flutter analyze
flutter test

# 3. Jalankan di Android Emulator / HP Android
flutter run -d emulator-5554

# 4. Preview cepat di browser Chrome
flutter run -d chrome

# 5. Build APK rilis Android
flutter build apk --release
```
