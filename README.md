# NekoZeni — Cyber-Neko Personal Expense Tracker

Aplikasi pencatat keuangan pribadi berbasis **Flutter** bertema **Kucing Anime Dark Mode Modern Futuristik** (palet **Oren, Abu-abu, Putih**) dengan **On-Device Machine Learning**.

## Fitur Utama
- **Dashboard Command Center:** Total saldo, pemasukan/pengeluaran bulanan, *Budget Energy Bar*, tagihan terdekat, dan transaksi terbaru.
- **Quick Add (< 5 Detik) + On-Device ML Classifier:** Mengetik catatan (*"Kopi Kenangan"*, *"Ojol ke kantor"*, *"Gaji bulanan"*) langsung menebak kategori & tipe transaksi secara offline (< 10 ms), lengkap dengan *adaptive self-learning* untuk kategori kustom.
- **Manajemen Kategori Kustom (CRUD):** Tambah/edit/hapus kategori sendiri lengkap dengan ikon, warna aksen, dan kata kunci ML khusus.
- **Riwayat Transaksi & Filter:** Pengelompokan harian, pencarian teks, filter bulan/tipe/kategori, tap-to-edit, dan swipe-to-delete dengan Undo.
- **Statistik, Grafik Bulanan & ML Forecast:** Donut Chart interaktif, Bar Chart mingguan, proyeksi pengeluaran akhir bulan, dan deteksi anomali pengeluaran per kategori.
- **Tagihan Rutin & Notifikasi Ter-Styling:** Kelola langganan rutin (Mingguan/Bulanan/Tahunan), jadwal pengingat H-3/H-1/Hari-H, tombol **Tandai Lunas** 1-tap, serta notifikasi bergaya **Cyber-Neko** (Android *BigTextStyle* + warna dinamis + tombol aksi & pratinjau HUD in-app).
- **Export Excel (`.xlsx`):** Laporan 3-sheet siap pakai (`Ringkasan`, `Detail Transaksi`, `Tagihan Rutin`).
- **Gamifikasi Anime:** **Cyber-Neko Rank Bulanan (S/A/B/C/D)** dengan reaksi dinamis maskot + **Daily Logging Streak** & tombol **Zero-Spend Day Check-in**.

## Cara Menjalankan
```bash
flutter pub get
flutter test

# Preview cepat di Chrome (mode mobile DevTools / jendela ukuran HP)
flutter run -d chrome

# Build APK Android (setelah Android SDK terpasang)
flutter build apk --release
```
