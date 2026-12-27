<#
.SYNOPSIS
    Membangun ulang database db_rental_hiking bersih dari nol pada XAMPP MariaDB 10.4.32.
.PARAMETER ApplyTendaRaise
    Jika diset, menjalankan sql/06_demo_kenaikan_tenda.sql setelah Phase 4.
.PARAMETER SkipSeedRegen
    Jika diset, melewati pemanggilan scripts/generate_seed.py dan langsung memakai sql/02_seed_data.sql.
.PARAMETER RunTests
    Jika diset, menjalankan scripts/verify_all.py setelah build selesai.
#>
param(
    [switch]$ApplyTendaRaise,
    [switch]$SkipSeedRegen,
    [switch]$RunTests
)

$ErrorActionPreference = "Stop"

$RootDir   = Split-Path -Parent $PSScriptRoot
$SqlDir    = Join-Path $RootDir "sql"
$ScriptDir = Join-Path $RootDir "scripts"
$MysqlExe  = "C:\xampp\mysql\bin\mysql.exe"

if (-not (Test-Path $MysqlExe)) {
    throw "mysql.exe XAMPP tidak ditemukan di $MysqlExe"
}

function Invoke-SqlFile {
    param([string]$FilePath)
    if (-not (Test-Path $FilePath)) {
        throw "File SQL tidak ditemukan: $FilePath"
    }
    Write-Host "[SQL] Menjalankan $(Split-Path -Leaf $FilePath) ..." -ForegroundColor Cyan
    $content = Get-Content -Raw -Encoding UTF8 $FilePath
    $content | & $MysqlExe -u root --default-character-set=utf8mb4
    if ($LASTEXITCODE -ne 0) {
        throw "Gagal mengeksekusi $FilePath (exit code $LASTEXITCODE)"
    }
}

Write-Host "=== BUILD ULANG db_rental_hiking (XAMPP MariaDB 10.4.32) ===" -ForegroundColor Green

# 1. Cek koneksi MariaDB
$ver = & $MysqlExe -u root -N -e "SELECT VERSION();"
if ($LASTEXITCODE -ne 0) {
    throw "Tidak dapat terhubung ke MariaDB 10.4.32 di localhost:3306. Pastikan MySQL XAMPP aktif."
}
Write-Host "[OK] Terhubung ke MariaDB versi: $ver" -ForegroundColor Green

# 2. Opsional regenerasi 02_seed_data.sql dari Excel
if (-not $SkipSeedRegen) {
    Write-Host "[ETL] Menjalankan generate_seed.py ..." -ForegroundColor Cyan
    & python (Join-Path $ScriptDir "generate_seed.py")
    if ($LASTEXITCODE -ne 0) {
        throw "generate_seed.py gagal (exit code $LASTEXITCODE)"
    }
}

# 3. Reset bersih database
Write-Host "[RESET] DROP DATABASE IF EXISTS db_rental_hiking;" -ForegroundColor Yellow
& $MysqlExe -u root -e "DROP DATABASE IF EXISTS db_rental_hiking;"
if ($LASTEXITCODE -ne 0) {
    throw "Gagal melakukan DROP DATABASE db_rental_hiking"
}

# 4. Eksekusi berurutan 01 -> 02 -> 03 -> 04
Invoke-SqlFile (Join-Path $SqlDir "01_schema_db_rental_hiking.sql")
Invoke-SqlFile (Join-Path $SqlDir "02_seed_data.sql")
Invoke-SqlFile (Join-Path $SqlDir "03_alter_views_index.sql")
Invoke-SqlFile (Join-Path $SqlDir "04_triggers_procedures_txn.sql")

# 5. Opsional kenaikan tarif 10% kategori Tenda
if ($ApplyTendaRaise) {
    Invoke-SqlFile (Join-Path $SqlDir "06_demo_kenaikan_tenda.sql")
}

Write-Host "=== BUILD db_rental_hiking SELESAI & BERSIH ===" -ForegroundColor Green

# 6. Opsional jalankan suite pengujian otomatis
if ($RunTests) {
    Write-Host "[TEST] Menjalankan verify_all.py ..." -ForegroundColor Cyan
    & python (Join-Path $ScriptDir "verify_all.py")
    if ($LASTEXITCODE -ne 0) {
        throw "verify_all.py mendeteksi kegagalan test (exit code $LASTEXITCODE)"
    }
}
