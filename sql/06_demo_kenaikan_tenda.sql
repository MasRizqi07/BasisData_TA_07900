-- =============================================================================
-- TUGAS AKHIR PRAKTIKUM BASIS DATA (ITATS - PERIODE XI)
-- Studi Kasus 2: PuncakNusa Outdoor (db_rental_hiking)
-- File: 06_demo_kenaikan_tenda.sql
-- Deskripsi: Skenario Kebutuhan 5a (kenaikan tarif harian 10% khusus kategori
--            'Tenda') tanpa mengubah transaksi historis + bukti audit log.
-- =============================================================================

USE db_rental_hiking;
SET NAMES utf8mb4;

-- 1. KONDISI SEBELUM KENAIKAN TARIF TENDA
SELECT '=== [SEBELUM] TARIF ALAT KATEGORI TENDA ===' AS info;
SELECT a.id_alat, ka.nama_kategori, a.nama_alat, a.tarif_harian, a.stok
FROM alat a
INNER JOIN kategori_alat ka ON ka.id_kategori = a.id_kategori
WHERE ka.nama_kategori = 'Tenda'
ORDER BY a.id_alat;

SELECT '=== [SEBELUM] TOTAL NILAI HISTORIS DETAIL_SEWA & TRANSAKSI_SEWA ===' AS info;
SELECT
    SUM(ds.tarif_saat_sewa * ds.qty) AS total_tarif_x_qty_detail,
    (SELECT SUM(total_bayar) FROM transaksi_sewa WHERE status_sewa = 'Selesai') AS total_pendapatan_selesai,
    (SELECT COUNT(*) FROM log_perubahan_tarif) AS jumlah_log_tarif
FROM detail_sewa ds;

-- 2. EKSEKUSI KENAIKAN TARIF 10% KHUSUS KATEGORI 'Tenda'
UPDATE alat a
INNER JOIN kategori_alat ka ON ka.id_kategori = a.id_kategori
SET a.tarif_harian = ROUND(a.tarif_harian * 1.10)
WHERE ka.nama_kategori = 'Tenda';

-- 3. KONDISI SESUDAH KENAIKAN TARIF TENDA
SELECT '=== [SESUDAH] TARIF ALAT KATEGORI TENDA (+10%) ===' AS info;
SELECT a.id_alat, ka.nama_kategori, a.nama_alat, a.tarif_harian, a.stok
FROM alat a
INNER JOIN kategori_alat ka ON ka.id_kategori = a.id_kategori
WHERE ka.nama_kategori = 'Tenda'
ORDER BY a.id_alat;

SELECT '=== [SESUDAH] TOTAL NILAI HISTORIS (WAJIB TETAP SAMA RP0 SELISIH) ===' AS info;
SELECT
    SUM(ds.tarif_saat_sewa * ds.qty) AS total_tarif_x_qty_detail,
    (SELECT SUM(total_bayar) FROM transaksi_sewa WHERE status_sewa = 'Selesai') AS total_pendapatan_selesai,
    (SELECT COUNT(*) FROM log_perubahan_tarif) AS jumlah_log_tarif
FROM detail_sewa ds;

SELECT '=== [SESUDAH] ISI log_perubahan_tarif (WAJIB BERTAMBAH 4 BARIS TENDA) ===' AS info;
SELECT l.id_log, l.id_alat, a.nama_alat, l.tarif_lama, l.tarif_baru, l.waktu_perubahan, l.diubah_oleh
FROM log_perubahan_tarif l
INNER JOIN alat a ON a.id_alat = l.id_alat
ORDER BY l.id_log DESC
LIMIT 10;
