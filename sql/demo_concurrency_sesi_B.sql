-- =============================================================================
-- DEMO CONCURRENCY (KEBUTUHAN 7a) - JENDELA POWERSHELL B (PETUGAS 2)
-- Target rebutan: ALT020 (Tenda Ultralight Solo, stok awal = 1)
--
-- INSTRUKSI WAKTU EKSEKUSI:
--   Jalankan skrip ini 2-3 detik SETELAH Jendela A mulai menjalankan DO SLEEP(8).
--   Hasil yang diharapkan:
--     1. Jendela B berhenti menunggu lock InnoDB (bukan error lock wait timeout,
--        karena innodb_lock_wait_timeout diset 15 detik > 8 detik sleep Sesi A).
--     2. Begitu Sesi A melakukan COMMIT, Sesi B membaca stok terbaru (= 0)
--        dan langsung ditolak otomatis oleh sp_sewa_multi_item (SQLSTATE 45000).
--     3. Stok ALT020 tetap 0 (tidak pernah minus!) dan SW-RACE-B tidak tercipta.
-- =============================================================================

USE db_rental_hiking;

SET SESSION innodb_lock_wait_timeout = 15;

SELECT 'Sesi B mencoba menyewa ALT020 lewat sp_sewa_multi_item (akan menunggu lock Sesi A)...' AS status_sesi_b;

CALL sp_sewa_multi_item(
    'SW-RACE-B',
    'PLG002',
    '2026-11-10',
    '2026-11-12',
    'Gunung Arjuno',
    'Transfer',
    50000,
    'PTG02',
    '[{"id_alat":"ALT020","qty":1}]',
    NULL
);

-- Verifikasi pasca-rebutan (dijalankan setelah pesan error muncul di atas)
SELECT COUNT(*) AS ada_sw_race_b FROM transaksi_sewa WHERE id_sewa = 'SW-RACE-B';
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat = 'ALT020';
