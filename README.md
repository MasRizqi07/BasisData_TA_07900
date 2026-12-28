<div align="center">

# PuncakNusa Outdoor (`db_rental_hiking`)
### Sistem Basis Data Relasional 3NF & Aplikasi Web Penyewaan Perlengkapan Pendakian

**Tugas Akhir Praktikum Basis Data (Periode XI) | Teknik Informatika ITATS**

![MariaDB](https://img.shields.io/badge/MariaDB-10.4.32%20(XAMPP)-003545?style=for-the-badge&logo=mariadb&logoColor=white)
![Schema](https://img.shields.io/badge/Schema-14%20Tables%203NF%20InnoDB-14532d?style=for-the-badge)
![Python ETL](https://img.shields.io/badge/Python%20ETL-Rp0%20Diff%20(90%20Tx)-3776AB?style=for-the-badge&logo=python&logoColor=white)
![PHP Native](https://img.shields.io/badge/PHP%208.2-Native%20Secure%20Web-777BB4?style=for-the-badge&logo=php&logoColor=white)
![Tests](https://img.shields.io/badge/Automated%20Tests-15%2F15%20PASS-16a34a?style=for-the-badge)
![Browser E2E](https://img.shields.io/badge/Browser%20E2E-6%2F6%20PASS-16a34a?style=for-the-badge)

</div>

---

Sistem pengelolaan penyewaan perlengkapan camping, pendakian, dan dapur outdoor **PuncakNusa Outdoor** yang menormalisasi dataset mentah Excel 32 kolom menjadi **14 tabel InnoDB 3NF**, lengkap dengan **Python ETL zero-error**, **6 VIEW laporan**, **6 Trigger otomatisasi & audit**, **3 Stored Procedure transaksional** (kompatibel MariaDB 10.4.32 tanpa `JSON_TABLE`), **optimasi index (`EXPLAIN`)**, **uji concurrency 2 sesi paralel (`FOR UPDATE`)**, **diagram ERD/CDM/PDM draw.io**, serta **bonus aplikasi web PHP native** yang aman dari SQL Injection, XSS, dan CSRF.

<p align="center">
  <img src="docs/screenshots/01_dashboard.png" alt="Dashboard PuncakNusa Outdoor" width="100%">
</p>

---

## Navigasi Cepat Dokumentasi

| Dokumen | Deskripsi |
|---|---|
| [`docs/WEB_APP_SHOWCASE.md`](docs/WEB_APP_SHOWCASE.md) | Galeri lengkap **12 screenshot** semua halaman aplikasi web PHP native + penjelasan keamanan & query. |
| [`docs/DATABASE_ARCHITECTURE.md`](docs/DATABASE_ARCHITECTURE.md) | Arsitektur pipeline, sequence diagram concurrency `FOR UPDATE`, dan keputusan kompatibilitas MariaDB 10.4.32. |
| [`diagram/normalisasi_3nf.md`](diagram/normalisasi_3nf.md) | Pembahasan lengkap UNF -> 1NF -> 2NF -> 3NF mengutip anomali nyata Excel + pembelaan akademik. |
| [`diagram/erd_db_rental_hiking.md`](diagram/erd_db_rental_hiking.md) | Spesifikasi 14 tabel ERD, klasifikasi entitas, matriks relasi & kardinalitas. |
| [`diagram/ERD_db_rental_hiking.drawio`](diagram/ERD_db_rental_hiking.drawio) | Diagram draw.io 2 tab (**Notasi Chen** + **Crow's Foot 14 Tabel**). |
| [`diagram/CDM_db_rental_hiking.drawio`](diagram/CDM_db_rental_hiking.drawio) & [`diagram/PDM_db_rental_hiking.drawio`](diagram/PDM_db_rental_hiking.drawio) | Conceptual Data Model & Physical Data Model draw.io (4 zona pastel). |
| [`PANDUAN_DEMO_15_MENIT.md`](PANDUAN_DEMO_15_MENIT.md) | Skrip live demo menit 0 sampai 15 tanpa PPT + daftar jawaban pertanyaan jebakan aslab. |

---

## Arsitektur Sistem

```mermaid
flowchart LR
    XLSX["raw_data_rental_hiking.xlsx\n32 Kolom | 90 Tx + 7 Orphan"]
    ETL["generate_seed.py\nopenpyxl + Strict Assertions"]
    DB[("MariaDB 10.4.32\ndb_rental_hiking\n14 Tabel | 6 VIEW | 6 Trigger | 3 SP")]
    SUITE["verify_all.py\n15/15 Automated Tests"]
    WEB["PHP 8.2 Native Web App\nlocalhost/puncaknusa/"]
    CLI["PowerShell Live Demo\n& Concurrency A/B"]

    XLSX --> ETL --> DB
    DB --> SUITE
    DB --> WEB
    DB --> CLI
```

---

## Pratinjau Aplikasi Web PHP Native

Aplikasi web lokal di `C:\xampp\htdocs\puncaknusa\` (tanpa CDN eksternal, 100% `mysqli_prepare`, `htmlspecialchars`, dan CSRF token). Lihat seluruh 12 tangkapan layar pada [`docs/WEB_APP_SHOWCASE.md`](docs/WEB_APP_SHOWCASE.md).

| Katalog Alat (Search + Pagination + FK Guard) | Transaksi Multi-Item Atomik (`sp_sewa_multi_item`) |
|---|---|
| ![Katalog Alat](docs/screenshots/02_alat_katalog.png) | ![Form Transaksi Multi-Item](docs/screenshots/06_transaksi_baru.png) |

| Detail Transaksi & Pengembalian (`sp_kembalikan_transaksi`) | Laporan `v_pendapatan_kategori` (`RANK()`) |
|---|---|
| ![Detail Transaksi SW-080](docs/screenshots/07_transaksi_detail.png) | ![Laporan Pendapatan Kategori](docs/screenshots/10_laporan_pendapatan.png) |

---

## Diagram Relasi Database (14 Tabel 3NF)

```mermaid
erDiagram
    kategori_induk ||--|{ kategori_alat : "mengelompokkan"
    kategori_alat ||--o{ alat : "memiliki (Filter Air=0)"
    alat ||--o{ kelengkapan_alat : "dilengkapi (CASCADE)"
    pelanggan ||--o{ pelanggan_telepon : "berkontak (CASCADE)"
    pelanggan ||--o| member : "mendaftar (1:0..1)"
    pelanggan ||--o{ transaksi_sewa : "melakukan (RESTRICT)"
    transaksi_sewa ||--|{ detail_sewa : "memuat item (CASCADE)"
    alat ||--o{ detail_sewa : "disewa pada (RESTRICT)"
    transaksi_sewa ||--|{ transaksi_petugas : "dilayani (CASCADE)"
    petugas ||--o{ transaksi_petugas : "menangani (RESTRICT)"
    transaksi_sewa ||--o{ transaksi_layanan : "memakai (CASCADE)"
    layanan_tambahan ||--o{ transaksi_layanan : "dipilih (RESTRICT)"
    alat ||--o{ log_perubahan_tarif : "audit tarif (RESTRICT)"
```

---

## Data Asli & Benchmark Verifikasi

Seluruh data baseline berasal 100% dari [`raw_data/raw_data_rental_hiking.xlsx`](raw_data/raw_data_rental_hiking.xlsx) **tanpa menyisipkan data fiktif**. Enam tabel memiliki kurang dari 10 baris pada kondisi awal karena mengikuti jumlah asli dataset:
- `kategori_induk` (**3**), `petugas` (**4**), `layanan_tambahan` (**5**), `kategori_alat` (**7**, termasuk kategori orphan `Filter Air`), `member` (**8**), dan `log_perubahan_tarif` (**0** awal, terisi otomatis oleh trigger saat tarif berubah).

| Metrik Baseline | Nilai Terverifikasi |
|---|---:|
| Total Transaksi (`transaksi_sewa`) | **90** (`76 Selesai`, `10 Dipinjam`, `4 Dibatalkan`) |
| Detail Item / Petugas / Layanan | `detail_sewa = 201` \| `transaksi_petugas = 117` \| `transaksi_layanan = 80` |
| Master Alat / Kelengkapan / Pelanggan / Telepon | `alat = 21` \| `kelengkapan_alat = 58` \| `pelanggan = 16` \| `pelanggan_telepon = 19` |
| Validasi ETL `Total_Bayar` vs Excel | **Selisih Rp0** pada 90/90 transaksi |
| Total Pendapatan Transaksi `Selesai` | **Rp30.082.000** |
| Peringkat #1 `Tenda` (`v_pendapatan_kategori`) | **Rp7.595.000** (24 transaksi selesai, 47 unit) |
| Peringkat #7 `Filter Air` (`v_pendapatan_kategori`) | **Rp0** (0 transaksi, 0 unit) |

---

## Optimasi Index (`EXPLAIN` Sebelum vs Sesudah)

Query uji: `SELECT id_sewa, id_pelanggan, tanggal_sewa, status_sewa, total_bayar FROM transaksi_sewa WHERE tanggal_sewa BETWEEN '2026-08-01' AND '2026-08-10';`

| Kondisi | `type` | `key` | `rows` | `Extra` |
|---|---|---|---:|---|
| **Sebelum Index** | `ALL` (Full Table Scan) | `NULL` | `90` | `Using where` |
| **Sesudah `idx_transaksi_tanggal`** | `range` (Index Range Scan) | `idx_transaksi_tanggal` | `4` | `Using index condition` |

---

## Matriks Verifikasi Otomatis

| Suite Pengujian | Hasil | Cakupan Bukti |
|---|---|---|
| Python ETL (`scripts/generate_seed.py`) | **PASS** | 90/90 transaksi selisih Rp0, 7 orphan utuh, alamat terbaru Andra, tarif historis 3 alat, delimiter `|` / `;` / `,`. |
| Database Suite (`scripts/verify_all.py`) | **15 / 15 PASS** | 6 VIEW, `EXPLAIN`, kenaikan Tenda +10%, `sp_upsert_alat`, `ERROR 1369`, trigger stok/denda/double-restore, rollback atomik, concurrency 2 sesi paralel `ALT020`, `CHECK 4025`, `UNIQUE 1062`, `FK RESTRICT 1451`. |
| PHP Lint (`php -l`, PHP 8.2.12) | **18 / 18 PASS** | 0 syntax error, 0 file `.sql`/`.xlsx`/`.py`/`.md` di `htdocs`. |
| Live Browser E2E (`localhost/puncaknusa/`) | **6 / 6 PASS** | Dashboard, CRUD Alat + `sp_upsert_alat`, Pelanggan, Transaksi Multi-Item + Rollback + Return, 6 tab Laporan VIEW, uji SQLi & XSS, 0 console errors, 0 HTTP 4xx/5xx. |
| Draw.io XML Validation | **3 / 3 VALID** | `ERD_db_rental_hiking.drawio` (2 tab, 188 cell), `CDM` (31 cell), `PDM` (35 cell). |

---

## Struktur Repository

```text
BasisData_TA_07900/
├── README.md
├── PANDUAN_DEMO_15_MENIT.md
├── CONTEXT_MASTER_TA_BASDAT_07900.md
├── .gitignore
├── raw_data/
│   └── raw_data_rental_hiking.xlsx          # Dataset sumber (read-only)
├── sql/
│   ├── 01_schema_db_rental_hiking.sql       # DDL awal 14 tabel 3NF InnoDB
│   ├── 02_seed_data.sql                     # Hasil ETL Python (90 tx + 7 orphan)
│   ├── 03_alter_views_index.sql             # ALTER uang_jaminan, EXPLAIN, index, 6 VIEW
│   ├── 04_triggers_procedures_txn.sql       # 6 Trigger + 3 Stored Procedure
│   ├── 05_demo_dan_pengujian.sql            # Query uji interaktif Kebutuhan 1..7
│   ├── 06_demo_kenaikan_tenda.sql           # Kenaikan tarif Tenda +10% + audit log
│   ├── demo_concurrency_sesi_A.sql          # Locking FOR UPDATE (tarif dinamis)
│   └── demo_concurrency_sesi_B.sql          # Rebutan ALT020 (jalankan dengan --force)
├── scripts/
│   ├── generate_seed.py                     # ETL Excel -> 02_seed_data.sql
│   ├── run_build_all.ps1                    # One-command clean rebuild & test runner
│   └── verify_all.py                        # 15 automated tests + parallel lock test
├── diagram/
│   ├── normalisasi_3nf.md                   # UNF -> 1NF -> 2NF -> 3NF + pembelaan
│   ├── erd_db_rental_hiking.md              # Spesifikasi ERD + Mermaid 14 tabel
│   ├── db_rental_hiking.mmd                 # Sumber Mermaid ERD
│   ├── ERD_db_rental_hiking.drawio          # ERD Chen + Crow's Foot (2 tab)
│   ├── CDM_db_rental_hiking.drawio          # Conceptual Data Model
│   └── PDM_db_rental_hiking.drawio          # Physical Data Model (14 tabel)
├── docs/
│   ├── WEB_APP_SHOWCASE.md                  # Galeri 12 screenshot web PHP native
│   ├── DATABASE_ARCHITECTURE.md             # Arsitektur, sequence lock & MariaDB 10.4
│   └── screenshots/                         # 12 tangkapan layar 1440px (01..12)
└── backup/
    └── db_rental_hiking_baseline.sql        # mysqldump (--routines --triggers)
```

> Aplikasi web bonus berada terpisah di `C:\xampp\htdocs\puncaknusa\` sesuai guardrail keamanan agar tidak ada file `.sql`, `.xlsx`, `.py`, atau dokumentasi di dalam web root publik.

---

## Cara Menjalankan (Windows PowerShell + XAMPP)

### 1. Prasyarat
- **XAMPP v3.3.0** (Apache port `80` & MariaDB `10.4.32` port `3306`, user `root` tanpa password).
- Pastikan service MySQL lain (`MySQL80`/`MySQL84`) dalam status `Stopped`.
- Python 3 dengan paket `openpyxl` dan `pymysql`:
  ```powershell
  python -m pip install openpyxl pymysql
  ```

### 2. Build Ulang Bersih & Jalankan 15 Automated Tests
```powershell
# Build lengkap dari Excel + 15 test otomatis (otomatis reset baseline di akhir)
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\run_build_all.ps1" -RunTests

# Reset cepat ke baseline bersih (2 detik, tanpa regenerasi seed)
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\run_build_all.ps1" -SkipSeedRegen

# Build + langsung terapkan kenaikan tarif Tenda +10%
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\run_build_all.ps1" -SkipSeedRegen -ApplyTendaRaise
```

### 3. Uji Concurrency 2 Jendela PowerShell (`ALT020`, `stok = 1`)
```powershell
# Jendela PowerShell A (menahan lock FOR UPDATE selama 8 detik, tarif dinamis)
Get-Content -Raw -Encoding UTF8 ".\sql\demo_concurrency_sesi_A.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root --default-character-set=utf8mb4

# Jendela PowerShell B (jalankan 2-3 detik setelah A; pakai --force agar verifikasi tercetak)
Get-Content -Raw -Encoding UTF8 ".\sql\demo_concurrency_sesi_B.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root --force --default-character-set=utf8mb4
```

### 4. Backup & Restore Database
```powershell
# Backup lengkap (tabel, view, trigger, stored procedure) ke folder backup\
$ts = Get-Date -Format "yyyyMMdd_HHmmss"
& "C:\xampp\mysql\bin\mysqldump.exe" -u root --routines --triggers --single-transaction --databases db_rental_hiking | Out-File -Encoding UTF8 ".\backup\db_rental_hiking_$ts.sql"

# Restore dari backup baseline
Get-Content -Raw -Encoding UTF8 ".\backup\db_rental_hiking_baseline.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root --default-character-set=utf8mb4
```

### 5. Akses Aplikasi Web Lokal
Pastikan **Apache** dan **MySQL** aktif di XAMPP Control Panel, lalu buka browser ke:
- **Aplikasi Web:** `http://localhost/puncaknusa/`
- **phpMyAdmin:** `http://localhost/phpmyadmin/`

---

## Author

**Achmad Rizqi Mubarok** (`Pacoel.Dev`)
Teknik Informatika | Institut Teknologi Adhi Tama Surabaya (ITATS)
