-- =============================================================================
-- TUGAS AKHIR PRAKTIKUM BASIS DATA (ITATS - PERIODE XI)
-- Studi Kasus 2: PuncakNusa Outdoor (db_rental_hiking)
-- File: 03_alter_views_index.sql
-- Deskripsi: Evolusi skema (uang_jaminan), uji EXPLAIN sebelum/sesudah index,
--            dan pembuatan 6 VIEW sesuai Kebutuhan 1, 2, 3, 4, dan 5c.
-- Kompatibilitas: MariaDB 10.4.32 (tanpa subquery di klausa FROM pada VIEW).
-- =============================================================================

USE db_rental_hiking;
SET NAMES utf8mb4;

-- =============================================================================
-- 1. EVOLUSI SKEMA: TAMBAH KOLOM uang_jaminan PADA transaksi_sewa
-- =============================================================================
ALTER TABLE transaksi_sewa
    ADD COLUMN uang_jaminan INT NOT NULL DEFAULT 0 AFTER metode_bayar,
    ADD CONSTRAINT chk_sewa_jaminan CHECK (uang_jaminan >= 0);

-- =============================================================================
-- 2. PERFORMA & INDEX (Kebutuhan 7b): EXPLAIN SEBELUM DAN SESUDAH INDEX
-- =============================================================================
ANALYZE TABLE transaksi_sewa;

SELECT '=== EXPLAIN SEBELUM INDEX idx_transaksi_tanggal ===' AS info;
EXPLAIN
SELECT id_sewa, id_pelanggan, tanggal_sewa, status_sewa, total_bayar
FROM transaksi_sewa
WHERE tanggal_sewa BETWEEN '2026-08-01' AND '2026-08-10';

CREATE INDEX idx_transaksi_tanggal ON transaksi_sewa (tanggal_sewa);
ANALYZE TABLE transaksi_sewa;

SELECT '=== EXPLAIN SESUDAH INDEX idx_transaksi_tanggal ===' AS info;
EXPLAIN
SELECT id_sewa, id_pelanggan, tanggal_sewa, status_sewa, total_bayar
FROM transaksi_sewa
WHERE tanggal_sewa BETWEEN '2026-08-01' AND '2026-08-10';

-- =============================================================================
-- 3. VIEW KEBUTUHAN 1: v_ketersediaan_alat
-- Seluruh alat (termasuk stok 0 & Nonaktif), keterangan stok, urut induk ASC
-- lalu tarif harian tertinggi.
-- =============================================================================
CREATE OR REPLACE VIEW v_ketersediaan_alat AS
SELECT
    a.id_alat,
    ki.nama_kategori_induk,
    ka.nama_kategori,
    a.nama_alat,
    a.ukuran_kapasitas,
    a.tarif_harian,
    a.stok,
    a.status_alat,
    CASE
        WHEN a.stok = 0 THEN 'Kosong'
        WHEN a.stok BETWEEN 1 AND 3 THEN 'Terbatas'
        ELSE 'Aman'
    END AS keterangan_stok
FROM alat a
INNER JOIN kategori_alat ka ON ka.id_kategori = a.id_kategori
INNER JOIN kategori_induk ki ON ki.id_kategori_induk = ka.id_kategori_induk
ORDER BY ki.nama_kategori_induk ASC, a.tarif_harian DESC, a.nama_alat ASC;

-- =============================================================================
-- 4. VIEW KEBUTUHAN 2: v_riwayat_penyewaan
-- Seluruh transaksi (termasuk Dibatalkan), non-member berlabel 'Non-Member',
-- alias tegas subtotal_alat dan total_bayar_transaksi agar tidak rancu.
-- =============================================================================
CREATE OR REPLACE VIEW v_riwayat_penyewaan AS
SELECT
    ts.id_sewa,
    ts.tanggal_sewa,
    ts.tanggal_rencana_kembali,
    ts.tanggal_kembali_aktual,
    p.id_pelanggan,
    p.nama_pelanggan,
    COALESCE(m.level_member, 'Non-Member') AS level_member,
    ts.tujuan_pendakian,
    a.id_alat,
    a.nama_alat,
    ds.qty,
    ds.tarif_saat_sewa,
    DATEDIFF(ts.tanggal_rencana_kembali, ts.tanggal_sewa) AS lama_sewa,
    CASE
        WHEN ts.status_sewa = 'Dibatalkan' THEN 0
        ELSE ds.tarif_saat_sewa * ds.qty * DATEDIFF(ts.tanggal_rencana_kembali, ts.tanggal_sewa)
    END AS subtotal_alat,
    CASE
        WHEN ts.status_sewa = 'Dibatalkan' OR ts.tanggal_kembali_aktual IS NULL THEN 0
        ELSE GREATEST(0, DATEDIFF(ts.tanggal_kembali_aktual, ts.tanggal_rencana_kembali))
    END AS hari_terlambat,
    ds.kondisi_kembali,
    ds.denda_kerusakan,
    ts.denda_keterlambatan,
    ts.total_bayar AS total_bayar_transaksi,
    ts.status_sewa,
    ts.metode_bayar
FROM transaksi_sewa ts
INNER JOIN pelanggan p ON p.id_pelanggan = ts.id_pelanggan
LEFT JOIN member m ON m.id_pelanggan = p.id_pelanggan
INNER JOIN detail_sewa ds ON ds.id_sewa = ts.id_sewa
INNER JOIN alat a ON a.id_alat = ds.id_alat
ORDER BY ts.tanggal_sewa DESC, ts.id_sewa ASC, a.nama_alat ASC;

-- =============================================================================
-- 5. VIEW KEBUTUHAN 3a: v_alat_belum_disewa
-- Menampilkan alat terdaftar yang belum pernah masuk detail_sewa (3 alat).
-- =============================================================================
CREATE OR REPLACE VIEW v_alat_belum_disewa AS
SELECT
    a.id_alat,
    ki.nama_kategori_induk,
    ka.nama_kategori,
    a.nama_alat,
    a.ukuran_kapasitas,
    a.tarif_harian,
    a.stok,
    a.status_alat
FROM alat a
INNER JOIN kategori_alat ka ON ka.id_kategori = a.id_kategori
INNER JOIN kategori_induk ki ON ki.id_kategori_induk = ka.id_kategori_induk
LEFT JOIN detail_sewa ds ON ds.id_alat = a.id_alat
WHERE ds.id_alat IS NULL
ORDER BY a.id_alat ASC;

-- =============================================================================
-- 6. VIEW KEBUTUHAN 3b: v_pelanggan_belum_sewa
-- Menampilkan pelanggan terdaftar yang belum pernah menyewa (3 pelanggan).
-- No HP digabung dengan GROUP_CONCAT agar tidak menduplikasi baris pelanggan.
-- =============================================================================
CREATE OR REPLACE VIEW v_pelanggan_belum_sewa AS
SELECT
    p.id_pelanggan,
    p.nama_pelanggan,
    COALESCE(p.email, '-') AS email,
    COALESCE(GROUP_CONCAT(pt.no_hp ORDER BY pt.no_hp SEPARATOR ', '), '-') AS daftar_no_hp,
    p.alamat_jalan,
    p.kecamatan,
    p.kota
FROM pelanggan p
LEFT JOIN transaksi_sewa ts ON ts.id_pelanggan = p.id_pelanggan
LEFT JOIN pelanggan_telepon pt ON pt.id_pelanggan = p.id_pelanggan
WHERE ts.id_sewa IS NULL
GROUP BY
    p.id_pelanggan,
    p.nama_pelanggan,
    p.email,
    p.alamat_jalan,
    p.kecamatan,
    p.kota
ORDER BY p.id_pelanggan ASC;

-- =============================================================================
-- 7. VIEW KEBUTUHAN 4: v_pendapatan_kategori
-- Agregasi kondisional CASE WHEN tanpa subquery di FROM (aman ERROR 1349).
-- Kategori tanpa transaksi selesai (Filter Air) tetap tampil bernilai 0.
-- =============================================================================
CREATE OR REPLACE VIEW v_pendapatan_kategori AS
SELECT
    ka.id_kategori,
    ki.nama_kategori_induk,
    ka.nama_kategori,
    COUNT(DISTINCT CASE WHEN ts.status_sewa = 'Selesai' THEN ts.id_sewa END) AS jumlah_transaksi_selesai,
    COALESCE(
        SUM(CASE WHEN ts.status_sewa = 'Selesai' THEN ds.qty ELSE 0 END),
        0
    ) AS total_unit_tersewa,
    COALESCE(
        SUM(
            CASE
                WHEN ts.status_sewa = 'Selesai'
                THEN ds.tarif_saat_sewa * ds.qty * DATEDIFF(ts.tanggal_rencana_kembali, ts.tanggal_sewa)
                ELSE 0
            END
        ),
        0
    ) AS total_pendapatan_sewa,
    RANK() OVER (
        ORDER BY COALESCE(
            SUM(
                CASE
                    WHEN ts.status_sewa = 'Selesai'
                    THEN ds.tarif_saat_sewa * ds.qty * DATEDIFF(ts.tanggal_rencana_kembali, ts.tanggal_sewa)
                    ELSE 0
                END
            ),
            0
        ) DESC
    ) AS peringkat_pendapatan
FROM kategori_alat ka
INNER JOIN kategori_induk ki ON ki.id_kategori_induk = ka.id_kategori_induk
LEFT JOIN alat a ON a.id_kategori = ka.id_kategori
LEFT JOIN detail_sewa ds ON ds.id_alat = a.id_alat
LEFT JOIN transaksi_sewa ts ON ts.id_sewa = ds.id_sewa
GROUP BY ka.id_kategori, ki.nama_kategori_induk, ka.nama_kategori
ORDER BY peringkat_pendapatan ASC, ka.nama_kategori ASC;

-- =============================================================================
-- 8. VIEW KEBUTUHAN 5c: v_alat_siap_sewa
-- Single-table updatable view dengan WITH CHECK OPTION (ERROR 1369 jika keluar kriteria).
-- =============================================================================
CREATE OR REPLACE VIEW v_alat_siap_sewa AS
SELECT
    id_alat,
    id_kategori,
    nama_alat,
    ukuran_kapasitas,
    tarif_harian,
    stok,
    status_alat
FROM alat
WHERE status_alat = 'Tersedia' AND stok > 0
WITH CHECK OPTION;
