# Galeri Tampilan Aplikasi Web PuncakNusa Outdoor (`C:\xampp\htdocs\puncaknusa\`)

Dokumentasi visual seluruh halaman aplikasi web **PHP 8.2 Native** (Bonus Nilai Tambahan) yang terhubung langsung ke database `db_rental_hiking` di XAMPP MariaDB 10.4.32.

**Standar Keamanan & Engineering:**
- **100% Prepared Statements (`mysqli_prepare` + `mysqli_stmt_bind_param`):** termasuk parameter pencarian `LIKE ?` dan pagination `LIMIT ? OFFSET ?` (teruji aman terhadap payload `' OR '1'='1`).
- **XSS Output Escaping:** seluruh output HTML dibungkus helper `e()` (`htmlspecialchars(..., ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8')`, teruji aman terhadap payload `<script>alert(1)</script>`).
- **CSRF Protection:** seluruh form `POST` (tambah, edit, hapus, transaksi baru, pengembalian, pembatalan) memvalidasi token sesi dengan `hash_equals()`.
- **Error Handling Ramah Manusiawi:** menangkap `mysqli_sql_exception` (`1062` duplikat, `1451` FK RESTRICT, `4025` CHECK gagal, `1369` VIEW CHECK OPTION, `1644/45000` trigger `SIGNAL`) tanpa membocorkan stack trace.
- **Zero CDN Dependency:** seluruh CSS lokal (`assets/style.css`) sehingga 100% stabil di ruang lab offline.

---

## 1. Dashboard Utama (`index.php`)
Menampilkan 4 kartu KPI live (`21` alat / `18` siap sewa, `16` pelanggan / `8` member, `10` transaksi aktif `Dipinjam`, total transaksi `Selesai` `Rp30.082.000`), peringkat pendapatan kategori dari `v_pendapatan_kategori`, dan daftar transaksi aktif yang sedang dipinjam.

![Dashboard PuncakNusa Outdoor](screenshots/01_dashboard.png)

---

## 2. Manajemen Katalog Alat (`alat/index.php` & `alat/tambah.php`)

### Daftar Alat (Pencarian + Pagination + Proteksi FK RESTRICT)
Mendukung pencarian lintas kode, nama alat, kategori, dan kategori induk memakai `mysqli_prepare`, pagination `LIMIT ? OFFSET ?`, serta aksi hapus yang terlindungi `ON DELETE RESTRICT` (`ERROR 1451` ditampilkan sebagai alert merah ramah).

![Katalog Alat](screenshots/02_alat_katalog.png)

### Tambah Alat / Tambah Stok via `sp_upsert_alat` (`alat/tambah.php`)
Memanggil langsung `CALL sp_upsert_alat(...)` di database: menambah stok jika `id_alat` atau `nama_alat` sudah terdaftar, atau memasukkan baris alat baru jika belum ada.

![Form Upsert Alat](screenshots/03_alat_upsert.png)

---

## 3. Manajemen Pelanggan & Member (`pelanggan/index.php`)
Menampilkan seluruh 16 pelanggan (termasuk 3 pelanggan orphan), penggabungan multi-HP dengan `GROUP_CONCAT` tanpa duplikasi baris, badge keanggotaan (`Silver`, `Gold`, `Platinum`, atau `Non-Member`), pencarian, dan pagination.

![Manajemen Pelanggan dan Member](screenshots/04_pelanggan_list.png)

---

## 4. Transaksi Penyewaan Multi-Item & Pengembalian

### Daftar Transaksi (`transaksi/index.php`)
Filter status (`Dipinjam`, `Selesai`, `Dibatalkan`), pencarian ID sewa/pelanggan/tujuan, serta kolom denda keterlambatan dan total bayar.

![Daftar Transaksi Sewa](screenshots/05_transaksi_list.png)

### Form Sewa Multi-Item Atomik (`transaksi/baru.php`)
Baris alat dinamis (+ tambah/hapus baris) dan pilihan layanan tambahan yang dikirim sebagai payload JSON ke `CALL sp_sewa_multi_item(...)`. Penguncian `SELECT ... FOR UPDATE` mencegah stok minus, dan kegagalan pada satu item membatalkan seluruh transaksi (rollback atomik) sambil mempertahankan isian form.

![Form Transaksi Multi-Item](screenshots/06_transaksi_baru.png)

### Detail Transaksi, Pengembalian & Pembatalan (`transaksi/detail.php?id=SW-080`)
Menampilkan rincian transaksi, petugas, layanan tambahan, dan item alat. Pada status `Dipinjam`, tersedia form pengembalian yang memanggil `CALL sp_kembalikan_transaksi(...)` (menghitung denda telat Rp20.000/hari + denda kerusakan + mengembalikan stok) serta tombol pembatalan transaksi.

![Detail Transaksi SW-080](screenshots/07_transaksi_detail.png)

---

## 5. Laporan Berbasis 6 `VIEW` Database (`laporan/index.php`)

### Kebutuhan 1: `v_ketersediaan_alat`
Menampilkan 21 alat (termasuk stok `0` / `Kosong` dan status `Nonaktif`), diurutkan berdasarkan kategori induk `ASC` lalu tarif harian `DESC`.

![Laporan v_ketersediaan_alat](screenshots/08_laporan_ketersediaan.png)

### Kebutuhan 2: `v_riwayat_penyewaan`
Menampilkan 201 baris detail penyewaan lengkap dengan label `'Non-Member'`, alias tegas `subtotal_alat` (`0` saat `Dibatalkan`) dan `total_bayar_transaksi`, serta `hari_terlambat` memakai `GREATEST(0, DATEDIFF(...))`.

![Laporan v_riwayat_penyewaan](screenshots/09_laporan_riwayat.png)

### Kebutuhan 4: `v_pendapatan_kategori`
Menampilkan seluruh 7 kategori alat dengan agregasi kondisional `CASE WHEN ts.status_sewa = 'Selesai'` dan `RANK()`: `Tenda` peringkat `#1` (`Rp7.595.000`, 24 transaksi, 47 unit) hingga `Filter Air` peringkat `#7` (`Rp0`).

![Laporan v_pendapatan_kategori](screenshots/10_laporan_pendapatan.png)

### Kebutuhan 3: `v_alat_belum_disewa` & `v_pelanggan_belum_sewa`
Memakai `LEFT JOIN ... IS NULL` untuk menyajikan tepat 3 alat orphan dan 3 pelanggan orphan.

![Laporan Alat dan Pelanggan Belum Aktif](screenshots/11_laporan_belum_aktif.png)

### Kebutuhan 5c: `v_alat_siap_sewa` (`WITH CHECK OPTION`)
Single-table updatable view untuk 18 alat berstatus `Tersedia` dengan `stok > 0`; perubahan yang melanggar kriteria ditolak MariaDB dengan `ERROR 1369`.

![Laporan v_alat_siap_sewa](screenshots/12_laporan_siap_sewa.png)
