-- =============================================================================
-- TUGAS AKHIR PRAKTIKUM BASIS DATA (ITATS - PERIODE XI)
-- Studi Kasus 2: PuncakNusa Outdoor (db_rental_hiking)
-- File: 01_schema_db_rental_hiking.sql
-- Deskripsi: DDL awal 14 tabel 3NF (InnoDB, utf8mb4_unicode_ci).
-- Catatan:
--   1. DROP DATABASE sengaja dikomentari agar aman pada eksekusi awal.
--      Reset total dilakukan oleh scripts/run_build_all.ps1.
--   2. Kolom uang_jaminan dan INDEX idx_transaksi_tanggal dipisah ke
--      03_alter_views_index.sql sesuai skenario evolusi skema & EXPLAIN.
--   3. Semua kolom nominal/stok memakai INT bertanda agar pelanggaran CHECK
--      melempar ERROR 4025 di MariaDB 10.4.32.
-- =============================================================================

-- DROP DATABASE IF EXISTS db_rental_hiking;

CREATE DATABASE IF NOT EXISTS db_rental_hiking
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE db_rental_hiking;

SET NAMES utf8mb4;

-- -----------------------------------------------------------------------------
-- 1. kategori_induk
-- -----------------------------------------------------------------------------
CREATE TABLE kategori_induk (
    id_kategori_induk VARCHAR(10) NOT NULL,
    nama_kategori_induk VARCHAR(50) NOT NULL,
    PRIMARY KEY (id_kategori_induk),
    UNIQUE KEY uq_kategori_induk_nama (nama_kategori_induk)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 2. kategori_alat
-- -----------------------------------------------------------------------------
CREATE TABLE kategori_alat (
    id_kategori VARCHAR(10) NOT NULL,
    id_kategori_induk VARCHAR(10) NOT NULL,
    nama_kategori VARCHAR(60) NOT NULL,
    PRIMARY KEY (id_kategori),
    UNIQUE KEY uq_kategori_alat_nama (nama_kategori),
    CONSTRAINT fk_kategori_induk
        FOREIGN KEY (id_kategori_induk)
        REFERENCES kategori_induk (id_kategori_induk)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 3. alat
-- -----------------------------------------------------------------------------
CREATE TABLE alat (
    id_alat VARCHAR(10) NOT NULL,
    id_kategori VARCHAR(10) NOT NULL,
    nama_alat VARCHAR(100) NOT NULL,
    ukuran_kapasitas VARCHAR(40) NOT NULL,
    tarif_harian INT NOT NULL,
    stok INT NOT NULL DEFAULT 0,
    status_alat ENUM('Tersedia', 'Perawatan', 'Nonaktif') NOT NULL DEFAULT 'Tersedia',
    PRIMARY KEY (id_alat),
    UNIQUE KEY uq_alat_nama (nama_alat),
    CONSTRAINT chk_alat_tarif CHECK (tarif_harian > 0),
    CONSTRAINT chk_alat_stok CHECK (stok >= 0),
    CONSTRAINT fk_alat_kategori
        FOREIGN KEY (id_kategori)
        REFERENCES kategori_alat (id_kategori)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 4. kelengkapan_alat
-- -----------------------------------------------------------------------------
CREATE TABLE kelengkapan_alat (
    id_kelengkapan INT NOT NULL AUTO_INCREMENT,
    id_alat VARCHAR(10) NOT NULL,
    nama_komponen VARCHAR(80) NOT NULL,
    PRIMARY KEY (id_kelengkapan),
    UNIQUE KEY uq_kelengkapan_alat_komponen (id_alat, nama_komponen),
    CONSTRAINT fk_kelengkapan_alat
        FOREIGN KEY (id_alat)
        REFERENCES alat (id_alat)
        ON UPDATE CASCADE
        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 5. pelanggan
-- -----------------------------------------------------------------------------
CREATE TABLE pelanggan (
    id_pelanggan VARCHAR(10) NOT NULL,
    nama_pelanggan VARCHAR(100) NOT NULL,
    email VARCHAR(120) NULL,
    alamat_jalan VARCHAR(150) NOT NULL,
    kecamatan VARCHAR(60) NOT NULL,
    kota VARCHAR(60) NOT NULL,
    PRIMARY KEY (id_pelanggan),
    UNIQUE KEY uq_pelanggan_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 6. pelanggan_telepon
-- -----------------------------------------------------------------------------
CREATE TABLE pelanggan_telepon (
    id_telepon INT NOT NULL AUTO_INCREMENT,
    id_pelanggan VARCHAR(10) NOT NULL,
    no_hp VARCHAR(20) NOT NULL,
    PRIMARY KEY (id_telepon),
    UNIQUE KEY uq_pelanggan_telepon_no_hp (no_hp),
    CONSTRAINT fk_telepon_pelanggan
        FOREIGN KEY (id_pelanggan)
        REFERENCES pelanggan (id_pelanggan)
        ON UPDATE CASCADE
        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 7. member
-- -----------------------------------------------------------------------------
CREATE TABLE member (
    no_member VARCHAR(15) NOT NULL,
    id_pelanggan VARCHAR(10) NOT NULL,
    tanggal_daftar DATE NOT NULL,
    level_member ENUM('Silver', 'Gold', 'Platinum') NOT NULL,
    poin_member INT NOT NULL DEFAULT 0,
    PRIMARY KEY (no_member),
    UNIQUE KEY uq_member_pelanggan (id_pelanggan),
    CONSTRAINT chk_member_poin CHECK (poin_member >= 0),
    CONSTRAINT fk_member_pelanggan
        FOREIGN KEY (id_pelanggan)
        REFERENCES pelanggan (id_pelanggan)
        ON UPDATE CASCADE
        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 8. petugas
-- -----------------------------------------------------------------------------
CREATE TABLE petugas (
    id_petugas VARCHAR(10) NOT NULL,
    nama_petugas VARCHAR(100) NOT NULL,
    no_hp VARCHAR(20) NOT NULL,
    shift_petugas ENUM('Pagi', 'Sore') NOT NULL,
    PRIMARY KEY (id_petugas),
    UNIQUE KEY uq_petugas_no_hp (no_hp)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 9. layanan_tambahan
-- -----------------------------------------------------------------------------
CREATE TABLE layanan_tambahan (
    id_layanan VARCHAR(10) NOT NULL,
    nama_layanan VARCHAR(80) NOT NULL,
    biaya_layanan INT NOT NULL,
    PRIMARY KEY (id_layanan),
    UNIQUE KEY uq_layanan_nama (nama_layanan),
    CONSTRAINT chk_layanan_biaya CHECK (biaya_layanan > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 10. transaksi_sewa
-- Catatan: uang_jaminan dan idx_transaksi_tanggal ditambahkan di Phase 3.
-- -----------------------------------------------------------------------------
CREATE TABLE transaksi_sewa (
    id_sewa VARCHAR(15) NOT NULL,
    id_pelanggan VARCHAR(10) NOT NULL,
    tanggal_sewa DATE NOT NULL,
    tanggal_rencana_kembali DATE NOT NULL,
    tanggal_kembali_aktual DATE NULL,
    status_sewa ENUM('Dipinjam', 'Selesai', 'Dibatalkan') NOT NULL DEFAULT 'Dipinjam',
    tujuan_pendakian VARCHAR(100) NOT NULL,
    metode_bayar ENUM('Cash', 'QRIS', 'Transfer') NOT NULL,
    denda_keterlambatan INT NOT NULL DEFAULT 0,
    total_bayar INT NOT NULL DEFAULT 0,
    PRIMARY KEY (id_sewa),
    CONSTRAINT chk_sewa_rencana CHECK (tanggal_rencana_kembali > tanggal_sewa),
    CONSTRAINT chk_sewa_aktual CHECK (
        tanggal_kembali_aktual IS NULL OR tanggal_kembali_aktual >= tanggal_sewa
    ),
    CONSTRAINT chk_sewa_denda CHECK (denda_keterlambatan >= 0),
    CONSTRAINT chk_sewa_total CHECK (total_bayar >= 0),
    CONSTRAINT fk_sewa_pelanggan
        FOREIGN KEY (id_pelanggan)
        REFERENCES pelanggan (id_pelanggan)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 11. detail_sewa
-- -----------------------------------------------------------------------------
CREATE TABLE detail_sewa (
    id_sewa VARCHAR(15) NOT NULL,
    id_alat VARCHAR(10) NOT NULL,
    qty INT NOT NULL,
    tarif_saat_sewa INT NOT NULL,
    kondisi_kembali ENUM('Belum Kembali', 'Baik', 'Rusak Ringan', 'Rusak Berat') NOT NULL DEFAULT 'Belum Kembali',
    denda_kerusakan INT NOT NULL DEFAULT 0,
    PRIMARY KEY (id_sewa, id_alat),
    CONSTRAINT chk_detail_qty CHECK (qty > 0),
    CONSTRAINT chk_detail_tarif CHECK (tarif_saat_sewa > 0),
    CONSTRAINT chk_detail_denda CHECK (denda_kerusakan >= 0),
    CONSTRAINT fk_detail_sewa
        FOREIGN KEY (id_sewa)
        REFERENCES transaksi_sewa (id_sewa)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_detail_alat
        FOREIGN KEY (id_alat)
        REFERENCES alat (id_alat)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 12. transaksi_petugas
-- -----------------------------------------------------------------------------
CREATE TABLE transaksi_petugas (
    id_sewa VARCHAR(15) NOT NULL,
    id_petugas VARCHAR(10) NOT NULL,
    PRIMARY KEY (id_sewa, id_petugas),
    CONSTRAINT fk_trpetugas_sewa
        FOREIGN KEY (id_sewa)
        REFERENCES transaksi_sewa (id_sewa)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_trpetugas_petugas
        FOREIGN KEY (id_petugas)
        REFERENCES petugas (id_petugas)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 13. transaksi_layanan
-- -----------------------------------------------------------------------------
CREATE TABLE transaksi_layanan (
    id_sewa VARCHAR(15) NOT NULL,
    id_layanan VARCHAR(10) NOT NULL,
    biaya_saat_sewa INT NOT NULL,
    PRIMARY KEY (id_sewa, id_layanan),
    CONSTRAINT chk_trlayanan_biaya CHECK (biaya_saat_sewa >= 0),
    CONSTRAINT fk_trlayanan_sewa
        FOREIGN KEY (id_sewa)
        REFERENCES transaksi_sewa (id_sewa)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_trlayanan_layanan
        FOREIGN KEY (id_layanan)
        REFERENCES layanan_tambahan (id_layanan)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 14. log_perubahan_tarif
-- -----------------------------------------------------------------------------
CREATE TABLE log_perubahan_tarif (
    id_log INT NOT NULL AUTO_INCREMENT,
    id_alat VARCHAR(10) NOT NULL,
    tarif_lama INT NOT NULL,
    tarif_baru INT NOT NULL,
    waktu_perubahan DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    diubah_oleh VARCHAR(100) NOT NULL,
    PRIMARY KEY (id_log),
    CONSTRAINT chk_log_tarif_lama CHECK (tarif_lama > 0),
    CONSTRAINT chk_log_tarif_baru CHECK (tarif_baru > 0),
    CONSTRAINT fk_log_alat
        FOREIGN KEY (id_alat)
        REFERENCES alat (id_alat)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
