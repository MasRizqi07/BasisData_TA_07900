# Arsitektur Database & Engineering Decisions (`db_rental_hiking`)

Dokumen ini merangkum keputusan arsitektur basis data yang dibangun khusus agar **100% kompatibel dengan XAMPP MariaDB 10.4.32**, bebas anomali, aman terhadap *race condition*, dan terverifikasi otomatis.

---

## 1. Alur Pipeline Sistem (Excel -> ETL -> MariaDB -> CLI & Web)

```mermaid
flowchart LR
    XLSX["raw_data_rental_hiking.xlsx\n(32 kolom, 90 tx + 7 orphan)"]
    ETL["scripts/generate_seed.py\n(openpyxl + strict assertions\nselisih Total_Bayar = Rp0)"]
    SQL["sql/01..04\nDDL 14 Tabel + Seed\n+ ALTER/Index/6 VIEW\n+ 6 Trigger & 3 SP"]
    DB[("MariaDB 10.4.32\ndb_rental_hiking\nInnoDB / utf8mb4")]
    TEST["scripts/verify_all.py\n(15 Automated Tests\n+ Parallel Lock Test)"]
    CLI["PowerShell CLI\n(Demo 15 Menit +\nConcurrency A/B)"]
    WEB["PHP 8.2 Native\nhttp://localhost/puncaknusa/\n(Prepared + XSS + CSRF)"]

    XLSX --> ETL --> SQL --> DB
    DB --> TEST
    DB --> CLI
    DB --> WEB
```

---

## 2. Alur Transaksi Atomik & Concurrency Lock (`sp_sewa_multi_item`)

```mermaid
sequenceDiagram
    participant A as Petugas A (Sesi A)
    participant B as Petugas B (Sesi B)
    participant DB as MariaDB InnoDB (ALT020, stok=1)

    A->>DB: START TRANSACTION
    A->>DB: SELECT ... FROM alat WHERE id_alat='ALT020' FOR UPDATE
    Note over DB: Row lock ALT020 dipegang Sesi A
    B->>DB: CALL sp_sewa_multi_item(..., 'ALT020', qty=1)
    Note over B,DB: Sesi B MENUNGGU (blocked) di baris ALT020 FOR UPDATE
    A->>DB: INSERT transaksi_sewa, detail_sewa (trigger: stok 1 -> 0)
    A->>DB: COMMIT (lock dilepas)
    DB-->>B: Lock diterima, baca stok terbaru = 0
    B->>DB: Validasi stok < qty -> SIGNAL SQLSTATE '45000'
    DB-->>B: EXIT HANDLER -> ROLLBACK & ERROR 1644 (stok tidak mencukupi)
```

---

## 3. Keputusan Kompatibilitas MariaDB 10.4.32

| Batasan MariaDB 10.4.32 | Solusi yang Diterapkan di Proyek | File Terkait |
|---|---|---|
| `JSON_TABLE` baru tersedia di MariaDB 10.6+ | Parsing JSON memakai loop `WHILE` + `JSON_LENGTH()`, `JSON_EXTRACT()`, `JSON_UNQUOTE()` dan tabel sementara `MEMORY` sebelum `START TRANSACTION`. | [`sql/04_triggers_procedures_txn.sql`](../sql/04_triggers_procedures_txn.sql) |
| Subquery di klausa `FROM` pada `CREATE VIEW` memicu `ERROR 1349` | `v_pendapatan_kategori` memakai `LEFT JOIN` dari `kategori_alat` + agregasi kondisional `CASE WHEN ts.status_sewa = 'Selesai'`. | [`sql/03_alter_views_index.sql`](../sql/03_alter_views_index.sql) |
| Trigger `AFTER UPDATE` pada `transaksi_sewa` dilarang `UPDATE transaksi_sewa` (`ERROR 1442`) | Seluruh kalkulasi `denda_keterlambatan` dan `total_bayar` ditempatkan di `trg_transaksi_before_update` via `SET NEW.kolom = ...`. | [`sql/04_triggers_procedures_txn.sql`](../sql/04_triggers_procedures_txn.sql) |
| `UNSIGNED` melempar out-of-range error alih-alih `CHECK` violation | Kolom harga, stok, jaminan, dan denda memakai `INT` bertanda sehingga input negatif memicu `ERROR 4025` secara eksplisit. | [`sql/01_schema_db_rental_hiking.sql`](../sql/01_schema_db_rental_hiking.sql) |
| Potensi *double-restore* stok saat baris `Selesai` di-update ulang | `trg_transaksi_after_update` hanya mengembalikan stok saat `OLD.status_sewa = 'Dipinjam' AND NEW.status_sewa IN ('Selesai','Dibatalkan')`, dan `BEFORE UPDATE` menolak status mundur ke `'Dipinjam'`. | [`sql/04_triggers_procedures_txn.sql`](../sql/04_triggers_procedures_txn.sql) |
| Potensi *deadlock* jika 2 petugas mengunci 2 alat berurutan terbalik | Item dari `p_items_json` dimasukkan ke `tmp_sewa_items` lalu di-lock lewat cursor `ORDER BY id_alat ASC` secara deterministik. | [`sql/04_triggers_procedures_txn.sql`](../sql/04_triggers_procedures_txn.sql) |
| Data stok Excel adalah snapshot terkini (termasuk `GPS Garmin eTrex` stok `0` di `SW-080`) | Urutan build wajib menjalankan `02_seed_data.sql` sebelum memasang trigger di `04_triggers_procedures_txn.sql`. | [`scripts/run_build_all.ps1`](../scripts/run_build_all.ps1) |

---

## 4. Ringkasan 6 Trigger & 3 Stored Procedure

| Tipe | Nama Objek | Fungsi Utama |
|---|---|---|
| Trigger | `trg_detail_sewa_before_insert` | Tolak jika `status_sewa <> 'Dipinjam'`, `status_alat <> 'Tersedia'`, atau `stok < qty` (`SQLSTATE 45000`); auto-fill `tarif_saat_sewa`. |
| Trigger | `trg_detail_sewa_after_insert` | Kurangi `alat.stok = alat.stok - NEW.qty`. |
| Trigger | `trg_detail_sewa_after_update` | Sesuaikan `transaksi_sewa.total_bayar` memakai delta `(NEW - OLD)` saat `denda_kerusakan` berubah pada transaksi `Selesai` (bebas `ERROR 1442`). |
| Trigger | `trg_transaksi_before_update` | Hitung `denda_keterlambatan` (`Rp20.000/hari`) dan `total_bayar`; nolkan total saat `Dibatalkan`; tolak status mundur ke `Dipinjam`. |
| Trigger | `trg_transaksi_after_update` | Kembalikan stok alat tepat 1x saat transisi `Dipinjam -> Selesai/Dibatalkan`. |
| Trigger | `trg_audit_tarif_alat` | Catat `tarif_lama`, `tarif_baru`, `NOW()`, dan `USER()` ke `log_perubahan_tarif`. |
| Procedure | `sp_upsert_alat` | Tambah stok jika alat sudah terdaftar, atau insert alat baru (`INSERT ... ON DUPLICATE KEY UPDATE`). |
| Procedure | `sp_sewa_multi_item` | Transaksi atomik multi-item + layanan tambahan berbasis JSON dengan `FOR UPDATE` terurut `id_alat ASC` dan `ROLLBACK` penuh saat gagal. |
| Procedure | `sp_kembalikan_transaksi` | Perbarui `kondisi_kembali` dan `denda_kerusakan` di `detail_sewa` lalu tutup transaksi ke `Selesai` secara atomik. |
