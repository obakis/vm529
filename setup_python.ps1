# =====================================================================
#  setup_python.ps1
#  uv + Python + Quarto + TinyTeX kurulumu (Windows, admin gerekmez)
#
#  Calistirmak icin (dosyanin bulundugu klasorde, normal PowerShell):
#      powershell -ExecutionPolicy Bypass -File .\setup_python.ps1
#
#  Betik tekrar calistirilabilir: kurulu olanlari atlar.
#  Positron elle kurulur (betik sonunda indirme sayfasi acilir).
# =====================================================================

# ---- Degistirilebilir ayarlar ---------------------------------------
$install_path   = "C:\tools"                  # araclarin kurulacagi klasor
$work_path      = "C:\work"                   # ders klasorlerinin klasoru
$fallback_inst  = "$env:ProgramData\tools"    # C:\ yazilamazsa
$fallback_work  = "$env:USERPROFILE\work"
$python_version = "3.14"
$tinytex_timeout_sec = 900                    # TinyTeX icin en fazla bekleme
# ---------------------------------------------------------------------

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Say($msg)  { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Ok($msg)   { Write-Host "    [OK] $msg" -ForegroundColor Green }
function Warn($msg) { Write-Host "    [!]  $msg" -ForegroundColor Yellow }

# ---- 1. install_path / work_path ------------------------------------
Say "1/6 Klasorler"
try {
    New-Item -ItemType Directory -Force $install_path, $work_path | Out-Null
    $t = Join-Path $install_path "yazma_testi.txt"
    Set-Content $t "ok"
    Remove-Item $t
} catch {
    Warn "$install_path yazilamadi; yedek klasorler kullaniliyor."
    $install_path = $fallback_inst
    $work_path    = $fallback_work
    New-Item -ItemType Directory -Force $install_path, $work_path | Out-Null
}
[Environment]::SetEnvironmentVariable("INSTALL_PATH", $install_path, "User")
[Environment]::SetEnvironmentVariable("WORK_PATH", $work_path, "User")
$env:INSTALL_PATH = $install_path
$env:WORK_PATH    = $work_path
Ok "install_path = $install_path"
Ok "work_path    = $work_path"

# ---- 2. uv ------------------------------------------------------------
Say "2/6 uv"
$uv = Join-Path $install_path "uv\uv.exe"
if (Test-Path $uv) {
    Ok "zaten kurulu: $uv"
} else {
    $env:UV_INSTALL_DIR = Join-Path $install_path "uv"
    powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://astral.sh/uv/install.ps1 | iex"
    if (-not (Test-Path $uv)) { throw "uv kurulamadi." }
    Ok "kuruldu: $uv"
}

# ---- 3. Python ----------------------------------------------------------
Say "3/6 Python $python_version"
& $uv python install $python_version
& $uv run --no-project --python $python_version python --version
Warn "'.local\bin is not on your PATH' uyarisini onemsemeyin."

# ---- 4. Quarto ----------------------------------------------------------
Say "4/6 Quarto"
$quarto_dir = Join-Path $install_path "quarto"
$quarto = Join-Path $quarto_dir "bin\quarto.exe"
if (Test-Path $quarto) {
    Ok "zaten kurulu: $quarto"
} else {
    $rel = Invoke-RestMethod "https://api.github.com/repos/quarto-dev/quarto-cli/releases/latest" -UseBasicParsing
    $asset = $rel.assets | Where-Object { $_.name -like "quarto-*-win.zip" } | Select-Object -First 1
    if (-not $asset) { throw "Quarto ZIP dosyasi bulunamadi." }
    $zip = Join-Path $env:TEMP $asset.name
    Write-Host "    indiriliyor: $($asset.name)"
    Invoke-WebRequest $asset.browser_download_url -OutFile $zip -UseBasicParsing
    Expand-Archive -Path $zip -DestinationPath $quarto_dir -Force
    if (-not (Test-Path $quarto)) {
        # ZIP ara bir klasor icerdiyse icerigi bir ust klasore tasi
        $sub = Get-ChildItem $quarto_dir -Directory | Where-Object { Test-Path (Join-Path $_.FullName "bin\quarto.exe") } | Select-Object -First 1
        if ($sub) {
            Get-ChildItem $sub.FullName | Move-Item -Destination $quarto_dir -Force
            Remove-Item $sub.FullName -Recurse -Force
        }
    }
    if (-not (Test-Path $quarto)) { throw "Quarto kurulamadi." }
    Ok "kuruldu: $quarto"
}

# ---- 5. TinyTeX ---------------------------------------------------------
Say "5/6 TinyTeX"
$env:TEXLIVE_PREFER_OWN = "1"
[Environment]::SetEnvironmentVariable("TEXLIVE_PREFER_OWN", "1", "User")
$tinytex_bin = Join-Path $env:APPDATA "TinyTeX\bin\windows"
if (Test-Path (Join-Path $tinytex_bin "xelatex.exe")) {
    Ok "zaten kurulu: $tinytex_bin"
} else {
    Write-Host "    kuruluyor (birkac dakika surebilir)..."
    $p = Start-Process -FilePath $quarto -ArgumentList "install", "tinytex", "--no-prompt" -NoNewWindow -PassThru
    $p | Wait-Process -Timeout $tinytex_timeout_sec -ErrorAction SilentlyContinue
    if (-not $p.HasExited) {
        Warn "Zaman asimi; kurulum sureci durduruluyor."
        $p | Stop-Process -Force -ErrorAction SilentlyContinue
        Get-Process | Where-Object { $_.Path -like "$env:APPDATA\TinyTeX*" } | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path (Join-Path $tinytex_bin "xelatex.exe")) { Ok "kuruldu: $tinytex_bin" }
    else { Warn "TinyTeX kurulamadi. PDF ciktisi icin hocaya danisin." }
}

# ---- 6. Kullanici PATH'i -------------------------------------------------
Say "6/6 Kullanici PATH'i"
$ekle = @((Join-Path $install_path "uv"), (Join-Path $quarto_dir "bin"), $tinytex_bin)
$liste = @([Environment]::GetEnvironmentVariable("Path", "User") -split ";" | Where-Object { $_ -ne "" })
$degisti = $false
foreach ($y in $ekle) {
    if (-not (Test-Path $y)) { Warn "klasor yok, atlandi: $y"; continue }
    if ($liste -notcontains $y) { $liste += $y; $degisti = $true; Ok "eklendi: $y" }
    else { Ok "zaten var: $y" }
}
if ($degisti) { [Environment]::SetEnvironmentVariable("Path", ($liste -join ";"), "User") }

# ---- Positron ---------------------------------------------------------------
Say "Positron"
$pos = Get-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* -ErrorAction SilentlyContinue |
       Where-Object { $_.DisplayName -like "*Positron*" } | Select-Object -First 1
if ($pos) {
    Ok "zaten kurulu: $($pos.DisplayName) $($pos.DisplayVersion)"
} else {
    Warn "Positron kurulu degil. Indirme sayfasi aciliyor: Windows 'User' kurulumunu secin."
    Start-Process "https://positron.posit.co/download"
}

# ---- Ozet ---------------------------------------------------------------------
Say "Bitti. PowerShell'i KAPATIP YENIDEN ACIN, sonra kontrol edin:"
Write-Host "    uv --version"
Write-Host "    quarto --version"
Write-Host "    quarto check"
