# BARBER MANAGE

Aplikasi Manajemen Operasional & Booking Barbershop **Multi-Tenant SaaS (4 Role: Super Admin, Owner, Kasir & Customer)** berbasis **Flutter (Clean Architecture + BLoC)**, **Node.js + Express.js REST API**, **Multi-Database (MySQL, Firebase, SQLite)**, serta **AI Face Shape Detection & Haircut Recommender (Google ML Kit)**.

## Arsitektur & Teknologi
- **Frontend Mobile (`mobile/`)**: Flutter + Feature-First Clean Architecture (Presentation / Domain / Data) + BLoC (`flutter_bloc`) + Dependency Injection (`get_it`) + Palet Putih–Merah Crimson (`#D91E2A`) + Sistem Tipografi 3 Tingkat (**Orbitron** + **Chakra Petch** + **Exo 2** dengan `FontFeature.tabularFigures()`).
- **Backend API (`backend/`)**: Express.js + JWT/RBAC Middleware + WIB (`Asia/Jakarta`) Date Helper + Gemini Function Calling Engine (dengan Local Function-Calling Fallback berbasis data riil database).
- **3 Database**:
  1. **MySQL (`database/schema.sql`)**: 10 Tabel Master–Child (`users`, `capsters`, `services`, `customers`, `transactions`, `transaction_items`, `bookings`, `expenses`, `daily_tips`, `shift_closures`). Jika MySQL (XAMPP) belum aktif saat pengembangan, backend otomatis beralih ke `node:sqlite` lokal dengan skema 10 tabel identik.
  2. **Firebase**: `firebase_auth` & `cloud_firestore` (opsional via `flutterfire configure` + `FIREBASE_SERVICE_ACCOUNT_PATH`).
  3. **SQLite Lokal (`sqflite`)**: `cached_services`, `cached_customers`, `pos_cart_drafts`, dan `generated_pdfs` (Arsip Laporan PDF Offline).

## 8 Perbaikan Logika Bisnis (Hasil Audit) yang Diimplementasikan
1. **Anti Double-Counting Komisi di Laba Bersih**: Pengeluaran pembayaran komisi dipisahkan ke kategori `gaji_komisi` sehingga `Laba Bersih = Total Omzet - Komisi Snapshot - Pengeluaran Operasional (Non-Komisi)`.
2. **Snapshot Harga & Komisi Historis**: Setiap baris `transaction_items` menyimpan `harga_snapshot`, `persen_komisi_snapshot`, dan `komisi_amount` permanen.
3. **Anti Bug Timezone UTC vs WIB**: Helper WIB (`Asia/Jakarta`, UTC+7) diterapkan di backend (`wibDate.js`) dan Flutter (`wib_formatter.dart`).
4. **Validasi Retail-Only Loyalty Stamp**: Penambahan `+1` stamp hanya diberikan bila keranjang memuat minimal 1 layanan non-retail (`kategori != 'retail'`).
5. **Rating & Total Cukur Kapster Tidak Reset Saat Gajian**: `gaji_terakhir` hanya memfilter *Komisi Belum Dibayar*; rating & total cukur tetap terjaga all-time.
6. **Baris Diskon Permanen di Struk Digital**: `subtotal`, `discount_amount`, dan `total` tersimpan permanen di tabel `transactions`.
7. **Rekap Tutup Shift & Tip Harian Permanen**: Tersimpan di tabel `shift_closures` dan `daily_tips`.
8. **Branding Terpusat & Logout Permanen**: Konfigurasi terpusat `Barber Manage` di `core/config/app_config.dart` dan tombol Logout permanen di halaman Profil.

## Cara Menjalankan

### 1. Jalankan Backend Express.js
```bash
cd backend
npm install
npm start
```
> **Catatan MySQL**: Jika XAMPP MySQL berjalan di `127.0.0.1:3306` (user `root`, password kosong), backend otomatis membuat database `barber_manage` (10 tabel) dan melakukan seeding awal. Jika MySQL belum dinyalakan, backend otomatis menggunakan SQLite fallback lokal agar aplikasi tetap langsung bisa dicoba!

Untuk menjalankan pengujian otomatis seluruh endpoint & 8 Audit Fix:
```bash
cd backend
npm run test:api
```

### 2. Jalankan Aplikasi Flutter
```bash
cd mobile
flutter pub get

# Jalankan di Chrome (Web Preview)
flutter run -d chrome

# Atau jalankan di Android Emulator / HP Android
flutter run
```

## Akun Demo 4 Role (Single Login Screen — Auto-Detect Role)
Cukup login pada **1 halaman Login** — sistem otomatis mendeteksi role dan mengarahkan ke Beranda **Super Admin**, **Owner**, **Kasir**, atau **Customer**:

| Role | Email | Password |
|---|---|---|
| **Super Admin** | `superadmin@barbermanage.id` | `SuperAdmin#2026` |
| **Owner** | `owner@barbermanage.id` | `barber123` |
| **Kasir** | `kasir@barbermanage.id` | `barber123` |
| **Customer** | `customer@barbermanage.id` | `barber123` |
