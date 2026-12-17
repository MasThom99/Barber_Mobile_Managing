-- ============================================================================
-- BARBER MANAGE — Initial Seed Data (MySQL)
-- Password default semua akun demo: barber123
-- ============================================================================
USE barber_manage;

-- Users (Owner & Kasir)
-- bcrypt hash for 'barber123'
INSERT IGNORE INTO users (id_user, firebase_uid, nama, email, password_hash, role, is_active) VALUES
(1, 'uid_owner_barbermanage_001', 'Ikhwan Fathama', 'owner@barbermanage.id', '$2a$10$4Fjc3qJ/MnXKC90k5gcV5evngOCV/lvvqIaJpAt1x5zLKApnffYvu', 'owner', 1),
(2, 'uid_kasir_barbermanage_002', 'Ahmad Syarif', 'kasir@barbermanage.id', '$2a$10$4Fjc3qJ/MnXKC90k5gcV5evngOCV/lvvqIaJpAt1x5zLKApnffYvu', 'kasir', 1),
(3, 'uid_kasir_barbermanage_003', 'Randi Wijaya', 'randi@barbermanage.id', '$2a$10$4Fjc3qJ/MnXKC90k5gcV5evngOCV/lvvqIaJpAt1x5zLKApnffYvu', 'kasir', 1);

-- Capsters
INSERT IGNORE INTO capsters (id_kapster, nama, no_hp, persen_komisi, jadwal_shift, gaji_terakhir, is_active) VALUES
(1, 'Ahmad (Senior)', '081234001101', 40.00, '09:00 - 21:00 (Selasa - Minggu)', '2026-11-15 21:00:00', 1),
(2, 'Budi (Stylist)', '081234001102', 35.00, '09:00 - 21:00 (Senin - Sabtu)', '2026-11-15 21:00:00', 1),
(3, 'Candra (Master)', '081234001103', 40.00, '10:00 - 22:00 (Rabu - Senin)', '2026-11-15 21:00:00', 1);

-- Services & Retail Products
INSERT IGNORE INTO services (id_layanan, nama, kategori, harga, stok, is_active) VALUES
(1, 'Gentlemen Cut + Wash', 'potong', 50000, NULL, 1),
(2, 'Classic Fade Cut', 'potong', 45000, NULL, 1),
(3, 'Kids Cut', 'potong', 35000, NULL, 1),
(4, 'Beard Trim & Line Up', 'cukur', 25000, NULL, 1),
(5, 'Hot Towel Shave', 'cukur', 30000, NULL, 1),
(6, 'Hair Wash & Styling', 'treatment', 35000, NULL, 1),
(7, 'Creambath & Scalp Massage', 'treatment', 60000, NULL, 1),
(8, 'Hair Coloring Basic', 'treatment', 120000, NULL, 1),
(9, 'Pomade Heavy Hold BOR', 'retail', 85000, 14, 1),
(10, 'Hair Tonic Refreshing', 'retail', 60000, 9, 1),
(11, 'Matte Clay Styling', 'retail', 95000, 6, 1);

-- Customers (CRM)
INSERT IGNORE INTO customers (id_pelanggan, nama, no_hp, instagram, preferensi_model, alergi, tier, total_kunjungan, total_belanja, stamps, last_visit) VALUES
(1, 'Andi Pratama', '081234567890', '@andipratama', 'Mid skin fade, natural taper, parting kiri', 'Aman (tidak ada alergi)', 'VIP', 14, 1250000, 5, '2026-11-28 15:20:00'),
(2, 'Dimas Saputra', '081345678901', '@dimas_sptr', 'Comma hair Korea, tipis bagian samping', 'Sensitif alkohol tinggi pada aftershave', 'Loyal', 7, 560000, 4, '2026-11-26 17:10:00'),
(3, 'Bagas Prakoso', '081567890123', '@bagas.p', 'Buzz cut guard #2, rapikan brewok', 'Aman', 'VIP', 11, 980000, 2, '2026-10-20 13:45:00'),
(4, 'Fajar Nugroho', '081789012345', '@fajarnug', 'Two block undercut medium length', 'Alergi parfum beraroma mentol kuat', 'Loyal', 6, 430000, 5, '2026-10-18 19:00:00'),
(5, 'Reza Mahendra', '081901234567', '@rezamahendra', 'French crop textured top', 'Aman', 'Reguler', 3, 185000, 3, '2026-11-27 11:30:00'),
(6, 'Hendra Wijaya', '082112233445', '@hendraw', 'Classic slick back', 'Aman', 'Reguler', 2, 130000, 1, '2026-11-29 10:15:00');
