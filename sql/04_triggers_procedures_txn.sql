-- =============================================================================
-- TUGAS AKHIR PRAKTIKUM BASIS DATA (ITATS - PERIODE XI)
-- Studi Kasus 2: PuncakNusa Outdoor (db_rental_hiking)
-- File: 04_triggers_procedures_txn.sql
-- Deskripsi: 6 Trigger otomatisasi & audit + 3 Stored Procedure
--            (sp_upsert_alat, sp_sewa_multi_item, sp_kembalikan_transaksi).
-- Kompatibilitas: MariaDB 10.4.32 (tanpa JSON_TABLE, bebas ERROR 1442).
-- =============================================================================

USE db_rental_hiking;
SET NAMES utf8mb4;

-- Bersihkan rutin/trigger lama agar skrip idempoten saat dijalankan ulang
DROP TRIGGER IF EXISTS trg_detail_sewa_before_insert;
DROP TRIGGER IF EXISTS trg_detail_sewa_after_insert;
DROP TRIGGER IF EXISTS trg_detail_sewa_after_update;
DROP TRIGGER IF EXISTS trg_transaksi_before_update;
DROP TRIGGER IF EXISTS trg_transaksi_after_update;
DROP TRIGGER IF EXISTS trg_audit_tarif_alat;

DROP PROCEDURE IF EXISTS sp_upsert_alat;
DROP PROCEDURE IF EXISTS sp_sewa_multi_item;
DROP PROCEDURE IF EXISTS sp_kembalikan_transaksi;

DELIMITER $$

-- =============================================================================
-- TRIGGER 1: trg_detail_sewa_before_insert
-- Validasi transaksi aktif ('Dipinjam'), status alat 'Tersedia', dan stok cukup.
-- Jika tarif_saat_sewa NULL atau <= 0, isi otomatis dari alat.tarif_harian.
-- =============================================================================
CREATE TRIGGER trg_detail_sewa_before_insert
BEFORE INSERT ON detail_sewa
FOR EACH ROW
BEGIN
    DECLARE v_status_sewa VARCHAR(20);
    DECLARE v_status_alat VARCHAR(20);
    DECLARE v_stok INT;
    DECLARE v_tarif_harian INT;

    SELECT status_sewa
    INTO v_status_sewa
    FROM transaksi_sewa
    WHERE id_sewa = NEW.id_sewa;

    IF v_status_sewa IS NULL OR v_status_sewa <> 'Dipinjam' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Penyewaan ditolak: transaksi induk harus berstatus Dipinjam.';
    END IF;

    SELECT status_alat, stok, tarif_harian
    INTO v_status_alat, v_stok, v_tarif_harian
    FROM alat
    WHERE id_alat = NEW.id_alat;

    IF v_status_alat IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Penyewaan ditolak: kode alat tidak ditemukan.';
    END IF;

    IF v_status_alat <> 'Tersedia' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Penyewaan ditolak: status alat bukan Tersedia.';
    END IF;

    IF v_stok < NEW.qty THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Penyewaan ditolak: stok alat tidak mencukupi.';
    END IF;

    IF NEW.tarif_saat_sewa IS NULL OR NEW.tarif_saat_sewa <= 0 THEN
        SET NEW.tarif_saat_sewa = v_tarif_harian;
    END IF;
END$$

-- =============================================================================
-- TRIGGER 2: trg_detail_sewa_after_insert
-- Kurangi stok alat secara otomatis saat detail sewa masuk.
-- =============================================================================
CREATE TRIGGER trg_detail_sewa_after_insert
AFTER INSERT ON detail_sewa
FOR EACH ROW
BEGIN
    UPDATE alat
    SET stok = stok - NEW.qty
    WHERE id_alat = NEW.id_alat;
END$$

-- =============================================================================
-- TRIGGER 3: trg_detail_sewa_after_update
-- Jika denda_kerusakan diubah setelah transaksi Selesai, sesuaikan total_bayar
-- memakai selisih delta agar bebas ERROR 1442 dan tidak memicu double-restore stok.
-- =============================================================================
CREATE TRIGGER trg_detail_sewa_after_update
AFTER UPDATE ON detail_sewa
FOR EACH ROW
BEGIN
    DECLARE v_status_sewa VARCHAR(20);

    IF OLD.denda_kerusakan <> NEW.denda_kerusakan THEN
        SELECT status_sewa
        INTO v_status_sewa
        FROM transaksi_sewa
        WHERE id_sewa = NEW.id_sewa;

        IF v_status_sewa = 'Selesai' THEN
            UPDATE transaksi_sewa
            SET total_bayar = total_bayar + (NEW.denda_kerusakan - OLD.denda_kerusakan)
            WHERE id_sewa = NEW.id_sewa;
        END IF;
    END IF;
END$$

-- =============================================================================
-- TRIGGER 4: trg_transaksi_before_update
-- Hitung denda keterlambatan (Rp20.000/hari) dan total_bayar di BEFORE UPDATE
-- agar tidak memodifikasi tabel transaksi_sewa dari trigger AFTER (ERROR 1442).
-- =============================================================================
CREATE TRIGGER trg_transaksi_before_update
BEFORE UPDATE ON transaksi_sewa
FOR EACH ROW
BEGIN
    DECLARE v_lama_sewa INT DEFAULT 0;
    DECLARE v_hari_telat INT DEFAULT 0;
    DECLARE v_biaya_sewa INT DEFAULT 0;
    DECLARE v_denda_kerusakan INT DEFAULT 0;
    DECLARE v_biaya_layanan INT DEFAULT 0;

    -- Cegah perubahan status mundur dari Selesai/Dibatalkan ke Dipinjam
    IF OLD.status_sewa IN ('Selesai', 'Dibatalkan') AND NEW.status_sewa = 'Dipinjam' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transaksi yang sudah Selesai atau Dibatalkan tidak dapat dikembalikan ke Dipinjam.';
    END IF;

    IF NEW.status_sewa = 'Dibatalkan' THEN
        SET NEW.tanggal_kembali_aktual = NULL;
        SET NEW.denda_keterlambatan = 0;
        SET NEW.total_bayar = 0;

    ELSEIF (OLD.status_sewa = 'Dipinjam' AND NEW.status_sewa = 'Selesai')
        OR (OLD.status_sewa = 'Selesai'
            AND NEW.status_sewa = 'Selesai'
            AND NOT (OLD.tanggal_kembali_aktual <=> NEW.tanggal_kembali_aktual)) THEN

        IF NEW.tanggal_kembali_aktual IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Pengembalian ditolak: tanggal_kembali_aktual wajib diisi saat status Selesai.';
        END IF;

        SET v_lama_sewa = DATEDIFF(NEW.tanggal_rencana_kembali, NEW.tanggal_sewa);
        SET v_hari_telat = GREATEST(0, DATEDIFF(NEW.tanggal_kembali_aktual, NEW.tanggal_rencana_kembali));
        SET NEW.denda_keterlambatan = v_hari_telat * 20000;

        SELECT
            COALESCE(SUM(tarif_saat_sewa * qty * v_lama_sewa), 0),
            COALESCE(SUM(denda_kerusakan), 0)
        INTO v_biaya_sewa, v_denda_kerusakan
        FROM detail_sewa
        WHERE id_sewa = NEW.id_sewa;

        SELECT COALESCE(SUM(biaya_saat_sewa), 0)
        INTO v_biaya_layanan
        FROM transaksi_layanan
        WHERE id_sewa = NEW.id_sewa;

        SET NEW.total_bayar = v_biaya_sewa + v_biaya_layanan + v_denda_kerusakan + NEW.denda_keterlambatan;
    END IF;
END$$

-- =============================================================================
-- TRIGGER 5: trg_transaksi_after_update
-- Kembalikan stok alat HANYA saat transisi Dipinjam -> Selesai/Dibatalkan.
-- Guard ini mencegah stok bertambah dua kali jika transaksi Selesai di-update ulang.
-- =============================================================================
CREATE TRIGGER trg_transaksi_after_update
AFTER UPDATE ON transaksi_sewa
FOR EACH ROW
BEGIN
    IF OLD.status_sewa = 'Dipinjam' AND NEW.status_sewa IN ('Selesai', 'Dibatalkan') THEN
        UPDATE alat a
        INNER JOIN detail_sewa ds ON ds.id_alat = a.id_alat
        SET a.stok = a.stok + ds.qty
        WHERE ds.id_sewa = NEW.id_sewa;
    END IF;
END$$

-- =============================================================================
-- TRIGGER 6: trg_audit_tarif_alat
-- Catat setiap perubahan tarif_harian ke tabel log_perubahan_tarif.
-- =============================================================================
CREATE TRIGGER trg_audit_tarif_alat
AFTER UPDATE ON alat
FOR EACH ROW
BEGIN
    IF OLD.tarif_harian <> NEW.tarif_harian THEN
        INSERT INTO log_perubahan_tarif (
            id_alat,
            tarif_lama,
            tarif_baru,
            waktu_perubahan,
            diubah_oleh
        ) VALUES (
            NEW.id_alat,
            OLD.tarif_harian,
            NEW.tarif_harian,
            NOW(),
            USER()
        );
    END IF;
END$$

-- =============================================================================
-- PROCEDURE 1: sp_upsert_alat (Kebutuhan 5b)
-- Menambah stok jika alat sudah ada (PK id_alat atau UQ nama_alat),
-- atau memasukkan alat baru jika belum terdaftar.
-- =============================================================================
CREATE PROCEDURE sp_upsert_alat(
    IN p_id_alat VARCHAR(10),
    IN p_id_kategori VARCHAR(10),
    IN p_nama_alat VARCHAR(100),
    IN p_ukuran_kapasitas VARCHAR(40),
    IN p_tarif_harian INT,
    IN p_tambah_stok INT,
    IN p_status_alat VARCHAR(20)
)
BEGIN
    IF p_tambah_stok IS NULL OR p_tambah_stok <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Gagal upsert alat: p_tambah_stok harus lebih dari 0.';
    END IF;

    IF p_tarif_harian IS NULL OR p_tarif_harian <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Gagal upsert alat: p_tarif_harian harus lebih dari 0.';
    END IF;

    INSERT INTO alat (
        id_alat,
        id_kategori,
        nama_alat,
        ukuran_kapasitas,
        tarif_harian,
        stok,
        status_alat
    ) VALUES (
        p_id_alat,
        p_id_kategori,
        p_nama_alat,
        p_ukuran_kapasitas,
        p_tarif_harian,
        p_tambah_stok,
        p_status_alat
    )
    ON DUPLICATE KEY UPDATE
        stok = stok + VALUES(stok);
END$$

-- =============================================================================
-- PROCEDURE 2: sp_sewa_multi_item (Kebutuhan 7a)
-- Transaksi atomik penyewaan multi-item kompatibel MariaDB 10.4.32.
-- Catatan desain:
--   - Parsing JSON memakai loop WHILE + JSON_LENGTH/EXTRACT/UNQUOTE (tanpa JSON_TABLE).
--   - p_layanan_json boleh NULL, '', atau '[]' jika tanpa layanan tambahan.
--   - Penguncian baris alat memakai SELECT ... FOR UPDATE berurutan id_alat ASC
--     untuk mencegah deadlock (ER_LOCK_DEADLOCK / 1213). Jika tetap terjadi deadlock
--     pada beban tinggi, EXIT HANDLER melakukan ROLLBACK dan RESIGNAL agar aplikasi
--     dapat melakukan retry aman.
-- =============================================================================
CREATE PROCEDURE sp_sewa_multi_item(
    IN p_id_sewa VARCHAR(15),
    IN p_id_pelanggan VARCHAR(10),
    IN p_tanggal_sewa DATE,
    IN p_tanggal_rencana_kembali DATE,
    IN p_tujuan_pendakian VARCHAR(100),
    IN p_metode_bayar VARCHAR(20),
    IN p_uang_jaminan INT,
    IN p_id_petugas VARCHAR(10),
    IN p_items_json TEXT,
    IN p_layanan_json TEXT
)
BEGIN
    DECLARE v_idx INT DEFAULT 0;
    DECLARE v_len INT DEFAULT 0;
    DECLARE v_lama_sewa INT DEFAULT 0;
    DECLARE v_id_alat VARCHAR(10);
    DECLARE v_qty INT;
    DECLARE v_stok INT;
    DECLARE v_status_alat VARCHAR(20);
    DECLARE v_tarif INT;
    DECLARE v_id_layanan VARCHAR(10);
    DECLARE v_biaya_layanan INT;
    DECLARE v_total_sewa INT DEFAULT 0;
    DECLARE v_total_layanan INT DEFAULT 0;
    DECLARE v_done INT DEFAULT 0;

    DECLARE cur_items CURSOR FOR
        SELECT id_alat, qty
        FROM tmp_sewa_items
        ORDER BY id_alat ASC;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validasi input dasar sebelum transaksi dimulai
    IF p_items_json IS NULL OR TRIM(p_items_json) = '' OR NOT JSON_VALID(p_items_json) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Gagal transaksi: p_items_json wajib berupa JSON array valid.';
    END IF;

    SET v_len = JSON_LENGTH(p_items_json);
    IF v_len IS NULL OR v_len = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Gagal transaksi: daftar alat yang disewa tidak boleh kosong.';
    END IF;

    SET v_lama_sewa = DATEDIFF(p_tanggal_rencana_kembali, p_tanggal_sewa);
    IF v_lama_sewa IS NULL OR v_lama_sewa <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Gagal transaksi: tanggal_rencana_kembali harus setelah tanggal_sewa.';
    END IF;

    -- Siapkan tabel sementara di luar transaksi agar bebas efek DDL implisit
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_sewa_items (
        id_alat VARCHAR(10) NOT NULL PRIMARY KEY,
        qty INT NOT NULL
    ) ENGINE=MEMORY;
    DELETE FROM tmp_sewa_items;

    -- Parse p_items_json tanpa JSON_TABLE lalu kumpulkan agar bisa diurutkan id_alat ASC
    SET v_idx = 0;
    WHILE v_idx < v_len DO
        SET v_id_alat = JSON_UNQUOTE(JSON_EXTRACT(p_items_json, CONCAT('$[', v_idx, '].id_alat')));
        SET v_qty = CAST(JSON_UNQUOTE(JSON_EXTRACT(p_items_json, CONCAT('$[', v_idx, '].qty'))) AS SIGNED);

        IF v_id_alat IS NULL OR v_id_alat = '' OR v_id_alat = 'null' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Gagal transaksi: id_alat pada p_items_json tidak valid.';
        END IF;

        IF v_qty IS NULL OR v_qty <= 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Gagal transaksi: qty pada p_items_json harus lebih dari 0.';
        END IF;

        INSERT INTO tmp_sewa_items (id_alat, qty)
        VALUES (v_id_alat, v_qty)
        ON DUPLICATE KEY UPDATE qty = qty + VALUES(qty);

        SET v_idx = v_idx + 1;
    END WHILE;

    START TRANSACTION;

    -- 1. Insert header transaksi_sewa (status awal Dipinjam)
    INSERT INTO transaksi_sewa (
        id_sewa,
        id_pelanggan,
        tanggal_sewa,
        tanggal_rencana_kembali,
        tanggal_kembali_aktual,
        status_sewa,
        tujuan_pendakian,
        metode_bayar,
        uang_jaminan,
        denda_keterlambatan,
        total_bayar
    ) VALUES (
        p_id_sewa,
        p_id_pelanggan,
        p_tanggal_sewa,
        p_tanggal_rencana_kembali,
        NULL,
        'Dipinjam',
        p_tujuan_pendakian,
        p_metode_bayar,
        COALESCE(p_uang_jaminan, 0),
        0,
        0
    );

    -- 2. Insert petugas penanggung jawab transaksi
    INSERT INTO transaksi_petugas (id_sewa, id_petugas)
    VALUES (p_id_sewa, p_id_petugas);

    -- 3. Kunci baris alat berurutan id_alat ASC (FOR UPDATE) lalu insert detail_sewa
    SET v_done = 0;
    OPEN cur_items;
    read_loop: LOOP
        FETCH cur_items INTO v_id_alat, v_qty;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        SET v_stok = NULL;
        SET v_status_alat = NULL;
        SET v_tarif = NULL;

        SELECT stok, status_alat, tarif_harian
        INTO v_stok, v_status_alat, v_tarif
        FROM alat
        WHERE id_alat = v_id_alat
        FOR UPDATE;

        -- Reset v_done jika SELECT INTO tidak menemukan baris (NOT FOUND handler)
        IF v_tarif IS NULL THEN
            SET v_done = 0;
            CLOSE cur_items;
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Penyewaan dibatalkan: alat tidak ditemukan.';
        END IF;

        IF v_status_alat <> 'Tersedia' THEN
            CLOSE cur_items;
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Penyewaan dibatalkan: status alat bukan Tersedia.';
        END IF;

        IF v_stok < v_qty THEN
            CLOSE cur_items;
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Penyewaan dibatalkan: stok alat tidak mencukupi.';
        END IF;

        INSERT INTO detail_sewa (
            id_sewa,
            id_alat,
            qty,
            tarif_saat_sewa,
            kondisi_kembali,
            denda_kerusakan
        ) VALUES (
            p_id_sewa,
            v_id_alat,
            v_qty,
            v_tarif,
            'Belum Kembali',
            0
        );

        SET v_total_sewa = v_total_sewa + (v_tarif * v_qty * v_lama_sewa);
    END LOOP;
    CLOSE cur_items;

    -- 4. Parse dan insert p_layanan_json (opsional)
    IF p_layanan_json IS NOT NULL
       AND TRIM(p_layanan_json) <> ''
       AND TRIM(p_layanan_json) <> '[]' THEN

        IF NOT JSON_VALID(p_layanan_json) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Gagal transaksi: p_layanan_json bukan JSON valid.';
        END IF;

        SET v_len = JSON_LENGTH(p_layanan_json);
        SET v_idx = 0;
        WHILE v_idx < v_len DO
            SET v_id_layanan = JSON_UNQUOTE(JSON_EXTRACT(p_layanan_json, CONCAT('$[', v_idx, ']')));
            SET v_biaya_layanan = NULL;

            SELECT biaya_layanan
            INTO v_biaya_layanan
            FROM layanan_tambahan
            WHERE id_layanan = v_id_layanan;

            IF v_biaya_layanan IS NULL THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Penyewaan dibatalkan: kode layanan tambahan tidak ditemukan.';
            END IF;

            INSERT INTO transaksi_layanan (id_sewa, id_layanan, biaya_saat_sewa)
            VALUES (p_id_sewa, v_id_layanan, v_biaya_layanan);

            SET v_total_layanan = v_total_layanan + v_biaya_layanan;
            SET v_idx = v_idx + 1;
        END WHILE;
    END IF;

    -- 5. Update total_bayar awal pada transaksi_sewa
    UPDATE transaksi_sewa
    SET total_bayar = v_total_sewa + v_total_layanan
    WHERE id_sewa = p_id_sewa;

    COMMIT;
    DELETE FROM tmp_sewa_items;
END$$

-- =============================================================================
-- PROCEDURE 3: sp_kembalikan_transaksi (Helper Aman Pengembalian)
-- Memperbarui kondisi_kembali & denda_kerusakan di detail_sewa terlebih dulu,
-- lalu menutup transaksi_sewa ke 'Selesai' secara atomik.
-- Format p_kondisi_json (opsional):
--   NULL / '[]' -> semua item otomatis 'Baik' dan denda_kerusakan = 0
--   '[{"id_alat":"ALT005","kondisi_kembali":"Rusak Ringan","denda_kerusakan":25000}]'
-- =============================================================================
CREATE PROCEDURE sp_kembalikan_transaksi(
    IN p_id_sewa VARCHAR(15),
    IN p_tanggal_kembali_aktual DATE,
    IN p_kondisi_json TEXT
)
BEGIN
    DECLARE v_status_sewa VARCHAR(20);
    DECLARE v_idx INT DEFAULT 0;
    DECLARE v_len INT DEFAULT 0;
    DECLARE v_id_alat VARCHAR(10);
    DECLARE v_kondisi VARCHAR(30);
    DECLARE v_denda INT;
    DECLARE v_exists INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_tanggal_kembali_aktual IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pengembalian gagal: tanggal_kembali_aktual wajib diisi.';
    END IF;

    START TRANSACTION;

    SELECT status_sewa
    INTO v_status_sewa
    FROM transaksi_sewa
    WHERE id_sewa = p_id_sewa
    FOR UPDATE;

    IF v_status_sewa IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pengembalian gagal: id_sewa tidak ditemukan.';
    END IF;

    IF v_status_sewa <> 'Dipinjam' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pengembalian gagal: hanya transaksi Dipinjam yang dapat dikembalikan.';
    END IF;

    -- Default semua item pada transaksi menjadi Baik (denda 0) terlebih dulu
    UPDATE detail_sewa
    SET kondisi_kembali = 'Baik',
        denda_kerusakan = 0
    WHERE id_sewa = p_id_sewa;

    -- Terapkan rincian kondisi/denda khusus jika p_kondisi_json diberikan
    IF p_kondisi_json IS NOT NULL
       AND TRIM(p_kondisi_json) <> ''
       AND TRIM(p_kondisi_json) <> '[]' THEN

        IF NOT JSON_VALID(p_kondisi_json) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Pengembalian gagal: p_kondisi_json bukan JSON valid.';
        END IF;

        SET v_len = JSON_LENGTH(p_kondisi_json);
        SET v_idx = 0;
        WHILE v_idx < v_len DO
            SET v_id_alat = JSON_UNQUOTE(JSON_EXTRACT(p_kondisi_json, CONCAT('$[', v_idx, '].id_alat')));
            SET v_kondisi = JSON_UNQUOTE(JSON_EXTRACT(p_kondisi_json, CONCAT('$[', v_idx, '].kondisi_kembali')));
            SET v_denda = COALESCE(
                CAST(JSON_UNQUOTE(JSON_EXTRACT(p_kondisi_json, CONCAT('$[', v_idx, '].denda_kerusakan'))) AS SIGNED),
                0
            );

            SELECT COUNT(*)
            INTO v_exists
            FROM detail_sewa
            WHERE id_sewa = p_id_sewa AND id_alat = v_id_alat;

            IF v_exists = 0 THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Pengembalian gagal: alat pada p_kondisi_json tidak ada di transaksi ini.';
            END IF;

            UPDATE detail_sewa
            SET kondisi_kembali = v_kondisi,
                denda_kerusakan = v_denda
            WHERE id_sewa = p_id_sewa AND id_alat = v_id_alat;

            SET v_idx = v_idx + 1;
        END WHILE;
    END IF;

    -- Tutup transaksi (trigger BEFORE UPDATE hitung denda & total, AFTER UPDATE kembalikan stok)
    UPDATE transaksi_sewa
    SET status_sewa = 'Selesai',
        tanggal_kembali_aktual = p_tanggal_kembali_aktual
    WHERE id_sewa = p_id_sewa;

    COMMIT;
END$$

DELIMITER ;
