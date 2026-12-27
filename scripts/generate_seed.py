#!/usr/bin/env python3
"""ETL generator: membaca raw_data_rental_hiking.xlsx dan menghasilkan sql/02_seed_data.sql.

Aturan bisnis dan pembersihan data:
- Bersihkan spasi berlebih dan ubah sel kosong menjadi SQL NULL.
- Parse Alamat_Lengkap dari belakang menjadi alamat_jalan, kecamatan, kota.
- Simpan 1 record per pelanggan unik dengan alamat terbaru (berdasarkan tanggal_sewa terakhir).
- Parse multi-value No_HP_Pelanggan sebagai string (menjaga angka nol di depan).
- Parse Nama_Petugas, No_HP_Petugas, dan Shift_Petugas secara berpasangan (zip by index).
- Simpan tarif terbaru di alat.tarif_harian dan tarif historis di detail_sewa.tarif_saat_sewa.
- Parse Kelengkapan_Alat: multi-item pisah '|' lalu ';', single-item pisah ','.
- Pertahankan 7 baris orphan di bawah SW-090.
- Validasi ketat: jumlah record dan selisih Total_Bayar = Rp0 untuk seluruh 90 transaksi.
"""

from __future__ import annotations

import datetime as dt
import re
import sys
from collections import defaultdict
from pathlib import Path
from typing import Any

import openpyxl

BASE_DIR = Path(__file__).resolve().parent.parent
EXCEL_PATH = BASE_DIR / "raw_data" / "raw_data_rental_hiking.xlsx"
OUTPUT_SQL = BASE_DIR / "sql" / "02_seed_data.sql"

DENDA_PER_HARI = 20000


def clean_str(val: Any) -> str | None:
    """Normalisasi spasi dan ubah sel kosong menjadi None."""
    if val is None:
        return None
    s = re.sub(r"\s+", " ", str(val).strip())
    return s if s != "" else None


def to_date(val: Any) -> dt.date | None:
    """Konversi nilai sel Excel menjadi datetime.date."""
    if val is None:
        return None
    if isinstance(val, dt.datetime):
        return val.date()
    if isinstance(val, dt.date):
        return val
    s = clean_str(val)
    if s is None:
        return None
    return dt.date.fromisoformat(s[:10])


def split_csv(val: Any) -> list[str]:
    """Pisah nilai multi-value dipisahkan koma dan rapikan tiap elemen."""
    s = clean_str(val)
    if s is None:
        return []
    return [re.sub(r"\s+", " ", part.strip()) for part in s.split(",") if part.strip()]


def parse_address(raw_addr: str) -> tuple[str, str, str]:
    """Pisah Alamat_Lengkap dari belakang: alamat_jalan, kecamatan, kota."""
    parts = [p.strip() for p in raw_addr.split(",") if p.strip()]
    if len(parts) < 3:
        raise ValueError(f"Format alamat tidak valid (kurang dari 3 bagian): {raw_addr!r}")
    kota = parts[-1]
    kecamatan = parts[-2]
    alamat_jalan = ", ".join(parts[:-2])
    return alamat_jalan, kecamatan, kota


def sql_val(val: Any) -> str:
    """Format nilai Python menjadi literal SQL yang aman."""
    if val is None:
        return "NULL"
    if isinstance(val, bool):
        return "1" if val else "0"
    if isinstance(val, int):
        return str(val)
    if isinstance(val, dt.date):
        return f"'{val.isoformat()}'"
    escaped = str(val).replace("\\", "\\\\").replace("'", "''")
    return f"'{escaped}'"


def main() -> int:
    if not EXCEL_PATH.exists():
        print(f"ERROR: File Excel tidak ditemukan di {EXCEL_PATH}", file=sys.stderr)
        return 1

    wb = openpyxl.load_workbook(EXCEL_PATH, data_only=True)
    ws = wb.active
    headers = [clean_str(ws.cell(1, c).value) for c in range(1, ws.max_column + 1)]
    rows: list[dict[str, Any]] = []
    for r in range(2, ws.max_row + 1):
        row = {headers[c - 1]: ws.cell(r, c).value for c in range(1, ws.max_column + 1)}
        if any(v is not None and str(v).strip() != "" for v in row.values()):
            rows.append(row)

    # Kontainer data terstruktur
    kategori_induk_set: set[str] = set()
    kategori_to_induk: dict[str, str] = {}

    # Data master alat: simpan tanggal terakhir agar tarif_harian memakai tarif terbaru
    alat_info: dict[str, dict[str, Any]] = {}
    kelengkapan_set: dict[str, set[str]] = defaultdict(set)

    # Data master pelanggan: simpan tanggal terakhir agar alamat memakai alamat terbaru
    pelanggan_info: dict[str, dict[str, Any]] = {}
    pelanggan_hp: dict[str, set[str]] = defaultdict(set)
    member_info: dict[str, dict[str, Any]] = {}

    # Data master petugas & layanan
    petugas_info: dict[str, dict[str, str]] = {}
    layanan_info: dict[str, int] = {}

    # Data transaksi & relasi
    transaksi_list: list[dict[str, Any]] = []
    detail_sewa_list: list[dict[str, Any]] = []
    transaksi_petugas_list: list[tuple[str, str]] = []
    transaksi_layanan_list: list[tuple[str, str, int]] = []

    for row_idx, row in enumerate(rows, start=2):
        id_sewa = clean_str(row["ID_Sewa"])
        tgl_sewa = to_date(row["Tanggal_Sewa"])
        tgl_rencana = to_date(row["Tanggal_Rencana_Kembali"])
        tgl_aktual = to_date(row["Tanggal_Kembali_Aktual"])
        status_sewa = clean_str(row["Status_Sewa"])
        tujuan = clean_str(row["Tujuan_Pendakian"])

        nama_pelanggan = clean_str(row["Nama_Pelanggan"])
        no_hp_list = split_csv(row["No_HP_Pelanggan"])
        email = clean_str(row["Email_Pelanggan"])
        alamat_raw = clean_str(row["Alamat_Lengkap"])

        no_member = clean_str(row["No_Member"])
        tgl_daftar_member = to_date(row["Tanggal_Daftar_Member"])
        level_member = clean_str(row["Level_Member"])
        poin_member_raw = row["Poin_Member"]

        nama_petugas_list = split_csv(row["Nama_Petugas"])
        hp_petugas_list = split_csv(row["No_HP_Petugas"])
        shift_petugas_list = split_csv(row["Shift_Petugas"])

        nama_alat_list = split_csv(row["Nama_Alat"])
        kat_alat_list = split_csv(row["Kategori_Alat"])
        kat_induk_list = split_csv(row["Kategori_Induk"])
        ukuran_list = split_csv(row["Ukuran_Kapasitas"])
        kelengkapan_raw = clean_str(row["Kelengkapan_Alat"])
        tarif_list = [int(x) for x in split_csv(row["Tarif_Harian"])]
        qty_list = [int(x) for x in split_csv(row["Qty"])]
        stok_list = [int(x) for x in split_csv(row["Stok_Alat"])]
        status_alat_list = split_csv(row["Status_Alat"])
        kondisi_list = split_csv(row["Kondisi_Kembali"])
        denda_rusak_list = [int(x) for x in split_csv(row["Denda_Kerusakan"])]

        layanan_list = split_csv(row["Layanan_Tambahan"])
        biaya_layanan_list = [int(x) for x in split_csv(row["Biaya_Layanan_Tambahan"])]
        metode_bayar = clean_str(row["Metode_Bayar"])
        total_bayar_excel = int(row["Total_Bayar"]) if row["Total_Bayar"] is not None else None

        # 1. Kategori Induk & Kategori Alat (termasuk baris orphan Filter Air)
        if kat_alat_list:
            if len(kat_alat_list) != len(kat_induk_list):
                raise ValueError(f"Baris {row_idx}: jumlah Kategori_Alat != Kategori_Induk")
            for ka, ki in zip(kat_alat_list, kat_induk_list):
                kategori_induk_set.add(ki)
                if ka in kategori_to_induk and kategori_to_induk[ka] != ki:
                    raise ValueError(f"Konflik induk kategori {ka}: {kategori_to_induk[ka]} vs {ki}")
                kategori_to_induk[ka] = ki

        # 2. Pelanggan & Telepon & Member (termasuk 3 pelanggan orphan)
        if nama_pelanggan:
            if alamat_raw is None:
                raise ValueError(f"Baris {row_idx}: alamat kosong untuk {nama_pelanggan}")
            jalan, kec, kota = parse_address(alamat_raw)
            eff_date = tgl_sewa if tgl_sewa is not None else dt.date(1900, 1, 1)

            if nama_pelanggan not in pelanggan_info:
                pelanggan_info[nama_pelanggan] = {
                    "email": email,
                    "alamat_jalan": jalan,
                    "kecamatan": kec,
                    "kota": kota,
                    "last_date": eff_date,
                }
            else:
                cur = pelanggan_info[nama_pelanggan]
                if email is not None:
                    if cur["email"] is not None and cur["email"] != email:
                        raise ValueError(f"Konflik email {nama_pelanggan}: {cur['email']} vs {email}")
                    cur["email"] = email
                if eff_date >= cur["last_date"]:
                    cur["alamat_jalan"] = jalan
                    cur["kecamatan"] = kec
                    cur["kota"] = kota
                    cur["last_date"] = eff_date

            for hp in no_hp_list:
                pelanggan_hp[nama_pelanggan].add(hp)

            if no_member:
                poin_val = int(poin_member_raw) if poin_member_raw is not None else 0
                if no_member in member_info:
                    existing = member_info[no_member]
                    if existing["nama_pelanggan"] != nama_pelanggan:
                        raise ValueError(f"Konflik no_member {no_member}")
                    if eff_date >= existing["last_date"]:
                        existing["level_member"] = level_member
                        existing["poin_member"] = poin_val
                        existing["last_date"] = eff_date
                else:
                    member_info[no_member] = {
                        "nama_pelanggan": nama_pelanggan,
                        "tanggal_daftar": tgl_daftar_member,
                        "level_member": level_member,
                        "poin_member": poin_val,
                        "last_date": eff_date,
                    }

        # 3. Master Petugas
        if nama_petugas_list:
            if not (len(nama_petugas_list) == len(hp_petugas_list) == len(shift_petugas_list)):
                raise ValueError(f"Baris {row_idx}: jumlah kolom petugas tidak sinkron")
            for nm_p, hp_p, sh_p in zip(nama_petugas_list, hp_petugas_list, shift_petugas_list):
                if nm_p in petugas_info:
                    if petugas_info[nm_p]["no_hp"] != hp_p or petugas_info[nm_p]["shift_petugas"] != sh_p:
                        raise ValueError(f"Konflik data petugas {nm_p}")
                else:
                    petugas_info[nm_p] = {"no_hp": hp_p, "shift_petugas": sh_p}

        # 4. Master Alat & Kelengkapan (termasuk 3 alat orphan)
        if nama_alat_list:
            n_items = len(nama_alat_list)
            if not (len(kat_alat_list) == len(ukuran_list) == len(tarif_list) == len(stok_list) == len(status_alat_list) == n_items):
                raise ValueError(f"Baris {row_idx}: panjang array alat tidak seragam")

            # Parsing Kelengkapan_Alat sesuai jumlah item pada baris
            kelengkapan_per_item: list[list[str]] = []
            if kelengkapan_raw is None:
                kelengkapan_per_item = [[] for _ in range(n_items)]
            elif n_items > 1:
                groups = [g.strip() for g in kelengkapan_raw.split("|")]
                if len(groups) != n_items:
                    raise ValueError(
                        f"Baris {row_idx} ({id_sewa}): grup kelengkapan '|' ({len(groups)}) != jumlah alat ({n_items})"
                    )
                for g in groups:
                    comps = [re.sub(r"\s+", " ", c.strip()) for c in g.split(";") if c.strip()]
                    kelengkapan_per_item.append(comps)
            else:
                sep = ";" if ";" in kelengkapan_raw else ","
                comps = [re.sub(r"\s+", " ", c.strip()) for c in kelengkapan_raw.split(sep) if c.strip()]
                kelengkapan_per_item.append(comps)

            eff_date = tgl_sewa if tgl_sewa is not None else dt.date(1900, 1, 1)
            for idx_i in range(n_items):
                nm_a = nama_alat_list[idx_i]
                ka_a = kat_alat_list[idx_i]
                uk_a = ukuran_list[idx_i]
                tf_a = tarif_list[idx_i]
                st_a = stok_list[idx_i]
                sa_a = status_alat_list[idx_i]

                if nm_a not in alat_info:
                    alat_info[nm_a] = {
                        "kategori": ka_a,
                        "ukuran_kapasitas": uk_a,
                        "tarif_harian": tf_a,
                        "stok": st_a,
                        "status_alat": sa_a,
                        "last_date": eff_date,
                    }
                else:
                    cur = alat_info[nm_a]
                    if cur["kategori"] != ka_a or cur["ukuran_kapasitas"] != uk_a:
                        raise ValueError(f"Konflik master alat {nm_a} di baris {row_idx}")
                    if cur["stok"] != st_a:
                        raise ValueError(f"Stok tidak konsisten untuk {nm_a}: {cur['stok']} vs {st_a}")
                    if cur["status_alat"] != sa_a:
                        raise ValueError(f"Status alat tidak konsisten untuk {nm_a}: {cur['status_alat']} vs {sa_a}")
                    if eff_date >= cur["last_date"]:
                        cur["tarif_harian"] = tf_a
                        cur["last_date"] = eff_date

                for comp in kelengkapan_per_item[idx_i]:
                    kelengkapan_set[nm_a].add(comp)

        # 5. Master Layanan Tambahan
        if layanan_list:
            if len(layanan_list) != len(biaya_layanan_list):
                raise ValueError(f"Baris {row_idx}: jumlah Layanan_Tambahan != Biaya_Layanan_Tambahan")
            for nm_l, bi_l in zip(layanan_list, biaya_layanan_list):
                if nm_l in layanan_info and layanan_info[nm_l] != bi_l:
                    raise ValueError(f"Konflik biaya layanan {nm_l}: {layanan_info[nm_l]} vs {bi_l}")
                layanan_info[nm_l] = bi_l

        # 6. Baris Transaksi (SW-001 .. SW-090)
        if id_sewa is not None:
            assert tgl_sewa is not None and tgl_rencana is not None
            assert status_sewa is not None and tujuan is not None and metode_bayar is not None
            assert nama_pelanggan is not None and total_bayar_excel is not None

            lama_sewa = (tgl_rencana - tgl_sewa).days
            if lama_sewa <= 0:
                raise ValueError(f"{id_sewa}: lama_sewa <= 0 ({lama_sewa})")

            if status_sewa == "Dibatalkan":
                hari_terlambat = 0
                denda_terlambat = 0
            elif tgl_aktual is None:
                hari_terlambat = 0
                denda_terlambat = 0
            else:
                hari_terlambat = max(0, (tgl_aktual - tgl_rencana).days)
                denda_terlambat = hari_terlambat * DENDA_PER_HARI

            if not (len(nama_alat_list) == len(qty_list) == len(kondisi_list) == len(denda_rusak_list)):
                raise ValueError(f"{id_sewa}: panjang array detail_sewa tidak seragam")

            biaya_sewa_calc = 0
            denda_rusak_calc = 0
            seen_alat_in_tx: set[str] = set()
            for idx_i in range(len(nama_alat_list)):
                nm_a = nama_alat_list[idx_i]
                if nm_a in seen_alat_in_tx:
                    raise ValueError(f"{id_sewa}: duplikat alat {nm_a} dalam satu transaksi")
                seen_alat_in_tx.add(nm_a)

                qty_i = qty_list[idx_i]
                tarif_i = tarif_list[idx_i]
                kond_i = kondisi_list[idx_i]
                denda_i = denda_rusak_list[idx_i]

                biaya_sewa_calc += tarif_i * qty_i * lama_sewa
                denda_rusak_calc += denda_i
                detail_sewa_list.append(
                    {
                        "id_sewa": id_sewa,
                        "nama_alat": nm_a,
                        "qty": qty_i,
                        "tarif_saat_sewa": tarif_i,
                        "kondisi_kembali": kond_i,
                        "denda_kerusakan": denda_i,
                    }
                )

            biaya_layanan_calc = 0
            seen_layanan_in_tx: set[str] = set()
            for nm_l, bi_l in zip(layanan_list, biaya_layanan_list):
                if nm_l in seen_layanan_in_tx:
                    raise ValueError(f"{id_sewa}: duplikat layanan {nm_l}")
                seen_layanan_in_tx.add(nm_l)
                biaya_layanan_calc += bi_l
                transaksi_layanan_list.append((id_sewa, nm_l, bi_l))

            seen_petugas_in_tx: set[str] = set()
            for nm_p in nama_petugas_list:
                if nm_p in seen_petugas_in_tx:
                    raise ValueError(f"{id_sewa}: duplikat petugas {nm_p}")
                seen_petugas_in_tx.add(nm_p)
                transaksi_petugas_list.append((id_sewa, nm_p))

            if status_sewa == "Dibatalkan":
                total_calc = 0
            else:
                total_calc = biaya_sewa_calc + biaya_layanan_calc + denda_rusak_calc + denda_terlambat

            if total_calc != total_bayar_excel:
                raise AssertionError(
                    f"SELISIH Total_Bayar pada {id_sewa} ({status_sewa}): "
                    f"Excel={total_bayar_excel}, Hitung={total_calc}, "
                    f"sewa={biaya_sewa_calc}, layanan={biaya_layanan_calc}, "
                    f"rusak={denda_rusak_calc}, telat={denda_terlambat}"
                )

            transaksi_list.append(
                {
                    "id_sewa": id_sewa,
                    "nama_pelanggan": nama_pelanggan,
                    "tanggal_sewa": tgl_sewa,
                    "tanggal_rencana_kembali": tgl_rencana,
                    "tanggal_kembali_aktual": tgl_aktual,
                    "status_sewa": status_sewa,
                    "tujuan_pendakian": tujuan,
                    "metode_bayar": metode_bayar,
                    "denda_keterlambatan": denda_terlambat,
                    "total_bayar": total_calc,
                }
            )

    # Buat kode ID deterministik (urut abjad)
    ki_sorted = sorted(kategori_induk_set)
    ki_ids = {nm: f"KI{idx:02d}" for idx, nm in enumerate(ki_sorted, start=1)}

    kat_sorted = sorted(kategori_to_induk.keys())
    kat_ids = {nm: f"KAT{idx:02d}" for idx, nm in enumerate(kat_sorted, start=1)}

    alat_sorted = sorted(alat_info.keys())
    alat_ids = {nm: f"ALT{idx:03d}" for idx, nm in enumerate(alat_sorted, start=1)}

    plg_sorted = sorted(pelanggan_info.keys())
    plg_ids = {nm: f"PLG{idx:03d}" for idx, nm in enumerate(plg_sorted, start=1)}

    ptg_sorted = sorted(petugas_info.keys())
    ptg_ids = {nm: f"PTG{idx:02d}" for idx, nm in enumerate(ptg_sorted, start=1)}

    lyn_sorted = sorted(layanan_info.keys())
    lyn_ids = {nm: f"LYN{idx:02d}" for idx, nm in enumerate(lyn_sorted, start=1)}

    kelengkapan_rows: list[tuple[str, str]] = []
    for nm_a in alat_sorted:
        for comp in sorted(kelengkapan_set[nm_a]):
            kelengkapan_rows.append((alat_ids[nm_a], comp))

    telepon_rows: list[tuple[str, str]] = []
    for nm_p in plg_sorted:
        for hp in sorted(pelanggan_hp[nm_p]):
            telepon_rows.append((plg_ids[nm_p], hp))

    member_sorted = sorted(member_info.keys())

    # =========================================================================
    # ASSERTIONS KETAT (WAJIB LULUS SEBELUM MENULIS SQL)
    # =========================================================================
    status_counts = defaultdict(int)
    total_selesai = 0
    for tx in transaksi_list:
        status_counts[tx["status_sewa"]] += 1
        if tx["status_sewa"] == "Selesai":
            total_selesai += tx["total_bayar"]

    assert len(ki_sorted) == 3, f"kategori_induk={len(ki_sorted)}"
    assert len(kat_sorted) == 7, f"kategori_alat={len(kat_sorted)}"
    assert len(alat_sorted) == 21, f"alat={len(alat_sorted)}"
    assert len(kelengkapan_rows) == 58, f"kelengkapan_alat={len(kelengkapan_rows)}"
    assert len(plg_sorted) == 16, f"pelanggan={len(plg_sorted)}"
    assert len(telepon_rows) == 19, f"pelanggan_telepon={len(telepon_rows)}"
    assert len(member_sorted) == 8, f"member={len(member_sorted)}"
    assert len(ptg_sorted) == 4, f"petugas={len(ptg_sorted)}"
    assert len(lyn_sorted) == 5, f"layanan_tambahan={len(lyn_sorted)}"
    assert len(transaksi_list) == 90, f"transaksi_sewa={len(transaksi_list)}"
    assert status_counts["Selesai"] == 76, f"Selesai={status_counts['Selesai']}"
    assert status_counts["Dipinjam"] == 10, f"Dipinjam={status_counts['Dipinjam']}"
    assert status_counts["Dibatalkan"] == 4, f"Dibatalkan={status_counts['Dibatalkan']}"
    assert len(detail_sewa_list) == 201, f"detail_sewa={len(detail_sewa_list)}"
    assert len(transaksi_petugas_list) == 117, f"transaksi_petugas={len(transaksi_petugas_list)}"
    assert len(transaksi_layanan_list) == 80, f"transaksi_layanan={len(transaksi_layanan_list)}"
    assert total_selesai == 30082000, f"total_selesai={total_selesai}"

    # Cek anomali spesifik wajib cocok
    andra = pelanggan_info["Andra Wicaksono"]
    assert (andra["alamat_jalan"], andra["kecamatan"], andra["kota"]) == (
        "Jl. Manyar Jaya No. 88",
        "Mulyorejo",
        "Surabaya",
    ), f"Alamat Andra salah: {andra}"
    assert alat_info["Carrier Osprey 65L"]["tarif_harian"] == 55000
    assert alat_info["Tenda Dome Eiger 2P"]["tarif_harian"] == 45000
    assert alat_info["Sleeping Bag Down -5C"]["tarif_harian"] == 35000
    assert pelanggan_info["Dinda Maharani"]["email"] is None
    assert pelanggan_info["Krisna Adi"]["email"] is None
    assert pelanggan_info["Prasetya Yudha"]["email"] is None
    assert len(pelanggan_hp["Erlangga Putra"]) == 0
    assert len(pelanggan_hp["Muhammad Rizal"]) == 0

    # Validasi pendapatan kategori Tenda dan Filter Air
    tx_by_id = {tx["id_sewa"]: tx for tx in transaksi_list}
    rev_by_kat: dict[str, int] = {k: 0 for k in kat_sorted}
    tx_by_kat: dict[str, set[str]] = {k: set() for k in kat_sorted}
    unit_by_kat: dict[str, int] = {k: 0 for k in kat_sorted}
    for d in detail_sewa_list:
        tx = tx_by_id[d["id_sewa"]]
        if tx["status_sewa"] == "Selesai":
            lama = (tx["tanggal_rencana_kembali"] - tx["tanggal_sewa"]).days
            kat = alat_info[d["nama_alat"]]["kategori"]
            rev_by_kat[kat] += d["tarif_saat_sewa"] * d["qty"] * lama
            tx_by_kat[kat].add(d["id_sewa"])
            unit_by_kat[kat] += d["qty"]

    assert rev_by_kat["Tenda"] == 7595000, f"Tenda rev={rev_by_kat['Tenda']}"
    assert len(tx_by_kat["Tenda"]) == 24, f"Tenda tx={len(tx_by_kat['Tenda'])}"
    assert unit_by_kat["Tenda"] == 47, f"Tenda unit={unit_by_kat['Tenda']}"
    assert rev_by_kat["Filter Air"] == 0, f"Filter Air rev={rev_by_kat['Filter Air']}"

    # =========================================================================
    # TULIS FILE sql/02_seed_data.sql
    # =========================================================================
    lines: list[str] = [
        "-- =============================================================================",
        "-- TUGAS AKHIR PRAKTIKUM BASIS DATA (ITATS - PERIODE XI)",
        "-- Studi Kasus 2: PuncakNusa Outdoor (db_rental_hiking)",
        "-- File: 02_seed_data.sql",
        "-- Deskripsi: Seed data bersih hasil ETL dari raw_data_rental_hiking.xlsx.",
        "-- Catatan: Jalankan file ini SEBELUM trigger dipasang (04_triggers_procedures_txn.sql).",
        "-- =============================================================================",
        "",
        "USE db_rental_hiking;",
        "SET NAMES utf8mb4;",
        "",
        "START TRANSACTION;",
        "",
    ]

    def append_inserts(title: str, table: str, cols: list[str], value_rows: list[list[Any]]) -> None:
        lines.append(f"-- {title} ({len(value_rows)} baris)")
        col_sql = ", ".join(cols)
        lines.append(f"INSERT INTO {table} ({col_sql}) VALUES")
        for i, vrow in enumerate(value_rows):
            formatted = ", ".join(sql_val(v) for v in vrow)
            sep = ";" if i == len(value_rows) - 1 else ","
            lines.append(f"    ({formatted}){sep}")
        lines.append("")

    append_inserts(
        "1. kategori_induk",
        "kategori_induk",
        ["id_kategori_induk", "nama_kategori_induk"],
        [[ki_ids[nm], nm] for nm in ki_sorted],
    )

    append_inserts(
        "2. kategori_alat",
        "kategori_alat",
        ["id_kategori", "id_kategori_induk", "nama_kategori"],
        [[kat_ids[nm], ki_ids[kategori_to_induk[nm]], nm] for nm in kat_sorted],
    )

    append_inserts(
        "3. alat",
        "alat",
        ["id_alat", "id_kategori", "nama_alat", "ukuran_kapasitas", "tarif_harian", "stok", "status_alat"],
        [
            [
                alat_ids[nm],
                kat_ids[alat_info[nm]["kategori"]],
                nm,
                alat_info[nm]["ukuran_kapasitas"],
                alat_info[nm]["tarif_harian"],
                alat_info[nm]["stok"],
                alat_info[nm]["status_alat"],
            ]
            for nm in alat_sorted
        ],
    )

    append_inserts(
        "4. kelengkapan_alat",
        "kelengkapan_alat",
        ["id_alat", "nama_komponen"],
        [[id_a, comp] for id_a, comp in kelengkapan_rows],
    )

    append_inserts(
        "5. pelanggan",
        "pelanggan",
        ["id_pelanggan", "nama_pelanggan", "email", "alamat_jalan", "kecamatan", "kota"],
        [
            [
                plg_ids[nm],
                nm,
                pelanggan_info[nm]["email"],
                pelanggan_info[nm]["alamat_jalan"],
                pelanggan_info[nm]["kecamatan"],
                pelanggan_info[nm]["kota"],
            ]
            for nm in plg_sorted
        ],
    )

    append_inserts(
        "6. pelanggan_telepon",
        "pelanggan_telepon",
        ["id_pelanggan", "no_hp"],
        [[id_p, hp] for id_p, hp in telepon_rows],
    )

    append_inserts(
        "7. member",
        "member",
        ["no_member", "id_pelanggan", "tanggal_daftar", "level_member", "poin_member"],
        [
            [
                no_m,
                plg_ids[member_info[no_m]["nama_pelanggan"]],
                member_info[no_m]["tanggal_daftar"],
                member_info[no_m]["level_member"],
                member_info[no_m]["poin_member"],
            ]
            for no_m in member_sorted
        ],
    )

    append_inserts(
        "8. petugas",
        "petugas",
        ["id_petugas", "nama_petugas", "no_hp", "shift_petugas"],
        [
            [ptg_ids[nm], nm, petugas_info[nm]["no_hp"], petugas_info[nm]["shift_petugas"]]
            for nm in ptg_sorted
        ],
    )

    append_inserts(
        "9. layanan_tambahan",
        "layanan_tambahan",
        ["id_layanan", "nama_layanan", "biaya_layanan"],
        [[lyn_ids[nm], nm, layanan_info[nm]] for nm in lyn_sorted],
    )

    append_inserts(
        "10. transaksi_sewa",
        "transaksi_sewa",
        [
            "id_sewa",
            "id_pelanggan",
            "tanggal_sewa",
            "tanggal_rencana_kembali",
            "tanggal_kembali_aktual",
            "status_sewa",
            "tujuan_pendakian",
            "metode_bayar",
            "denda_keterlambatan",
            "total_bayar",
        ],
        [
            [
                tx["id_sewa"],
                plg_ids[tx["nama_pelanggan"]],
                tx["tanggal_sewa"],
                tx["tanggal_rencana_kembali"],
                tx["tanggal_kembali_aktual"],
                tx["status_sewa"],
                tx["tujuan_pendakian"],
                tx["metode_bayar"],
                tx["denda_keterlambatan"],
                tx["total_bayar"],
            ]
            for tx in transaksi_list
        ],
    )

    append_inserts(
        "11. detail_sewa",
        "detail_sewa",
        ["id_sewa", "id_alat", "qty", "tarif_saat_sewa", "kondisi_kembali", "denda_kerusakan"],
        [
            [
                d["id_sewa"],
                alat_ids[d["nama_alat"]],
                d["qty"],
                d["tarif_saat_sewa"],
                d["kondisi_kembali"],
                d["denda_kerusakan"],
            ]
            for d in detail_sewa_list
        ],
    )

    append_inserts(
        "12. transaksi_petugas",
        "transaksi_petugas",
        ["id_sewa", "id_petugas"],
        [[id_s, ptg_ids[nm_p]] for id_s, nm_p in transaksi_petugas_list],
    )

    append_inserts(
        "13. transaksi_layanan",
        "transaksi_layanan",
        ["id_sewa", "id_layanan", "biaya_saat_sewa"],
        [[id_s, lyn_ids[nm_l], bi_l] for id_s, nm_l, bi_l in transaksi_layanan_list],
    )

    lines.extend(
        [
            "COMMIT;",
            "",
            "-- =============================================================================",
            "-- VERIFIKASI JUMLAH BARIS PER TABEL",
            "-- =============================================================================",
            "SELECT 'kategori_induk' AS tabel, COUNT(*) AS jumlah FROM kategori_induk",
            "UNION ALL SELECT 'kategori_alat', COUNT(*) FROM kategori_alat",
            "UNION ALL SELECT 'alat', COUNT(*) FROM alat",
            "UNION ALL SELECT 'kelengkapan_alat', COUNT(*) FROM kelengkapan_alat",
            "UNION ALL SELECT 'pelanggan', COUNT(*) FROM pelanggan",
            "UNION ALL SELECT 'pelanggan_telepon', COUNT(*) FROM pelanggan_telepon",
            "UNION ALL SELECT 'member', COUNT(*) FROM member",
            "UNION ALL SELECT 'petugas', COUNT(*) FROM petugas",
            "UNION ALL SELECT 'layanan_tambahan', COUNT(*) FROM layanan_tambahan",
            "UNION ALL SELECT 'transaksi_sewa', COUNT(*) FROM transaksi_sewa",
            "UNION ALL SELECT 'detail_sewa', COUNT(*) FROM detail_sewa",
            "UNION ALL SELECT 'transaksi_petugas', COUNT(*) FROM transaksi_petugas",
            "UNION ALL SELECT 'transaksi_layanan', COUNT(*) FROM transaksi_layanan",
            "UNION ALL SELECT 'log_perubahan_tarif', COUNT(*) FROM log_perubahan_tarif;",
            "",
        ]
    )

    OUTPUT_SQL.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT_SQL.write_text("\n".join(lines), encoding="utf-8")

    # Cetak ringkasan ETL + peta ID penting
    print("=== ETL BERHASIL (SELISIH Total_Bayar = Rp0 UNTUK 90 TRANSAKSI) ===")
    summary = [
        ("kategori_induk", len(ki_sorted)),
        ("kategori_alat", len(kat_sorted)),
        ("alat", len(alat_sorted)),
        ("kelengkapan_alat", len(kelengkapan_rows)),
        ("pelanggan", len(plg_sorted)),
        ("pelanggan_telepon", len(telepon_rows)),
        ("member", len(member_sorted)),
        ("petugas", len(ptg_sorted)),
        ("layanan_tambahan", len(lyn_sorted)),
        ("transaksi_sewa", len(transaksi_list)),
        ("detail_sewa", len(detail_sewa_list)),
        ("transaksi_petugas", len(transaksi_petugas_list)),
        ("transaksi_layanan", len(transaksi_layanan_list)),
        ("log_perubahan_tarif", 0),
    ]
    for tbl, cnt in summary:
        print(f"  {tbl:22s}: {cnt}")
    print(f"  Status transaksi      : Selesai={status_counts['Selesai']}, Dipinjam={status_counts['Dipinjam']}, Dibatalkan={status_counts['Dibatalkan']}")
    print(f"  Total Selesai         : Rp{total_selesai:,}")
    print("  Pendapatan per kategori (Selesai):")
    for k, v in sorted(rev_by_kat.items(), key=lambda kv: (-kv[1], kv[0])):
        print(f"    {k:24s}: Rp{v:>10,} ({len(tx_by_kat[k]):2d} tx, {unit_by_kat[k]:3d} unit)")
    print("  Peta ID Alat Kunci:")
    for key_name in [
        "GPS Garmin eTrex",
        "Gaiter Anti Pacet",
        "Crampon 10 Point",
        "Tenda Ultralight Solo",
        "Tenda Dome Eiger 2P",
        "Tenda Consina Magnum 4",
        "Tenda Keluarga Great Outdoor 6",
        "Carrier Osprey 65L",
        "Sleeping Bag Down -5C",
        "Hammock Single Ripstop",
    ]:
        print(f"    {alat_ids[key_name]} = {key_name} (stok={alat_info[key_name]['stok']}, status={alat_info[key_name]['status_alat']}, tarif={alat_info[key_name]['tarif_harian']})")
    print(f"  Output ditulis ke     : {OUTPUT_SQL}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
