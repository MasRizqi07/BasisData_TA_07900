-- =============================================================================
-- DEMO CONCURRENCY (KEBUTUHAN 7a) - JENDELA POWERSHELL B (PETUGAS 2)
-- Target rebutan: ALT020 (Tenda Ultralight Solo, stok awal = 1)
--
-- PERINTAH EKSEKUSI WAJIB MEMAKAI --force:
--   Get-Content -Raw -Encoding UTF8 "D:\MY CODE\02-campus\BasisData_TA_07900\sql\demo_concurrency_sesi_B.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root --force --default-character-set=utf8mb4
--
-- Catatan:
--   Flag --force memastikan mysql.exe tetap menjalankan 2 query SELECT verifikasi
--   di bawah meskipun CALL sp_sewa_multi_item melempar ERROR 1644 (SQLSTATE 45000).
--
-- INSTRUKSI WAKTU EKSEKUSI:
--   Jalankan skrip ini 2-3 detik SETELAH Jendela A mulai menjalankan DO SLEEP(8).
--   Hasil yang diharapkan:
--     1. Jendela B berhenti menunggu lock InnoDB (bukan error lock wait timeout,
--        karena innodb_lock_wait_timeout diset 15 detik > 8 detik sleep Sesi A).
--     2. Begitu Sesi A melakukan COMMIT, Sesi B membaca stok terbaru (= 0)
--        dan langsung ditolak otomatis oleh sp_sewa_multi_item (ERROR 1644).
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

-- Verifikasi pasca-rebutan (tetap jalan berkat --force setelah ERROR 1644 di atas)
SELECT COUNT(*) AS ada_sw_race_b FROM transaksi_sewa WHERE id_sewa = 'SW-RACE-B';
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat = 'ALT020';
