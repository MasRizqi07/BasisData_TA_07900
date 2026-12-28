-- =============================================================================
-- DEMO CONCURRENCY (KEBUTUHAN 7a) - JENDELA POWERSHELL A (PETUGAS 1)
-- Target rebutan: ALT020 (Tenda Ultralight Solo, stok awal = 1)
-- PENTING: Pastikan SW-084, SW-087, SW-088 belum dikembalikan agar stok ALT020 = 1!
--
-- INSTRUKSI WAKTU EKSEKUSI:
--   1. Buka 2 jendela PowerShell.
--   2. Di Jendela A, jalankan skrip ini terlebih dulu:
--        Get-Content -Raw -Encoding UTF8 "D:\MY CODE\02-campus\BasisData_TA_07900\sql\demo_concurrency_sesi_A.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root --default-character-set=utf8mb4
--   3. SEGERA (dalam 2-3 detik setelah A mulai menahan lock 8 detik), jalankan
--      Sesi B di Jendela B dengan flag --force:
--        Get-Content -Raw -Encoding UTF8 "D:\MY CODE\02-campus\BasisData_TA_07900\sql\demo_concurrency_sesi_B.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root --force --default-character-set=utf8mb4
--   4. Amati: Jendela B akan MENUNGGU (blocked) sampai Jendela A selesai COMMIT,
--      lalu Jendela B OTOMATIS DITOLAK karena stok ALT020 sudah 0!
-- =============================================================================

USE db_rental_hiking;

-- Cek stok awal (wajib = 1)
SELECT id_alat, nama_alat, tarif_harian, stok, status_alat
FROM alat
WHERE id_alat = 'ALT020';

-- LANGKAH A1: Mulai transaksi, kunci ALT020 dengan FOR UPDATE, ambil tarif dinamis,
-- tahan 8 detik, lalu sewa & COMMIT
START TRANSACTION;

SELECT id_alat, nama_alat, stok, status_alat, tarif_harian
FROM alat
WHERE id_alat = 'ALT020'
FOR UPDATE;

SELECT tarif_harian
INTO @tarif_alt020
FROM alat
WHERE id_alat = 'ALT020'
FOR UPDATE;

SET @lama_sewa_a = DATEDIFF('2026-11-12', '2026-11-10');
SET @total_race_a = @tarif_alt020 * 1 * @lama_sewa_a;

-- Tahan lock 8 detik agar Jendela B sempat mengeksekusi permintaannya
SELECT 'Sesi A memegang lock ALT020 selama 8 detik... Segera jalankan Sesi B!' AS status_sesi_a,
       @tarif_alt020 AS tarif_harian_dinamis,
       @total_race_a AS total_bayar_hitung;
DO SLEEP(8);

INSERT INTO transaksi_sewa (
    id_sewa, id_pelanggan, tanggal_sewa, tanggal_rencana_kembali,
    status_sewa, tujuan_pendakian, metode_bayar, uang_jaminan,
    denda_keterlambatan, total_bayar
) VALUES (
    'SW-RACE-A', 'PLG001', '2026-11-10', '2026-11-12',
    'Dipinjam', 'Gunung Welirang', 'QRIS', 50000, 0, @total_race_a
);

INSERT INTO transaksi_petugas (id_sewa, id_petugas)
VALUES ('SW-RACE-A', 'PTG01');

INSERT INTO detail_sewa (id_sewa, id_alat, qty, tarif_saat_sewa, kondisi_kembali, denda_kerusakan)
VALUES ('SW-RACE-A', 'ALT020', 1, @tarif_alt020, 'Belum Kembali', 0);

COMMIT;

SELECT 'Sesi A SUKSES menyewa ALT020! Stok sekarang:' AS status_sesi_a;
SELECT id_alat, nama_alat, tarif_harian, stok FROM alat WHERE id_alat = 'ALT020';
SELECT id_sewa, status_sewa, total_bayar FROM transaksi_sewa WHERE id_sewa = 'SW-RACE-A';
