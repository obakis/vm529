#!/usr/bin/env bash
# =====================================================================
#  setup_python.sh
#  uv + Python + Quarto + TinyTeX kurulumu (macOS ve Linux, sifre gerekmez)
#
#  Calistirmak icin (dosyanin bulundugu klasorde, Terminal'de):
#      bash setup_python.sh
#
#  Betik tekrar calistirilabilir: kurulu olanlari atlar.
#  Positron elle kurulur (betik sonunda indirme sayfasi acilir).
# =====================================================================

# ---- Degistirilebilir ayarlar ---------------------------------------
install_path="$HOME/tools"      # Quarto'nun kurulacagi klasor
work_path="$HOME/work"          # ders klasorlerinin klasoru
python_version="3.14"
# ---------------------------------------------------------------------

set -e

say()  { printf '\n==> %s\n' "$1"; }
ok()   { printf '    [OK] %s\n' "$1"; }
warn() { printf '    [!]  %s\n' "$1"; }

os="$(uname -s)"
arch="$(uname -m)"

# Kabuk ayar dosyalari (PATH satirlari buraya eklenir)
rc_files=()
case "$(basename "${SHELL:-}")" in
    zsh)  rc_files+=("$HOME/.zshrc") ;;
    bash) if [ "$os" = "Darwin" ]; then rc_files+=("$HOME/.bash_profile"); else rc_files+=("$HOME/.bashrc"); fi ;;
esac
[ "$os" = "Darwin" ] && rc_files+=("$HOME/.zshrc")
[ "$os" = "Linux" ]  && rc_files+=("$HOME/.bashrc")

add_path() {   # $1: klasor
    local line="export PATH=\"$1:\$PATH\""
    local rc
    for rc in $(printf '%s\n' "${rc_files[@]}" | sort -u); do
        touch "$rc"
        if grep -qF "$line" "$rc"; then ok "zaten var ($rc): $1"
        else printf '\n%s\n' "$line" >> "$rc"; ok "eklendi ($rc): $1"; fi
    done
    export PATH="$1:$PATH"
}

# ---- 1. Klasorler ----------------------------------------------------
say "1/6 Klasorler"
mkdir -p "$install_path" "$work_path"
ok "install_path = $install_path"
ok "work_path    = $work_path"

# ---- 2. uv -------------------------------------------------------------
say "2/6 uv"
export PATH="$HOME/.local/bin:$PATH"
if command -v uv >/dev/null 2>&1; then
    ok "zaten kurulu: $(command -v uv)"
else
    curl -LsSf https://astral.sh/uv/install.sh | sh
    command -v uv >/dev/null 2>&1 || { echo "uv kurulamadi."; exit 1; }
    ok "kuruldu: $(command -v uv)"
fi

# ---- 3. Python -----------------------------------------------------------
say "3/6 Python $python_version"
uv python install "$python_version"
uv run --no-project --python "$python_version" python --version

# ---- 4. Quarto -----------------------------------------------------------
say "4/6 Quarto"
quarto_dir="$install_path/quarto"
quarto="$quarto_dir/bin/quarto"
if [ -x "$quarto" ]; then
    ok "zaten kurulu: $quarto"
else
    case "$os-$arch" in
        Darwin-*)               pattern="macos.tar.gz" ;;
        Linux-x86_64)           pattern="linux-amd64.tar.gz" ;;
        Linux-aarch64|Linux-arm64) pattern="linux-arm64.tar.gz" ;;
        *) echo "Desteklenmeyen sistem: $os-$arch"; exit 1 ;;
    esac
    url="$(curl -fsSL https://api.github.com/repos/quarto-dev/quarto-cli/releases/latest \
          | grep -o '"browser_download_url": *"[^"]*"' \
          | grep -- "$pattern" | head -n 1 | sed 's/.*"\(https[^"]*\)"/\1/')"
    [ -n "$url" ] || { echo "Quarto indirme adresi bulunamadi."; exit 1; }
    tmp="$(mktemp -d)"
    echo "    indiriliyor: $(basename "$url")"
    curl -fL --progress-bar -o "$tmp/quarto.tar.gz" "$url"
    mkdir -p "$quarto_dir"
    tar -xzf "$tmp/quarto.tar.gz" -C "$quarto_dir"
    if [ ! -x "$quarto" ]; then
        # arsiv ara bir klasor icerdiyse icerigi bir ust klasore tasi
        sub="$(find "$quarto_dir" -mindepth 1 -maxdepth 1 -type d -exec test -x '{}/bin/quarto' ';' -print | head -n 1)"
        if [ -n "$sub" ]; then
            (shopt -s dotglob; mv "$sub"/* "$quarto_dir"/)
            rmdir "$sub"
        fi
    fi
    rm -rf "$tmp"
    [ -x "$quarto" ] || { echo "Quarto kurulamadi."; exit 1; }
    ok "kuruldu: $quarto"
fi

# ---- 5. TinyTeX ----------------------------------------------------------
say "5/6 TinyTeX"
if [ "$os" = "Darwin" ]; then tinytex_root="$HOME/Library/TinyTeX"; else tinytex_root="$HOME/.TinyTeX"; fi
find_tinytex_bin() { find "$tinytex_root/bin" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | head -n 1; }
tinytex_bin="$(find_tinytex_bin)"
if [ -n "$tinytex_bin" ] && [ -x "$tinytex_bin/xelatex" ]; then
    ok "zaten kurulu: $tinytex_bin"
else
    echo "    kuruluyor (birkac dakika surebilir)..."
    "$quarto" install tinytex --no-prompt || warn "quarto install tinytex hata verdi."
    tinytex_bin="$(find_tinytex_bin)"
    if [ -n "$tinytex_bin" ] && [ -x "$tinytex_bin/xelatex" ]; then ok "kuruldu: $tinytex_bin"
    else warn "TinyTeX kurulamadi. PDF ciktisi icin hocaya danisin."; tinytex_bin=""; fi
fi

# ---- 6. PATH -------------------------------------------------------------
say "6/6 PATH"
add_path "$quarto_dir/bin"
[ -n "$tinytex_bin" ] && add_path "$tinytex_bin"

# ---- Positron --------------------------------------------------------------
say "Positron"
if [ "$os" = "Darwin" ] && [ -d "/Applications/Positron.app" -o -d "$HOME/Applications/Positron.app" ]; then
    ok "zaten kurulu"
elif [ "$os" = "Linux" ] && command -v positron >/dev/null 2>&1; then
    ok "zaten kurulu: $(command -v positron)"
else
    warn "Positron kurulu degil: https://positron.posit.co/download"
    if [ "$os" = "Darwin" ]; then open "https://positron.posit.co/download" || true
    else xdg-open "https://positron.posit.co/download" >/dev/null 2>&1 || true; fi
fi

# ---- Ozet --------------------------------------------------------------------
say "Bitti. Terminal'i KAPATIP YENIDEN ACIN, sonra kontrol edin:"
echo "    uv --version"
echo "    quarto --version"
echo "    quarto check"
