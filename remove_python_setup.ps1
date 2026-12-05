# =====================================================================
#  remove_python_setup.ps1
#  setup_python.ps1 / setup_python.txt ile kurulanlari kaldirir (TEST ICIN).
#  Calistirmadan once Positron, JupyterLab ve diger PowerShell
#  pencerelerini kapatin.
#
#      powershell -ExecutionPolicy Bypass -File .\remove_python_setup.ps1
# =====================================================================

$inst = [Environment]::GetEnvironmentVariable("INSTALL_PATH", "User")
if (-not $inst) { $inst = "C:\tools" }
$uv = Join-Path $inst "uv\uv.exe"

# uv'nin Python ve onbellek klasorlerini uv silinmeden once ogren
$dirs = @()
if (Test-Path $uv) {
    $dirs += (& $uv python dir)
    $dirs += (& $uv cache dir)
    $dirs += (& $uv tool dir)
}

# 1. Kullanici PATH'inden cikar
$cikar = @((Join-Path $inst "uv"), (Join-Path $inst "quarto\bin"), "$env:APPDATA\TinyTeX\bin\windows")
$liste = @([Environment]::GetEnvironmentVariable("Path", "User") -split ";" |
           Where-Object { $_ -ne "" -and ($cikar -notcontains $_) })
[Environment]::SetEnvironmentVariable("Path", ($liste -join ";"), "User")
"PATH temizlendi."

# 2. Ortam degiskenleri
foreach ($v in "INSTALL_PATH", "WORK_PATH", "TEXLIVE_PREFER_OWN") {
    [Environment]::SetEnvironmentVariable($v, $null, "User")
}
"Ortam degiskenleri silindi."

# 3. Klasorler
$dirs += @(
    (Join-Path $inst "uv"),
    (Join-Path $inst "quarto"),
    "$env:APPDATA\TinyTeX",
    "$env:APPDATA\uv",
    "$env:LOCALAPPDATA\uv",
    "$env:LOCALAPPDATA\quarto"
)
foreach ($d in ($dirs | Select-Object -Unique)) {
    if ($d -and (Test-Path $d)) {
        Remove-Item $d -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path $d) { "SILINEMEDI (acik bir program kullaniyor olabilir): $d" }
        else { "Silindi: $d" }
    }
}

# 4. uv'nin .local\bin altina koydugu python kisayollari
Get-ChildItem "$env:USERPROFILE\.local\bin\python*.exe" -ErrorAction SilentlyContinue |
    ForEach-Object { Remove-Item $_.FullName -Force; "Silindi: $($_.FullName)" }

# 5. install_path bos kaldiysa onu da sil (C:\work'e dokunulmaz)
if ((Test-Path $inst) -and -not (Get-ChildItem $inst -Force)) {
    Remove-Item $inst -Force; "Silindi: $inst"
}

"Bitti. Positron'u da kaldirmak isterseniz: Ayarlar > Uygulamalar > Positron > Kaldir."
"PowerShell'i KAPATIP YENIDEN ACIN."
