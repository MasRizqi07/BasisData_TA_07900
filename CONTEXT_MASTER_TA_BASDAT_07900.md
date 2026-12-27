# CONTEXT MASTER PROYEK: TUGAS AKHIR PRAKTIKUM BASIS DATA (ITATS - PERIODE XI)

Dokumen ini menjadi sumber kebenaran tunggal (Single Source of Truth) untuk membangun, menguji, dan mendemokan sistem basis data **db_rental_hiking** pada Studi Kasus 2: **PuncakNusa Outdoor**.

---

## 1. Identitas, Jadwal & Aturan Resmi

- **Nama Mahasiswa:** Achmad Rizqi Mubarok (tertulis "Ahmad Rizqi Mubarok" di sheet pembagian)
- **Alias / Handle:** Rizqi / Pacoel.Dev
- **NPM:** `06.2025.1.07900` (5 digit akhir: `07900`)
- **Institusi & Kelas:** Institut Teknologi Adhi Tama Surabaya (ITATS), Teknik Informatika, Semester 3 (Angkatan 2025), Pagi Kelas 2
- **Laboratorium:** Laboratorium Rekayasa Perangkat Lunak (RPL), Demo di **Laboratorium LCSE**
- **Jadwal Demo TA:** Kamis, 31 Desember 2026, pukul **14:20 sampai 16:00 WIB**
- **Sifat Pengerjaan:** **Individu** (bukan kelompok)
- **Format Demo:** **15 menit live demo tanpa berbasis PPT**. Semua bagian sistem wajib didemokan dan dijelaskan langsung di terminal SQL, phpMyAdmin, draw.io, dan browser (jika mengambil nilai tambah web)[cite: 1].
- **Studi Kasus:** Studi Kasus 2 - Sistem Pengelolaan Penyewaan Perlengkapan Pendakian ("PuncakNusa Outdoor")
- **Nama Database Wajib:** `db_rental_hiking` (bukan pola `PertemuanX_07900`)
- **Aturan Data Dasar:** Wajib memakai `raw_data_rental_hiking.xlsx`. Data uji tambahan diperbolehkan tanpa menghapus data dasar dari file Excel[cite: 1].
- **Aturan Cetak & Laporan Akhir:** Fisik yang dicetak hanya cover yang membutuhkan TTD (Cover Laporan Akhir, Lembar Pengesahan, Cover Pembatas Laporan Pendahuluan/Praktikum yang perlu TTD). Tugas P1 sampai P6 yang belum lengkap tetap wajib diselesaikan untuk penataan upload digital (deadline menyusul info aslab).

---

## 2. Lingkungan Teknis Lokal & Batasan Sistem

- **Perangkat:** TECNO MEGABOOK T1 14 (Intel Core i5-13420H, 16 GB RAM, NVMe 512 GB, dual-boot Windows 11 Pro 26H2 & Ubuntu 24.04.5 LTS)
- **DBMS Wajib Dipakai:** **XAMPP v3.3.0 (Apache + MariaDB 10.4.32)** di port `3306`, web root `C:\xampp\htdocs\`
- **Service Bentrok (Wajib Dimatikan):** Windows Service MySQL Community Server 8.4.9 (`MySQL80`) harus dalam status `Stopped` (Startup type `Manual`) agar port `3306` bersih dan bebas error `caching_sha2_password.dll` / `ERROR 1045`.
- **Tomcat Port 8080:** Konflik merah di XAMPP dengan EDB PEM (`httpd.exe`) aman diabaikan karena proyek hanya memakai Apache + MariaDB.
- **Terminal:** PowerShell polos (tanpa tema/plugin berat). Client CLI: `C:\xampp\mysql\bin\mysql.exe -u root` (password kosong) dan `C:\xampp\php\php.exe`.
- **Guardrail Keamanan Laptop:**
  - Jangan menghapus file di `C:\Downloads` atau `AppData\Roaming\npm`.
  - Jangan membuat NTFS Junction untuk folder IDE aktif.
  - Simpan seluruh file `.sql`, skrip ETL, backup, dan dokumentasi di luar `C:\xampp\htdocs\`.
  - Jangan menyalin file `raw_data_rental_hiking.xlsx` atau dump `.sql` ke dalam folder web publik `htdocs`.

### Batasan Spesifik MariaDB 10.4.32 (Wajib Dipatuhi Kode SQL!)
1. **Dilarang memakai `JSON_TABLE`:** Fitur itu baru hadir di MariaDB 10.6.0. Untuk input multi-item berbasis JSON di stored procedure, gunakan loop `WHILE` dengan `JSON_LENGTH()`, `JSON_EXTRACT()`, dan `JSON_UNQUOTE()`.
2. **Hindari subquery di klausa `FROM` pada `VIEW`:** Gunakan agregasi kondisional (`CASE WHEN ts.status_sewa = 'Selesai' THEN ... ELSE 0 END`) di dalam `LEFT JOIN` agar aman dari `ERROR 1349`.
3. **Dilarang memodifikasi tabel yang sama di trigger `AFTER`:** Trigger pada `transaksi_sewa` tidak boleh menjalankan `UPDATE transaksi_sewa` (`ERROR 1442`). Hitung `denda_keterlambatan` dan `total_bayar` di trigger **`BEFORE UPDATE ON transaksi_sewa`** menggunakan `SET NEW.kolom = ...`.
4. **Constraint `CHECK` aktif di MariaDB 10.4.32:** Pelanggaran memunculkan `ERROR 4025 (23000)`. Gunakan tipe `INT` bertanda (bukan `UNSIGNED`) agar uji nilai negatif menghasilkan `ERROR 4025` yang jelas, bukan error out-of-range.
5. **`WITH CHECK OPTION` pada `VIEW`:** Pelanggaran memunculkan `ERROR 1369 (HY000)`.
6. **Window Functions:** `RANK()`, `DENSE_RANK()`, dan `ROW_NUMBER()` didukung penuh di MariaDB 10.4.32.
7. **Perilaku `EXPLAIN` pada 90 baris:** Range tanggal yang terlalu lebar membuat optimizer memilih full table scan (`ALL`). Gunakan rentang sempit (contoh: `'2026-08-01'` sampai `'2026-08-10'`) agar perubahan dari `ALL` ke `range` terlihat jelas.

---

## 3. Struktur Folder Target

```text
D:\Pacoel_Kuliah\BasisData_TA_07900\
├── CONTEXT_MASTER_TA_BASDAT_07900.md
├── README.md
├── PANDUAN_DEMO_15_MENIT.md
├── raw_data\
│   └── raw_data_rental_hiking.xlsx          (sumber mentah, read-only)
├── sql\
│   ├── 01_schema_db_rental_hiking.sql       (DDL awal 14 tabel, tanpa uang_jaminan, index, trigger)
│   ├── 02_seed_data.sql                     (hasil generate Python ETL: 90 transaksi + 7 orphan)
│   ├── 03_alter_views_index.sql             (ALTER uang_jaminan, EXPLAIN sebelum/sesudah index, 6 VIEW)
│   ├── 04_triggers_procedures_txn.sql       (Trigger, sp_upsert_alat, sp_sewa_multi_item, sp_kembalikan_transaksi)
│   ├── 05_demo_dan_pengujian.sql            (skrip verifikasi Kebutuhan 1 sampai 7 + negative tests)
│   ├── 06_demo_kenaikan_tenda.sql           (skenario live UPDATE Tenda +10% + bukti log audit)
│   ├── demo_concurrency_sesi_A.sql          (simulasi locking PowerShell jendela 1)
│   └── demo_concurrency_sesi_B.sql          (simulasi locking PowerShell jendela 2)
├── scripts\
│   ├── generate_seed.py                     (ETL Excel -> 02_seed_data.sql + assert Total_Bayar = 0 selisih)
│   ├── run_build_all.ps1                    (reset bersih DB + jalankan 01 sampai 04 + opsional flag kenaikan Tenda)
│   └── verify_all.py                        (automated test suite memvalidasi 100% kebutuhan SQL & negative test)
├── diagram\
│   ├── normalisasi_3nf.md                   (UNF -> 1NF -> 2NF -> 3NF + pembelaan akademik)
│   ├── db_rental_hiking.mmd                 (sumber Mermaid PDM)
│   ├── CDM_db_rental_hiking.drawio          (XML mxGraph draw.io valid)
│   └── PDM_db_rental_hiking.drawio          (XML mxGraph draw.io valid, 14 tabel lengkap + uang_jaminan)
└── backup\                                  (tujuan mysqldump di luar htdocs)

C:\xampp\htdocs\puncaknusa\                  (OPSIONAL / BONUS - dibangun hanya setelah Phase 1-6 LULUS 100%)
├── config\
│   └── koneksi.php
├── includes\
│   ├── header.php
│   ├── footer.php
│   └── helpers.php
├── alat\
│   ├── index.php, tambah.php, edit.php, hapus.php
├── pelanggan\
│   ├── index.php, tambah.php, edit.php, hapus.php
├── transaksi\
│   ├── index.php, baru.php, detail.php, kembalikan.php
├── laporan\
│   └── index.php                            (membaca 4 VIEW + status alat siap sewa)
└── index.php
```

---

## 4. Audit Lengkap Data Mentah (`raw_data_rental_hiking.xlsx`)

### A. Ringkasan Kuantitatif
- **Jumlah Kolom:** 32 kolom datar (`ID_Sewa` sampai `Total_Bayar`).
- **Jumlah Transaksi:** **90 baris** (`SW-001` sampai `SW-090`).
  - `Selesai`: **76 transaksi**
  - `Dipinjam`: **10 transaksi** (`SW-080`, `SW-082`, `SW-083`, `SW-084`, `SW-085`, `SW-086`, `SW-087`, `SW-088`, `SW-089`, `SW-090`)
  - `Dibatalkan`: **4 transaksi** (`SW-013`, `SW-031`, `SW-052`, `SW-068`, semua `Total_Bayar = 0`)
- **7 Baris Orphan di bawah `SW-090`** (wajib dipertahankan untuk pengujian `LEFT JOIN` Kebutuhan 3 dan 4):
  - 1 kategori tanpa alat: `Filter Air` (induk: `Dapur Outdoor`)
  - 3 alat belum pernah disewa: `Hammock Single Ripstop` (stok `4`, `Tersedia`), `Tenda Keluarga Great Outdoor 6` (stok `1`, `Tersedia`), `Crampon 10 Point` (stok `3`, `Nonaktif`)
  - 3 pelanggan belum pernah menyewa: `Oktavia Ningrum` (2 HP), `Prasetya Yudha` (email kosong), `Qonita Zahra`

### B. Data Master Unik yang Wajib Cocok
- **3 Kategori Induk:** `Camping`, `Pendakian`, `Dapur Outdoor`
- **7 Kategori Alat:** `Tenda`, `Perlengkapan Tidur`, `Carrier`, `Trekking & Penerangan`, `Pakaian Gunung`, `Alat Masak`, `Filter Air` (orphan)
- **21 Alat Unik:**
  - `Tenda`: Tenda Dome Eiger 2P (`4`), Tenda Consina Magnum 4 (`2`), Tenda Ultralight Solo (`1`), Tenda Keluarga Great Outdoor 6 (`1`, orphan)
  - `Perlengkapan Tidur`: Sleeping Bag Polar (`12`), Sleeping Bag Down -5C (`3`), Matras Angin Naturehike (`6`), Hammock Single Ripstop (`4`, orphan)
  - `Carrier`: Carrier Osprey 65L (`2`), Carrier Consina 50L (`5`), Daypack Summit 25L (`7`)
  - `Trekking & Penerangan`: Trekking Pole Carbon (`9`), Headlamp Petzl 400lm (`8`), GPS Garmin eTrex (`0`, `Tersedia`), Crampon 10 Point (`3`, `Nonaktif`, orphan)
  - `Pakaian Gunung`: Jaket Gore-Tex Windproof (`3`), Sepatu Hiking Mid Waterproof (`4`), Gaiter Anti Pacet (`0`, `Perawatan`)
  - `Alat Masak`: Kompor Portable Windproof (`10`), Nesting Cooking Set DS-300 (`5`), Jerigen Air Lipat 10L (`2`)
- **16 Pelanggan Unik:** 8 member (`MBR-0001` sampai `MBR-0008`), 5 non-member aktif (`Irfan Maulidi`, `Jihan Aulia`, `Krisna Adi`, `Laras Wening`, `Muhammad Rizal`), 3 non-member orphan (`Oktavia Ningrum`, `Prasetya Yudha`, `Qonita Zahra`).
- **4 Petugas:** `Bagus Hermawan` (`081222000001`, `Pagi`), `Citra Anggraini` (`081222000002`, `Pagi`), `Doni Firmansyah` (`081222000003`, `Sore`), `Erika Lestari` (`081222000004`, `Sore`).
- **5 Layanan Tambahan:** `Antar-Jemput Basecamp` (`40000`), `Asuransi Alat` (`10000`), `Briefing Pemasangan` (`15000`), `Cuci Express` (`20000`), `Porter Pendakian` (`100000`).
- **3 Metode Bayar:** `Cash`, `QRIS`, `Transfer`.

### C. Anomali Kritis & Jebakan ETL (Wajib Ditangani Skrip Python)
1. **Perubahan Alamat Pelanggan:** `Andra Wicaksono` (`MBR-0001`) tercatat beralamat `Jl. Gubeng Kertajaya No. 14, Gubeng, Surabaya` pada transaksi awal (`SW-001` sampai `SW-045` dan `SW-051`), lalu berubah menjadi `Jl. Manyar Jaya No. 88, Mulyorejo, Surabaya` mulai `SW-060`, `SW-073`, dan `SW-074`. Simpan **1 record pelanggan** dengan alamat terbaru (`Jl. Manyar Jaya No. 88, Mulyorejo, Surabaya`).
2. **Perubahan Tarif Historis pada 3 Alat:**
   - `Carrier Osprey 65L`: `50000` naik ke **`55000`** mulai `SW-064` (2026-08-01).
   - `Tenda Dome Eiger 2P`: `40000` naik ke **`45000`** mulai `SW-067` (2026-08-09).
   - `Sleeping Bag Down -5C`: `30000` naik ke **`35000`** mulai `SW-074` (2026-09-04).
   - Simpan tarif **terbaru** di `alat.tarif_harian`, tetapi simpan tarif **pada saat transaksi terjadi** di `detail_sewa.tarif_saat_sewa`.
3. **Separator `Kelengkapan_Alat` Tidak Seragam:**
   - Baris multi-item memakai `|` antar alat dan `;` antar komponen (contoh: `Flysheet; Frame Fiber; Pasak Set | Flysheet; Frame Alloy; ...`).
   - Baris 1 item (contoh: `SW-008`, `SW-017`, `SW-018`, dan 3 alat orphan) memakai tanda koma `,` antar komponen (contoh: `"Jaket Shell, Hoodie Lepas"`). Parser wajib mendeteksi kasus 1 item agar komponen terpecah menjadi baris atomik 1NF.
4. **Nilai Kosong Wajib Menjadi `NULL`:**
   - Tanpa No HP: `Erlangga Putra`, `Muhammad Rizal`.
   - Tanpa Email: `Dinda Maharani`, `Krisna Adi`, `Prasetya Yudha`. Ubah string kosong `''` menjadi `NULL` agar `UNIQUE` email tidak melempar `ERROR 1062`.
5. **Pengembalian Lebih Awal:** `SW-003` (`Tanggal_Rencana_Kembali` `2026-01-12`, `Tanggal_Kembali_Aktual` `2026-01-11`). Hari terlambat wajib `0` (`GREATEST(0, DATEDIFF(...))`), bukan `-1`.
6. **Jebakan Urutan Import vs Trigger:** `Stok_Alat` di Excel adalah *snapshot* stok terkini. Ada transaksi `Dipinjam` (`SW-080`, `SW-082`, `SW-083`, `SW-086`) yang memuat `GPS Garmin eTrex` (stok `0`, `Tersedia`) dan `Gaiter Anti Pacet` (stok `0`, `Perawatan`). Maka **semua trigger wajib dipasang SETELAH `02_seed_data.sql` selesai dijalankan**.

---

## 5. Ketentuan Bisnis & Rumus Resmi

- `lama_sewa` = `DATEDIFF(tanggal_rencana_kembali, tanggal_sewa)` (hari)
- `hari_terlambat` = `0` jika `tanggal_kembali_aktual IS NULL`, selain itu `GREATEST(0, DATEDIFF(tanggal_kembali_aktual, tanggal_rencana_kembali))`
- `denda_keterlambatan` = `hari_terlambat * 20000` (per transaksi, bukan per alat)
- `subtotal_item` = `tarif_saat_sewa * qty * lama_sewa` (`0` jika `status_sewa = 'Dibatalkan'`)
- `total_bayar` = `SUM(tarif_saat_sewa * qty * lama_sewa) + SUM(biaya_saat_sewa) + SUM(denda_kerusakan) + denda_keterlambatan`
- Jika `status_sewa = 'Dibatalkan'`, maka `denda_keterlambatan = 0` dan `total_bayar = 0`.
- Nilai transaksi historis tetap mengacu pada `detail_sewa.tarif_saat_sewa` dan `transaksi_layanan.biaya_saat_sewa`.

### Sampel Verifikasi Hitungan (Benchmark)
- `SW-001` (`Selesai`, telat 2 hari): `(40000*1 + 65000*1 + 55000*2)*3 + 40000 + 40000 = 725000`
- `SW-003` (`Selesai`, lebih awal 1 hari): `(50000*1 + 35000*3 + 20000*2)*3 = 585000`
- `SW-067` (`Selesai`, tarif baru Eiger, rusak `25000`, telat 1 hari): `(45000*1 + 75000*1)*3 + 50000 + 25000 + 20000 = 455000`
- `SW-080` (`Dipinjam`, kandidat demo pengembalian telat): `(65000*2 + 75000*1)*5 + 40000 = 1065000`
- `SW-089` (`Dipinjam`, kandidat demo pembatalan): `(20000*1)*3 + 20000 = 80000`

---

## 6. Spesifikasi Skema Final (14 Tabel 3NF + InnoDB)

1. `kategori_induk(id_kategori_induk PK, nama_kategori_induk UQ)`
2. `kategori_alat(id_kategori PK, id_kategori_induk FK RESTRICT, nama_kategori UQ)`
3. `alat(id_alat PK, id_kategori FK RESTRICT, nama_alat UQ, ukuran_kapasitas, tarif_harian CHECK>0, stok DEFAULT 0 CHECK>=0, status_alat ENUM('Tersedia','Perawatan','Nonaktif'))`
4. `kelengkapan_alat(id_kelengkapan AI PK, id_alat FK CASCADE, nama_komponen, UQ(id_alat, nama_komponen))`
5. `pelanggan(id_pelanggan PK, nama_pelanggan, email UQ NULL, alamat_jalan, kecamatan, kota)`
6. `pelanggan_telepon(id_telepon AI PK, id_pelanggan FK CASCADE, no_hp UQ)`
7. `member(no_member PK, id_pelanggan FK CASCADE UQ, tanggal_daftar, level_member ENUM('Silver','Gold','Platinum'), poin_member DEFAULT 0 CHECK>=0)`
8. `petugas(id_petugas PK, nama_petugas, no_hp UQ, shift_petugas ENUM('Pagi','Sore'))`
9. `layanan_tambahan(id_layanan PK, nama_layanan UQ, biaya_layanan CHECK>0)`
10. `transaksi_sewa(id_sewa PK, id_pelanggan FK RESTRICT, tanggal_sewa, tanggal_rencana_kembali CHECK>tanggal_sewa, tanggal_kembali_aktual NULL CHECK>=tanggal_sewa, status_sewa ENUM('Dipinjam','Selesai','Dibatalkan'), tujuan_pendakian, metode_bayar ENUM('Cash','QRIS','Transfer'), denda_keterlambatan DEFAULT 0 CHECK>=0, total_bayar DEFAULT 0 CHECK>=0)` -> **`uang_jaminan INT NOT NULL DEFAULT 0 CHECK (>= 0)` ditambahkan di `03_alter_views_index.sql` via `ALTER TABLE`!**
11. `detail_sewa(id_sewa PK/FK CASCADE, id_alat PK/FK RESTRICT, qty CHECK>0, tarif_saat_sewa CHECK>0, kondisi_kembali ENUM('Belum Kembali','Baik','Rusak Ringan','Rusak Berat'), denda_kerusakan DEFAULT 0 CHECK>=0)`
12. `transaksi_petugas(id_sewa PK/FK CASCADE, id_petugas PK/FK RESTRICT)`
13. `transaksi_layanan(id_sewa PK/FK CASCADE, id_layanan PK/FK RESTRICT, biaya_saat_sewa CHECK>=0)`
14. `log_perubahan_tarif(id_log AI PK, id_alat FK RESTRICT, tarif_lama CHECK>0, tarif_baru CHECK>0, waktu_perubahan DEFAULT CURRENT_TIMESTAMP, diubah_oleh)`

Kebijakan FK: seluruh relasi memakai **`ON UPDATE CASCADE`**. Gunakan **`ON DELETE RESTRICT`** untuk referensi master/histori/audit, dan **`ON DELETE CASCADE`** untuk entitas anak murni (`kelengkapan_alat`, `pelanggan_telepon`, `member`, serta detail/junction dari `transaksi_sewa`).

---

## 7. Matriks Kebutuhan Sistem (Wajib + Bonus)

- **Kebutuhan 1 (`VIEW v_ketersediaan_alat`):** Seluruh alat (termasuk stok `0` dan `Nonaktif`), `kategori_induk`, `kategori_alat`, `ukuran_kapasitas`, `tarif_harian`, `stok`, keterangan stok (`Kosong` = 0, `Terbatas` = 1..3, `Aman` > 3), urut `nama_kategori_induk ASC, tarif_harian DESC`.
- **Kebutuhan 2 (`VIEW v_riwayat_penyewaan`):** `id_sewa`, tanggal, pelanggan, `level_member` (`COALESCE` ke `'Non-Member'`), `tujuan_pendakian`, alat, `qty`, `lama_sewa`, `subtotal`, `hari_terlambat`, `status_sewa` (tampilkan juga `Dibatalkan`).
- **Kebutuhan 3 (`VIEW v_alat_belum_disewa` & `VIEW v_pelanggan_belum_sewa`):** Memakai `LEFT JOIN ... IS NULL` (atau `NOT EXISTS`). Wajib menampilkan 3 alat orphan dan 3 pelanggan orphan.
- **Kebutuhan 4 (`VIEW v_pendapatan_kategori`):** Setiap `kategori_alat` beserta `jumlah_transaksi_selesai`, `total_unit_tersewa`, `total_pendapatan_sewa`, dan `peringkat_pendapatan` (`RANK()`). Gunakan agregasi kondisional `CASE WHEN ts.status_sewa = 'Selesai'`. `Filter Air` wajib muncul dengan nilai `0`.
- **Kebutuhan 5:**
  - `5a`: `UPDATE` kenaikan 10% tarif harian khusus kategori `'Tenda'` (tanpa mengubah `detail_sewa.tarif_saat_sewa` atau `transaksi_sewa.total_bayar`).
  - `5b`: Stored Procedure `sp_upsert_alat` memakai `INSERT ... ON DUPLICATE KEY UPDATE stok = stok + VALUES(stok)`.
  - `5c`: `VIEW v_alat_siap_sewa` (`status_alat = 'Tersedia' AND stok > 0`) dengan **`WITH CHECK OPTION`** (single-table updatable view).
- **Kebutuhan 6:**
  - Trigger `trg_detail_sewa_before_insert`: tolak jika `status_sewa <> 'Dipinjam'`, `status_alat <> 'Tersedia'`, atau `stok < NEW.qty` (`SIGNAL SQLSTATE '45000'`).
  - Trigger `trg_detail_sewa_after_insert`: kurangi `alat.stok`.
  - Trigger `trg_detail_sewa_after_update`: jika `denda_kerusakan` berubah pada transaksi `Selesai`, hitung ulang `transaksi_sewa.total_bayar` (jaga agar `transaksi_sewa` trigger tidak menyentuh `detail_sewa`!).
  - Trigger `trg_transaksi_before_update`: jika `NEW.status_sewa = 'Dibatalkan'` set `denda_keterlambatan = 0`, `total_bayar = 0`, `tanggal_kembali_aktual = NULL`. Jika transisi ke `'Selesai'`, wajibkan `NEW.tanggal_kembali_aktual IS NOT NULL`, hitung `denda_keterlambatan = GREATEST(0, DATEDIFF(...)) * 20000`, dan hitung ulang `total_bayar`.
  - Trigger `trg_transaksi_after_update`: **hanya** saat `OLD.status_sewa = 'Dipinjam' AND NEW.status_sewa IN ('Selesai', 'Dibatalkan')`, kembalikan `alat.stok` sejumlah `qty` dari `detail_sewa` (mencegah *double restore*!).
  - Trigger `trg_audit_tarif_alat` (`AFTER UPDATE ON alat`): jika `OLD.tarif_harian <> NEW.tarif_harian`, catat ke `log_perubahan_tarif` memakai `NOW()` dan `USER()`.
- **Kebutuhan 7:**
  - `7a`: Stored Procedure `sp_sewa_multi_item` berbasis transaksi atomik (`START TRANSACTION`, `EXIT HANDLER FOR SQLEXCEPTION ROLLBACK; RESIGNAL;`, penguncian `SELECT ... FOR UPDATE` urut `id_alat ASC` guna mencegah deadlock, input JSON di-parse memakai `JSON_LENGTH/EXTRACT/UNQUOTE`, hitung `total_bayar` akhir). Ditambah `sp_kembalikan_transaksi` untuk alur update `kondisi_kembali` & `denda_kerusakan` sebelum menutup transaksi.
  - `7b`: `CREATE INDEX idx_transaksi_tanggal ON transaksi_sewa (tanggal_sewa);` disertai output `EXPLAIN` sebelum dan sesudah index pada rentang tanggal selektif (`'2026-08-01'` sampai `'2026-08-10'`).
- **Bonus Opsional (Web PHP Native di `C:\xampp\htdocs\puncaknusa\`):** CRUD alat dan pelanggan (search + pagination), form transaksi penyewaan multi-item, halaman laporan dari semua `VIEW`, wajib aman dari SQL Injection (`mysqli_prepare`) dan XSS (`htmlspecialchars()`).