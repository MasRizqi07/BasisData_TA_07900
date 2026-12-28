# Dokumentasi Normalisasi (UNF -> 1NF -> 2NF -> 3NF)
**Studi Kasus 2: PuncakNusa Outdoor (`db_rental_hiking`)**

```mermaid
flowchart TD
    UNF["UNF: 1 Sheet Excel Datar (32 kolom, 90 transaksi + 7 orphan)\nMulti-value HP, Petugas, Alat, Kelengkapan (| ; ,), Layanan, Alamat Komposit"]
    NF1["1NF: Nilai Atomik & Primary Key\nPecah HP -> pelanggan_telepon | Kelengkapan -> kelengkapan_alat\nPecah Alamat -> jalan, kecamatan, kota | Email kosong -> NULL"]
    NF2["2NF: Eliminasi Partial Dependency\nPisah header transaksi_sewa, master alat, petugas, layanan_tambahan\nSisakan detail_sewa (qty, tarif_saat_sewa, kondisi, denda), transaksi_petugas, transaksi_layanan"]
    NF3["3NF: Eliminasi Transitive Dependency + Audit\nPisah kategori_induk -> kategori_alat -> alat\nPisah pelanggan -> member (1:0..1) + log_perubahan_tarif\nHasil: 14 Tabel InnoDB 3NF"]

    UNF --> NF1 --> NF2 --> NF3
```

---

## 1. Kondisi Awal Data Mentah (UNF / Unnormalized Form)

Sumber data `raw_data/raw_data_rental_hiking.xlsx` terdiri dari **1 lembar datar (32 kolom, 97 baris data = 90 transaksi `SW-001`..`SW-090` + 7 baris orphan)** dengan anomali struktural berat:

1. **Multi-value & repeating groups di satu sel:**
   - `No_HP_Pelanggan`: berisi hingga 2 nomor dalam satu sel, contoh `Andra Wicaksono` (`081335500101, 087755500101`) dan `Oktavia Ningrum` (`085233500120, 081955500120`).
   - `Nama_Petugas`, `No_HP_Petugas`, `Shift_Petugas`: berisi 1 sampai 2 petugas secara paralel dalam satu transaksi (contoh `SW-001`: `Erika Lestari, Citra Anggraini` | `081222000004, 081222000002` | `Sore, Pagi`).
   - `Nama_Alat`, `Kategori_Alat`, `Kategori_Induk`, `Ukuran_Kapasitas`, `Tarif_Harian`, `Qty`, `Stok_Alat`, `Status_Alat`, `Kondisi_Kembali`, `Denda_Kerusakan`: berisi 1 sampai 3 item alat dipisahkan koma.
   - `Kelengkapan_Alat`: memakai **delimiter ganda tidak seragam**:
     - Pada baris multi-item (contoh `SW-001`): pemisah antar alat memakai `|`, pemisah antar komponen dalam 1 alat memakai `;` (`Flysheet; Frame Fiber; Pasak Set | Flysheet; Frame Alloy; ...`).
     - Pada baris 1 item (contoh `SW-089` dan 3 alat orphan): pemisah antar komponen memakai `,` (`Panci, Wajan, Teko, Pouch`).
   - `Layanan_Tambahan` dan `Biaya_Layanan_Tambahan`: berisi 0 sampai 2 layanan dipisahkan koma (contoh `Antar-Jemput Basecamp, Asuransi Alat` | `40000, 10000`).
2. **Atribut komposit:** `Alamat_Lengkap` menggabungkan jalan, kecamatan, dan kota dalam satu string (`Jl. Manyar Jaya No. 88, Mulyorejo, Surabaya`).
3. **Update anomaly nyata di Excel:**
   - `Andra Wicaksono` (`MBR-0001`) tercatat beralamat lama (`Jl. Gubeng Kertajaya No. 14, Gubeng, Surabaya`) pada `SW-001`..`SW-051`, lalu pindah ke `Jl. Manyar Jaya No. 88, Mulyorejo, Surabaya` mulai `SW-060`, `SW-073`, dan `SW-074`.
   - Perubahan tarif historis pada 3 alat:
     - `Carrier Osprey 65L`: `50000` -> `55000` mulai `SW-064` (2026-08-01).
     - `Tenda Dome Eiger 2P`: `40000` -> `45000` mulai `SW-067` (2026-08-09).
     - `Sleeping Bag Down -5C`: `30000` -> `35000` mulai `SW-074` (2026-09-04).
4. **Insertion & deletion anomaly (7 baris orphan di bawah `SW-090`):**
   - 1 kategori tanpa alat: `Filter Air` (induk `Dapur Outdoor`).
   - 3 alat belum pernah disewa: `Hammock Single Ripstop`, `Tenda Keluarga Great Outdoor 6`, `Crampon 10 Point`.
   - 3 pelanggan belum pernah menyewa: `Oktavia Ningrum`, `Prasetya Yudha` (email kosong), `Qonita Zahra`.
   - Pada tabel datar, 7 baris ini memaksa banyak kolom bernilai `NULL` karena belum ada transaksi.

---

## 2. Tahap 1NF (First Normal Form)

**Syarat:** Setiap sel bernilai atomik (tunggal), tidak ada repeating group, dan tiap entitas memiliki Primary Key.

**Tindakan:**
- Pecah seluruh atribut multi-value menjadi baris terpisah yang berpasangan berdasarkan indeks:
  - `No_HP_Pelanggan` -> dipisah ke `pelanggan_telepon(id_telepon, id_pelanggan, no_hp)` (19 baris; pelanggan tanpa HP seperti `Erlangga Putra` dan `Muhammad Rizal` tidak memaksa `NULL`).
  - `Kelengkapan_Alat` -> dipisah memakai aturan `|` + `;` (multi-item) dan `,` (single-item) ke `kelengkapan_alat(id_kelengkapan, id_alat, nama_komponen)` (58 baris unik).
  - Pasangan `Petugas` -> dipisah ke `transaksi_petugas(id_sewa, id_petugas)` (117 baris).
  - Pasangan `Layanan` -> dipisah ke `transaksi_layanan(id_sewa, id_layanan, biaya_saat_sewa)` (80 baris).
  - Pasangan `Alat` -> dipisah ke `detail_sewa(id_sewa, id_alat, qty, tarif_saat_sewa, kondisi_kembali, denda_kerusakan)` (201 baris).
- Pecah atribut komposit `Alamat_Lengkap` dari belakang (berdasarkan koma) menjadi 3 kolom atomik: `alamat_jalan`, `kecamatan`, `kota`.
- Ubah string kosong pada `email` (`Dinda Maharani`, `Krisna Adi`, `Prasetya Yudha`) menjadi `NULL` agar constraint `UNIQUE` tidak bentrok.

---

## 3. Tahap 2NF (Second Normal Form)

**Syarat:** Sudah 1NF dan tidak ada *partial dependency* (atribut non-key hanya bergantung pada sebagian composite key).

**Identifikasi Partial Dependency & Dekomposisi:**
- Pada relasi transaksi + alat ber-PK `(id_sewa, id_alat)`:
  - `tanggal_sewa`, `tanggal_rencana_kembali`, `tanggal_kembali_aktual`, `status_sewa`, `tujuan_pendakian`, `metode_bayar`, `uang_jaminan`, `denda_keterlambatan`, `total_bayar`, `id_pelanggan` hanya bergantung pada `id_sewa` -> dipindah ke **`transaksi_sewa`**.
  - `nama_alat`, `ukuran_kapasitas`, `tarif_harian`, `stok`, `status_alat`, `id_kategori` hanya bergantung pada `id_alat` -> dipindah ke **`alat`**.
  - Atribut yang benar-benar bergantung penuh pada `(id_sewa, id_alat)` adalah `qty`, `tarif_saat_sewa`, `kondisi_kembali`, `denda_kerusakan` -> tetap di **`detail_sewa`**.
- Pada relasi transaksi + petugas ber-PK `(id_sewa, id_petugas)`:
  - `nama_petugas`, `no_hp`, `shift_petugas` hanya bergantung pada `id_petugas` -> dipindah ke **`petugas`**, menyisakan junction murni **`transaksi_petugas`**.
- Pada relasi transaksi + layanan ber-PK `(id_sewa, id_layanan)`:
  - `nama_layanan`, `biaya_layanan` hanya bergantung pada `id_layanan` -> dipindah ke **`layanan_tambahan`**, menyisakan **`transaksi_layanan`** dengan snapshot `biaya_saat_sewa`.

---

## 4. Tahap 3NF (Third Normal Form)

**Syarat:** Sudah 2NF dan tidak ada *transitive dependency* (atribut non-key bergantung pada atribut non-key lain).

**Identifikasi Transitive Dependency & Dekomposisi:**
1. `id_alat -> id_kategori -> id_kategori_induk -> nama_kategori_induk`:
   - Dipisah menjadi 3 tabel berjenjang: **`kategori_induk`** (3 baris) -> **`kategori_alat`** (7 baris, termasuk `Filter Air` yang orphan) -> **`alat`** (21 baris, termasuk 3 alat orphan).
2. `id_sewa -> id_pelanggan -> nama_pelanggan, email, alamat_jalan, kecamatan, kota`:
   - Dipisah ke tabel master **`pelanggan`** (16 baris, alamat `Andra Wicaksono` memakai alamat terbaru `Jl. Manyar Jaya No. 88, Mulyorejo, Surabaya`; 3 pelanggan orphan tersimpan bersih).
3. `id_pelanggan -> no_member -> tanggal_daftar, level_member, poin_member`:
   - Tidak semua pelanggan adalah member (8 member, 8 non-member). Dipisah ke tabel **`member`** (relasi 1:0..1 dengan `id_pelanggan UNIQUE FK ON DELETE CASCADE`) agar tabel `pelanggan` bersih dari kolom `NULL` member.
4. Kebutuhan Audit (Kebutuhan 6):
   - Ditambahkan tabel **`log_perubahan_tarif`** (0 baris awal) untuk mencatat `tarif_lama`, `tarif_baru`, `waktu_perubahan`, dan `diubah_oleh` setiap kali `alat.tarif_harian` diperbarui.

Hasil akhir skema terdiri dari **14 tabel InnoDB 3NF**.

---

## 5. Poin Pembelaan Akademik (Antisipasi Pertanyaan Penguji)

1. **Mengapa `detail_sewa.tarif_saat_sewa` dan `transaksi_layanan.biaya_saat_sewa` disimpan ulang? Bukankah melanggar 3NF?**
   - **Tidak melanggar 3NF.** `alat.tarif_harian` adalah harga katalog *saat ini*, sedangkan `detail_sewa.tarif_saat_sewa` adalah **atribut fakta historis pada momen transaksi terjadi**. Keduanya memiliki makna semantik dan nilai berbeda (terbukti di Excel pada 3 alat yang naik harga dan pada Kebutuhan 5a saat tarif `Tenda` naik 10% tanpa mengubah transaksi lama).
2. **Mengapa `denda_keterlambatan` dan `total_bayar` disimpan di `transaksi_sewa` padahal bisa dihitung dari `detail_sewa` + `transaksi_layanan`?**
   - Ini adalah **controlled denormalization** (denormalisasi terkendali) untuk kebutuhan performa pelaporan dan pencatatan tagihan final. Integritas nilainya dijaga penuh oleh database melalui trigger `trg_transaksi_before_update` dan `trg_detail_sewa_after_update`, sehingga tidak bergantung pada kode aplikasi.
3. **Mengapa memakai `ENUM` untuk `status_alat`, `status_sewa`, `metode_bayar`, `shift_petugas`, `level_member`, dan `kondisi_kembali`?**
   - Keenam atribut tersebut memiliki domain tertutup, kecil, dan sangat stabil sesuai aturan bisnis studi kasus. `ENUM` menegakkan validasi domain langsung di level kolom tanpa menambah 6 tabel lookup kecil yang memperumit query `JOIN`.
4. **Mengapa 6 tabel memiliki kurang dari 10 baris pada kondisi awal?**
   - Keenam tabel (`kategori_induk` = 3, `petugas` = 4, `layanan_tambahan` = 5, `kategori_alat` = 7, `member` = 8, `log_perubahan_tarif` = 0) merepresentasikan **jumlah data asli dari `raw_data_rental_hiking.xlsx` tanpa menyisipkan data fiktif**, sehingga seluruh angka laporan (total transaksi `Selesai` Rp30.082.000, pendapatan `Tenda` Rp7.595.000, dan `Filter Air` Rp0) tetap 100% akurat terhadap dataset resmi.
