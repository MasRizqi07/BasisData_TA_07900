-- =============================================================================
-- DEMO CONCURRENCY (KEBUTUHAN 7a) - JENDELA POWERSHELL A (PETUGAS 1)
-- Target rebutan: ALT020 (Tenda Ultralight Solo, stok awal = 1)
-- PENTING: Pastikan SW-084, SW-087, SW-088 belum dikembalikan agar stok ALT020 = 1!
--
-- INSTRUKSI WAKTU EKSEKUSI:
--   1. Buka 2 jendela PowerShell, masuk ke mysql:
--        & "C:\xampp\mysql\bin\mysql.exe" -u root db_rental_hiking
--   2. Di Jendela A, jalankan blok LANGKAH A1 terlebih dulu (mengunci baris ALT020
--      dengan FOR UPDATE selama 8 detik lewat DO SLEEP(8)).
--   3. SEGERA (dalam 2-3 detik setelah A1 jalan), jalankan isi file
--      demo_concurrency_sesi_B.sql di Jendela B.
--   4. Amati: Jendela B akan MENUNGGU (blocked) sampai Jendela A selesai COMMIT,
--      lalu Jendela B OTOMATIS DITOLAK karena stok ALT020 sudah 0!
-- =============================================================================

USE db_rental_hiking;

-- Cek stok awal (wajib = 1)
SELECT id_alat, nama_alat, stok, status_alat FROM alat WHERE id_alat = 'ALT020';

-- LANGKAH A1: Mulai transaksi, kunci ALT020 dengan FOR UPDATE, tahan 8 detik, lalu sewa & COMMIT
START TRANSACTION;

SELECT id_alat, nama_alat, stok, status_alat, tarif_harian
FROM alat
WHERE id_alat = 'ALT020'
FOR UPDATE;

-- Tahan lock 8 detik agar Jendela B sempat mengeksekusi permintaannya
SELECT 'Sesi A memegang lock ALT020 selama 8 detik... Segera jalankan Sesi B!' AS status_sesi_a;
DO SLEEP(8);

INSERT INTO transaksi_sewa (
    id_sewa, id_pelanggan, tanggal_sewa, tanggal_rencana_kembali,
    status_sewa, tujuan_pendakian, metode_bayar, uang_jaminan,
    denda_keterlambatan, total_bayar
) VALUES (
    'SW-RACE-A', 'PLG001', '2026-11-10', '2026-11-12',
    'Dipinjam', 'Gunung Welirang', 'QRIS', 50000, 0, 110000
);

INSERT INTO transaksi_petugas (id_sewa, id_petugas)
VALUES ('SW-RACE-A', 'PTG01');

INSERT INTO detail_sewa (id_sewa, id_alat, qty, tarif_saat_sewa, kondisi_kembali, denda_kerusakan)
VALUES ('SW-RACE-A', 'ALT020', 1, 55000, 'Belum Kembali', 0);

COMMIT;

SELECT 'Sesi A SUKSES menyewa ALT020! Stok sekarang:' AS status_sesi_a;
SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat = 'ALT020';
