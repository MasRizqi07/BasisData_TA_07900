#!/usr/bin/env python3
"""Suite pengujian otomatis end-to-end untuk db_rental_hiking (MariaDB 10.4.32).

Menguji:
- Rebuild bersih dan jumlah record baseline 14 tabel (sesuai Addendum 3).
- Benchmark keuangan: total Selesai = Rp30.082.000, Tenda = Rp7.595.000 (24 tx, 47 unit), Filter Air = Rp0.
- EXPLAIN sebelum vs sesudah index idx_transaksi_tanggal (ALL -> range).
- Kebutuhan 1 sampai 7 (seluruh 6 VIEW, kenaikan Tenda +10%, sp_upsert_alat,
  WITH CHECK OPTION ERROR 1369, trigger stok/status/denda/double-restore guard/audit,
  sp_sewa_multi_item sukses & rollback atomik, concurrency 2 sesi paralel pada ALT020).
- Negative tests constraint (CHECK 4025, UNIQUE 1062, FK RESTRICT 1451).
- Di akhir, mengembalikan database ke kondisi baseline bersih.
"""

from __future__ import annotations

import subprocess
import sys
import threading
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Callable

import pymysql

BASE_DIR = Path(__file__).resolve().parent.parent
MYSQL_EXE = Path(r"C:\xampp\mysql\bin\mysql.exe")
PS_BUILD = BASE_DIR / "scripts" / "run_build_all.ps1"


@dataclass
class TestResult:
    name: str
    passed: bool
    evidence: str


results: list[TestResult] = []


def get_conn(autocommit: bool = True) -> pymysql.connections.Connection:
    return pymysql.connect(
        host="127.0.0.1",
        port=3306,
        user="root",
        password="",
        database="db_rental_hiking",
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
        autocommit=autocommit,
    )


def run_build_clean() -> None:
    cmd = [
        "powershell",
        "-NoProfile",
        "-ExecutionPolicy",
        "Bypass",
        "-File",
        str(PS_BUILD),
        "-SkipSeedRegen",
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        raise RuntimeError(f"run_build_all.ps1 gagal:\nSTDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}")


def record(name: str, fn: Callable[[], str]) -> None:
    try:
        evidence = fn()
        results.append(TestResult(name=name, passed=True, evidence=evidence))
    except Exception as exc:  # noqa: BLE001
        results.append(TestResult(name=name, passed=False, evidence=f"{type(exc).__name__}: {exc}"))


def expect_mysql_error(cur: pymysql.cursors.Cursor, sql: str, expected_codes: set[int]) -> str:
    try:
        cur.execute(sql)
    except pymysql.err.MySQLError as err:
        code = err.args[0]
        msg = err.args[1] if len(err.args) > 1 else str(err)
        if code not in expected_codes:
            raise AssertionError(f"Expected error {expected_codes}, got {code}: {msg}") from err
        return f"ERROR {code}: {msg}"
    raise AssertionError(f"Query seharusnya gagal dengan {expected_codes}, tetapi malah sukses: {sql}")


def main() -> int:
    print("=== MEMULAI AUTOMATED TEST SUITE: db_rental_hiking ===")
    run_build_clean()

    conn = get_conn()
    try:
        with conn.cursor() as cur:
            # 1. Baseline 14 tabel & benchmark Addendum 3
            def test_baseline_counts() -> str:
                expected = {
                    "kategori_induk": 3,
                    "kategori_alat": 7,
                    "alat": 21,
                    "kelengkapan_alat": 58,
                    "pelanggan": 16,
                    "pelanggan_telepon": 19,
                    "member": 8,
                    "petugas": 4,
                    "layanan_tambahan": 5,
                    "transaksi_sewa": 90,
                    "detail_sewa": 201,
                    "transaksi_petugas": 117,
                    "transaksi_layanan": 80,
                    "log_perubahan_tarif": 0,
                }
                actual = {}
                for tbl, exp in expected.items():
                    cur.execute(f"SELECT COUNT(*) AS c FROM {tbl}")
                    cnt = cur.fetchone()["c"]
                    actual[tbl] = cnt
                    assert cnt == exp, f"{tbl}: expected {exp}, got {cnt}"

                cur.execute(
                    "SELECT status_sewa, COUNT(*) AS c, SUM(total_bayar) AS s "
                    "FROM transaksi_sewa GROUP BY status_sewa"
                )
                by_status = {r["status_sewa"]: (r["c"], int(r["s"])) for r in cur.fetchall()}
                assert by_status["Selesai"] == (76, 30082000), f"Selesai={by_status['Selesai']}"
                assert by_status["Dipinjam"][0] == 10
                assert by_status["Dibatalkan"] == (4, 0)
                return "14 tabel cocok 100%, Selesai=76 (Rp30.082.000), Dipinjam=10, Dibatalkan=4 (Rp0)"

            record("Baseline 14 Tabel & Benchmark Keuangan", test_baseline_counts)

            # 2. Kebutuhan 1: v_ketersediaan_alat
            def test_keb1() -> str:
                cur.execute("SELECT * FROM v_ketersediaan_alat")
                rows = cur.fetchall()
                assert len(rows) == 21, f"expected 21, got {len(rows)}"
                by_ket = {}
                for r in rows:
                    by_ket[r["keterangan_stok"]] = by_ket.get(r["keterangan_stok"], 0) + 1
                assert by_ket.get("Kosong") == 2, f"Kosong={by_ket}"
                # Cek urutan kategori_induk ASC, tarif_harian DESC
                for a, b in zip(rows, rows[1:]):
                    assert (a["nama_kategori_induk"], -a["tarif_harian"]) <= (
                        b["nama_kategori_induk"],
                        -b["tarif_harian"],
                    )
                return f"21 alat tampil terurut; distribusi={by_ket}"

            record("Kebutuhan 1: v_ketersediaan_alat", test_keb1)

            # 3. Kebutuhan 2: v_riwayat_penyewaan (termasuk Addendum 2)
            def test_keb2() -> str:
                cur.execute("SELECT * FROM v_riwayat_penyewaan")
                rows = cur.fetchall()
                assert len(rows) == 201, f"expected 201, got {len(rows)}"
                cols = set(rows[0].keys())
                assert "subtotal_alat" in cols and "total_bayar_transaksi" in cols
                batal_rows = [r for r in rows if r["status_sewa"] == "Dibatalkan"]
                assert len(batal_rows) > 0
                assert all(r["subtotal_alat"] == 0 and r["total_bayar_transaksi"] == 0 for r in batal_rows)
                sw003 = [r for r in rows if r["id_sewa"] == "SW-003"]
                assert all(r["hari_terlambat"] == 0 for r in sw003)
                non_member = [r for r in rows if r["level_member"] == "Non-Member"]
                assert len(non_member) > 0
                return f"201 baris; alias subtotal_alat & total_bayar_transaksi valid; SW-003 telat=0; Non-Member={len(non_member)} baris"

            record("Kebutuhan 2: v_riwayat_penyewaan", test_keb2)

            # 4. Kebutuhan 3: v_alat_belum_disewa & v_pelanggan_belum_sewa
            def test_keb3() -> str:
                cur.execute("SELECT nama_alat FROM v_alat_belum_disewa ORDER BY nama_alat")
                alat_orphan = [r["nama_alat"] for r in cur.fetchall()]
                assert alat_orphan == [
                    "Crampon 10 Point",
                    "Hammock Single Ripstop",
                    "Tenda Keluarga Great Outdoor 6",
                ], f"got {alat_orphan}"
                cur.execute("SELECT nama_pelanggan, daftar_no_hp FROM v_pelanggan_belum_sewa ORDER BY nama_pelanggan")
                plg_orphan = cur.fetchall()
                assert [r["nama_pelanggan"] for r in plg_orphan] == [
                    "Oktavia Ningrum",
                    "Prasetya Yudha",
                    "Qonita Zahra",
                ]
                assert "," in plg_orphan[0]["daftar_no_hp"]
                return f"3 alat orphan & 3 pelanggan orphan (tanpa duplikat baris)"

            record("Kebutuhan 3: v_alat_belum_disewa & v_pelanggan_belum_sewa", test_keb3)

            # 5. Kebutuhan 4: v_pendapatan_kategori
            def test_keb4() -> str:
                cur.execute("SELECT * FROM v_pendapatan_kategori")
                rows = cur.fetchall()
                assert len(rows) == 7
                by_kat = {r["nama_kategori"]: r for r in rows}
                tenda = by_kat["Tenda"]
                assert int(tenda["jumlah_transaksi_selesai"]) == 24
                assert int(tenda["total_unit_tersewa"]) == 47
                assert int(tenda["total_pendapatan_sewa"]) == 7595000
                assert int(tenda["peringkat_pendapatan"]) == 1
                fa = by_kat["Filter Air"]
                assert int(fa["jumlah_transaksi_selesai"]) == 0
                assert int(fa["total_unit_tersewa"]) == 0
                assert int(fa["total_pendapatan_sewa"]) == 0
                assert int(fa["peringkat_pendapatan"]) == 7
                return "7 kategori tampil; Tenda #1 Rp7.595.000 (24 tx, 47 unit); Filter Air #7 Rp0"

            record("Kebutuhan 4: v_pendapatan_kategori", test_keb4)

            # 6. Kebutuhan 7b: EXPLAIN sebelum vs sesudah idx_transaksi_tanggal
            def test_explain_index() -> str:
                cur.execute("DROP INDEX idx_transaksi_tanggal ON transaksi_sewa")
                cur.execute("ANALYZE TABLE transaksi_sewa")
                cur.execute(
                    "EXPLAIN SELECT id_sewa, id_pelanggan, tanggal_sewa, status_sewa, total_bayar "
                    "FROM transaksi_sewa WHERE tanggal_sewa BETWEEN '2026-08-01' AND '2026-08-10'"
                )
                before = cur.fetchone()
                assert before["type"] == "ALL" and before["key"] is None, f"before={before}"

                cur.execute("CREATE INDEX idx_transaksi_tanggal ON transaksi_sewa (tanggal_sewa)")
                cur.execute("ANALYZE TABLE transaksi_sewa")
                cur.execute(
                    "EXPLAIN SELECT id_sewa, id_pelanggan, tanggal_sewa, status_sewa, total_bayar "
                    "FROM transaksi_sewa WHERE tanggal_sewa BETWEEN '2026-08-01' AND '2026-08-10'"
                )
                after = cur.fetchone()
                assert after["type"] == "range" and after["key"] == "idx_transaksi_tanggal", f"after={after}"
                return (
                    f"BEFORE: type={before['type']}, rows={before['rows']}, key={before['key']} | "
                    f"AFTER: type={after['type']}, rows={after['rows']}, key={after['key']}"
                )

            record("Kebutuhan 7b: EXPLAIN Sebelum vs Sesudah Index", test_explain_index)

            # 7. Kebutuhan 5a & 6 (audit): kenaikan tarif Tenda +10%
            def test_keb5a_tenda() -> str:
                cur.execute("SELECT SUM(tarif_saat_sewa * qty) AS s FROM detail_sewa")
                hist_before = int(cur.fetchone()["s"])
                cur.execute("SELECT SUM(total_bayar) AS s FROM transaksi_sewa WHERE status_sewa = 'Selesai'")
                selesai_before = int(cur.fetchone()["s"])

                cur.execute(
                    "UPDATE alat a INNER JOIN kategori_alat ka ON ka.id_kategori = a.id_kategori "
                    "SET a.tarif_harian = ROUND(a.tarif_harian * 1.10) WHERE ka.nama_kategori = 'Tenda'"
                )
                cur.execute("SELECT SUM(tarif_saat_sewa * qty) AS s FROM detail_sewa")
                hist_after = int(cur.fetchone()["s"])
                cur.execute("SELECT SUM(total_bayar) AS s FROM transaksi_sewa WHERE status_sewa = 'Selesai'")
                selesai_after = int(cur.fetchone()["s"])
                cur.execute("SELECT COUNT(*) AS c FROM log_perubahan_tarif")
                log_cnt = cur.fetchone()["c"]

                assert hist_before == hist_after
                assert selesai_before == selesai_after == 30082000
                assert log_cnt == 4, f"expected 4 log rows, got {log_cnt}"
                return f"4 alat Tenda naik 10%, log_perubahan_tarif={log_cnt} baris, histori Rp{selesai_after:,} tetap utuh"

            record("Kebutuhan 5a + 6: Kenaikan Tarif Tenda 10% & Audit Log", test_keb5a_tenda)

            # 8. Kebutuhan 5b: sp_upsert_alat (update stok & insert alat baru)
            def test_keb5b_upsert() -> str:
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT007'")
                stok_awal = cur.fetchone()["stok"]
                cur.execute("CALL sp_upsert_alat('ALT007','KAT05','Hammock Single Ripstop','All Size',15000,3,'Tersedia')")
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT007'")
                stok_baru = cur.fetchone()["stok"]
                assert stok_baru == stok_awal + 3

                cur.execute("CALL sp_upsert_alat('ALT099','KAT03','Filter Air Sawyer Mini','0.1 Micron',25000,4,'Tersedia')")
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT099'")
                assert cur.fetchone()["stok"] == 4
                return f"ALT007 stok {stok_awal}->{stok_baru}; alat baru ALT099 masuk (stok 4)"

            record("Kebutuhan 5b: sp_upsert_alat (Existing & New)", test_keb5b_upsert)

            # 9. Kebutuhan 5c: v_alat_siap_sewa WITH CHECK OPTION
            def test_keb5c_view_check() -> str:
                cur.execute("UPDATE v_alat_siap_sewa SET tarif_harian = 18000 WHERE id_alat = 'ALT007'")
                e1 = expect_mysql_error(
                    cur, "UPDATE v_alat_siap_sewa SET stok = 0 WHERE id_alat = 'ALT007'", {1369}
                )
                e2 = expect_mysql_error(
                    cur, "UPDATE v_alat_siap_sewa SET status_alat = 'Perawatan' WHERE id_alat = 'ALT007'", {1369}
                )
                return f"Update valid sukses; invalid ditolak ({e1} | {e2})"

            record("Kebutuhan 5c: v_alat_siap_sewa WITH CHECK OPTION", test_keb5c_view_check)

            # 10. Kebutuhan 6 (Bagian A): Tolak stok 0 & status bukan Tersedia (SEBELUM SW-080!)
            def test_keb6_reject_invalid() -> str:
                e_stok = expect_mysql_error(
                    cur,
                    "CALL sp_sewa_multi_item('SW-E1','PLG001','2026-11-01','2026-11-03','Bromo','QRIS',0,'PTG01','[{\"id_alat\":\"ALT005\",\"qty\":1}]',NULL)",
                    {1644},
                )
                e_nonaktif = expect_mysql_error(
                    cur,
                    "CALL sp_sewa_multi_item('SW-E2','PLG001','2026-11-01','2026-11-03','Bromo','QRIS',0,'PTG01','[{\"id_alat\":\"ALT003\",\"qty\":1}]',NULL)",
                    {1644},
                )
                e_rawat = expect_mysql_error(
                    cur,
                    "CALL sp_sewa_multi_item('SW-E3','PLG001','2026-11-01','2026-11-03','Bromo','QRIS',0,'PTG01','[{\"id_alat\":\"ALT006\",\"qty\":1}]',NULL)",
                    {1644},
                )
                return f"Stok 0/Nonaktif/Perawatan ditolak (1644/45000): {e_stok}; {e_nonaktif}; {e_rawat}"

            record("Kebutuhan 6a: Tolak Stok 0, Nonaktif & Perawatan", test_keb6_reject_invalid)

            # 11. Kebutuhan 6 (Bagian B): Pengembalian SW-080, Double-Restore Guard & Pembatalan SW-089
            def test_keb6_return_cancel() -> str:
                # SW-080: ALT005 (stok 0, qty 1), ALT017 (stok 2, qty 2), rencana 2026-09-28
                cur.execute(
                    "CALL sp_kembalikan_transaksi('SW-080','2026-09-30',"
                    "'[{\"id_alat\":\"ALT005\",\"kondisi_kembali\":\"Baik\",\"denda_kerusakan\":0},"
                    "{\"id_alat\":\"ALT017\",\"kondisi_kembali\":\"Rusak Ringan\",\"denda_kerusakan\":15000}]')"
                )
                cur.execute("SELECT status_sewa, denda_keterlambatan, total_bayar FROM transaksi_sewa WHERE id_sewa = 'SW-080'")
                tx = cur.fetchone()
                assert tx["status_sewa"] == "Selesai"
                assert tx["denda_keterlambatan"] == 40000
                assert tx["total_bayar"] == 1120000, f"got {tx}"

                cur.execute("SELECT id_alat, stok FROM alat WHERE id_alat IN ('ALT005','ALT017')")
                stoks = {r["id_alat"]: r["stok"] for r in cur.fetchall()}
                assert stoks == {"ALT005": 1, "ALT017": 4}, f"stoks={stoks}"

                # Uji trigger detail_sewa AFTER UPDATE (ubah denda_kerusakan 15000 -> 25000 pada transaksi Selesai)
                cur.execute("UPDATE detail_sewa SET denda_kerusakan = 25000 WHERE id_sewa = 'SW-080' AND id_alat = 'ALT017'")
                cur.execute("SELECT total_bayar FROM transaksi_sewa WHERE id_sewa = 'SW-080'")
                assert cur.fetchone()["total_bayar"] == 1130000

                # Double-restore guard: update ulang SW-080 -> stok tidak boleh naik
                cur.execute("UPDATE transaksi_sewa SET uang_jaminan = 100000 WHERE id_sewa = 'SW-080'")
                cur.execute("SELECT id_alat, stok FROM alat WHERE id_alat IN ('ALT005','ALT017')")
                stoks2 = {r["id_alat"]: r["stok"] for r in cur.fetchall()}
                assert stoks2 == {"ALT005": 1, "ALT017": 4}, f"DOUBLE RESTORE DETECTED: {stoks2}"

                # Tolak status mundur Selesai -> Dipinjam
                e_back = expect_mysql_error(
                    cur, "UPDATE transaksi_sewa SET status_sewa = 'Dipinjam' WHERE id_sewa = 'SW-080'", {1644}
                )

                # Pembatalan SW-089 (ALT013 stok 5 -> 6, total -> 0)
                cur.execute("UPDATE transaksi_sewa SET status_sewa = 'Dibatalkan' WHERE id_sewa = 'SW-089'")
                cur.execute("SELECT status_sewa, denda_keterlambatan, total_bayar FROM transaksi_sewa WHERE id_sewa = 'SW-089'")
                b = cur.fetchone()
                assert b["status_sewa"] == "Dibatalkan" and b["denda_keterlambatan"] == 0 and b["total_bayar"] == 0
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT013'")
                assert cur.fetchone()["stok"] == 6
                return f"SW-080 denda=40000, total=1120000->1130000, stok kembali tanpa double-restore; SW-089 batal total=0 & stok=6; {e_back}"

            record("Kebutuhan 6b: Pengembalian, Double-Restore Guard & Pembatalan", test_keb6_return_cancel)

            # 12. Kebutuhan 7a: Transaksi atomik multi-item (sukses & rollback gagal)
            def test_keb7a_atomic() -> str:
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT011'")
                s11_0 = cur.fetchone()["stok"]
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT008'")
                s08_0 = cur.fetchone()["stok"]

                cur.execute(
                    "CALL sp_sewa_multi_item('SW-AUTO1','PLG001','2026-11-05','2026-11-08','Gunung Prau',"
                    "'Transfer',100000,'PTG01','[{\"id_alat\":\"ALT011\",\"qty\":2},{\"id_alat\":\"ALT008\",\"qty\":1}]','[\"LYN02\",\"LYN04\"]')"
                )
                cur.execute("SELECT total_bayar FROM transaksi_sewa WHERE id_sewa = 'SW-AUTO1'")
                tot = cur.fetchone()["total_bayar"]
                # (15000*2 + 15000*1)*3 + (10000 + 20000) = 135000 + 30000 = 165000
                assert tot == 165000, f"expected 165000, got {tot}"
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT011'")
                s11_1 = cur.fetchone()["stok"]
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT008'")
                s08_1 = cur.fetchone()["stok"]
                assert s11_1 == s11_0 - 2 and s08_1 == s08_0 - 1

                # Atomic rollback: item #1 valid (ALT011 qty 2), item #2 Nonaktif (ALT003 qty 1)
                e_fail = expect_mysql_error(
                    cur,
                    "CALL sp_sewa_multi_item('SW-AUTO-FAIL','PLG001','2026-11-05','2026-11-08','Gunung Lawu',"
                    "'Cash',50000,'PTG02','[{\"id_alat\":\"ALT011\",\"qty\":2},{\"id_alat\":\"ALT003\",\"qty\":1}]','[\"LYN02\"]')",
                    {1644},
                )
                cur.execute("SELECT COUNT(*) AS c FROM transaksi_sewa WHERE id_sewa = 'SW-AUTO-FAIL'")
                assert cur.fetchone()["c"] == 0
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT011'")
                assert cur.fetchone()["stok"] == s11_1, "Stok item #1 tidak rollback!"
                return f"Sukses SW-AUTO1 total=Rp{tot:,}; Rollback SW-AUTO-FAIL utuh (stok ALT011 tetap {s11_1}); {e_fail}"

            record("Kebutuhan 7a: sp_sewa_multi_item (Sukses & Rollback Atomik)", test_keb7a_atomic)

            # 13. Kebutuhan 7a (Concurrency): 2 koneksi paralel berebut ALT020 (stok = 1)
            def test_concurrency() -> str:
                # Pastikan stok ALT020 tepat 1 sebelum uji rebutan
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT020'")
                assert cur.fetchone()["stok"] == 1, "Stok ALT020 bukan 1!"

                out_a: dict[str, Any] = {}
                out_b: dict[str, Any] = {}
                locked_evt = threading.Event()

                def worker_a() -> None:
                    ca = get_conn(autocommit=False)
                    try:
                        with ca.cursor() as cura:
                            cura.execute("START TRANSACTION")
                            cura.execute("SELECT stok FROM alat WHERE id_alat = 'ALT020' FOR UPDATE")
                            locked_evt.set()
                            time.sleep(1.5)
                            cura.execute(
                                "INSERT INTO transaksi_sewa (id_sewa,id_pelanggan,tanggal_sewa,tanggal_rencana_kembali,"
                                "status_sewa,tujuan_pendakian,metode_bayar,uang_jaminan,denda_keterlambatan,total_bayar) "
                                "VALUES ('SW-CONC-A','PLG001','2026-11-10','2026-11-12','Dipinjam','Welirang','QRIS',0,0,121000)"
                            )
                            cura.execute("INSERT INTO transaksi_petugas VALUES ('SW-CONC-A','PTG01')")
                            cura.execute("INSERT INTO detail_sewa VALUES ('SW-CONC-A','ALT020',1,60500,'Belum Kembali',0)")
                            ca.commit()
                            out_a["ok"] = True
                    except Exception as e:  # noqa: BLE001
                        ca.rollback()
                        out_a["err"] = str(e)
                    finally:
                        ca.close()

                def worker_b() -> None:
                    locked_evt.wait(timeout=5)
                    t0 = time.monotonic()
                    cb = get_conn(autocommit=True)
                    try:
                        with cb.cursor() as curb:
                            curb.execute("SET SESSION innodb_lock_wait_timeout = 10")
                            curb.execute(
                                "CALL sp_sewa_multi_item('SW-CONC-B','PLG002','2026-11-10','2026-11-12',"
                                "'Arjuno','Cash',0,'PTG02','[{\"id_alat\":\"ALT020\",\"qty\":1}]',NULL)"
                            )
                            out_b["ok"] = True
                    except pymysql.err.MySQLError as e:
                        out_b["code"] = e.args[0]
                        out_b["msg"] = e.args[1]
                        out_b["waited"] = round(time.monotonic() - t0, 2)
                    finally:
                        cb.close()

                ta = threading.Thread(target=worker_a)
                tb = threading.Thread(target=worker_b)
                ta.start()
                tb.start()
                ta.join(timeout=15)
                tb.join(timeout=15)

                assert out_a.get("ok") is True, f"Worker A gagal: {out_a}"
                assert out_b.get("code") == 1644, f"Worker B harus ditolak 1644, dapat: {out_b}"
                assert out_b.get("waited", 0) >= 1.0, f"Worker B tidak menunggu lock: {out_b}"
                cur.execute("SELECT stok FROM alat WHERE id_alat = 'ALT020'")
                assert cur.fetchone()["stok"] == 0
                cur.execute("SELECT COUNT(*) AS c FROM transaksi_sewa WHERE id_sewa = 'SW-CONC-B'")
                assert cur.fetchone()["c"] == 0
                return f"Sesi A commit sukses (stok ALT020=0); Sesi B menunggu {out_b['waited']}s lalu ditolak ERROR {out_b['code']}: {out_b['msg']}"

            record("Kebutuhan 7a: Concurrency 2 Sesi Paralel (FOR UPDATE)", test_concurrency)

            # 14. Negative tests constraint: CHECK (4025), UNIQUE (1062), FK RESTRICT (1451)
            def test_constraints() -> str:
                e4025 = expect_mysql_error(
                    cur, "UPDATE alat SET tarif_harian = -5000 WHERE id_alat = 'ALT011'", {4025}
                )
                e1062 = expect_mysql_error(
                    cur,
                    "INSERT INTO pelanggan (id_pelanggan,nama_pelanggan,email,alamat_jalan,kecamatan,kota) "
                    "VALUES ('PLG999','Uji','andra.wicak@mail.com','Jl Uji','Sukolilo','Surabaya')",
                    {1062},
                )
                e1451 = expect_mysql_error(
                    cur, "DELETE FROM pelanggan WHERE id_pelanggan = 'PLG001'", {1451}
                )
                return f"{e4025} | {e1062} | {e1451}"

            record("Negative Tests: CHECK (4025), UNIQUE (1062), FK RESTRICT (1451)", test_constraints)

    finally:
        conn.close()

    # Kembalikan database ke kondisi baseline bersih pasca-testing
    def test_restore_baseline() -> str:
        run_build_clean()
        c2 = get_conn()
        try:
            with c2.cursor() as cur2:
                cur2.execute("SELECT COUNT(*) AS c FROM transaksi_sewa")
                tx_c = cur2.fetchone()["c"]
                cur2.execute("SELECT COUNT(*) AS c FROM alat")
                al_c = cur2.fetchone()["c"]
                cur2.execute("SELECT COUNT(*) AS c FROM log_perubahan_tarif")
                lg_c = cur2.fetchone()["c"]
                assert tx_c == 90 and al_c == 21 and lg_c == 0
                return f"Database bersih kembali ke baseline: transaksi_sewa={tx_c}, alat={al_c}, log_perubahan_tarif={lg_c}"
        finally:
            c2.close()

    record("Cleanup: Reset Baseline Bersih Pasca-Testing", test_restore_baseline)

    # Cetak ringkasan hasil
    print("\n=== LAPORAN HASIL VERIFIKASI ===")
    passed_count = sum(1 for r in results if r.passed)
    for idx, r in enumerate(results, start=1):
        status = "PASS" if r.passed else "FAIL"
        print(f"[{idx:02d}] {status:4s} | {r.name}")
        print(f"          Bukti: {r.evidence}")
    print(f"\nTOTAL: {passed_count}/{len(results)} PASS")
    return 0 if passed_count == len(results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
