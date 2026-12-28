-- MariaDB dump 10.19  Distrib 10.4.32-MariaDB, for Win64 (AMD64)
--
-- Host: localhost    Database: db_rental_hiking
-- ------------------------------------------------------
-- Server version	10.4.32-MariaDB

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `db_rental_hiking`
--

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `db_rental_hiking` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci */;

USE `db_rental_hiking`;

--
-- Table structure for table `alat`
--

DROP TABLE IF EXISTS `alat`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `alat` (
  `id_alat` varchar(10) NOT NULL,
  `id_kategori` varchar(10) NOT NULL,
  `nama_alat` varchar(100) NOT NULL,
  `ukuran_kapasitas` varchar(40) NOT NULL,
  `tarif_harian` int(11) NOT NULL,
  `stok` int(11) NOT NULL DEFAULT 0,
  `status_alat` enum('Tersedia','Perawatan','Nonaktif') NOT NULL DEFAULT 'Tersedia',
  PRIMARY KEY (`id_alat`),
  UNIQUE KEY `uq_alat_nama` (`nama_alat`),
  KEY `fk_alat_kategori` (`id_kategori`),
  CONSTRAINT `fk_alat_kategori` FOREIGN KEY (`id_kategori`) REFERENCES `kategori_alat` (`id_kategori`) ON UPDATE CASCADE,
  CONSTRAINT `chk_alat_tarif` CHECK (`tarif_harian` > 0),
  CONSTRAINT `chk_alat_stok` CHECK (`stok` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `alat`
--

LOCK TABLES `alat` WRITE;
/*!40000 ALTER TABLE `alat` DISABLE KEYS */;
INSERT INTO `alat` VALUES ('ALT001','KAT02','Carrier Consina 50L','50L',35000,5,'Tersedia'),('ALT002','KAT02','Carrier Osprey 65L','65L',55000,2,'Tersedia'),('ALT003','KAT07','Crampon 10 Point','All Size',30000,3,'Nonaktif'),('ALT004','KAT02','Daypack Summit 25L','25L',20000,7,'Tersedia'),('ALT005','KAT07','GPS Garmin eTrex','All Size',75000,0,'Tersedia'),('ALT006','KAT04','Gaiter Anti Pacet','M',10000,0,'Perawatan'),('ALT007','KAT05','Hammock Single Ripstop','All Size',15000,4,'Tersedia'),('ALT008','KAT07','Headlamp Petzl 400lm','All Size',15000,8,'Tersedia'),('ALT009','KAT04','Jaket Gore-Tex Windproof','L',45000,3,'Tersedia'),('ALT010','KAT01','Jerigen Air Lipat 10L','10L',8000,2,'Tersedia'),('ALT011','KAT01','Kompor Portable Windproof','All Size',15000,10,'Tersedia'),('ALT012','KAT05','Matras Angin Naturehike','All Size',20000,6,'Tersedia'),('ALT013','KAT01','Nesting Cooking Set DS-300','3 Orang',20000,5,'Tersedia'),('ALT014','KAT04','Sepatu Hiking Mid Waterproof','42',40000,4,'Tersedia'),('ALT015','KAT05','Sleeping Bag Down -5C','L',35000,3,'Tersedia'),('ALT016','KAT05','Sleeping Bag Polar','All Size',10000,12,'Tersedia'),('ALT017','KAT06','Tenda Consina Magnum 4','4 Orang',65000,2,'Tersedia'),('ALT018','KAT06','Tenda Dome Eiger 2P','2 Orang',45000,4,'Tersedia'),('ALT019','KAT06','Tenda Keluarga Great Outdoor 6','6 Orang',110000,1,'Tersedia'),('ALT020','KAT06','Tenda Ultralight Solo','1 Orang',55000,1,'Tersedia'),('ALT021','KAT07','Trekking Pole Carbon','All Size',15000,9,'Tersedia');
/*!40000 ALTER TABLE `alat` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_audit_tarif_alat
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `detail_sewa`
--

DROP TABLE IF EXISTS `detail_sewa`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `detail_sewa` (
  `id_sewa` varchar(15) NOT NULL,
  `id_alat` varchar(10) NOT NULL,
  `qty` int(11) NOT NULL,
  `tarif_saat_sewa` int(11) NOT NULL,
  `kondisi_kembali` enum('Belum Kembali','Baik','Rusak Ringan','Rusak Berat') NOT NULL DEFAULT 'Belum Kembali',
  `denda_kerusakan` int(11) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id_sewa`,`id_alat`),
  KEY `fk_detail_alat` (`id_alat`),
  CONSTRAINT `fk_detail_alat` FOREIGN KEY (`id_alat`) REFERENCES `alat` (`id_alat`) ON UPDATE CASCADE,
  CONSTRAINT `fk_detail_sewa` FOREIGN KEY (`id_sewa`) REFERENCES `transaksi_sewa` (`id_sewa`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `chk_detail_qty` CHECK (`qty` > 0),
  CONSTRAINT `chk_detail_tarif` CHECK (`tarif_saat_sewa` > 0),
  CONSTRAINT `chk_detail_denda` CHECK (`denda_kerusakan` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `detail_sewa`
--

LOCK TABLES `detail_sewa` WRITE;
/*!40000 ALTER TABLE `detail_sewa` DISABLE KEYS */;
INSERT INTO `detail_sewa` VALUES ('SW-001','ALT017',1,65000,'Baik',0),('SW-001','ALT018',1,40000,'Baik',0),('SW-001','ALT020',2,55000,'Baik',0),('SW-002','ALT012',1,20000,'Baik',0),('SW-002','ALT015',1,30000,'Baik',0),('SW-002','ALT016',1,10000,'Baik',0),('SW-003','ALT001',3,35000,'Baik',0),('SW-003','ALT002',1,50000,'Baik',0),('SW-003','ALT004',2,20000,'Baik',0),('SW-004','ALT005',1,75000,'Rusak Ringan',25000),('SW-004','ALT008',1,15000,'Baik',0),('SW-004','ALT021',2,15000,'Baik',0),('SW-005','ALT006',3,10000,'Rusak Ringan',25000),('SW-005','ALT009',1,45000,'Baik',0),('SW-005','ALT014',1,40000,'Baik',0),('SW-006','ALT010',2,8000,'Baik',0),('SW-006','ALT011',1,15000,'Baik',0),('SW-006','ALT013',1,20000,'Baik',0),('SW-007','ALT005',3,75000,'Baik',0),('SW-007','ALT008',1,15000,'Baik',0),('SW-007','ALT020',2,55000,'Rusak Ringan',25000),('SW-008','ALT009',2,45000,'Rusak Ringan',25000),('SW-009','ALT013',1,20000,'Baik',0),('SW-009','ALT018',2,40000,'Baik',0),('SW-010','ALT008',1,15000,'Baik',0),('SW-010','ALT018',1,40000,'Baik',0),('SW-011','ALT009',1,45000,'Rusak Berat',100000),('SW-011','ALT014',2,40000,'Baik',0),('SW-012','ALT001',2,35000,'Baik',0),('SW-012','ALT002',1,50000,'Baik',0),('SW-012','ALT004',2,20000,'Baik',0),('SW-013','ALT005',1,75000,'Belum Kembali',0),('SW-013','ALT012',1,20000,'Belum Kembali',0),('SW-014','ALT017',2,65000,'Baik',0),('SW-014','ALT021',1,15000,'Rusak Ringan',25000),('SW-015','ALT005',2,75000,'Baik',0),('SW-015','ALT021',2,15000,'Rusak Berat',100000),('SW-016','ALT005',1,75000,'Baik',0),('SW-016','ALT010',1,8000,'Baik',0),('SW-016','ALT012',2,20000,'Rusak Berat',100000),('SW-017','ALT013',2,20000,'Baik',0),('SW-018','ALT010',2,8000,'Baik',0),('SW-019','ALT011',2,15000,'Baik',0),('SW-019','ALT016',3,10000,'Rusak Ringan',25000),('SW-019','ALT020',2,55000,'Baik',0),('SW-020','ALT004',3,20000,'Baik',0),('SW-020','ALT008',1,15000,'Baik',0),('SW-020','ALT012',2,20000,'Baik',0),('SW-021','ALT004',1,20000,'Baik',0),('SW-021','ALT012',1,20000,'Baik',0),('SW-022','ALT012',1,20000,'Baik',0),('SW-022','ALT016',1,10000,'Baik',0),('SW-023','ALT001',1,35000,'Rusak Ringan',25000),('SW-023','ALT004',3,20000,'Baik',0),('SW-023','ALT017',1,65000,'Rusak Ringan',25000),('SW-024','ALT006',2,10000,'Rusak Berat',100000),('SW-024','ALT015',1,30000,'Rusak Berat',100000),('SW-025','ALT008',1,15000,'Baik',0),('SW-025','ALT010',3,8000,'Rusak Ringan',25000),('SW-026','ALT009',1,45000,'Baik',0),('SW-026','ALT010',1,8000,'Baik',0),('SW-027','ALT004',1,20000,'Baik',0),('SW-027','ALT011',1,15000,'Baik',0),('SW-028','ALT002',1,50000,'Rusak Ringan',25000),('SW-028','ALT012',2,20000,'Baik',0),('SW-029','ALT020',1,55000,'Baik',0),('SW-030','ALT014',1,40000,'Baik',0),('SW-030','ALT018',1,40000,'Rusak Berat',100000),('SW-031','ALT010',2,8000,'Belum Kembali',0),('SW-032','ALT002',2,50000,'Baik',0),('SW-032','ALT012',1,20000,'Baik',0),('SW-032','ALT013',1,20000,'Baik',0),('SW-033','ALT017',3,65000,'Baik',0),('SW-033','ALT018',1,40000,'Rusak Berat',100000),('SW-034','ALT008',2,15000,'Baik',0),('SW-034','ALT009',1,45000,'Rusak Ringan',25000),('SW-034','ALT011',1,15000,'Rusak Berat',100000),('SW-035','ALT021',1,15000,'Rusak Berat',100000),('SW-036','ALT016',1,10000,'Rusak Berat',100000),('SW-037','ALT006',1,10000,'Baik',0),('SW-037','ALT017',1,65000,'Baik',0),('SW-038','ALT004',2,20000,'Baik',0),('SW-038','ALT018',3,40000,'Baik',0),('SW-038','ALT021',1,15000,'Baik',0),('SW-039','ALT004',1,20000,'Baik',0),('SW-039','ALT009',1,45000,'Baik',0),('SW-039','ALT010',1,8000,'Baik',0),('SW-040','ALT009',1,45000,'Baik',0),('SW-040','ALT014',1,40000,'Baik',0),('SW-041','ALT011',3,15000,'Baik',0),('SW-041','ALT017',1,65000,'Baik',0),('SW-042','ALT002',2,50000,'Rusak Ringan',25000),('SW-042','ALT012',1,20000,'Baik',0),('SW-043','ALT002',2,50000,'Baik',0),('SW-043','ALT008',1,15000,'Baik',0),('SW-043','ALT011',2,15000,'Baik',0),('SW-044','ALT018',2,40000,'Baik',0),('SW-044','ALT020',3,55000,'Baik',0),('SW-044','ALT021',2,15000,'Rusak Ringan',25000),('SW-045','ALT009',1,45000,'Baik',0),('SW-046','ALT010',3,8000,'Baik',0),('SW-046','ALT015',1,30000,'Baik',0),('SW-047','ALT014',2,40000,'Baik',0),('SW-048','ALT012',2,20000,'Rusak Ringan',25000),('SW-048','ALT018',1,40000,'Baik',0),('SW-048','ALT020',2,55000,'Baik',0),('SW-049','ALT001',1,35000,'Rusak Ringan',25000),('SW-049','ALT017',1,65000,'Baik',0),('SW-050','ALT002',1,50000,'Rusak Ringan',25000),('SW-050','ALT012',2,20000,'Baik',0),('SW-050','ALT017',1,65000,'Baik',0),('SW-051','ALT005',1,75000,'Baik',0),('SW-051','ALT008',1,15000,'Baik',0),('SW-051','ALT015',1,30000,'Baik',0),('SW-052','ALT004',1,20000,'Belum Kembali',0),('SW-052','ALT006',2,10000,'Belum Kembali',0),('SW-052','ALT016',1,10000,'Belum Kembali',0),('SW-053','ALT008',1,15000,'Baik',0),('SW-054','ALT009',2,45000,'Baik',0),('SW-054','ALT012',1,20000,'Rusak Berat',100000),('SW-054','ALT018',1,40000,'Rusak Ringan',25000),('SW-055','ALT002',1,50000,'Baik',0),('SW-055','ALT005',1,75000,'Baik',0),('SW-055','ALT014',1,40000,'Baik',0),('SW-056','ALT016',1,10000,'Baik',0),('SW-056','ALT020',1,55000,'Baik',0),('SW-057','ALT002',1,50000,'Baik',0),('SW-057','ALT006',2,10000,'Baik',0),('SW-057','ALT011',1,15000,'Baik',0),('SW-058','ALT009',1,45000,'Baik',0),('SW-058','ALT010',1,8000,'Baik',0),('SW-058','ALT011',1,15000,'Baik',0),('SW-059','ALT006',1,10000,'Baik',0),('SW-059','ALT009',2,45000,'Baik',0),('SW-059','ALT010',1,8000,'Baik',0),('SW-060','ALT002',2,50000,'Baik',0),('SW-060','ALT006',2,10000,'Baik',0),('SW-060','ALT012',3,20000,'Baik',0),('SW-061','ALT002',1,50000,'Baik',0),('SW-061','ALT009',1,45000,'Baik',0),('SW-061','ALT016',1,10000,'Baik',0),('SW-062','ALT021',1,15000,'Baik',0),('SW-063','ALT010',1,8000,'Baik',0),('SW-063','ALT017',1,65000,'Baik',0),('SW-064','ALT001',1,35000,'Baik',0),('SW-064','ALT002',1,55000,'Baik',0),('SW-065','ALT004',1,20000,'Baik',0),('SW-065','ALT013',2,20000,'Baik',0),('SW-065','ALT016',1,10000,'Baik',0),('SW-066','ALT004',1,20000,'Baik',0),('SW-066','ALT005',1,75000,'Rusak Berat',100000),('SW-066','ALT009',1,45000,'Baik',0),('SW-067','ALT005',1,75000,'Rusak Ringan',25000),('SW-067','ALT018',1,45000,'Baik',0),('SW-068','ALT006',1,10000,'Belum Kembali',0),('SW-068','ALT021',1,15000,'Belum Kembali',0),('SW-069','ALT011',1,15000,'Baik',0),('SW-069','ALT018',2,45000,'Baik',0),('SW-070','ALT014',3,40000,'Baik',0),('SW-070','ALT017',1,65000,'Baik',0),('SW-070','ALT020',3,55000,'Baik',0),('SW-071','ALT002',2,55000,'Baik',0),('SW-071','ALT005',1,75000,'Baik',0),('SW-071','ALT008',1,15000,'Baik',0),('SW-072','ALT001',3,35000,'Baik',0),('SW-072','ALT016',1,10000,'Baik',0),('SW-073','ALT002',2,55000,'Baik',0),('SW-074','ALT015',2,35000,'Rusak Ringan',25000),('SW-075','ALT011',1,15000,'Baik',0),('SW-075','ALT015',1,35000,'Baik',0),('SW-076','ALT004',2,20000,'Baik',0),('SW-076','ALT005',1,75000,'Baik',0),('SW-076','ALT008',2,15000,'Rusak Ringan',25000),('SW-077','ALT021',1,15000,'Baik',0),('SW-078','ALT008',1,15000,'Baik',0),('SW-079','ALT002',1,55000,'Baik',0),('SW-079','ALT004',2,20000,'Baik',0),('SW-080','ALT005',1,75000,'Belum Kembali',0),('SW-080','ALT017',2,65000,'Belum Kembali',0),('SW-081','ALT011',2,15000,'Rusak Ringan',25000),('SW-081','ALT016',2,10000,'Baik',0),('SW-081','ALT017',2,65000,'Baik',0),('SW-082','ALT006',2,10000,'Belum Kembali',0),('SW-083','ALT006',2,10000,'Belum Kembali',0),('SW-084','ALT017',2,65000,'Belum Kembali',0),('SW-084','ALT020',2,55000,'Belum Kembali',0),('SW-085','ALT001',1,35000,'Belum Kembali',0),('SW-085','ALT010',3,8000,'Belum Kembali',0),('SW-086','ALT002',1,55000,'Belum Kembali',0),('SW-086','ALT006',1,10000,'Belum Kembali',0),('SW-086','ALT021',1,15000,'Belum Kembali',0),('SW-087','ALT001',2,35000,'Belum Kembali',0),('SW-087','ALT011',1,15000,'Belum Kembali',0),('SW-087','ALT020',1,55000,'Belum Kembali',0),('SW-088','ALT008',2,15000,'Belum Kembali',0),('SW-088','ALT018',1,45000,'Belum Kembali',0),('SW-088','ALT020',1,55000,'Belum Kembali',0),('SW-089','ALT013',1,20000,'Belum Kembali',0),('SW-090','ALT001',2,35000,'Belum Kembali',0),('SW-090','ALT002',1,55000,'Belum Kembali',0),('SW-090','ALT021',1,15000,'Belum Kembali',0);
/*!40000 ALTER TABLE `detail_sewa` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_detail_sewa_before_insert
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_detail_sewa_after_insert
AFTER INSERT ON detail_sewa
FOR EACH ROW
BEGIN
    UPDATE alat
    SET stok = stok - NEW.qty
    WHERE id_alat = NEW.id_alat;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_detail_sewa_after_update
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `kategori_alat`
--

DROP TABLE IF EXISTS `kategori_alat`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `kategori_alat` (
  `id_kategori` varchar(10) NOT NULL,
  `id_kategori_induk` varchar(10) NOT NULL,
  `nama_kategori` varchar(60) NOT NULL,
  PRIMARY KEY (`id_kategori`),
  UNIQUE KEY `uq_kategori_alat_nama` (`nama_kategori`),
  KEY `fk_kategori_induk` (`id_kategori_induk`),
  CONSTRAINT `fk_kategori_induk` FOREIGN KEY (`id_kategori_induk`) REFERENCES `kategori_induk` (`id_kategori_induk`) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `kategori_alat`
--

LOCK TABLES `kategori_alat` WRITE;
/*!40000 ALTER TABLE `kategori_alat` DISABLE KEYS */;
INSERT INTO `kategori_alat` VALUES ('KAT01','KI02','Alat Masak'),('KAT02','KI03','Carrier'),('KAT03','KI02','Filter Air'),('KAT04','KI03','Pakaian Gunung'),('KAT05','KI01','Perlengkapan Tidur'),('KAT06','KI01','Tenda'),('KAT07','KI03','Trekking & Penerangan');
/*!40000 ALTER TABLE `kategori_alat` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `kategori_induk`
--

DROP TABLE IF EXISTS `kategori_induk`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `kategori_induk` (
  `id_kategori_induk` varchar(10) NOT NULL,
  `nama_kategori_induk` varchar(50) NOT NULL,
  PRIMARY KEY (`id_kategori_induk`),
  UNIQUE KEY `uq_kategori_induk_nama` (`nama_kategori_induk`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `kategori_induk`
--

LOCK TABLES `kategori_induk` WRITE;
/*!40000 ALTER TABLE `kategori_induk` DISABLE KEYS */;
INSERT INTO `kategori_induk` VALUES ('KI01','Camping'),('KI02','Dapur Outdoor'),('KI03','Pendakian');
/*!40000 ALTER TABLE `kategori_induk` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `kelengkapan_alat`
--

DROP TABLE IF EXISTS `kelengkapan_alat`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `kelengkapan_alat` (
  `id_kelengkapan` int(11) NOT NULL AUTO_INCREMENT,
  `id_alat` varchar(10) NOT NULL,
  `nama_komponen` varchar(80) NOT NULL,
  PRIMARY KEY (`id_kelengkapan`),
  UNIQUE KEY `uq_kelengkapan_alat_komponen` (`id_alat`,`nama_komponen`),
  CONSTRAINT `fk_kelengkapan_alat` FOREIGN KEY (`id_alat`) REFERENCES `alat` (`id_alat`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=59 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `kelengkapan_alat`
--

LOCK TABLES `kelengkapan_alat` WRITE;
/*!40000 ALTER TABLE `kelengkapan_alat` DISABLE KEYS */;
INSERT INTO `kelengkapan_alat` VALUES (1,'ALT001','Carrier'),(2,'ALT001','Rain Cover'),(3,'ALT002','Carrier'),(4,'ALT002','Hip Belt'),(5,'ALT002','Rain Cover'),(6,'ALT003','Pouch'),(7,'ALT003','Sepasang Crampon'),(8,'ALT004','Daypack'),(9,'ALT004','Rain Cover'),(10,'ALT005','Kabel Data'),(11,'ALT005','Lanyard'),(12,'ALT005','Unit GPS'),(13,'ALT006','Sepasang Gaiter'),(14,'ALT006','Strap'),(15,'ALT007','Hammock'),(16,'ALT007','Karabiner'),(17,'ALT007','Webbing'),(18,'ALT008','Baterai Cadangan'),(19,'ALT008','Headlamp'),(20,'ALT008','Pouch'),(21,'ALT009','Hoodie Lepas'),(22,'ALT009','Jaket Shell'),(23,'ALT010','Jerigen'),(24,'ALT010','Selang Kran'),(25,'ALT011','Box'),(26,'ALT011','Kompor'),(27,'ALT011','Pemantik'),(28,'ALT012','Matras Angin'),(29,'ALT012','Pompa Tangan'),(30,'ALT012','Repair Kit'),(31,'ALT013','Panci'),(32,'ALT013','Pouch'),(33,'ALT013','Teko'),(34,'ALT013','Wajan'),(35,'ALT014','Sepasang Sepatu'),(36,'ALT014','Tali Cadangan'),(37,'ALT015','Compression Sack'),(38,'ALT015','Inner Liner'),(39,'ALT015','Sleeping Bag Bulu Angsa'),(40,'ALT016','Sleeping Bag'),(41,'ALT016','Stuff Sack'),(42,'ALT017','Flysheet'),(43,'ALT017','Footprint'),(44,'ALT017','Frame Alloy'),(45,'ALT017','Pasak Set'),(46,'ALT018','Flysheet'),(47,'ALT018','Frame Fiber'),(48,'ALT018','Pasak Set'),(49,'ALT019','Flysheet'),(50,'ALT019','Frame Alloy'),(51,'ALT019','Lampu Tenda'),(52,'ALT019','Pasak Set'),(53,'ALT020','Flysheet'),(54,'ALT020','Pasak Set'),(55,'ALT020','Trekking Pole Adapter'),(56,'ALT021','Sepasang Pole'),(57,'ALT021','Snow Basket'),(58,'ALT021','Tip Karet');
/*!40000 ALTER TABLE `kelengkapan_alat` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `layanan_tambahan`
--

DROP TABLE IF EXISTS `layanan_tambahan`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `layanan_tambahan` (
  `id_layanan` varchar(10) NOT NULL,
  `nama_layanan` varchar(80) NOT NULL,
  `biaya_layanan` int(11) NOT NULL,
  PRIMARY KEY (`id_layanan`),
  UNIQUE KEY `uq_layanan_nama` (`nama_layanan`),
  CONSTRAINT `chk_layanan_biaya` CHECK (`biaya_layanan` > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `layanan_tambahan`
--

LOCK TABLES `layanan_tambahan` WRITE;
/*!40000 ALTER TABLE `layanan_tambahan` DISABLE KEYS */;
INSERT INTO `layanan_tambahan` VALUES ('LYN01','Antar-Jemput Basecamp',40000),('LYN02','Asuransi Alat',10000),('LYN03','Briefing Pemasangan',15000),('LYN04','Cuci Express',20000),('LYN05','Porter Pendakian',100000);
/*!40000 ALTER TABLE `layanan_tambahan` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `log_perubahan_tarif`
--

DROP TABLE IF EXISTS `log_perubahan_tarif`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `log_perubahan_tarif` (
  `id_log` int(11) NOT NULL AUTO_INCREMENT,
  `id_alat` varchar(10) NOT NULL,
  `tarif_lama` int(11) NOT NULL,
  `tarif_baru` int(11) NOT NULL,
  `waktu_perubahan` datetime NOT NULL DEFAULT current_timestamp(),
  `diubah_oleh` varchar(100) NOT NULL,
  PRIMARY KEY (`id_log`),
  KEY `fk_log_alat` (`id_alat`),
  CONSTRAINT `fk_log_alat` FOREIGN KEY (`id_alat`) REFERENCES `alat` (`id_alat`) ON UPDATE CASCADE,
  CONSTRAINT `chk_log_tarif_lama` CHECK (`tarif_lama` > 0),
  CONSTRAINT `chk_log_tarif_baru` CHECK (`tarif_baru` > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `log_perubahan_tarif`
--

LOCK TABLES `log_perubahan_tarif` WRITE;
/*!40000 ALTER TABLE `log_perubahan_tarif` DISABLE KEYS */;
/*!40000 ALTER TABLE `log_perubahan_tarif` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `member`
--

DROP TABLE IF EXISTS `member`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `member` (
  `no_member` varchar(15) NOT NULL,
  `id_pelanggan` varchar(10) NOT NULL,
  `tanggal_daftar` date NOT NULL,
  `level_member` enum('Silver','Gold','Platinum') NOT NULL,
  `poin_member` int(11) NOT NULL DEFAULT 0,
  PRIMARY KEY (`no_member`),
  UNIQUE KEY `uq_member_pelanggan` (`id_pelanggan`),
  CONSTRAINT `fk_member_pelanggan` FOREIGN KEY (`id_pelanggan`) REFERENCES `pelanggan` (`id_pelanggan`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `chk_member_poin` CHECK (`poin_member` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `member`
--

LOCK TABLES `member` WRITE;
/*!40000 ALTER TABLE `member` DISABLE KEYS */;
INSERT INTO `member` VALUES ('MBR-0001','PLG001','2025-06-12','Gold',260),('MBR-0002','PLG002','2025-07-03','Platinum',390),('MBR-0003','PLG003','2025-08-21','Silver',90),('MBR-0004','PLG004','2025-09-09','Gold',175),('MBR-0005','PLG005','2025-10-14','Silver',60),('MBR-0006','PLG006','2025-11-02','Platinum',420),('MBR-0007','PLG007','2025-11-28','Gold',205),('MBR-0008','PLG008','2025-12-17','Silver',115);
/*!40000 ALTER TABLE `member` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `pelanggan`
--

DROP TABLE IF EXISTS `pelanggan`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `pelanggan` (
  `id_pelanggan` varchar(10) NOT NULL,
  `nama_pelanggan` varchar(100) NOT NULL,
  `email` varchar(120) DEFAULT NULL,
  `alamat_jalan` varchar(150) NOT NULL,
  `kecamatan` varchar(60) NOT NULL,
  `kota` varchar(60) NOT NULL,
  PRIMARY KEY (`id_pelanggan`),
  UNIQUE KEY `uq_pelanggan_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `pelanggan`
--

LOCK TABLES `pelanggan` WRITE;
/*!40000 ALTER TABLE `pelanggan` DISABLE KEYS */;
INSERT INTO `pelanggan` VALUES ('PLG001','Andra Wicaksono','andra.wicak@mail.com','Jl. Manyar Jaya No. 88','Mulyorejo','Surabaya'),('PLG002','Bella Safitri','bella.safitri@mail.com','Jl. Nginden Semolo No. 27','Sukolilo','Surabaya'),('PLG003','Cahyo Nugraha','cahyo.nugraha@mail.com','Jl. Sigura-gura No. 8','Lowokwaru','Malang'),('PLG004','Dinda Maharani',NULL,'Jl. Pahlawan No. 52','Sidoarjo Kota','Sidoarjo'),('PLG005','Erlangga Putra','erlangga.putra@mail.com','Jl. Veteran No. 31','Kebomas','Gresik'),('PLG006','Fitri Handayani','fitri.handa@mail.com','Jl. Majapahit No. 3','Kranggan','Mojokerto'),('PLG007','Galih Saputro','galih.saputro@mail.com','Jl. Ketintang Baru No. 19','Gayungan','Surabaya'),('PLG008','Hana Puspitasari','hana.puspita@mail.com','Jl. Panderman No. 6','Kota Batu','Batu'),('PLG009','Irfan Maulidi','irfan.maulidi@mail.com','Jl. Ahmad Dahlan No. 44','Mojoroto','Kediri'),('PLG010','Jihan Aulia','jihan.aulia@mail.com','Jl. Rungkut Madya No. 71','Rungkut','Surabaya'),('PLG011','Krisna Adi',NULL,'Jl. Delta Sari Indah No. 12','Waru','Sidoarjo'),('PLG012','Laras Wening','laras.wening@mail.com','Jl. Kaliurang Barat No. 5','Klojen','Malang'),('PLG013','Muhammad Rizal','m.rizal@mail.com','Jl. Raya Pandaan No. 90','Pandaan','Pasuruan'),('PLG014','Oktavia Ningrum','oktavia.ning@mail.com','Jl. Mayjend Sungkono No. 40','Dukuh Pakis','Surabaya'),('PLG015','Prasetya Yudha',NULL,'Jl. Jenggolo No. 16','Sidoarjo Kota','Sidoarjo'),('PLG016','Qonita Zahra','qonita.zahra@mail.com','Jl. Ijen Nirwana No. 2','Klojen','Malang');
/*!40000 ALTER TABLE `pelanggan` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `pelanggan_telepon`
--

DROP TABLE IF EXISTS `pelanggan_telepon`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `pelanggan_telepon` (
  `id_telepon` int(11) NOT NULL AUTO_INCREMENT,
  `id_pelanggan` varchar(10) NOT NULL,
  `no_hp` varchar(20) NOT NULL,
  PRIMARY KEY (`id_telepon`),
  UNIQUE KEY `uq_pelanggan_telepon_no_hp` (`no_hp`),
  KEY `fk_telepon_pelanggan` (`id_pelanggan`),
  CONSTRAINT `fk_telepon_pelanggan` FOREIGN KEY (`id_pelanggan`) REFERENCES `pelanggan` (`id_pelanggan`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `pelanggan_telepon`
--

LOCK TABLES `pelanggan_telepon` WRITE;
/*!40000 ALTER TABLE `pelanggan_telepon` DISABLE KEYS */;
INSERT INTO `pelanggan_telepon` VALUES (1,'PLG001','081335500101'),(2,'PLG001','087755500101'),(3,'PLG002','081335500102'),(4,'PLG003','081955500103'),(5,'PLG003','085233500103'),(6,'PLG004','081335500104'),(7,'PLG006','081335500106'),(8,'PLG006','087755500106'),(9,'PLG007','081335500107'),(10,'PLG008','085233500108'),(11,'PLG009','081955500109'),(12,'PLG009','085233500109'),(13,'PLG010','085233500110'),(14,'PLG011','085233500111'),(15,'PLG012','081335500112'),(16,'PLG014','081955500120'),(17,'PLG014','085233500120'),(18,'PLG015','085233500121'),(19,'PLG016','085233500122');
/*!40000 ALTER TABLE `pelanggan_telepon` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `petugas`
--

DROP TABLE IF EXISTS `petugas`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `petugas` (
  `id_petugas` varchar(10) NOT NULL,
  `nama_petugas` varchar(100) NOT NULL,
  `no_hp` varchar(20) NOT NULL,
  `shift_petugas` enum('Pagi','Sore') NOT NULL,
  PRIMARY KEY (`id_petugas`),
  UNIQUE KEY `uq_petugas_no_hp` (`no_hp`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `petugas`
--

LOCK TABLES `petugas` WRITE;
/*!40000 ALTER TABLE `petugas` DISABLE KEYS */;
INSERT INTO `petugas` VALUES ('PTG01','Bagus Hermawan','081222000001','Pagi'),('PTG02','Citra Anggraini','081222000002','Pagi'),('PTG03','Doni Firmansyah','081222000003','Sore'),('PTG04','Erika Lestari','081222000004','Sore');
/*!40000 ALTER TABLE `petugas` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `transaksi_layanan`
--

DROP TABLE IF EXISTS `transaksi_layanan`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `transaksi_layanan` (
  `id_sewa` varchar(15) NOT NULL,
  `id_layanan` varchar(10) NOT NULL,
  `biaya_saat_sewa` int(11) NOT NULL,
  PRIMARY KEY (`id_sewa`,`id_layanan`),
  KEY `fk_trlayanan_layanan` (`id_layanan`),
  CONSTRAINT `fk_trlayanan_layanan` FOREIGN KEY (`id_layanan`) REFERENCES `layanan_tambahan` (`id_layanan`) ON UPDATE CASCADE,
  CONSTRAINT `fk_trlayanan_sewa` FOREIGN KEY (`id_sewa`) REFERENCES `transaksi_sewa` (`id_sewa`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `chk_trlayanan_biaya` CHECK (`biaya_saat_sewa` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `transaksi_layanan`
--

LOCK TABLES `transaksi_layanan` WRITE;
/*!40000 ALTER TABLE `transaksi_layanan` DISABLE KEYS */;
INSERT INTO `transaksi_layanan` VALUES ('SW-001','LYN01',40000),('SW-004','LYN03',15000),('SW-006','LYN04',20000),('SW-007','LYN01',40000),('SW-007','LYN05',100000),('SW-008','LYN02',10000),('SW-012','LYN03',15000),('SW-012','LYN04',20000),('SW-014','LYN01',40000),('SW-014','LYN03',15000),('SW-015','LYN05',100000),('SW-017','LYN01',40000),('SW-019','LYN04',20000),('SW-021','LYN02',10000),('SW-021','LYN03',15000),('SW-023','LYN03',15000),('SW-025','LYN04',20000),('SW-026','LYN05',100000),('SW-027','LYN02',10000),('SW-029','LYN05',100000),('SW-030','LYN05',100000),('SW-031','LYN04',20000),('SW-031','LYN05',100000),('SW-035','LYN02',10000),('SW-037','LYN04',20000),('SW-038','LYN03',15000),('SW-039','LYN02',10000),('SW-039','LYN03',15000),('SW-040','LYN02',10000),('SW-041','LYN01',40000),('SW-041','LYN05',100000),('SW-042','LYN03',15000),('SW-043','LYN04',20000),('SW-043','LYN05',100000),('SW-044','LYN03',15000),('SW-044','LYN05',100000),('SW-045','LYN01',40000),('SW-046','LYN03',15000),('SW-048','LYN03',15000),('SW-050','LYN02',10000),('SW-050','LYN03',15000),('SW-052','LYN03',15000),('SW-053','LYN01',40000),('SW-053','LYN03',15000),('SW-054','LYN01',40000),('SW-054','LYN03',15000),('SW-056','LYN01',40000),('SW-056','LYN03',15000),('SW-057','LYN05',100000),('SW-061','LYN01',40000),('SW-061','LYN03',15000),('SW-062','LYN05',100000),('SW-063','LYN05',100000),('SW-064','LYN01',40000),('SW-065','LYN05',100000),('SW-066','LYN03',15000),('SW-066','LYN04',20000),('SW-067','LYN01',40000),('SW-067','LYN02',10000),('SW-068','LYN01',40000),('SW-068','LYN03',15000),('SW-069','LYN02',10000),('SW-070','LYN03',15000),('SW-070','LYN04',20000),('SW-071','LYN03',15000),('SW-073','LYN05',100000),('SW-075','LYN02',10000),('SW-075','LYN04',20000),('SW-076','LYN03',15000),('SW-077','LYN05',100000),('SW-079','LYN04',20000),('SW-080','LYN01',40000),('SW-082','LYN02',10000),('SW-084','LYN03',15000),('SW-085','LYN03',15000),('SW-085','LYN05',100000),('SW-086','LYN05',100000),('SW-087','LYN02',10000),('SW-088','LYN04',20000),('SW-089','LYN04',20000);
/*!40000 ALTER TABLE `transaksi_layanan` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `transaksi_petugas`
--

DROP TABLE IF EXISTS `transaksi_petugas`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `transaksi_petugas` (
  `id_sewa` varchar(15) NOT NULL,
  `id_petugas` varchar(10) NOT NULL,
  PRIMARY KEY (`id_sewa`,`id_petugas`),
  KEY `fk_trpetugas_petugas` (`id_petugas`),
  CONSTRAINT `fk_trpetugas_petugas` FOREIGN KEY (`id_petugas`) REFERENCES `petugas` (`id_petugas`) ON UPDATE CASCADE,
  CONSTRAINT `fk_trpetugas_sewa` FOREIGN KEY (`id_sewa`) REFERENCES `transaksi_sewa` (`id_sewa`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `transaksi_petugas`
--

LOCK TABLES `transaksi_petugas` WRITE;
/*!40000 ALTER TABLE `transaksi_petugas` DISABLE KEYS */;
INSERT INTO `transaksi_petugas` VALUES ('SW-001','PTG02'),('SW-001','PTG04'),('SW-002','PTG01'),('SW-003','PTG02'),('SW-003','PTG03'),('SW-004','PTG02'),('SW-005','PTG03'),('SW-006','PTG01'),('SW-006','PTG03'),('SW-007','PTG01'),('SW-008','PTG01'),('SW-008','PTG02'),('SW-009','PTG04'),('SW-010','PTG01'),('SW-010','PTG04'),('SW-011','PTG01'),('SW-011','PTG04'),('SW-012','PTG04'),('SW-013','PTG04'),('SW-014','PTG01'),('SW-015','PTG02'),('SW-015','PTG04'),('SW-016','PTG02'),('SW-017','PTG01'),('SW-018','PTG01'),('SW-018','PTG04'),('SW-019','PTG01'),('SW-020','PTG02'),('SW-021','PTG04'),('SW-022','PTG01'),('SW-023','PTG04'),('SW-024','PTG01'),('SW-024','PTG03'),('SW-025','PTG02'),('SW-026','PTG02'),('SW-026','PTG04'),('SW-027','PTG01'),('SW-027','PTG04'),('SW-028','PTG01'),('SW-029','PTG03'),('SW-030','PTG01'),('SW-030','PTG03'),('SW-031','PTG03'),('SW-032','PTG02'),('SW-032','PTG04'),('SW-033','PTG03'),('SW-034','PTG03'),('SW-035','PTG01'),('SW-036','PTG02'),('SW-036','PTG04'),('SW-037','PTG04'),('SW-038','PTG02'),('SW-039','PTG03'),('SW-040','PTG04'),('SW-041','PTG01'),('SW-041','PTG02'),('SW-042','PTG02'),('SW-043','PTG01'),('SW-044','PTG03'),('SW-045','PTG01'),('SW-046','PTG03'),('SW-047','PTG03'),('SW-047','PTG04'),('SW-048','PTG04'),('SW-049','PTG02'),('SW-049','PTG03'),('SW-050','PTG01'),('SW-051','PTG01'),('SW-052','PTG01'),('SW-053','PTG04'),('SW-054','PTG01'),('SW-055','PTG01'),('SW-055','PTG03'),('SW-056','PTG03'),('SW-057','PTG02'),('SW-058','PTG01'),('SW-059','PTG03'),('SW-059','PTG04'),('SW-060','PTG02'),('SW-060','PTG04'),('SW-061','PTG03'),('SW-062','PTG02'),('SW-063','PTG01'),('SW-063','PTG02'),('SW-064','PTG03'),('SW-065','PTG01'),('SW-065','PTG04'),('SW-066','PTG03'),('SW-067','PTG03'),('SW-067','PTG04'),('SW-068','PTG04'),('SW-069','PTG03'),('SW-070','PTG04'),('SW-071','PTG01'),('SW-072','PTG02'),('SW-072','PTG03'),('SW-073','PTG01'),('SW-073','PTG03'),('SW-074','PTG01'),('SW-075','PTG04'),('SW-076','PTG01'),('SW-077','PTG04'),('SW-078','PTG02'),('SW-079','PTG02'),('SW-079','PTG03'),('SW-080','PTG01'),('SW-081','PTG01'),('SW-082','PTG03'),('SW-083','PTG04'),('SW-084','PTG03'),('SW-085','PTG03'),('SW-086','PTG01'),('SW-086','PTG02'),('SW-087','PTG01'),('SW-088','PTG02'),('SW-089','PTG04'),('SW-090','PTG04');
/*!40000 ALTER TABLE `transaksi_petugas` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `transaksi_sewa`
--

DROP TABLE IF EXISTS `transaksi_sewa`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `transaksi_sewa` (
  `id_sewa` varchar(15) NOT NULL,
  `id_pelanggan` varchar(10) NOT NULL,
  `tanggal_sewa` date NOT NULL,
  `tanggal_rencana_kembali` date NOT NULL,
  `tanggal_kembali_aktual` date DEFAULT NULL,
  `status_sewa` enum('Dipinjam','Selesai','Dibatalkan') NOT NULL DEFAULT 'Dipinjam',
  `tujuan_pendakian` varchar(100) NOT NULL,
  `metode_bayar` enum('Cash','QRIS','Transfer') NOT NULL,
  `uang_jaminan` int(11) NOT NULL DEFAULT 0,
  `denda_keterlambatan` int(11) NOT NULL DEFAULT 0,
  `total_bayar` int(11) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id_sewa`),
  KEY `fk_sewa_pelanggan` (`id_pelanggan`),
  KEY `idx_transaksi_tanggal` (`tanggal_sewa`),
  CONSTRAINT `fk_sewa_pelanggan` FOREIGN KEY (`id_pelanggan`) REFERENCES `pelanggan` (`id_pelanggan`) ON UPDATE CASCADE,
  CONSTRAINT `chk_sewa_rencana` CHECK (`tanggal_rencana_kembali` > `tanggal_sewa`),
  CONSTRAINT `chk_sewa_aktual` CHECK (`tanggal_kembali_aktual` is null or `tanggal_kembali_aktual` >= `tanggal_sewa`),
  CONSTRAINT `chk_sewa_denda` CHECK (`denda_keterlambatan` >= 0),
  CONSTRAINT `chk_sewa_total` CHECK (`total_bayar` >= 0),
  CONSTRAINT `chk_sewa_jaminan` CHECK (`uang_jaminan` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `transaksi_sewa`
--

LOCK TABLES `transaksi_sewa` WRITE;
/*!40000 ALTER TABLE `transaksi_sewa` DISABLE KEYS */;
INSERT INTO `transaksi_sewa` VALUES ('SW-001','PLG001','2026-01-04','2026-01-07','2026-01-09','Selesai','Gunung Semeru','Cash',0,40000,725000),('SW-002','PLG002','2026-01-08','2026-01-12','2026-01-12','Selesai','Gunung Lawu','QRIS',0,0,240000),('SW-003','PLG003','2026-01-09','2026-01-12','2026-01-11','Selesai','Gunung Butak','Cash',0,0,585000),('SW-004','PLG004','2026-01-10','2026-01-12','2026-01-12','Selesai','Gunung Butak','Cash',0,0,280000),('SW-005','PLG005','2026-01-17','2026-01-20','2026-01-20','Selesai','Gunung Butak','Cash',0,0,370000),('SW-006','PLG006','2026-01-19','2026-01-22','2026-01-22','Selesai','Gunung Penanggungan','Cash',0,0,173000),('SW-007','PLG007','2026-01-20','2026-01-23','2026-01-23','Selesai','Gunung Raung','QRIS',0,0,1215000),('SW-008','PLG008','2026-01-21','2026-01-24','2026-01-24','Selesai','Gunung Semeru','Cash',0,0,305000),('SW-009','PLG009','2026-01-23','2026-01-25','2026-01-26','Selesai','Gunung Penanggungan','Cash',0,20000,220000),('SW-010','PLG010','2026-02-03','2026-02-06','2026-02-06','Selesai','Gunung Butak','Transfer',0,0,165000),('SW-011','PLG011','2026-02-04','2026-02-07','2026-02-10','Selesai','Gunung Penanggungan','QRIS',0,60000,535000),('SW-012','PLG012','2026-02-10','2026-02-12','2026-02-12','Selesai','Gunung Arjuno','QRIS',0,0,355000),('SW-013','PLG013','2026-02-13','2026-02-15',NULL,'Dibatalkan','Gunung Arjuno','QRIS',0,0,0),('SW-014','PLG006','2026-02-15','2026-02-18','2026-02-18','Selesai','Gunung Lawu','Transfer',0,0,515000),('SW-015','PLG005','2026-02-19','2026-02-23','2026-02-23','Selesai','Gunung Raung','Cash',0,0,920000),('SW-016','PLG008','2026-02-22','2026-02-25','2026-02-25','Selesai','Gunung Welirang','Transfer',0,0,469000),('SW-017','PLG013','2026-02-23','2026-02-28','2026-02-28','Selesai','Gunung Penanggungan','QRIS',0,0,240000),('SW-018','PLG013','2026-02-24','2026-03-01','2026-03-01','Selesai','Gunung Lawu','Transfer',0,0,80000),('SW-019','PLG006','2026-03-05','2026-03-07','2026-03-07','Selesai','Gunung Butak','QRIS',0,0,385000),('SW-020','PLG002','2026-03-06','2026-03-09','2026-03-09','Selesai','Gunung Arjuno','QRIS',0,0,345000),('SW-021','PLG006','2026-03-08','2026-03-10','2026-03-13','Selesai','Gunung Welirang','QRIS',0,60000,165000),('SW-022','PLG013','2026-03-09','2026-03-11','2026-03-10','Selesai','Gunung Arjuno','QRIS',0,0,60000),('SW-023','PLG011','2026-03-11','2026-03-15','2026-03-16','Selesai','Gunung Penanggungan','Transfer',0,20000,725000),('SW-024','PLG001','2026-03-12','2026-03-16','2026-03-16','Selesai','Gunung Penanggungan','QRIS',0,0,400000),('SW-025','PLG001','2026-03-17','2026-03-20','2026-03-20','Selesai','Gunung Arjuno','Transfer',0,0,162000),('SW-026','PLG005','2026-03-22','2026-03-25','2026-03-27','Selesai','Gunung Butak','Cash',0,40000,299000),('SW-027','PLG006','2026-03-25','2026-03-28','2026-03-27','Selesai','Gunung Penanggungan','Transfer',0,0,115000),('SW-028','PLG003','2026-04-01','2026-04-03','2026-04-02','Selesai','Gunung Lawu','Transfer',0,0,205000),('SW-029','PLG001','2026-04-03','2026-04-08','2026-04-09','Selesai','Gunung Welirang','QRIS',0,20000,395000),('SW-030','PLG013','2026-04-04','2026-04-07','2026-04-09','Selesai','Gunung Arjuno','Transfer',0,40000,480000),('SW-031','PLG006','2026-04-06','2026-04-09',NULL,'Dibatalkan','Gunung Welirang','Cash',0,0,0),('SW-032','PLG004','2026-04-09','2026-04-12','2026-04-12','Selesai','Gunung Butak','Cash',0,0,420000),('SW-033','PLG013','2026-04-11','2026-04-14','2026-04-14','Selesai','Gunung Semeru','QRIS',0,0,805000),('SW-034','PLG013','2026-04-18','2026-04-23','2026-04-23','Selesai','Gunung Semeru','QRIS',0,0,575000),('SW-035','PLG011','2026-04-22','2026-04-25','2026-04-27','Selesai','Gunung Butak','QRIS',0,40000,195000),('SW-036','PLG008','2026-04-24','2026-04-28','2026-04-28','Selesai','Gunung Raung','Transfer',0,0,140000),('SW-037','PLG002','2026-05-01','2026-05-06','2026-05-06','Selesai','Gunung Semeru','Transfer',0,0,395000),('SW-038','PLG008','2026-05-03','2026-05-06','2026-05-06','Selesai','Gunung Raung','Cash',0,0,540000),('SW-039','PLG004','2026-05-04','2026-05-07','2026-05-09','Selesai','Gunung Raung','Cash',0,40000,284000),('SW-040','PLG012','2026-05-07','2026-05-10','2026-05-11','Selesai','Gunung Butak','QRIS',0,20000,285000),('SW-041','PLG008','2026-05-09','2026-05-12','2026-05-12','Selesai','Gunung Lawu','Transfer',0,0,470000),('SW-042','PLG012','2026-05-13','2026-05-16','2026-05-16','Selesai','Gunung Semeru','Cash',0,0,400000),('SW-043','PLG003','2026-05-15','2026-05-17','2026-05-17','Selesai','Gunung Semeru','Transfer',0,0,410000),('SW-044','PLG007','2026-05-19','2026-05-22','2026-05-24','Selesai','Gunung Penanggungan','QRIS',0,40000,1005000),('SW-045','PLG001','2026-05-21','2026-05-25','2026-05-27','Selesai','Gunung Penanggungan','Transfer',0,40000,260000),('SW-046','PLG008','2026-06-04','2026-06-06','2026-06-06','Selesai','Gunung Raung','Transfer',0,0,123000),('SW-047','PLG002','2026-06-06','2026-06-09','2026-06-09','Selesai','Gunung Semeru','QRIS',0,0,240000),('SW-048','PLG013','2026-06-12','2026-06-15','2026-06-14','Selesai','Gunung Semeru','QRIS',0,0,610000),('SW-049','PLG010','2026-06-16','2026-06-21','2026-06-23','Selesai','Gunung Arjuno','Cash',0,40000,565000),('SW-050','PLG010','2026-06-19','2026-06-22','2026-06-23','Selesai','Gunung Welirang','Transfer',0,20000,535000),('SW-051','PLG001','2026-06-21','2026-06-24','2026-06-24','Selesai','Gunung Raung','QRIS',0,0,360000),('SW-052','PLG004','2026-06-22','2026-06-24',NULL,'Dibatalkan','Gunung Penanggungan','Cash',0,0,0),('SW-053','PLG002','2026-06-23','2026-06-27','2026-06-27','Selesai','Gunung Lawu','Transfer',0,0,115000),('SW-054','PLG012','2026-06-24','2026-06-27','2026-06-27','Selesai','Gunung Butak','QRIS',0,0,630000),('SW-055','PLG009','2026-07-07','2026-07-10','2026-07-10','Selesai','Gunung Semeru','QRIS',0,0,495000),('SW-056','PLG007','2026-07-09','2026-07-12','2026-07-12','Selesai','Gunung Raung','Transfer',0,0,250000),('SW-057','PLG006','2026-07-10','2026-07-13','2026-07-13','Selesai','Gunung Butak','Transfer',0,0,355000),('SW-058','PLG012','2026-07-15','2026-07-17','2026-07-17','Selesai','Gunung Raung','Transfer',0,0,136000),('SW-059','PLG013','2026-07-16','2026-07-20','2026-07-23','Selesai','Gunung Butak','Cash',0,60000,492000),('SW-060','PLG001','2026-07-17','2026-07-20','2026-07-22','Selesai','Gunung Penanggungan','Transfer',0,40000,580000),('SW-061','PLG005','2026-07-20','2026-07-25','2026-07-24','Selesai','Gunung Arjuno','QRIS',0,0,580000),('SW-062','PLG004','2026-07-22','2026-07-25','2026-07-25','Selesai','Gunung Lawu','Transfer',0,0,145000),('SW-063','PLG003','2026-07-23','2026-07-26','2026-07-27','Selesai','Gunung Semeru','QRIS',0,20000,339000),('SW-064','PLG012','2026-08-01','2026-08-04','2026-08-04','Selesai','Gunung Raung','Cash',0,0,310000),('SW-065','PLG005','2026-08-03','2026-08-08','2026-08-11','Selesai','Gunung Arjuno','Transfer',0,60000,510000),('SW-066','PLG006','2026-08-04','2026-08-07','2026-08-06','Selesai','Gunung Butak','QRIS',0,0,555000),('SW-067','PLG002','2026-08-09','2026-08-12','2026-08-13','Selesai','Gunung Penanggungan','Cash',0,20000,455000),('SW-068','PLG006','2026-08-17','2026-08-22',NULL,'Dibatalkan','Gunung Penanggungan','QRIS',0,0,0),('SW-069','PLG012','2026-08-20','2026-08-25','2026-08-25','Selesai','Gunung Penanggungan','QRIS',0,0,535000),('SW-070','PLG009','2026-08-22','2026-08-24','2026-08-24','Selesai','Gunung Arjuno','QRIS',0,0,735000),('SW-071','PLG011','2026-08-23','2026-08-25','2026-08-25','Selesai','Gunung Lawu','Transfer',0,0,415000),('SW-072','PLG008','2026-08-24','2026-08-26','2026-08-25','Selesai','Gunung Arjuno','QRIS',0,0,230000),('SW-073','PLG001','2026-09-03','2026-09-08','2026-09-10','Selesai','Gunung Butak','QRIS',0,40000,690000),('SW-074','PLG001','2026-09-04','2026-09-06','2026-09-07','Selesai','Gunung Welirang','Transfer',0,20000,185000),('SW-075','PLG012','2026-09-06','2026-09-11','2026-09-14','Selesai','Gunung Lawu','Transfer',0,60000,340000),('SW-076','PLG009','2026-09-14','2026-09-17','2026-09-17','Selesai','Gunung Raung','Transfer',0,0,475000),('SW-077','PLG013','2026-09-16','2026-09-20','2026-09-20','Selesai','Gunung Raung','Transfer',0,0,160000),('SW-078','PLG007','2026-09-17','2026-09-19','2026-09-19','Selesai','Gunung Semeru','QRIS',0,0,30000),('SW-079','PLG006','2026-09-19','2026-09-21','2026-09-21','Selesai','Gunung Welirang','QRIS',0,0,210000),('SW-080','PLG003','2026-09-23','2026-09-28',NULL,'Dipinjam','Gunung Butak','Cash',0,0,1065000),('SW-081','PLG013','2026-09-24','2026-09-26','2026-09-26','Selesai','Gunung Lawu','Transfer',0,0,385000),('SW-082','PLG002','2026-10-06','2026-10-09',NULL,'Dipinjam','Gunung Penanggungan','QRIS',0,0,70000),('SW-083','PLG013','2026-10-10','2026-10-14',NULL,'Dipinjam','Gunung Raung','Cash',0,0,80000),('SW-084','PLG011','2026-10-13','2026-10-18',NULL,'Dipinjam','Gunung Raung','Transfer',0,0,1215000),('SW-085','PLG007','2026-10-14','2026-10-18',NULL,'Dipinjam','Gunung Butak','Transfer',0,0,351000),('SW-086','PLG007','2026-10-15','2026-10-18',NULL,'Dipinjam','Gunung Arjuno','QRIS',0,0,340000),('SW-087','PLG003','2026-10-16','2026-10-19',NULL,'Dipinjam','Gunung Penanggungan','QRIS',0,0,430000),('SW-088','PLG004','2026-10-18','2026-10-23',NULL,'Dipinjam','Gunung Penanggungan','QRIS',0,0,670000),('SW-089','PLG004','2026-10-21','2026-10-24',NULL,'Dipinjam','Gunung Arjuno','Cash',0,0,80000),('SW-090','PLG010','2026-10-22','2026-10-25',NULL,'Dipinjam','Gunung Arjuno','QRIS',0,0,420000);
/*!40000 ALTER TABLE `transaksi_sewa` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_transaksi_before_update
BEFORE UPDATE ON transaksi_sewa
FOR EACH ROW
BEGIN
    DECLARE v_lama_sewa INT DEFAULT 0;
    DECLARE v_hari_telat INT DEFAULT 0;
    DECLARE v_biaya_sewa INT DEFAULT 0;
    DECLARE v_denda_kerusakan INT DEFAULT 0;
    DECLARE v_biaya_layanan INT DEFAULT 0;

    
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_transaksi_after_update
AFTER UPDATE ON transaksi_sewa
FOR EACH ROW
BEGIN
    IF OLD.status_sewa = 'Dipinjam' AND NEW.status_sewa IN ('Selesai', 'Dibatalkan') THEN
        UPDATE alat a
        INNER JOIN detail_sewa ds ON ds.id_alat = a.id_alat
        SET a.stok = a.stok + ds.qty
        WHERE ds.id_sewa = NEW.id_sewa;
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Temporary table structure for view `v_alat_belum_disewa`
--

DROP TABLE IF EXISTS `v_alat_belum_disewa`;
/*!50001 DROP VIEW IF EXISTS `v_alat_belum_disewa`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_alat_belum_disewa` AS SELECT
 1 AS `id_alat`,
  1 AS `nama_kategori_induk`,
  1 AS `nama_kategori`,
  1 AS `nama_alat`,
  1 AS `ukuran_kapasitas`,
  1 AS `tarif_harian`,
  1 AS `stok`,
  1 AS `status_alat` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_alat_siap_sewa`
--

DROP TABLE IF EXISTS `v_alat_siap_sewa`;
/*!50001 DROP VIEW IF EXISTS `v_alat_siap_sewa`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_alat_siap_sewa` AS SELECT
 1 AS `id_alat`,
  1 AS `id_kategori`,
  1 AS `nama_alat`,
  1 AS `ukuran_kapasitas`,
  1 AS `tarif_harian`,
  1 AS `stok`,
  1 AS `status_alat` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_ketersediaan_alat`
--

DROP TABLE IF EXISTS `v_ketersediaan_alat`;
/*!50001 DROP VIEW IF EXISTS `v_ketersediaan_alat`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_ketersediaan_alat` AS SELECT
 1 AS `id_alat`,
  1 AS `nama_kategori_induk`,
  1 AS `nama_kategori`,
  1 AS `nama_alat`,
  1 AS `ukuran_kapasitas`,
  1 AS `tarif_harian`,
  1 AS `stok`,
  1 AS `status_alat`,
  1 AS `keterangan_stok` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_pelanggan_belum_sewa`
--

DROP TABLE IF EXISTS `v_pelanggan_belum_sewa`;
/*!50001 DROP VIEW IF EXISTS `v_pelanggan_belum_sewa`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_pelanggan_belum_sewa` AS SELECT
 1 AS `id_pelanggan`,
  1 AS `nama_pelanggan`,
  1 AS `email`,
  1 AS `daftar_no_hp`,
  1 AS `alamat_jalan`,
  1 AS `kecamatan`,
  1 AS `kota` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_pendapatan_kategori`
--

DROP TABLE IF EXISTS `v_pendapatan_kategori`;
/*!50001 DROP VIEW IF EXISTS `v_pendapatan_kategori`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_pendapatan_kategori` AS SELECT
 1 AS `id_kategori`,
  1 AS `nama_kategori_induk`,
  1 AS `nama_kategori`,
  1 AS `jumlah_transaksi_selesai`,
  1 AS `total_unit_tersewa`,
  1 AS `total_pendapatan_sewa`,
  1 AS `peringkat_pendapatan` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_riwayat_penyewaan`
--

DROP TABLE IF EXISTS `v_riwayat_penyewaan`;
/*!50001 DROP VIEW IF EXISTS `v_riwayat_penyewaan`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_riwayat_penyewaan` AS SELECT
 1 AS `id_sewa`,
  1 AS `tanggal_sewa`,
  1 AS `tanggal_rencana_kembali`,
  1 AS `tanggal_kembali_aktual`,
  1 AS `id_pelanggan`,
  1 AS `nama_pelanggan`,
  1 AS `level_member`,
  1 AS `tujuan_pendakian`,
  1 AS `id_alat`,
  1 AS `nama_alat`,
  1 AS `qty`,
  1 AS `tarif_saat_sewa`,
  1 AS `lama_sewa`,
  1 AS `subtotal_alat`,
  1 AS `hari_terlambat`,
  1 AS `kondisi_kembali`,
  1 AS `denda_kerusakan`,
  1 AS `denda_keterlambatan`,
  1 AS `total_bayar_transaksi`,
  1 AS `status_sewa`,
  1 AS `metode_bayar` */;
SET character_set_client = @saved_cs_client;

--
-- Dumping routines for database 'db_rental_hiking'
--
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_kembalikan_transaksi` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_kembalikan_transaksi`(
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

    
    UPDATE detail_sewa
    SET kondisi_kembali = 'Baik',
        denda_kerusakan = 0
    WHERE id_sewa = p_id_sewa;

    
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

    
    UPDATE transaksi_sewa
    SET status_sewa = 'Selesai',
        tanggal_kembali_aktual = p_tanggal_kembali_aktual
    WHERE id_sewa = p_id_sewa;

    COMMIT;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_sewa_multi_item` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_sewa_multi_item`(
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

    
    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_sewa_items (
        id_alat VARCHAR(10) NOT NULL PRIMARY KEY,
        qty INT NOT NULL
    ) ENGINE=MEMORY;
    DELETE FROM tmp_sewa_items;

    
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

    
    INSERT INTO transaksi_petugas (id_sewa, id_petugas)
    VALUES (p_id_sewa, p_id_petugas);

    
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

    
    UPDATE transaksi_sewa
    SET total_bayar = v_total_sewa + v_total_layanan
    WHERE id_sewa = p_id_sewa;

    COMMIT;
    DELETE FROM tmp_sewa_items;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_upsert_alat` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_upsert_alat`(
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Current Database: `db_rental_hiking`
--

USE `db_rental_hiking`;

--
-- Final view structure for view `v_alat_belum_disewa`
--

/*!50001 DROP VIEW IF EXISTS `v_alat_belum_disewa`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_alat_belum_disewa` AS select `a`.`id_alat` AS `id_alat`,`ki`.`nama_kategori_induk` AS `nama_kategori_induk`,`ka`.`nama_kategori` AS `nama_kategori`,`a`.`nama_alat` AS `nama_alat`,`a`.`ukuran_kapasitas` AS `ukuran_kapasitas`,`a`.`tarif_harian` AS `tarif_harian`,`a`.`stok` AS `stok`,`a`.`status_alat` AS `status_alat` from (((`alat` `a` join `kategori_alat` `ka` on(`ka`.`id_kategori` = `a`.`id_kategori`)) join `kategori_induk` `ki` on(`ki`.`id_kategori_induk` = `ka`.`id_kategori_induk`)) left join `detail_sewa` `ds` on(`ds`.`id_alat` = `a`.`id_alat`)) where `ds`.`id_alat` is null order by `a`.`id_alat` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_alat_siap_sewa`
--

/*!50001 DROP VIEW IF EXISTS `v_alat_siap_sewa`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_alat_siap_sewa` AS select `alat`.`id_alat` AS `id_alat`,`alat`.`id_kategori` AS `id_kategori`,`alat`.`nama_alat` AS `nama_alat`,`alat`.`ukuran_kapasitas` AS `ukuran_kapasitas`,`alat`.`tarif_harian` AS `tarif_harian`,`alat`.`stok` AS `stok`,`alat`.`status_alat` AS `status_alat` from `alat` where `alat`.`status_alat` = 'Tersedia' and `alat`.`stok` > 0 */
/*!50002 WITH CASCADED CHECK OPTION */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_ketersediaan_alat`
--

/*!50001 DROP VIEW IF EXISTS `v_ketersediaan_alat`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_ketersediaan_alat` AS select `a`.`id_alat` AS `id_alat`,`ki`.`nama_kategori_induk` AS `nama_kategori_induk`,`ka`.`nama_kategori` AS `nama_kategori`,`a`.`nama_alat` AS `nama_alat`,`a`.`ukuran_kapasitas` AS `ukuran_kapasitas`,`a`.`tarif_harian` AS `tarif_harian`,`a`.`stok` AS `stok`,`a`.`status_alat` AS `status_alat`,case when `a`.`stok` = 0 then 'Kosong' when `a`.`stok` between 1 and 3 then 'Terbatas' else 'Aman' end AS `keterangan_stok` from ((`alat` `a` join `kategori_alat` `ka` on(`ka`.`id_kategori` = `a`.`id_kategori`)) join `kategori_induk` `ki` on(`ki`.`id_kategori_induk` = `ka`.`id_kategori_induk`)) order by `ki`.`nama_kategori_induk`,`a`.`tarif_harian` desc,`a`.`nama_alat` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_pelanggan_belum_sewa`
--

/*!50001 DROP VIEW IF EXISTS `v_pelanggan_belum_sewa`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_pelanggan_belum_sewa` AS select `p`.`id_pelanggan` AS `id_pelanggan`,`p`.`nama_pelanggan` AS `nama_pelanggan`,coalesce(`p`.`email`,'-') AS `email`,coalesce(group_concat(`pt`.`no_hp` order by `pt`.`no_hp` ASC separator ', '),'-') AS `daftar_no_hp`,`p`.`alamat_jalan` AS `alamat_jalan`,`p`.`kecamatan` AS `kecamatan`,`p`.`kota` AS `kota` from ((`pelanggan` `p` left join `transaksi_sewa` `ts` on(`ts`.`id_pelanggan` = `p`.`id_pelanggan`)) left join `pelanggan_telepon` `pt` on(`pt`.`id_pelanggan` = `p`.`id_pelanggan`)) where `ts`.`id_sewa` is null group by `p`.`id_pelanggan`,`p`.`nama_pelanggan`,`p`.`email`,`p`.`alamat_jalan`,`p`.`kecamatan`,`p`.`kota` order by `p`.`id_pelanggan` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_pendapatan_kategori`
--

/*!50001 DROP VIEW IF EXISTS `v_pendapatan_kategori`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_pendapatan_kategori` AS select `ka`.`id_kategori` AS `id_kategori`,`ki`.`nama_kategori_induk` AS `nama_kategori_induk`,`ka`.`nama_kategori` AS `nama_kategori`,count(distinct case when `ts`.`status_sewa` = 'Selesai' then `ts`.`id_sewa` end) AS `jumlah_transaksi_selesai`,coalesce(sum(case when `ts`.`status_sewa` = 'Selesai' then `ds`.`qty` else 0 end),0) AS `total_unit_tersewa`,coalesce(sum(case when `ts`.`status_sewa` = 'Selesai' then `ds`.`tarif_saat_sewa` * `ds`.`qty` * (to_days(`ts`.`tanggal_rencana_kembali`) - to_days(`ts`.`tanggal_sewa`)) else 0 end),0) AS `total_pendapatan_sewa`,rank() over ( order by coalesce(sum(case when `ts`.`status_sewa` = 'Selesai' then `ds`.`tarif_saat_sewa` * `ds`.`qty` * (to_days(`ts`.`tanggal_rencana_kembali`) - to_days(`ts`.`tanggal_sewa`)) else 0 end),0) desc) AS `peringkat_pendapatan` from ((((`kategori_alat` `ka` join `kategori_induk` `ki` on(`ki`.`id_kategori_induk` = `ka`.`id_kategori_induk`)) left join `alat` `a` on(`a`.`id_kategori` = `ka`.`id_kategori`)) left join `detail_sewa` `ds` on(`ds`.`id_alat` = `a`.`id_alat`)) left join `transaksi_sewa` `ts` on(`ts`.`id_sewa` = `ds`.`id_sewa`)) group by `ka`.`id_kategori`,`ki`.`nama_kategori_induk`,`ka`.`nama_kategori` order by rank() over ( order by coalesce(sum(case when `ts`.`status_sewa` = 'Selesai' then `ds`.`tarif_saat_sewa` * `ds`.`qty` * (to_days(`ts`.`tanggal_rencana_kembali`) - to_days(`ts`.`tanggal_sewa`)) else 0 end),0) desc),`ka`.`nama_kategori` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_riwayat_penyewaan`
--

/*!50001 DROP VIEW IF EXISTS `v_riwayat_penyewaan`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_riwayat_penyewaan` AS select `ts`.`id_sewa` AS `id_sewa`,`ts`.`tanggal_sewa` AS `tanggal_sewa`,`ts`.`tanggal_rencana_kembali` AS `tanggal_rencana_kembali`,`ts`.`tanggal_kembali_aktual` AS `tanggal_kembali_aktual`,`p`.`id_pelanggan` AS `id_pelanggan`,`p`.`nama_pelanggan` AS `nama_pelanggan`,coalesce(`m`.`level_member`,'Non-Member') AS `level_member`,`ts`.`tujuan_pendakian` AS `tujuan_pendakian`,`a`.`id_alat` AS `id_alat`,`a`.`nama_alat` AS `nama_alat`,`ds`.`qty` AS `qty`,`ds`.`tarif_saat_sewa` AS `tarif_saat_sewa`,to_days(`ts`.`tanggal_rencana_kembali`) - to_days(`ts`.`tanggal_sewa`) AS `lama_sewa`,case when `ts`.`status_sewa` = 'Dibatalkan' then 0 else `ds`.`tarif_saat_sewa` * `ds`.`qty` * (to_days(`ts`.`tanggal_rencana_kembali`) - to_days(`ts`.`tanggal_sewa`)) end AS `subtotal_alat`,case when `ts`.`status_sewa` = 'Dibatalkan' or `ts`.`tanggal_kembali_aktual` is null then 0 else greatest(0,to_days(`ts`.`tanggal_kembali_aktual`) - to_days(`ts`.`tanggal_rencana_kembali`)) end AS `hari_terlambat`,`ds`.`kondisi_kembali` AS `kondisi_kembali`,`ds`.`denda_kerusakan` AS `denda_kerusakan`,`ts`.`denda_keterlambatan` AS `denda_keterlambatan`,`ts`.`total_bayar` AS `total_bayar_transaksi`,`ts`.`status_sewa` AS `status_sewa`,`ts`.`metode_bayar` AS `metode_bayar` from ((((`transaksi_sewa` `ts` join `pelanggan` `p` on(`p`.`id_pelanggan` = `ts`.`id_pelanggan`)) left join `member` `m` on(`m`.`id_pelanggan` = `p`.`id_pelanggan`)) join `detail_sewa` `ds` on(`ds`.`id_sewa` = `ts`.`id_sewa`)) join `alat` `a` on(`a`.`id_alat` = `ds`.`id_alat`)) order by `ts`.`tanggal_sewa` desc,`ts`.`id_sewa`,`a`.`nama_alat` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-28 22:40:38
