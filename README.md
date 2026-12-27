# Tugas Akhir Praktikum Basis Data (ITATS - Periode XI)
**Studi Kasus 2: PuncakNusa Outdoor (`db_rental_hiking`)**

Repository proyek basis data relasional 3NF (14 tabel InnoDB, 6 VIEW, 6 Trigger, 3 Stored Procedure, Index + EXPLAIN, concurrency lock, automated test suite, diagram CDM/PDM draw.io, dan bonus aplikasi web PHP native) untuk target lingkungan **XAMPP v3.3.0 (Apache + MariaDB 10.4.32)** di Windows 11.

---

## 1. Struktur Proyek

```text
D:\MY CODE\02-campus\BasisData_TA_07900\
├── CONTEXT_MASTER_TA_BASDAT_07900.md
├── README.md
├── PANDUAN_DEMO_15_MENIT.md
├── raw_data\
│   └── raw_data_rental_hiking.xlsx
├── sql\
│   ├── 01_schema_db_rental_hiking.sql
│   ├── 02_seed_data.sql
│   ├── 03_alter_views_index.sql
│   ├── 04_triggers_procedures_txn.sql
│   ├── 05_demo_dan_pengujian.sql
│   ├── 06_demo_kenaikan_tenda.sql
│   ├── demo_concurrency_sesi_A.sql
│   └── demo_concurrency_sesi_B.sql
├── scripts\
│   ├── generate_seed.py
│   ├── run_build_all.ps1
│   └── verify_all.py
├── diagram\
│   ├── normalisasi_3nf.md
│   ├── db_rental_hiking.mmd
│   ├── CDM_db_rental_hiking.drawio
│   └── PDM_db_rental_hiking.drawio
└── backup\
    └── (hasil mysqldump di luar htdocs)

C:\xampp\htdocs\puncaknusa\       (Bonus Web PHP Native)
```

---

## 2. Catatan Data Asli & Benchmark Verifikasi

Seluruh data baseline berasal 100% dari `raw_data/raw_data_rental_hiking.xlsx` **tanpa menyisipkan data fiktif**. Oleh karena itu, 6 tabel memiliki jumlah baris asli kurang dari 10 pada kondisi awal:
- `kategori_induk`: **3** baris
- `petugas`: **4** baris
- `layanan_tambahan`: **5** baris
- `kategori_alat`: **7** baris (termasuk kategori orphan `Filter Air`)
- `member`: **8** baris
- `log_perubahan_tarif`: **0** baris awal (terisi otomatis oleh trigger saat tarif berubah)

Angka benchmark lengkap (divalidasi otomatis oleh `scripts/verify_all.py`):
- `alat = 21`, `kelengkapan_alat = 58`, `pelanggan = 16`, `pelanggan_telepon = 19`
- `transaksi_sewa = 90` (`76 Selesai`, `10 Dipinjam`, `4 Dibatalkan`)
- `detail_sewa = 201`, `transaksi_petugas = 117`, `transaksi_layanan = 80`
- Total pendapatan transaksi `Selesai`: **Rp30.082.000** (selisih Rp0 terhadap Excel)
- Pendapatan kategori `Tenda` (peringkat #1): **Rp7.595.000** (`24` transaksi selesai, `47` unit) sampai `Filter Air` (peringkat #7): **Rp0** (`0` transaksi, `0` unit).

---

## 3. Cara Menjalankan (PowerShell)

### A. Pastikan XAMPP MariaDB 10.4.32 Aktif
Nyalakan **MySQL** (dan **Apache** untuk web PHP) di XAMPP Control Panel, lalu cek:
```powershell
& "C:\xampp\mysql\bin\mysql.exe" -u root -e "SELECT VERSION();"
```

### B. Build Ulang Bersih dari Nol (Reset Cepat Menjelang Demo)
```powershell
# Build bersih lengkap (regenerasi seed dari Excel + 01..04)
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\MY CODE\02-campus\BasisData_TA_07900\scripts\run_build_all.ps1"

# Reset cepat tanpa regenerasi seed
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\MY CODE\02-campus\BasisData_TA_07900\scripts\run_build_all.ps1" -SkipSeedRegen

# Build + langsung jalankan suite pengujian otomatis (otomatis reset bersih di akhir)
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\MY CODE\02-campus\BasisData_TA_07900\scripts\run_build_all.ps1" -RunTests

# Build + terapkan skenario kenaikan tarif Tenda 10%
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\MY CODE\02-campus\BasisData_TA_07900\scripts\run_build_all.ps1" -ApplyTendaRaise
```

### C. Menjalankan ETL atau Test Runner Secara Terpisah
```powershell
python "D:\MY CODE\02-campus\BasisData_TA_07900\scripts\generate_seed.py"
python "D:\MY CODE\02-campus\BasisData_TA_07900\scripts\verify_all.py"
```

---

## 4. Backup & Restore Database (Di Luar `htdocs`)

Simpan dump lengkap beserta stored procedure dan trigger ke folder `backup\`:
```powershell
$ts = Get-Date -Format "yyyyMMdd_HHmmss"
& "C:\xampp\mysql\bin\mysqldump.exe" -u root --routines --triggers --single-transaction --databases db_rental_hiking | Out-File -Encoding UTF8 "D:\MY CODE\02-campus\BasisData_TA_07900\backup\db_rental_hiking_$ts.sql"
```

Restore dari file backup:
```powershell
Get-Content -Raw -Encoding UTF8 "D:\MY CODE\02-campus\BasisData_TA_07900\backup\<nama_file>.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root --default-character-set=utf8mb4
```

---

## 5. Bonus Aplikasi Web PHP Native

Setelah Apache & MySQL XAMPP berjalan, akses aplikasi web melalui:
- `http://localhost/puncaknusa/`

Fitur:
- CRUD **Alat** (pencarian, pagination, tambah stok via `sp_upsert_alat`).
- CRUD **Pelanggan** (pencarian, pagination, kelola nomor HP & keanggotaan member).
- **Transaksi Multi-Item** (baris dinamis alat + layanan tambahan memanggil `sp_sewa_multi_item`, halaman detail, pengembalian via `sp_kembalikan_transaksi`, dan pembatalan).
- **Laporan** langsung dari seluruh 6 `VIEW` (`v_ketersediaan_alat`, `v_riwayat_penyewaan`, `v_alat_belum_disewa`, `v_pelanggan_belum_sewa`, `v_pendapatan_kategori`, `v_alat_siap_sewa`).
- Keamanan: 100% `mysqli_prepare` + `mysqli_stmt_bind_param`, helper `e()` (`htmlspecialchars` UTF-8), dan CSRF token pada seluruh form `POST`.
