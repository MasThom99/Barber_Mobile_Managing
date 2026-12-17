-- ============================================================================
-- BARBER MANAGE SAAS — MySQL Multi-Tenant Database Schema
-- ============================================================================

CREATE DATABASE IF NOT EXISTS barber_manage
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE barber_manage;

-- ============================================================================
-- 0. TABEL SAAS TENANT & LANGGANAN
-- ============================================================================

CREATE TABLE IF NOT EXISTS outlets (
  id_outlet INT AUTO_INCREMENT PRIMARY KEY,
  nama_toko VARCHAR(150) NOT NULL,
  slug VARCHAR(120) NOT NULL UNIQUE,
  alamat VARCHAR(255) NULL,
  no_wa_owner VARCHAR(25) NULL,
  plan ENUM('trial', 'basic', 'pro') NOT NULL DEFAULT 'trial',
  status_langganan ENUM('trial', 'active', 'expired', 'suspended') NOT NULL DEFAULT 'trial',
  trial_ends_at DATETIME NULL,
  expired_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS subscriptions (
  id_subscription INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  plan ENUM('trial', 'basic', 'pro') NOT NULL,
  nominal DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  metode_bayar VARCHAR(40) NOT NULL DEFAULT 'manual',
  status ENUM('pending', 'paid', 'failed', 'expired') NOT NULL DEFAULT 'paid',
  paid_at DATETIME NULL,
  expired_at DATETIME NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sub_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  INDEX idx_sub_outlet (id_outlet)
) ENGINE=InnoDB;

-- ============================================================================
-- A. TABEL MASTER (4 TABEL INDUK — TERISOLASI PER OUTLET)
-- ============================================================================

CREATE TABLE IF NOT EXISTS users (
  id_user INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NULL,
  firebase_uid VARCHAR(128) NOT NULL UNIQUE,
  nama VARCHAR(120) NOT NULL,
  no_hp VARCHAR(25) NULL,
  email VARCHAR(160) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('superadmin', 'owner', 'kasir', 'customer') NOT NULL DEFAULT 'kasir',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_user_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  INDEX idx_user_outlet (id_outlet)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS capsters (
  id_kapster INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  nama VARCHAR(120) NOT NULL,
  no_hp VARCHAR(25) NOT NULL,
  persen_komisi DECIMAL(5,2) NOT NULL DEFAULT 35.00,
  jadwal_shift VARCHAR(100) NOT NULL DEFAULT '09:00 - 21:00 (Selasa - Minggu)',
  gaji_terakhir DATETIME NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_capster_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  INDEX idx_capster_outlet (id_outlet)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS services (
  id_layanan INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  nama VARCHAR(150) NOT NULL,
  kategori ENUM('potong', 'cukur', 'treatment', 'retail') NOT NULL,
  harga DECIMAL(12,2) NOT NULL,
  stok INT NULL DEFAULT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_service_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  INDEX idx_service_outlet (id_outlet)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS customers (
  id_pelanggan INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  id_user INT NULL,
  nama VARCHAR(120) NOT NULL,
  no_hp VARCHAR(25) NOT NULL,
  instagram VARCHAR(80) NULL,
  face_shape VARCHAR(40) NULL,
  preferensi_model TEXT NULL,
  alergi TEXT NULL,
  tier ENUM('Reguler', 'Loyal', 'VIP') NOT NULL DEFAULT 'Reguler',
  total_kunjungan INT NOT NULL DEFAULT 0,
  total_belanja DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  stamps INT NOT NULL DEFAULT 0,
  last_visit DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_customer_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  CONSTRAINT fk_customer_user FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE SET NULL,
  UNIQUE KEY uq_customer_outlet_hp (id_outlet, no_hp),
  INDEX idx_customer_outlet (id_outlet),
  INDEX idx_customer_user (id_user)
) ENGINE=InnoDB;

-- ============================================================================
-- B. TABEL CHILD (6 TABEL TRANSAKSI & OPERASIONAL — TERISOLASI PER OUTLET)
-- ============================================================================

CREATE TABLE IF NOT EXISTS transactions (
  id_transaksi INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  kode_transaksi VARCHAR(40) NOT NULL,
  id_pelanggan INT NULL,
  id_kapster INT NOT NULL,
  id_user INT NOT NULL,
  subtotal DECIMAL(14,2) NOT NULL,
  discount_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  total DECIMAL(14,2) NOT NULL,
  metode_bayar ENUM('cash', 'qris', 'debit') NOT NULL DEFAULT 'cash',
  rating TINYINT NULL,
  rating_resolved TINYINT(1) NOT NULL DEFAULT 0,
  catatan VARCHAR(255) NULL,
  tanggal DATETIME NOT NULL,
  CONSTRAINT fk_trx_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  CONSTRAINT fk_trx_customer FOREIGN KEY (id_pelanggan) REFERENCES customers(id_pelanggan) ON DELETE SET NULL,
  CONSTRAINT fk_trx_capster FOREIGN KEY (id_kapster) REFERENCES capsters(id_kapster) ON DELETE RESTRICT,
  CONSTRAINT fk_trx_user FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE RESTRICT,
  UNIQUE KEY uq_trx_outlet_kode (id_outlet, kode_transaksi),
  INDEX idx_trx_outlet_tanggal (id_outlet, tanggal),
  INDEX idx_trx_kapster (id_kapster),
  INDEX idx_trx_rating (rating, rating_resolved)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS transaction_items (
  id_item INT AUTO_INCREMENT PRIMARY KEY,
  id_transaksi INT NOT NULL,
  id_layanan INT NOT NULL,
  nama_layanan_snapshot VARCHAR(150) NOT NULL,
  kategori_snapshot ENUM('potong', 'cukur', 'treatment', 'retail') NOT NULL,
  harga_snapshot DECIMAL(12,2) NOT NULL,
  qty INT NOT NULL DEFAULT 1,
  persen_komisi_snapshot DECIMAL(5,2) NOT NULL DEFAULT 0.00,
  komisi_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  CONSTRAINT fk_item_trx FOREIGN KEY (id_transaksi) REFERENCES transactions(id_transaksi) ON DELETE CASCADE,
  CONSTRAINT fk_item_service FOREIGN KEY (id_layanan) REFERENCES services(id_layanan) ON DELETE RESTRICT,
  INDEX idx_item_trx (id_transaksi)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS bookings (
  id_booking INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  kode_booking VARCHAR(40) NOT NULL,
  id_pelanggan INT NULL,
  id_kapster INT NOT NULL,
  id_layanan INT NOT NULL,
  nama_tamu VARCHAR(120) NOT NULL,
  no_hp_tamu VARCHAR(25) NOT NULL,
  tanggal DATE NOT NULL,
  jam_slot VARCHAR(10) NOT NULL,
  status ENUM('menunggu', 'dikonfirmasi', 'checkin', 'selesai', 'batal') NOT NULL DEFAULT 'menunggu',
  sumber ENUM('kasir', 'wa', 'online') NOT NULL DEFAULT 'kasir',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_booking_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  CONSTRAINT fk_booking_customer FOREIGN KEY (id_pelanggan) REFERENCES customers(id_pelanggan) ON DELETE SET NULL,
  CONSTRAINT fk_booking_capster FOREIGN KEY (id_kapster) REFERENCES capsters(id_kapster) ON DELETE RESTRICT,
  CONSTRAINT fk_booking_service FOREIGN KEY (id_layanan) REFERENCES services(id_layanan) ON DELETE RESTRICT,
  UNIQUE KEY uq_booking_outlet_kode (id_outlet, kode_booking),
  INDEX idx_booking_slot (id_outlet, id_kapster, tanggal, jam_slot)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS expenses (
  id_pengeluaran INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  id_user INT NOT NULL,
  kategori ENUM('listrik', 'perlengkapan', 'alat', 'kebersihan', 'gaji_komisi', 'lain-lain') NOT NULL,
  keterangan VARCHAR(255) NOT NULL,
  jumlah DECIMAL(14,2) NOT NULL,
  metode_bayar ENUM('cash', 'transfer', 'qris') NOT NULL DEFAULT 'cash',
  tanggal DATETIME NOT NULL,
  CONSTRAINT fk_expense_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  CONSTRAINT fk_expense_user FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE RESTRICT,
  INDEX idx_expense_outlet_tanggal (id_outlet, tanggal),
  INDEX idx_expense_kategori (kategori)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS daily_tips (
  id_tip INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  id_kapster INT NOT NULL,
  dicatat_oleh INT NOT NULL,
  tanggal DATE NOT NULL,
  metode_tip ENUM('cash', 'qris') NOT NULL DEFAULT 'cash',
  jumlah_tip DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  paid_at DATETIME NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_tip_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  CONSTRAINT fk_tip_capster FOREIGN KEY (id_kapster) REFERENCES capsters(id_kapster) ON DELETE CASCADE,
  CONSTRAINT fk_tip_user FOREIGN KEY (dicatat_oleh) REFERENCES users(id_user) ON DELETE RESTRICT,
  UNIQUE KEY uq_tip_outlet_kapster_tanggal_metode (id_outlet, id_kapster, tanggal, metode_tip)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS shift_closures (
  id_shift INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  id_user INT NOT NULL,
  tanggal DATE NOT NULL,
  modal_awal DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  cash_masuk DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  cash_keluar DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  expected_cash DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  cash_fisik DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  selisih DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  total_qris DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  total_debit DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  catatan VARCHAR(255) NULL,
  closed_at DATETIME NOT NULL,
  CONSTRAINT fk_shift_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  CONSTRAINT fk_shift_user FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE RESTRICT,
  INDEX idx_shift_outlet_tanggal (id_outlet, tanggal)
) ENGINE=InnoDB;

-- ============================================================================
-- C. TABEL AI COMPUTER VISION & PENDUKUNG FALLBACK
-- ============================================================================

CREATE TABLE IF NOT EXISTS ai_face_analyses (
  id_analysis INT AUTO_INCREMENT PRIMARY KEY,
  id_user INT NULL,
  id_outlet INT NULL,
  id_pelanggan INT NULL,
  face_shape VARCHAR(40) NOT NULL,
  confidence_score DECIMAL(5,2) NOT NULL DEFAULT 90.00,
  metrics_json TEXT NULL,
  recommended_styles_json LONGTEXT NOT NULL,
  selected_style VARCHAR(150) NULL,
  created_at DATETIME NOT NULL,
  CONSTRAINT fk_face_user FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE CASCADE,
  CONSTRAINT fk_face_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE SET NULL,
  CONSTRAINT fk_face_customer FOREIGN KEY (id_pelanggan) REFERENCES customers(id_pelanggan) ON DELETE SET NULL,
  INDEX idx_face_user (id_user),
  INDEX idx_face_customer (id_pelanggan)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS ai_chat_messages (
  id_chat INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NULL,
  owner_uid VARCHAR(128) NOT NULL,
  sender ENUM('user', 'ai') NOT NULL,
  message TEXT NOT NULL,
  has_pdf TINYINT(1) NOT NULL DEFAULT 0,
  pdf_payload LONGTEXT NULL,
  created_at DATETIME NOT NULL,
  CONSTRAINT fk_ai_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  INDEX idx_ai_outlet (id_outlet, owner_uid)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS live_notifications (
  id_notif INT AUTO_INCREMENT PRIMARY KEY,
  id_outlet INT NOT NULL,
  type VARCHAR(40) NOT NULL,
  title VARCHAR(160) NOT NULL,
  body TEXT NOT NULL,
  is_read TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL,
  CONSTRAINT fk_notif_outlet FOREIGN KEY (id_outlet) REFERENCES outlets(id_outlet) ON DELETE CASCADE,
  INDEX idx_notif_outlet (id_outlet, is_read)
) ENGINE=InnoDB;
