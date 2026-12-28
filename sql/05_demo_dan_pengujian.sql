-- =============================================================================
-- TUGAS AKHIR PRAKTIKUM BASIS DATA (ITATS - PERIODE XI)
-- Studi Kasus 2: PuncakNusa Outdoor (db_rental_hiking)
-- File: 05_demo_dan_pengujian.sql
-- Deskripsi: Kumpulan query demo & pengujian interaktif Kebutuhan 1 sampai 7
--            plus negative tests (copy-paste per blok di CLI mysql).
-- PENTING (URUTAN DEMO WAJIB):
--   1. Uji tolak stok 0 (GPS Garmin eTrex / ALT005) WAJIB dijalankan SEBELUM
--      demo pengembalian SW-080 (karena SW-080 meminjam ALT005).
--   2. JANGAN mengubah status SW-084, SW-087, atau SW-088 sebelum demo
--      concurrency Tenda Ultralight Solo (ALT020, stok = 1).
--   3. Jalankan scripts/run_build_all.ps1 untuk reset bersih sebelum demo asli.
-- =============================================================================

USE db_rental_hiking;
SET NAMES utf8mb4;

-- =============================================================================
-- KEBUTUHAN 1: INFORMASI KETERSEDIAAN ALAT (VIEW v_ketersediaan_alat)
-- =============================================================================
SELECT * FROM v_ketersediaan_alat;

-- =============================================================================
-- KEBUTUHAN 2: RIWAYAT PENYEWAAN PELANGGAN (VIEW v_riwayat_penyewaan)
-- Perhatikan alias tegas subtotal_alat dan total_bayar_transaksi.
-- =============================================================================
SELECT * FROM v_riwayat_penyewaan LIMIT 15;

-- Cek khusus transaksi Dibatalkan (subtotal_alat = 0, total_bayar_transaksi = 0)
SELECT id_sewa, nama_pelanggan, level_member, nama_alat, qty, lama_sewa,
       subtotal_alat, hari_terlambat, total_bayar_transaksi, status_sewa
FROM v_riwayat_penyewaan
WHERE status_sewa = 'Dibatalkan';

-- Cek khusus pengembalian lebih awal SW-003 (hari_terlambat = 0, bukan -1)
SELECT id_sewa, tanggal_rencana_kembali, tanggal_kembali_aktual,
       nama_alat, subtotal_alat, hari_terlambat, total_bayar_transaksi
FROM v_riwayat_penyewaan
WHERE id_sewa = 'SW-003';

-- =============================================================================
-- KEBUTUHAN 3: ALAT DAN PELANGGAN BELUM AKTIF (LEFT JOIN ... IS NULL)
-- =============================================================================
SELECT * FROM v_alat_belum_disewa;
SELECT * FROM v_pelanggan_belum_sewa;

-- =============================================================================
-- KEBUTUHAN 4: ANALISIS PENDAPATAN PER KATEGORI (CASE WHEN + RANK())
-- Tenda = Rp7.595.000 (24 tx, 47 unit) sampai Filter Air = Rp0 (peringkat 7).
-- =============================================================================
SELECT * FROM v_pendapatan_kategori;

-- =============================================================================
-- KEBUTUHAN 5a: KENAIKAN TARIF 10% KATEGORI TENDA
-- Lihat dan jalankan file terpisah: sql/06_demo_kenaikan_tenda.sql
-- =============================================================================

-- =============================================================================
-- KEBUTUHAN 5b: UPSERT ALAT VIA sp_upsert_alat (TAMBAH STOK vs ALAT BARU)
-- =============================================================================
-- 5b.1 Uji alat sudah ada (ALT007 = Hammock Single Ripstop, stok awal 4 -> jadi 6)
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat = 'ALT007';
CALL sp_upsert_alat('ALT007', 'KAT05', 'Hammock Single Ripstop', 'All Size', 15000, 2, 'Tersedia');
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat = 'ALT007';

-- 5b.2 Uji alat baru (ALT099 -> row baru masuk)
CALL sp_upsert_alat('ALT099', 'KAT03', 'Filter Air Sawyer Mini', '0.1 Micron', 25000, 3, 'Tersedia');
SELECT id_alat, id_kategori, nama_alat, tarif_harian, stok, status_alat
FROM alat WHERE id_alat = 'ALT099';

-- =============================================================================
-- KEBUTUHAN 5c: UPDATABLE VIEW v_alat_siap_sewa WITH CHECK OPTION
-- =============================================================================
SELECT * FROM v_alat_siap_sewa LIMIT 10;

-- 5c.1 Update VALID (tarif ALT007 naik 15000 -> 18000, sukses & tercatat di log_perubahan_tarif)
UPDATE v_alat_siap_sewa SET tarif_harian = 18000 WHERE id_alat = 'ALT007';
SELECT * FROM log_perubahan_tarif ORDER BY id_log DESC LIMIT 3;

-- 5c.2 Update INVALID: stok = 0 (WAJIB GAGAL: ERROR 1369 CHECK OPTION failed)
-- UPDATE v_alat_siap_sewa SET stok = 0 WHERE id_alat = 'ALT007';

-- 5c.3 Update INVALID: status_alat = 'Perawatan' (WAJIB GAGAL: ERROR 1369 CHECK OPTION failed)
-- UPDATE v_alat_siap_sewa SET status_alat = 'Perawatan' WHERE id_alat = 'ALT007';

-- =============================================================================
-- KEBUTUHAN 6 (BAGIAN A): TOLAK STOK 0 & STATUS BUKAN TERSEDIA
-- WAJIB DIJALANKAN SEBELUM PENGEMBALIAN SW-080!
-- =============================================================================
-- Cek status 3 alat uji: ALT005 (stok 0), ALT003 (Nonaktif), ALT006 (Perawatan)
SELECT id_alat, nama_alat, stok, status_alat
FROM alat WHERE id_alat IN ('ALT005', 'ALT003', 'ALT006');

-- 6.1 Tolak stok 0: GPS Garmin eTrex (ALT005) -> WAJIB GAGAL SQLSTATE 45000
-- CALL sp_sewa_multi_item('SW-ERR1', 'PLG001', '2026-11-01', '2026-11-03', 'Gunung Bromo', 'QRIS', 50000, 'PTG01', '[{"id_alat":"ALT005","qty":1}]', NULL);

-- 6.2 Tolak status Nonaktif: Crampon 10 Point (ALT003) -> WAJIB GAGAL SQLSTATE 45000
-- CALL sp_sewa_multi_item('SW-ERR2', 'PLG001', '2026-11-01', '2026-11-03', 'Gunung Bromo', 'QRIS', 50000, 'PTG01', '[{"id_alat":"ALT003","qty":1}]', NULL);

-- 6.3 Tolak status Perawatan: Gaiter Anti Pacet (ALT006) -> WAJIB GAGAL SQLSTATE 45000
-- CALL sp_sewa_multi_item('SW-ERR3', 'PLG001', '2026-11-01', '2026-11-03', 'Gunung Bromo', 'QRIS', 50000, 'PTG01', '[{"id_alat":"ALT006","qty":1}]', NULL);

-- =============================================================================
-- KEBUTUHAN 6 (BAGIAN B): PENGEMBALIAN TELAT SW-080 (DUA OPSI) & PEMBATALAN SW-089
-- SW-080: rencana kembali 2026-09-28, alat: ALT005 (qty 1), ALT017 (qty 2),
--         layanan Rp40.000, total awal Rp1.065.000.
-- Jika kembali 2026-09-30 (telat 2 hari -> denda Rp40.000):
--   - Tanpa denda rusak: total_bayar = 1.065.000 + 40.000 = 1.105.000.
--   - Dengan rusak ringan Rp25.000 pada ALT017: total_bayar = 1.130.000.
-- =============================================================================
SELECT id_sewa, tanggal_sewa, tanggal_rencana_kembali, status_sewa, denda_keterlambatan, total_bayar
FROM transaksi_sewa WHERE id_sewa = 'SW-080';
SELECT ds.id_alat, a.nama_alat, ds.qty, a.stok, ds.kondisi_kembali, ds.denda_kerusakan
FROM detail_sewa ds INNER JOIN alat a ON a.id_alat = ds.id_alat
WHERE ds.id_sewa = 'SW-080';

-- OPSI 1 (DIREKOMENDASIKAN): Memakai sp_kembalikan_transaksi
-- Memperbarui kondisi_kembali & denda_kerusakan di detail_sewa sekaligus menutup transaksi.
CALL sp_kembalikan_transaksi(
    'SW-080',
    '2026-09-30',
    '[{"id_alat":"ALT005","kondisi_kembali":"Baik","denda_kerusakan":0},{"id_alat":"ALT017","kondisi_kembali":"Rusak Ringan","denda_kerusakan":25000}]'
);

-- OPSI 2 (CATATAN UPDATE MANUAL):
-- Jika menutup langsung via:
--   UPDATE transaksi_sewa SET status_sewa = 'Selesai', tanggal_kembali_aktual = '2026-09-30' WHERE id_sewa = 'SW-080';
-- maka trigger BEFORE UPDATE tetap otomatis menghitung denda keterlambatan & total_bayar,
-- dan trigger AFTER UPDATE mengembalikan stok, namun kolom detail_sewa.kondisi_kembali
-- tetap 'Belum Kembali' sampai diperbarui terpisah (itu sebabnya sp_kembalikan_transaksi lebih rapi).

SELECT id_sewa, status_sewa, tanggal_kembali_aktual, denda_keterlambatan, total_bayar
FROM transaksi_sewa WHERE id_sewa = 'SW-080';
SELECT ds.id_alat, a.nama_alat, ds.qty, a.stok, ds.kondisi_kembali, ds.denda_kerusakan
FROM detail_sewa ds INNER JOIN alat a ON a.id_alat = ds.id_alat
WHERE ds.id_sewa = 'SW-080';

-- Uji DOUBLE-RESTORE GUARD: update ulang SW-080 (sudah Selesai) -> stok TIDAK boleh naik lagi!
UPDATE transaksi_sewa SET uang_jaminan = 100000 WHERE id_sewa = 'SW-080';
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat IN ('ALT005', 'ALT017');

-- Uji PEMBATALAN SW-089 (ALT013 Nesting Cooking Set DS-300, qty 1, stok awal 5 -> jadi 6, total -> 0)
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat = 'ALT013';
UPDATE transaksi_sewa SET status_sewa = 'Dibatalkan' WHERE id_sewa = 'SW-089';
SELECT id_sewa, status_sewa, tanggal_kembali_aktual, denda_keterlambatan, total_bayar
FROM transaksi_sewa WHERE id_sewa = 'SW-089';
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat = 'ALT013';

-- =============================================================================
-- KEBUTUHAN 7a: TRANSAKSI ATOMIK MULTI-ITEM (sp_sewa_multi_item)
-- =============================================================================
-- 7a.1 Sukses: 2 alat valid (ALT011 Kompor stok 10, ALT008 Headlamp stok 8) + 2 layanan
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat IN ('ALT011', 'ALT008');
CALL sp_sewa_multi_item(
    'SW-DEMO1', 'PLG001', '2026-11-05', '2026-11-08', 'Gunung Prau',
    'Transfer', 100000, 'PTG01',
    '[{"id_alat":"ALT011","qty":2},{"id_alat":"ALT008","qty":1}]',
    '["LYN02","LYN04"]'
);
SELECT * FROM transaksi_sewa WHERE id_sewa = 'SW-DEMO1';
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat IN ('ALT011', 'ALT008');

-- 7a.2 Gagal Atomik (Rollback): item #1 valid (ALT011 qty 2), item #2 stok 0 / Nonaktif (ALT003 qty 1)
-- Jalankan dan pastikan SW-FAIL1 tidak tersimpan & stok ALT011 TIDAK berkurang!
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat IN ('ALT011', 'ALT003');
-- CALL sp_sewa_multi_item(
--     'SW-FAIL1', 'PLG001', '2026-11-05', '2026-11-08', 'Gunung Lawu',
--     'Cash', 50000, 'PTG02',
--     '[{"id_alat":"ALT011","qty":2},{"id_alat":"ALT003","qty":1}]',
--     '["LYN02"]'
-- );
SELECT COUNT(*) AS ada_sw_fail1 FROM transaksi_sewa WHERE id_sewa = 'SW-FAIL1';
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat = 'ALT011';

-- =============================================================================
-- NEGATIVE TESTS CONSTRAINT (CHECK 4025, UNIQUE 1062, FK RESTRICT 1451)
-- Jalankan satu per satu saat demo untuk membuktikan integritas database.
-- =============================================================================
-- 1. CHECK negatif (WAJIB ERROR 4025):
-- UPDATE alat SET tarif_harian = -5000 WHERE id_alat = 'ALT011';

-- 2. UNIQUE email ganda (WAJIB ERROR 1062):
-- INSERT INTO pelanggan (id_pelanggan, nama_pelanggan, email, alamat_jalan, kecamatan, kota)
-- VALUES ('PLG999', 'Duplikat Uji', 'andra.wicak@mail.com', 'Jl. Uji No. 1', 'Sukolilo', 'Surabaya');

-- 3. FOREIGN KEY ON DELETE RESTRICT (WAJIB ERROR 1451):
-- DELETE FROM pelanggan WHERE id_pelanggan = 'PLG001';
