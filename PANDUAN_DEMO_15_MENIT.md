# Panduan Live Demo 15 Menit Tanpa PPT (Lab LCSE)
**Kamis, 31 Desember 2026 | 14:20 WIB | Studi Kasus 2: PuncakNusa Outdoor (`db_rental_hiking`)**

> **Referensi Pendamping:** [README.md](README.md) | [Galeri 12 Screenshot Web](docs/WEB_APP_SHOWCASE.md) | [Arsitektur & Concurrency](docs/DATABASE_ARCHITECTURE.md) | [Normalisasi 3NF](diagram/normalisasi_3nf.md) | [Spesifikasi ERD](diagram/erd_db_rental_hiking.md)

---

## 0. Persiapan 10 Menit Sebelum Dipanggil

1. Pastikan Windows Service `MySQL84` dalam keadaan `Stopped` dan nyalakan **Apache** + **MySQL** di XAMPP Control Panel.
2. Reset database bersih dari awal lewat PowerShell:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "D:\MY CODE\02-campus\BasisData_TA_07900\scripts\run_build_all.ps1" -SkipSeedRegen
   ```
3. Siapkan **4 jendela terbuka** (tanpa PPT):
   - **Jendela 1 (PowerShell A):** login `mysql`:
     ```powershell
     & "C:\xampp\mysql\bin\mysql.exe" -u root db_rental_hiking
     ```
   - **Jendela 2 (PowerShell B):** siapkan untuk demo concurrency menit 10 (jalankan dengan `--force` jika pipe file, atau login `mysql --force`).
   - **Jendela 3 (draw.io Desktop / Browser):** buka `diagram/ERD_db_rental_hiking.drawio`, `diagram/PDM_db_rental_hiking.drawio`, dan `diagram/CDM_db_rental_hiking.drawio`.
   - **Jendela 4 (Browser):** tab `http://localhost/puncaknusa/` (jika mendemokan Bonus Web PHP) dan `http://localhost/phpmyadmin/`.

> **ATURAN URUTAN WAJIB (JANGAN DILANGGAR SAAT DEMO):**
> 1. Jalankan uji tolak stok 0 (`GPS Garmin eTrex` / `ALT005`) **SEBELUM** demo pengembalian `SW-080` (karena `SW-080` meminjam `ALT005`).
> 2. **JANGAN** mengubah status `SW-084`, `SW-087`, atau `SW-088` sebelum demo concurrency `Tenda Ultralight Solo` (`ALT020`, `stok = 1`).

---

## 1. Alur Demo Detik-per-Detik (Menit 0 sampai 15)

### Menit 00:00 - 02:30 | Normalisasi 3NF, PDM draw.io & Data Asli
- Tunjukkan `PDM_db_rental_hiking.drawio` (14 tabel dalam 4 zona warna, termasuk `uang_jaminan` hasil `ALTER TABLE`).
- Jelaskan singkat dekomposisi 1NF -> 2NF -> 3NF dari Excel 32 kolom:
  - Multi-HP (`pelanggan_telepon`), delimiter ganda `Kelengkapan_Alat` (`|`+`;` vs `,` -> `kelengkapan_alat`), multi-petugas (`transaksi_petugas`), multi-layanan (`transaksi_layanan`).
  - Alamat terbaru `Andra Wicaksono` (`Jl. Manyar Jaya No. 88`), tarif historis 3 alat di `detail_sewa.tarif_saat_sewa`, 7 baris orphan (`Filter Air`, 3 alat, 3 pelanggan).
  - Catatan 6 tabel (`kategori_induk` 3, `petugas` 4, `layanan_tambahan` 5, `kategori_alat` 7, `member` 8, `log_perubahan_tarif` 0 awal) mengikuti jumlah asli `raw_data_rental_hiking.xlsx` tanpa data fiktif.
- Di PowerShell A, buktikan `SHOW TABLES;` dan `DESCRIBE transaksi_sewa;` (tunjukkan kolom `uang_jaminan` dan index `idx_transaksi_tanggal`).

### Menit 02:30 - 05:00 | Kebutuhan 1, 2, 3, dan 4 (Seluruh VIEW Laporan)
Jalankan berurutan di PowerShell A:
```sql
SELECT * FROM v_ketersediaan_alat;
SELECT id_sewa, nama_pelanggan, level_member, nama_alat, qty, lama_sewa, subtotal_alat, hari_terlambat, total_bayar_transaksi, status_sewa FROM v_riwayat_penyewaan LIMIT 10;
SELECT * FROM v_alat_belum_disewa;
SELECT * FROM v_pelanggan_belum_sewa;
SELECT * FROM v_pendapatan_kategori;
```
Poin yang ditekankan ke aslab:
- `v_ketersediaan_alat`: 21 alat tampil termasuk stok `0` (`Kosong`) dan `Nonaktif`.
- `v_riwayat_penyewaan`: alias tegas `subtotal_alat` (`0` saat `Dibatalkan`) dan `total_bayar_transaksi` mencegah kerancuan multi-baris per transaksi; non-member berlabel `'Non-Member'`.
- `v_alat_belum_disewa` & `v_pelanggan_belum_sewa`: `LEFT JOIN ... IS NULL` menampilkan 3 alat orphan & 3 pelanggan orphan (tanpa duplikat baris `Oktavia Ningrum`).
- `v_pendapatan_kategori`: `Tenda` peringkat #1 (`Rp7.595.000`, 24 tx, 47 unit), total seluruh transaksi `Selesai` = `Rp30.082.000`, dan `Filter Air` tetap muncul peringkat #7 dengan nilai `0`.

### Menit 05:00 - 07:30 | Kebutuhan 5 (Kenaikan Tenda +10%, Upsert, View WITH CHECK OPTION)
1. **Kebutuhan 5a (Kenaikan Tenda 10% + Audit Log):**
   ```sql
   SELECT SUM(total_bayar) AS total_selesai_sebelum FROM transaksi_sewa WHERE status_sewa = 'Selesai';
   UPDATE alat a JOIN kategori_alat ka ON ka.id_kategori = a.id_kategori SET a.tarif_harian = ROUND(a.tarif_harian * 1.10) WHERE ka.nama_kategori = 'Tenda';
   SELECT SUM(total_bayar) AS total_selesai_sesudah FROM transaksi_sewa WHERE status_sewa = 'Selesai';
   SELECT * FROM log_perubahan_tarif;
   ```
   Buktikan 4 alat `Tenda` naik 10%, `log_perubahan_tarif` bertambah 4 baris, dan nilai transaksi historis tetap `Rp30.082.000` (selisih Rp0).
2. **Kebutuhan 5b (`sp_upsert_alat`):**
   ```sql
   CALL sp_upsert_alat('ALT007', 'KAT05', 'Hammock Single Ripstop', 'All Size', 15000, 2, 'Tersedia');
   CALL sp_upsert_alat('ALT099', 'KAT03', 'Filter Air Sawyer Mini', '0.1 Micron', 25000, 3, 'Tersedia');
   SELECT id_alat, nama_alat, stok FROM alat WHERE id_alat IN ('ALT007', 'ALT099');
   ```
3. **Kebutuhan 5c (`v_alat_siap_sewa WITH CHECK OPTION`):**
   ```sql
   UPDATE v_alat_siap_sewa SET tarif_harian = 18000 WHERE id_alat = 'ALT007';
   UPDATE v_alat_siap_sewa SET stok = 0 WHERE id_alat = 'ALT007';
   ```
   Tunjukkan `ERROR 1369 (HY000): CHECK OPTION failed`.

### Menit 07:30 - 10:00 | Kebutuhan 6 (Validasi Stok/Status, Pengembalian SW-080, Pembatalan SW-089)
1. **Uji tolak stok 0 & status non-Tersedia (WAJIB SEBELUM `SW-080`!):**
   ```sql
   CALL sp_sewa_multi_item('SW-ERR1','PLG001','2026-11-01','2026-11-03','Bromo','QRIS',0,'PTG01','[{"id_alat":"ALT005","qty":1}]',NULL);
   CALL sp_sewa_multi_item('SW-ERR2','PLG001','2026-11-01','2026-11-03','Bromo','QRIS',0,'PTG01','[{"id_alat":"ALT003","qty":1}]',NULL);
   ```
   Keduanya ditolak dengan `SQLSTATE 45000` (`ERROR 1644`).
2. **Pengembalian telat `SW-080` (Dua Opsi):**
   - Jelaskan bahwa ada 2 cara:
     - **Opsi 1 (direkomendasikan):** `CALL sp_kembalikan_transaksi(...)` memperbarui `detail_sewa.kondisi_kembali` & `denda_kerusakan` sekaligus menutup transaksi secara atomik.
     - **Opsi 2 (`UPDATE transaksi_sewa` manual):** trigger `BEFORE UPDATE` tetap menghitung denda keterlambatan & `total_bayar`, serta `AFTER UPDATE` mengembalikan stok, namun `detail_sewa.kondisi_kembali` tetap `'Belum Kembali'` jika tidak diperbarui terpisah.
   - Eksekusi Opsi 1:
     ```sql
     CALL sp_kembalikan_transaksi('SW-080','2026-09-30','[{"id_alat":"ALT005","kondisi_kembali":"Baik","denda_kerusakan":0},{"id_alat":"ALT017","kondisi_kembali":"Rusak Ringan","denda_kerusakan":25000}]');
     SELECT id_sewa, status_sewa, denda_keterlambatan, total_bayar FROM transaksi_sewa WHERE id_sewa = 'SW-080';
     SELECT id_alat, stok FROM alat WHERE id_alat IN ('ALT005','ALT017');
     ```
     Tunjukkan denda telat `Rp40.000` (2 hari), rusak ringan `Rp25.000` (konsisten dengan nominal `Rusak Ringan` di dataset Excel), total `Rp1.130.000`, stok `ALT005` `0->1`, `ALT017` `2->4`.
   - Buktikan **double-restore guard**: `UPDATE transaksi_sewa SET uang_jaminan = 100000 WHERE id_sewa = 'SW-080';` -> stok tidak bertambah lagi!
3. **Pembatalan `SW-089`:**
   ```sql
   UPDATE transaksi_sewa SET status_sewa = 'Dibatalkan' WHERE id_sewa = 'SW-089';
   SELECT id_sewa, status_sewa, total_bayar FROM transaksi_sewa WHERE id_sewa = 'SW-089';
   SELECT id_alat, stok FROM alat WHERE id_alat = 'ALT013';
   ```
   Total menjadi `0`, stok `ALT013` kembali `5 -> 6`.

### Menit 10:00 - 12:30 | Kebutuhan 7 (Atomik Rollback, Concurrency 2 Sesi, EXPLAIN Index)
1. **Atomik multi-item gagal -> rollback penuh:**
   ```sql
   SELECT id_alat, stok FROM alat WHERE id_alat = 'ALT011';
   CALL sp_sewa_multi_item('SW-FAIL1','PLG001','2026-11-05','2026-11-08','Lawu','Cash',50000,'PTG02','[{"id_alat":"ALT011","qty":2},{"id_alat":"ALT003","qty":1}]','["LYN02"]');
   SELECT COUNT(*) AS ada_sw_fail1 FROM transaksi_sewa WHERE id_sewa = 'SW-FAIL1';
   SELECT id_alat, stok FROM alat WHERE id_alat = 'ALT011';
   ```
   Header batal tersimpan dan stok `ALT011` tetap utuh.
2. **Concurrency 2 PowerShell (`ALT020` `Tenda Ultralight Solo`, `stok = 1`):**
   - Di PowerShell A (tarif diambil dinamis dari tabel `alat`, bukan hardcoded):
     ```powershell
     Get-Content -Raw -Encoding UTF8 "D:\MY CODE\02-campus\BasisData_TA_07900\sql\demo_concurrency_sesi_A.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root --default-character-set=utf8mb4
     ```
   - 2 sampai 3 detik kemudian, di PowerShell B (pakai `--force` agar verifikasi pasca-error ikut tercetak):
     ```powershell
     Get-Content -Raw -Encoding UTF8 "D:\MY CODE\02-campus\BasisData_TA_07900\sql\demo_concurrency_sesi_B.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root --force --default-character-set=utf8mb4
     ```
   - Tunjukkan B menunggu lock `FOR UPDATE`, lalu saat A `COMMIT`, B otomatis ditolak (`ERROR 1644: stok alat tidak mencukupi`) dengan `ada_sw_race_b = 0` dan `stok = 0`.
3. **Perbandingan `EXPLAIN` (Kebutuhan 7b):**
   ```sql
   EXPLAIN SELECT id_sewa, id_pelanggan, tanggal_sewa, status_sewa, total_bayar FROM transaksi_sewa WHERE tanggal_sewa BETWEEN '2026-08-01' AND '2026-08-10';
   ```
   Tunjukkan `type = range`, `key = idx_transaksi_tanggal`, `rows = 4` (sebelumnya `ALL`, `rows = 90`).

### Menit 12:30 - 15:00 | Bonus Web PHP Native & Tanya Jawab
- Buka `http://localhost/puncaknusa/`: tunjukkan CRUD Alat (cari + pagination + upsert stok), CRUD Pelanggan, Form Transaksi Multi-Item (memanggil `sp_sewa_multi_item`), dan halaman Laporan (membaca 6 `VIEW`).
- Tunjukkan `config/koneksi.php` dan `includes/helpers.php` untuk bukti `mysqli_prepare` (anti SQL Injection), `htmlspecialchars` (anti XSS), dan CSRF token.

---

## 2. Jawaban Singkat Pertanyaan Jebakan Aslab

| Pertanyaan Aslab | Jawaban Tegas & Akurat |
|---|---|
| Kenapa denda dihitung di `BEFORE UPDATE`, bukan `AFTER UPDATE`? | Di MariaDB/MySQL, trigger `AFTER` pada `transaksi_sewa` dilarang menjalankan `UPDATE transaksi_sewa` (`ERROR 1442`). Di `BEFORE UPDATE`, kita cukup memakai `SET NEW.denda_keterlambatan = ...` dan `SET NEW.total_bayar = ...`. |
| Kenapa `sp_sewa_multi_item` tidak pakai `JSON_TABLE`? | XAMPP memakai MariaDB 10.4.32, sedangkan `JSON_TABLE` baru ada di MariaDB 10.6.0. Kita parse JSON memakai loop `WHILE` + `JSON_LENGTH()`, `JSON_EXTRACT()`, dan `JSON_UNQUOTE()`. |
| Bagaimana mencegah deadlock jika 2 petugas menyewa 2 alat yang sama dengan urutan terbalik? | Daftar `id_alat` dari JSON dikumpulkan lalu dikunci `SELECT ... FOR UPDATE` secara deterministik terurut `ORDER BY id_alat ASC`. |
| Kenapa `alat.tarif_harian` & `stok` memakai `INT` bertanda, bukan `UNSIGNED`? | Agar uji nilai negatif memicu constraint `CHECK` (`ERROR 4025`) secara eksplisit di MariaDB 10.4.32, bukan error out-of-range. |
| Kenapa `v_pendapatan_kategori` tidak pakai subquery di `FROM`? | MariaDB melarang subquery di klausa `FROM` pada `CREATE VIEW` (`ERROR 1349`). Kita memakai `LEFT JOIN` dari `kategori_alat` dengan agregasi kondisional `CASE WHEN ts.status_sewa = 'Selesai'`. |
| Bagaimana jika transaksi `Selesai` di-update ulang? Apakah stok bertambah 2 kali? | Tidak. `trg_transaksi_after_update` punya guard `IF OLD.status_sewa = 'Dipinjam' AND NEW.status_sewa IN ('Selesai','Dibatalkan')`, dan `BEFORE UPDATE` menolak status kembali ke `Dipinjam`. |
| Kenapa trigger baru dipasang setelah `02_seed_data.sql`? | Karena `Stok_Alat` di Excel adalah snapshot stok terkini (termasuk `GPS Garmin eTrex` stok `0` yang sedang dipinjam di `SW-080`). Memasang trigger sebelum seed akan salah menolak data historis. |
| Kenapa 6 tabel punya kurang dari 10 baris? | Semua baris master mengikuti isi asli `raw_data_rental_hiking.xlsx` tanpa menyisipkan data fiktif, sehingga audit nilai Rp30.082.000 cocok Rp0 selisih dengan Excel. |
