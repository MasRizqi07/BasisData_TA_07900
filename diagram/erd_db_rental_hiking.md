# Spesifikasi Entity Relationship Diagram (ERD) `db_rental_hiking`
**Studi Kasus 2: PuncakNusa Outdoor | File Diagram: [`diagram/ERD_db_rental_hiking.drawio`](ERD_db_rental_hiking.drawio)**

File `ERD_db_rental_hiking.drawio` memuat **2 tab siap buka di draw.io / app.diagrams.net**:
1. **Tab 1 (`1. ERD Notasi Chen`):** Persegi panjang (entitas kuat), persegi panjang ganda (entitas anak murni), belah ketupat (relasi), dan oval (atribut + garis bawah untuk Primary Key).
2. **Tab 2 (`2. ERD Crow's Foot (14 Tabel)`):** Pemetaan penuh 14 tabel fisik 3NF beserta `PK`/`FK`/`UQ`, constraint `CHECK`, `uang_jaminan [ALTER]`, `idx_transaksi_tanggal`, dan kebijakan `ON DELETE RESTRICT` / `CASCADE`.

---

## 0. Pratinjau Visual ERD 14 Tabel (GitHub Native Mermaid)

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

## 1. Daftar Entitas & Klasifikasi (11 Entitas + 3 Relasi M:N = 14 Tabel)

| No | Nama Entitas / Tabel | Jenis di ERD Chen | Primary Key | Baris Awal (Excel) |
|---|---|---|---|---:|
| 1 | `kategori_induk` | Entitas Kuat | `id_kategori_induk` | 3 |
| 2 | `kategori_alat` | Entitas Kuat | `id_kategori` | 7 |
| 3 | `alat` | Entitas Kuat | `id_alat` | 21 |
| 4 | `kelengkapan_alat` | Entitas Anak Murni (`CASCADE`) | `id_kelengkapan` (AI) | 58 |
| 5 | `pelanggan` | Entitas Kuat | `id_pelanggan` | 16 |
| 6 | `pelanggan_telepon` | Entitas Anak Murni (`CASCADE`) | `id_telepon` (AI) | 19 |
| 7 | `member` | Entitas Anak Murni (`CASCADE`, 1:0..1) | `no_member` (`id_pelanggan` UQ) | 8 |
| 8 | `petugas` | Entitas Kuat | `id_petugas` | 4 |
| 9 | `layanan_tambahan` | Entitas Kuat | `id_layanan` | 5 |
| 10 | `transaksi_sewa` | Entitas Kuat | `id_sewa` | 90 |
| 11 | `log_perubahan_tarif` | Entitas Kuat (Audit) | `id_log` (AI) | 0 |
| 12 | `detail_sewa` | Relasi M:N + Atribut Relasi | `(id_sewa, id_alat)` | 201 |
| 13 | `transaksi_petugas` | Relasi M:N Murni | `(id_sewa, id_petugas)` | 117 |
| 14 | `transaksi_layanan` | Relasi M:N + Atribut Snapshot | `(id_sewa, id_layanan)` | 80 |

---

## 2. Matriks Relasi & Kardinalitas Lengkap

| Relasi | Entitas Asal | Kardinalitas | Entitas Tujuan | Aksi FK (`ON UPDATE` / `ON DELETE`) | Bukti Data Nyata Excel |
|---|---|---|---|---|---|
| `mengelompokkan` | `kategori_induk` | `1 : 1..N` | `kategori_alat` | `CASCADE` / `RESTRICT` | 3 induk mengelompokkan 7 kategori |
| `memiliki` | `kategori_alat` | `1 : 0..N` | `alat` | `CASCADE` / `RESTRICT` | `Filter Air` punya **0 alat** (wajib `0..N`) |
| `dilengkapi` | `alat` | `1 : 0..N` | `kelengkapan_alat` | `CASCADE` / `CASCADE` | 58 komponen unik dari pemecahan `|`, `;`, `,` |
| `berkontak` | `pelanggan` | `1 : 0..N` | `pelanggan_telepon` | `CASCADE` / `CASCADE` | `Erlangga Putra` & `Muhammad Rizal` punya **0 HP**; `Andra` & `Oktavia` punya **2 HP** |
| `mendaftar` | `pelanggan` | `1 : 0..1` | `member` | `CASCADE` / `CASCADE` | 8 member, 8 non-member (`id_pelanggan UNIQUE`) |
| `melakukan` | `pelanggan` | `1 : 0..N` | `transaksi_sewa` | `CASCADE` / `RESTRICT` | 3 pelanggan orphan (`Oktavia`, `Prasetya`, `Qonita`) punya **0 transaksi** |
| `menyewa` (`detail_sewa`) | `transaksi_sewa` | `1..M : 0..N` | `alat` | `CASCADE` (dari sewa) / `RESTRICT` (dari alat) | 3 alat orphan punya **0 sewa**; 1 transaksi punya 1 sampai 3 alat |
| `dilayani` (`transaksi_petugas`) | `transaksi_sewa` | `0..M : 1..N` | `petugas` | `CASCADE` (dari sewa) / `RESTRICT` (dari petugas) | 1 transaksi dilayani 1 sampai 2 petugas |
| `memakai` (`transaksi_layanan`) | `transaksi_sewa` | `0..M : 0..N` | `layanan_tambahan` | `CASCADE` (dari sewa) / `RESTRICT` (dari layanan) | Transaksi boleh tanpa layanan (`SW-003`) atau hingga 2 layanan |
| `mencatat_tarif` | `alat` | `1 : 0..N` | `log_perubahan_tarif` | `CASCADE` / `RESTRICT` | Diisi otomatis oleh `trg_audit_tarif_alat` saat `tarif_harian` berubah |

---

## 3. Atribut Evolusi & Indeks pada ERD

- **`transaksi_sewa.uang_jaminan` (`INT NOT NULL DEFAULT 0 CHECK >= 0`):** ditambahkan lewat skenario evolusi skema (`ALTER TABLE`) di `sql/03_alter_views_index.sql`.
- **`idx_transaksi_tanggal` pada `transaksi_sewa(tanggal_sewa)`:** mempercepat query rentang tanggal dari `type=ALL (90 rows)` menjadi `type=range (4 rows)`.
