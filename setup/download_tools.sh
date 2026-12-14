#!/usr/bin/env bash
# ==============================================================================
# BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Letöltő Script (Modellek és Binárisok)
# BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Downloader Script (GGUF Models and llama.cpp Binaries)
#
# HU: Letölti a kiválasztott GGUF modelleket és a futtató binárisokat (Linux + Win)
# EN: Downloads selected GGUF models and executable binaries (Linux + Windows PE)
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BIN_DIR="$BASE_DIR/bin"
MODELS_DIR="$BASE_DIR/models"

mkdir -p "$BIN_DIR" "$MODELS_DIR"

show_download_help() {
    cat <<EOF
BM_SmallLM :: SysAdmin Rescue – Setup & Downloader

Használat / Usage:
  bash setup/download_tools.sh [opciók / options]

Modellcsomagok / Model bundles:
  --full | --all         Mind a 8 alapértelmezett modell (~7.8 GB) + LM Studio (--all)
  general_llama          Általános + Llama 3 csomag (~4.0 GB)
  standard               Közepes mentőcsomag (~2.0 GB)
  --gemma                Csak Gemma modellek (~2.4 GB)
  --ultra                Csak SmolLM2-360M (~271 MB)
  --custom               Egyenkénti válogatás / Pick missing models one-by-one
  --skip-models          Modellek kihagyása / Skip model downloads

Binárisok & eszközök / Binaries & tools:
  --skip-bins            Binárisok kihagyása / Skip llama.cpp binaries
  --force-bins           Mind a 4 llama-* mappa frissítése / Force update binaries
  --with-lmstudio        LM Studio Linux AppImage letöltése / Download AppImage

Offline / állapot ellenőrzés / Inspection & updates:
  --list                 Helyi modellek és binárisok listázása / List local assets
  --verify               Offline épségellenőrzés (GGUF fejléc + bináris futásteszt)
  --check-updates        Csak olvasásra ellenőrzi a legújabb llama.cpp kiadást
  -h, --help             Súgó / Show this help
EOF
}

run_offline_list() {
    echo "=== Modellek / GGUF Models ($MODELS_DIR) ==="
    local found_m=0
    while IFS= read -r -d $'\0' gf; do
        found_m=1
        local sz_mb
        sz_mb=$(du -m "$gf" 2>/dev/null | awk '{print $1}' || echo "?")
        echo "  [+] ${gf#"$MODELS_DIR"/} (${sz_mb} MB)"
    done < <(find "$MODELS_DIR" -type f -name "*.gguf" -print0 2>/dev/null | sort -z)
    [ "$found_m" -eq 0 ] && echo "  [ ] (nincs GGUF modell / no GGUF models)"

    echo ""
    echo "=== Binárisok / Binaries ($BIN_DIR) ==="
    for v in llama-tux-cpu llama-tux-vulkan; do
        if [ -s "$BIN_DIR/$v/llama-cli" ]; then
            echo "  [+] $v/llama-cli"
        else
            echo "  [ ] $v (hiányzik / missing)"
        fi
    done
    for v in llama-win-cpu llama-win-vulkan; do
        if [ -s "$BIN_DIR/$v/llama-cli.exe" ]; then
            echo "  [+] $v/llama-cli.exe"
        else
            echo "  [ ] $v (hiányzik / missing)"
        fi
    done
    if [ -s "$BASE_DIR/lmstudio/LM-Studio-x64.AppImage" ]; then
        echo "  [+] lmstudio/LM-Studio-x64.AppImage"
    fi
}

run_offline_verify() {
    echo "=== Offline Integritás Ellenőrzés / Offline Integrity Check ==="
    local errs=0
    local checked_models=0
    while IFS= read -r -d $'\0' gf; do
        checked_models=$((checked_models + 1))
        local hdr sz_bytes
        hdr=$(head -c 4 "$gf" 2>/dev/null | tr -cd 'A-Za-z0-9' || true)
        sz_bytes=$(wc -c < "$gf" 2>/dev/null || echo 0)
        if [ "$hdr" != "GGUF" ]; then
            echo "  [!] HIBÁS FEJLÉC / INVALID GGUF MAGIC: ${gf#"$MODELS_DIR"/} (got: '$hdr')"
            errs=$((errs + 1))
        elif [ "$sz_bytes" -lt 50000000 ]; then
            echo "  [!] TÚL KICSI / TRUNCATED GGUF (<50 MB): ${gf#"$MODELS_DIR"/} ($sz_bytes bytes)"
            errs=$((errs + 1))
        else
            echo "  [OK] GGUF: ${gf#"$MODELS_DIR"/} ($((sz_bytes / 1048576)) MB)"
        fi
    done < <(find "$MODELS_DIR" -type f -name "*.gguf" -print0 2>/dev/null | sort -z)
    if [ "$checked_models" -eq 0 ]; then
        echo "  [i] Nincs GGUF modell a $MODELS_DIR mappában."
    fi

    for v in llama-tux-cpu llama-tux-vulkan; do
        local b="$BIN_DIR/$v/llama-cli"
        if [ -s "$b" ]; then
            local tmp_v="/tmp/bm_verify_$v"
            rm -rf "$tmp_v" && mkdir -p "$tmp_v"
            cp -fL "$b" "$tmp_v/llama-cli"
            find "$BIN_DIR/$v" -maxdepth 1 \( -type f -o -type l \) -name "*.so*" -exec cp -fL {} "$tmp_v/" \; 2>/dev/null || true
            chmod +x "$tmp_v/llama-cli" 2>/dev/null || true
            if LD_LIBRARY_PATH="$tmp_v:${LD_LIBRARY_PATH:-}" "$tmp_v/llama-cli" --version >/dev/null 2>&1; then
                echo "  [OK] Linux binary runnable: bin/$v/llama-cli"
            else
                echo "  [!] FUTÁSI HIBA / BINARY FAILED (--version): bin/$v/llama-cli"
                errs=$((errs + 1))
            fi
            rm -rf "$tmp_v"
        fi
    done
    for v in llama-win-cpu llama-win-vulkan; do
        local w="$BIN_DIR/$v/llama-cli.exe"
        if [ -s "$w" ]; then
            local mz
            mz=$(head -c 2 "$w" 2>/dev/null | tr -cd 'A-Za-z' || true)
            if [ "$mz" = "MZ" ]; then
                echo "  [OK] Windows PE header (MZ): bin/$v/llama-cli.exe"
            else
                echo "  [!] ÉRVÉNYTELEN EXE / INVALID PE HEADER: bin/$v/llama-cli.exe"
                errs=$((errs + 1))
            fi
        fi
    done
    [ "$errs" -eq 0 ] && { echo "[+] Minden ellenőrzött fájl ép / All checked files valid."; return 0; }
    echo "[!] Figyelem / Error: $errs hiba észlelve / error(s) found!"
    return 1
}

run_check_updates() {
    echo "=== llama.cpp Kiadás Ellenőrzés / Release Version Check ==="
    local latest_tag=""
    if command -v curl >/dev/null 2>&1; then
        latest_tag=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/ggml-org/llama.cpp/releases/latest" 2>/dev/null | sed 's#.*/##' || true)
    elif command -v wget >/dev/null 2>&1; then
        latest_tag=$(wget --spider -S "https://github.com/ggml-org/llama.cpp/releases/latest" 2>&1 | grep -i "^[[:space:]]*Location:" | tail -n 1 | awk '{print $2}' | tr -d '\r' | sed 's#.*/##' || true)
    fi
    if [ -z "$latest_tag" ] || [ "$latest_tag" = "latest" ]; then
        echo "[!] Nem sikerült lekérdezni a GitHub legújabb verzióját (offline?)."
        return 1
    fi
    echo "[+] Legújabb upstream kiadás / Latest upstream release: $latest_tag"
    for v in llama-tux-cpu llama-tux-vulkan; do
        local b="$BIN_DIR/$v/llama-cli"
        if [ -s "$b" ]; then
            local tmp_c="/tmp/bm_chk_$v"
            rm -rf "$tmp_c" && mkdir -p "$tmp_c"
            cp -fL "$b" "$tmp_c/llama-cli"
            find "$BIN_DIR/$v" -maxdepth 1 \( -type f -o -type l \) -name "*.so*" -exec cp -fL {} "$tmp_c/" \; 2>/dev/null || true
            chmod +x "$tmp_c/llama-cli" 2>/dev/null || true
            local ver_out
            ver_out=$(LD_LIBRARY_PATH="$tmp_c:${LD_LIBRARY_PATH:-}" "$tmp_c/llama-cli" --version 2>&1 | head -n 2 | tr '\n' ' ' || echo "ismeretlen")
            rm -rf "$tmp_c"
            echo "  [*] Helyi $v: $ver_out"
        else
            echo "  [ ] Helyi $v: nincs telepítve / not installed"
        fi
    done
    return 0
}

MODE=""
SKIP_BINS=0
FORCE_BINS=0
DOWNLOAD_LMS_ARG=""
ACTION_MODE=""

for arg in "$@"; do
    case "$arg" in
        -h|--help) ACTION_MODE="help" ;;
        --list) ACTION_MODE="list" ;;
        --verify) ACTION_MODE="verify" ;;
        --check-updates) ACTION_MODE="check-updates" ;;
        --models-only|--skip-bins) SKIP_BINS=1 ;;
        --binaries-only|--skip-models) MODE="none" ;;
        --force-bins) FORCE_BINS=1 ;;
        --all|--with-lmstudio) DOWNLOAD_LMS_ARG="y"; [ -z "$MODE" ] && [ "$arg" = "--all" ] && MODE="full" ;;
        --custom) MODE="custom" ;;
        full|--full|standard|general_llama|gemma_only|--gemma|llama_only|ultra|--ultra|none|skip) MODE="$arg" ;;
        *)
            echo "[!] Ismeretlen kapcsoló / Unknown option: $arg (próbáld / try: --help)" >&2
            exit 1
            ;;
    esac
done

case "$ACTION_MODE" in
    help) show_download_help; exit 0 ;;
    list) run_offline_list; exit 0 ;;
    verify) run_offline_verify; exit $? ;;
    check-updates) run_check_updates; exit $? ;;
esac

# HU: 0. Nyelvválasztás / EN: 0. Language selection
SELECTED_LANG="hu"
if [ -t 0 ] && [ "$#" -eq 0 ]; then
    echo "=========================================================="
    echo "  Válasszon nyelvet / Choose a language:"
    echo "  [1] Magyar (HU) [Alapértelmezett / Default in 5s]"
    echo "  [2] English (EN)"
    echo "=========================================================="
    read -t 5 -r -p "Választás / Choice (1/2, default: 1): " USER_LANG || USER_LANG="1"
    if [ "$USER_LANG" = "2" ] || [ "$USER_LANG" = "en" ] || [ "$USER_LANG" = "EN" ]; then
        SELECTED_LANG="en"
    fi
fi

echo "=========================================================="
if [ "$SELECTED_LANG" = "en" ]; then
    echo "  BM_SmallLM :: SysAdmin Rescue – Setup & Downloader    "
else
    echo "  BM_SmallLM :: SysAdmin Rescue – letöltés és előkészítés "
fi
echo "=========================================================="

DOWNLOAD_CMD=""
if command -v curl >/dev/null 2>&1; then
    DOWNLOAD_CMD="curl -L -f --progress-bar -o"
elif command -v wget >/dev/null 2>&1; then
    DOWNLOAD_CMD="wget -q --show-progress -O"
else
    echo "[!] Hiba / Error: Neither 'curl' nor 'wget' found on system!"
    exit 1
fi

# 1. GGUF Modellek letöltése / Download GGUF Models
# Támogatott és tesztelt modellek 64–128 GB-os Ventoy pendrive-hoz (~7.8 GB teljes modellcsomag):
# Supported and tested models for 64–128 GB Ventoy USB drives (~7.8 GB full bundle):
# - Qwen2.5-1.5B-Instruct (~986 MB): Általános feladatok, kiemelkedő magyar nyelv / General, high multilingual accuracy
# - Qwen2.5-Coder-1.5B-Instruct (~986 MB): Kifejezetten szkript- és parancsgenerálás / Command & script generation
# - Llama-3.2-1B-Instruct (~770 MB): Meta szupergyors, ultra-hatékony kompakt modell / Meta ultra-fast compact
# - Llama-3.2-3B-Instruct (~2.02 GB): Csúcskategóriás 3B intelligencia modern gépekhez / Flagship 3B intelligence
# - Gemma-3-1B-Instruct (~806 MB): Google új generációs kompakt Gemma 3 modellje / Google next-gen compact Gemma 3
# - Gemma-2-2B-Instruct (~1.63 GB): Google Gemma 2 2B Instruct (~3 GB RAM-igény) / Google Gemma 2 2B Instruct
# - Qwen2.5-0.5B-Instruct (~398 MB): Kompakt modell 2-4 GB RAM-hoz / Compact model for 2-4 GB RAM
# - SmolLM2-360M-Instruct (~271 MB): Ultra-könnyű mikromodell 1-2 GB RAM-hoz / Ultra-light for 1-2 GB legacy PCs

URL_QWEN_1_5B="https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf"
FILE_QWEN_1_5B="$MODELS_DIR/Qwen/Qwen2.5-1.5B-Instruct-GGUF/qwen2.5-1.5b-instruct-q4_k_m.gguf"

URL_QWEN_CODER_1_5B="https://huggingface.co/Qwen/Qwen2.5-Coder-1.5B-Instruct-GGUF/resolve/main/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf"
FILE_QWEN_CODER_1_5B="$MODELS_DIR/Qwen/Qwen2.5-Coder-1.5B-Instruct-GGUF/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf"

URL_LLAMA_1B="https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf"
FILE_LLAMA_1B="$MODELS_DIR/bartowski/Llama-3.2-1B-Instruct-GGUF/llama-3.2-1b-instruct-q4_k_m.gguf"

URL_LLAMA_3B="https://huggingface.co/bartowski/Llama-3.2-3B-Instruct-GGUF/resolve/main/Llama-3.2-3B-Instruct-Q4_K_M.gguf"
FILE_LLAMA_3B="$MODELS_DIR/bartowski/Llama-3.2-3B-Instruct-GGUF/llama-3.2-3b-instruct-q4_k_m.gguf"

URL_GEMMA3_1B="https://huggingface.co/lmstudio-community/gemma-3-1b-it-GGUF/resolve/main/gemma-3-1b-it-Q4_K_M.gguf"
FILE_GEMMA3_1B="$MODELS_DIR/lmstudio-community/gemma-3-1b-it-GGUF/gemma-3-1b-it-Q4_K_M.gguf"

URL_GEMMA2_2B="https://huggingface.co/bartowski/gemma-2-2b-it-GGUF/resolve/main/gemma-2-2b-it-Q4_K_M.gguf"
FILE_GEMMA2_2B="$MODELS_DIR/bartowski/gemma-2-2b-it-GGUF/gemma-2-2b-it-Q4_K_M.gguf"

URL_QWEN_0_5B="https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf"
FILE_QWEN_0_5B="$MODELS_DIR/Qwen/Qwen2.5-0.5B-Instruct-GGUF/qwen2.5-0.5b-instruct-q4_k_m.gguf"

URL_SMOL_360M="https://huggingface.co/bartowski/SmolLM2-360M-Instruct-GGUF/resolve/main/SmolLM2-360M-Instruct-Q4_K_M.gguf"
FILE_SMOL_360M="$MODELS_DIR/bartowski/SmolLM2-360M-Instruct-GGUF/smollm2-360m-instruct-q4_k_m.gguf"

# HU: LM Studio megköveteli a 2-szintes models/<publisher>/<repo>/<file>.gguf mappaszerkezetet!
#     Ha egy régi letöltésből még laposan a models/-ban van a fájl, áthelyezzük oda automatikusan.
# EN: LM Studio requires 2-level models/<publisher>/<repo>/<file>.gguf hierarchy; auto-migrate flat files.
has_existing_model() {
    local target="$1"
    if [ -s "$target" ]; then
        return 0
    fi
    local match
    match=$(find "$MODELS_DIR" -maxdepth 3 -type f -iname "$(basename "$target")" -size +0c 2>/dev/null | head -n 1 || true)
    if [ -n "$match" ]; then
        if [ "$match" != "$target" ] && [ "$(dirname "$match")" = "$MODELS_DIR" ]; then
            mkdir -p "$(dirname "$target")"
            if mv -f "$match" "$target" 2>/dev/null; then
                echo "[*] Migrated for LM Studio compatibility: $(basename "$match") -> ${target#"$MODELS_DIR"/}"
            fi
        fi
        return 0
    fi
    return 1
}

download_model() {
    local target="$1"
    local url="$2"
    local desc="$3"
    if has_existing_model "$target"; then
        echo "[+] Exists / Már létezik (kihagyva): $(basename "$target")"
    else
        echo "[*] Downloading / Letöltés: $desc..."
        echo "    URL: $url"
        mkdir -p "$(dirname "$target")"
        # HU: Letöltés .part fájlba, majd átnevezés - így a megszakadt
        #     letöltés nem hagy félkész, „érvényesnek” látszó fájlt.
        # EN: Download to .part then rename - an interrupted download never
        #     leaves a half-written file that looks valid.
        rm -f "$target.part"
        if $DOWNLOAD_CMD "$target.part" "$url"; then
            mv -f "$target.part" "$target"
            echo "[+] Complete / Letöltve: $(basename "$target")"
        else
            rm -f "$target.part"
            echo "[!] ERROR / HIBA: Failed to download $(basename "$target") from $url"
            return 0
        fi
    fi
}

prompt_custom_models() {
    local -a items=(
        "$FILE_QWEN_1_5B|$URL_QWEN_1_5B|Qwen2.5-1.5B-Instruct (~986 MB)"
        "$FILE_QWEN_CODER_1_5B|$URL_QWEN_CODER_1_5B|Qwen2.5-Coder-1.5B-Instruct (~986 MB)"
        "$FILE_LLAMA_1B|$URL_LLAMA_1B|Llama-3.2-1B-Instruct (~770 MB)"
        "$FILE_LLAMA_3B|$URL_LLAMA_3B|Llama-3.2-3B-Instruct (~2.02 GB)"
        "$FILE_GEMMA3_1B|$URL_GEMMA3_1B|Gemma-3-1B-Instruct (~806 MB)"
        "$FILE_GEMMA2_2B|$URL_GEMMA2_2B|Gemma-2-2B-Instruct (~1.63 GB)"
        "$FILE_QWEN_0_5B|$URL_QWEN_0_5B|Qwen2.5-0.5B-Instruct (~398 MB)"
        "$FILE_SMOL_360M|$URL_SMOL_360M|SmolLM2-360M-Instruct (~271 MB)"
    )
    local entry f u d ans
    for entry in "${items[@]}"; do
        IFS='|' read -r f u d <<< "$entry"
        if has_existing_model "$f"; then
            echo "[+] Exists / Már létezik (kihagyva): $(basename "$f")"
            continue
        fi
        if [ "$SELECTED_LANG" = "en" ]; then
            read -r -p "  [?] Download $d? (y/N): " ans || ans="n"
        else
            read -r -p "  [?] Letöltsük: $d? (i/N): " ans || ans="n"
        fi
        case "$ans" in
            y|Y|i|I) download_model "$f" "$u" "$d" || true ;;
            *) echo "  [-] Skipped / Kihagyva: $(basename "$f")" ;;
        esac
    done
}

if [ -z "$MODE" ]; then
    if [ -t 0 ]; then
        echo "----------------------------------------------------------"
        if [ "$SELECTED_LANG" = "en" ]; then
            echo "Choose model package to download (existing USB models are always skipped):"
            echo "  [1] FULL BUNDLE (all 8 models ~7.8 GB) [RECOMMENDED]"
            echo "  [2] General & Llama 3 Bundle (Qwen-1.5B + Llama-3.2-1B & 3B + SmolLM2-360M ~4.0 GB)"
            echo "  [3] Standard Bundle (Qwen-1.5B-Instruct + Llama-3.2-1B + SmolLM2-360M ~2.0 GB)"
            echo "  [4] Gemma Models Only (Gemma-3-1B + Gemma-2-2B ~2.4 GB)"
            echo "  [5] Ultra-Light Only (SmolLM2-360M ~271 MB - for 1-2 GB RAM legacy PCs)"
            echo "  [6] Custom pick one-by-one (ask y/N for missing models only)"
            echo "  [0] Skip models (go straight to binaries / keep current USB models only)"
            read -t 10 -r -p "Choice (0-6, default: 1): " USER_CHOICE || USER_CHOICE="1"
        else
            echo "Válassz a letöltendő modellcsomagok közül (a már meglevőket mindig kihagyja!):"
            echo "  [1] TELJES CSOMAG (mind a 8 modell ~7.8 GB) [AJÁNLOTT]"
            echo "  [2] Általános & Llama 3 csomag (Qwen-1.5B + Llama-3.2-1B & 3B + SmolLM2-360M ~4.0 GB)"
            echo "  [3] Standard csomag (Qwen-1.5B-Instruct + Llama-3.2-1B + SmolLM2-360M ~2.0 GB)"
            echo "  [4] Csak Gemma csomag (Gemma-3-1B + Gemma-2-2B ~2.4 GB)"
            echo "  [5] Csak Ultra-Light csomag (SmolLM2-360M ~271 MB - 1-2 GB RAM-os régi gépekhez)"
            echo "  [6] Egyedi válogatás (csak a hiányzóknál kérdez rá egyenként i/N)"
            echo "  [0] Modellek kihagyása (nem töltök le most modellt)"
            read -t 10 -r -p "Választás (0-6, alapértelmezett: 1): " USER_CHOICE || USER_CHOICE="1"
        fi
        echo "----------------------------------------------------------"
        case "$USER_CHOICE" in
            0) MODE="none" ;;
            2) MODE="general_llama" ;;
            3) MODE="standard" ;;
            4) MODE="gemma_only" ;;
            5) MODE="ultra" ;;
            6) MODE="custom" ;;
            *) MODE="full" ;;
        esac
    else
        MODE="full"
    fi
fi

case "$MODE" in
    none|skip|--skip-models)
        echo "[*] Skipping model downloads / Modellek letöltése kihagyva."
        ;;
    custom)
        prompt_custom_models
        ;;
    full|--full|all|--all)
        download_model "$FILE_QWEN_1_5B" "$URL_QWEN_1_5B" "Qwen2.5-1.5B-Instruct (~986 MB)"
        download_model "$FILE_QWEN_CODER_1_5B" "$URL_QWEN_CODER_1_5B" "Qwen2.5-Coder-1.5B-Instruct (~986 MB)"
        download_model "$FILE_LLAMA_1B" "$URL_LLAMA_1B" "Llama-3.2-1B-Instruct (~770 MB)"
        download_model "$FILE_LLAMA_3B" "$URL_LLAMA_3B" "Llama-3.2-3B-Instruct (~2.02 GB)"
        download_model "$FILE_GEMMA3_1B" "$URL_GEMMA3_1B" "Gemma-3-1B-Instruct (~806 MB)"
        download_model "$FILE_GEMMA2_2B" "$URL_GEMMA2_2B" "Gemma-2-2B-Instruct (~1.63 GB)"
        download_model "$FILE_QWEN_0_5B" "$URL_QWEN_0_5B" "Qwen2.5-0.5B-Instruct (~398 MB)"
        download_model "$FILE_SMOL_360M" "$URL_SMOL_360M" "SmolLM2-360M-Instruct (~271 MB)"
        ;;
    general_llama)
        download_model "$FILE_QWEN_1_5B" "$URL_QWEN_1_5B" "Qwen2.5-1.5B-Instruct (~986 MB)"
        download_model "$FILE_LLAMA_1B" "$URL_LLAMA_1B" "Llama-3.2-1B-Instruct (~770 MB)"
        download_model "$FILE_LLAMA_3B" "$URL_LLAMA_3B" "Llama-3.2-3B-Instruct (~2.02 GB)"
        download_model "$FILE_SMOL_360M" "$URL_SMOL_360M" "SmolLM2-360M-Instruct (~271 MB)"
        ;;
    gemma_only|--gemma)
        download_model "$FILE_GEMMA3_1B" "$URL_GEMMA3_1B" "Gemma-3-1B-Instruct (~806 MB)"
        download_model "$FILE_GEMMA2_2B" "$URL_GEMMA2_2B" "Gemma-2-2B-Instruct (~1.63 GB)"
        ;;
    llama_only)
        download_model "$FILE_LLAMA_1B" "$URL_LLAMA_1B" "Llama-3.2-1B-Instruct (~770 MB)"
        download_model "$FILE_LLAMA_3B" "$URL_LLAMA_3B" "Llama-3.2-3B-Instruct (~2.02 GB)"
        ;;
    ultra|--ultra)
        download_model "$FILE_SMOL_360M" "$URL_SMOL_360M" "SmolLM2-360M-Instruct (~271 MB)"
        ;;
    standard|*)
        download_model "$FILE_QWEN_1_5B" "$URL_QWEN_1_5B" "Qwen2.5-1.5B-Instruct (~986 MB)"
        download_model "$FILE_LLAMA_1B" "$URL_LLAMA_1B" "Llama-3.2-1B-Instruct (~770 MB)"
        download_model "$FILE_SMOL_360M" "$URL_SMOL_360M" "SmolLM2-360M-Instruct (~271 MB)"
        ;;
esac

# 2. llama-cli binárisok kezelése / Manage llama-cli binaries (optional & non-destructive)
echo ""
echo "----------------------------------------------------------"
echo "Futtató binárisok / Executable binaries (bin/llama-*):"
echo "GitHub: https://github.com/ggml-org/llama.cpp/releases"
for v in llama-tux-cpu llama-tux-vulkan; do
    if [ -s "$BIN_DIR/$v/llama-cli" ]; then
        echo "  [+] $v: MEGVAN / EXISTS"
    else
        echo "  [ ] $v: hiányzik / missing"
    fi
done
for v in llama-win-cpu llama-win-vulkan; do
    if [ -s "$BIN_DIR/$v/llama-cli.exe" ]; then
        echo "  [+] $v: MEGVAN / EXISTS"
    else
        echo "  [ ] $v: hiányzik / missing"
    fi
done
echo "----------------------------------------------------------"

BIN_MODE="missing"
if [ "$SKIP_BINS" -eq 1 ]; then
    BIN_MODE="skip"
elif [ "$FORCE_BINS" -eq 1 ]; then
    BIN_MODE="force"
elif [ -t 0 ]; then
    if [ "$SELECTED_LANG" = "en" ]; then
        echo "What to do with llama.cpp binaries?"
        echo "  [1] Download MISSING only (keeps existing folders untouched!) [DEFAULT]"
        echo "  [2] Pick folders one-by-one (y/N)"
        echo "  [3] SKIP all binaries (do not download or update llama.cpp)"
        echo "  [4] Force UPDATE all 4 binary folders to latest release"
        read -t 8 -r -p "Choice (1-4, default: 1): " BIN_PICK || BIN_PICK="1"
    else
        echo "Mi történjen a llama.cpp binárisokkal?"
        echo "  [1] Csak a HIÁNYZÓK letöltése (a meglévőkhöz NEM nyúl!) [ALAPÉRTELMEZETT]"
        echo "  [2] Egyenkénti kiválasztás (tux-cpu, tux-vulkan, win-cpu, win-vulkan)"
        echo "  [3] KIHAGYÁS (egyetlen llama.cpp binárist sem tölt/frissít most)"
        echo "  [4] Mind a 4 mappa kényszerített FRISSÍTÉSE a legújabb kiadásra"
        read -t 8 -r -p "Választás (1-4, alapértelmezett: 1): " BIN_PICK || BIN_PICK="1"
    fi
    case "$BIN_PICK" in
        2) BIN_MODE="custom" ;;
        3) BIN_MODE="skip" ;;
        4) BIN_MODE="force"; FORCE_BINS=1 ;;
        *) BIN_MODE="missing" ;;
    esac
fi

WANT_TUX_CPU=1
WANT_TUX_VULKAN=1
WANT_WIN_CPU=1
WANT_WIN_VULKAN=1

if [ "$BIN_MODE" = "skip" ]; then
    WANT_TUX_CPU=0; WANT_TUX_VULKAN=0; WANT_WIN_CPU=0; WANT_WIN_VULKAN=0
    echo "[*] Skipping llama.cpp binaries / llama.cpp binárisok kihagyva."
elif [ "$BIN_MODE" = "custom" ]; then
    ask_bin_want() {
        local bname="$1"
        local bfile="$2"
        local ans="n"
        if [ -s "$BIN_DIR/$bname/$bfile" ] && [ "$FORCE_BINS" -eq 0 ]; then
            if [ "$SELECTED_LANG" = "en" ]; then
                read -r -p "  [?] $bname ALREADY EXISTS. Overwrite/update? (y/N): " ans || ans="n"
            else
                read -r -p "  [?] $bname MÁR MEGVAN. Frissítsük újabbra? (i/N): " ans || ans="n"
            fi
            case "$ans" in
                y|Y|i|I) return 0 ;;
                *) return 1 ;;
            esac
        else
            if [ "$SELECTED_LANG" = "en" ]; then
                read -r -p "  [?] Download $bname? (y/N): " ans || ans="n"
            else
                read -r -p "  [?] Letöltsük: $bname? (i/N): " ans || ans="n"
            fi
            case "$ans" in
                y|Y|i|I) return 0 ;;
                *) return 1 ;;
            esac
        fi
    }
    ask_bin_want "llama-tux-cpu" "llama-cli" && { WANT_TUX_CPU=1; FORCE_BINS=1; } || WANT_TUX_CPU=0
    ask_bin_want "llama-tux-vulkan" "llama-cli" && { WANT_TUX_VULKAN=1; FORCE_BINS=1; } || WANT_TUX_VULKAN=0
    ask_bin_want "llama-win-cpu" "llama-cli.exe" && { WANT_WIN_CPU=1; FORCE_BINS=1; } || WANT_WIN_CPU=0
    ask_bin_want "llama-win-vulkan" "llama-cli.exe" && { WANT_WIN_VULKAN=1; FORCE_BINS=1; } || WANT_WIN_VULKAN=0
fi

# Csak akkor kérdezzük le a GitHub API-t, ha ténylegesen le kell tölteni valamelyik binárist!
NEED_GH=0
if [ "$FORCE_BINS" -eq 1 ]; then
    if [ "$WANT_TUX_CPU" -eq 1 ] || [ "$WANT_TUX_VULKAN" -eq 1 ] || [ "$WANT_WIN_CPU" -eq 1 ] || [ "$WANT_WIN_VULKAN" -eq 1 ]; then
        NEED_GH=1
    fi
else
    [ "$WANT_TUX_CPU" -eq 1 ] && [ ! -s "$BIN_DIR/llama-tux-cpu/llama-cli" ] && NEED_GH=1
    [ "$WANT_TUX_VULKAN" -eq 1 ] && [ ! -s "$BIN_DIR/llama-tux-vulkan/llama-cli" ] && NEED_GH=1
    [ "$WANT_WIN_CPU" -eq 1 ] && [ ! -s "$BIN_DIR/llama-win-cpu/llama-cli.exe" ] && NEED_GH=1
    [ "$WANT_WIN_VULKAN" -eq 1 ] && [ ! -s "$BIN_DIR/llama-win-vulkan/llama-cli.exe" ] && NEED_GH=1
fi

TMP_DL="/tmp/llama_dl"
RELEASE_JSON=""
RELEASES_JSON=""
LATEST_TAG=""
HOST_ARCH=$(uname -m 2>/dev/null || echo "x86_64")
LINUX_ARCH_SUFFIX=""
case "$HOST_ARCH" in
    x86_64|amd64) LINUX_ARCH_SUFFIX="x64" ;;
    aarch64|arm64) LINUX_ARCH_SUFFIX="arm64" ;;
    *)
        if [ "$NEED_GH" -eq 1 ] && { [ "$WANT_TUX_CPU" -eq 1 ] || [ "$WANT_TUX_VULKAN" -eq 1 ]; }; then
            echo "[!] Figyelem / Notice: Nem támogatott Linux architektúra '$HOST_ARCH'."
            echo "    A Linux bináris letöltése kihagyva - lásd BUILD_32BIT.md."
        fi
        ;;
esac

if [ "$NEED_GH" -eq 1 ]; then
    mkdir -p "$TMP_DL"
    http_get() {
        if command -v curl >/dev/null 2>&1; then
            curl -fsSL "$1" 2>/dev/null
        elif command -v wget >/dev/null 2>&1; then
            wget -qO- "$1" 2>/dev/null
        fi
    }
    RELEASE_JSON=$(http_get "https://api.github.com/repos/ggml-org/llama.cpp/releases/latest" || true)
    if command -v curl >/dev/null 2>&1; then
        LATEST_TAG=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/ggml-org/llama.cpp/releases/latest" 2>/dev/null | sed 's#.*/##' || true)
    elif command -v wget >/dev/null 2>&1; then
        LATEST_TAG=$(wget --spider -S "https://github.com/ggml-org/llama.cpp/releases/latest" 2>&1 | grep -i "^[[:space:]]*Location:" | tail -n 1 | awk '{print $2}' | tr -d '\r' | sed 's#.*/##' || true)
    fi
elif [ "$BIN_MODE" != "skip" ]; then
    echo "[+] Minden kért bináris már megvan / All selected binaries already present — frissítés kihagyva."
fi

# Segédfüggvény a GitHub release asset URL feloldásához (API -> /releases -> redirect TAG fallback)
# EN: Resolve GitHub release asset URL (latest API -> releases list -> redirect tag fallback)
resolve_release_url() {
    local regex="$1"
    local fallback_asset="$2"
    local url=""

    url=$(echo "$RELEASE_JSON" | grep -oE "\"browser_download_url\": *\"[^\"]*${regex}\"" | head -n 1 | cut -d'"' -f4 || true)
    if [ -z "$url" ] && [ -z "$RELEASES_JSON" ]; then
        RELEASES_JSON=$(http_get "https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=30" || true)
    fi
    if [ -z "$url" ]; then
        url=$(echo "$RELEASES_JSON" | grep -oE "\"browser_download_url\": *\"[^\"]*${regex}\"" | head -n 1 | cut -d'"' -f4 || true)
    fi
    if [ -z "$url" ] && [ -n "$LATEST_TAG" ] && [ "$LATEST_TAG" != "latest" ] && [ -n "$fallback_asset" ]; then
        url="https://github.com/ggml-org/llama.cpp/releases/download/${LATEST_TAG}/llama-${LATEST_TAG}-${fallback_asset}"
    fi
    echo "$url"
}

# Elkülönített Linux telepítő (bin/llama-tux-cpu vagy bin/llama-tux-vulkan)
# EN: Isolated Linux binary installer helper
install_linux_variant() {
    local sub_name="$1"
    local regex="$2"
    local fallback_asset="$3"
    local target_dir="$BIN_DIR/$sub_name"

    mkdir -p "$target_dir"
    if [ "$FORCE_BINS" -eq 0 ] && [ -s "$target_dir/llama-cli" ]; then
        echo "[+] Exists / Már létezik (kihagyva): bin/$sub_name/llama-cli"
        return 0
    fi

    echo "[*] Downloading $sub_name ($HOST_ARCH)..."
    local url
    url=$(resolve_release_url "$regex" "$fallback_asset")
    if [ -z "$url" ]; then
        echo "[!] Hiba / Error: Could not resolve URL for $sub_name ($HOST_ARCH)."
        return 1
    fi

    echo "    URL: $url"
    local archive="$TMP_DL/${sub_name}-$(basename "$url")"
    if ! $DOWNLOAD_CMD "$archive" "$url"; then
        echo "[!] Hiba / Error: Failed to download $sub_name from $url"
        return 1
    fi

    local ex_dir="$TMP_DL/ex_${sub_name}"
    rm -rf "$ex_dir" && mkdir -p "$ex_dir"
    if echo "$archive" | grep -q "\.tar\.gz$"; then
        tar -xzf "$archive" -C "$ex_dir"
    elif command -v unzip >/dev/null 2>&1; then
        unzip -q -o "$archive" -d "$ex_dir"
    fi

    local found_cli
    found_cli=$(find "$ex_dir" \( -type f -o -type l \) -name "llama-cli" | head -n 1 || true)
    if [ -n "$found_cli" ]; then
        cp -fL "$found_cli" "$target_dir/llama-cli"
        chmod +x "$target_dir/llama-cli" 2>/dev/null || true
        # HU: Összes .so* függőség másolása -L kapcsolóval (exFAT/NTFS kompatibilis, elkülönítve!)
        # EN: Copy companion .so* libs cleanly into isolated subdir (dereferenced for exFAT/NTFS)
        find "$ex_dir" \( -type f -o -type l \) -name "*.so*" -exec cp -fL {} "$target_dir/" \; 2>/dev/null || true
        echo "[+] Installed / Telepítve: bin/$sub_name/llama-cli (+ *.so*)"
    else
        echo "[!] Hiba / Error: llama-cli missing in $sub_name archive."
    fi
}

# Elkülönített Windows telepítő (bin/llama-win-cpu vagy bin/llama-win-vulkan)
# EN: Isolated Windows binary installer helper
install_win_variant() {
    local sub_name="$1"
    local regex="$2"
    local fallback_asset="$3"
    local target_dir="$BIN_DIR/$sub_name"

    mkdir -p "$target_dir"
    if [ "$FORCE_BINS" -eq 0 ] && [ -s "$target_dir/llama-cli.exe" ]; then
        echo "[+] Exists / Már létezik (kihagyva): bin/$sub_name/llama-cli.exe"
        return 0
    fi

    echo "[*] Downloading $sub_name (x64)..."
    local url
    url=$(resolve_release_url "$regex" "$fallback_asset")
    if [ -z "$url" ]; then
        echo "[!] Hiba / Error: Could not resolve URL for $sub_name."
        return 1
    fi

    echo "    URL: $url"
    local archive="$TMP_DL/${sub_name}.zip"
    if ! $DOWNLOAD_CMD "$archive" "$url"; then
        echo "[!] Hiba / Error: Failed to download $sub_name from $url"
        return 1
    fi

    if command -v unzip >/dev/null 2>&1; then
        local ex_dir="$TMP_DL/ex_${sub_name}"
        rm -rf "$ex_dir" && mkdir -p "$ex_dir"
        unzip -q -o "$archive" -d "$ex_dir"
        local found_exe
        found_exe=$(find "$ex_dir" -type f -name "llama-cli.exe" | head -n 1 || true)
        if [ -n "$found_exe" ]; then
            cp -f "$found_exe" "$target_dir/llama-cli.exe"
            find "$ex_dir" -type f -name "*.dll" -exec cp -f {} "$target_dir/" \;
            echo "[+] Installed / Telepítve: bin/$sub_name/llama-cli.exe (+ *.dll)"
        else
            echo "[!] Hiba / Error: llama-cli.exe missing in $sub_name archive."
        fi
    else
        echo "[!] Hiba / Error: 'unzip' not installed — extract $url into bin/$sub_name/ manually."
    fi
}

# 1) Linux CPU + Vulkan külön mappákba (bin/llama-tux-cpu, bin/llama-tux-vulkan)
if [ -n "$LINUX_ARCH_SUFFIX" ]; then
    [ "$WANT_TUX_CPU" -eq 1 ] && install_linux_variant "llama-tux-cpu" "bin-ubuntu-${LINUX_ARCH_SUFFIX}\.(tar\.gz|zip)" "bin-ubuntu-${LINUX_ARCH_SUFFIX}.tar.gz" || true
    [ "$WANT_TUX_VULKAN" -eq 1 ] && install_linux_variant "llama-tux-vulkan" "bin-ubuntu-vulkan-${LINUX_ARCH_SUFFIX}\.(tar\.gz|zip)" "bin-ubuntu-vulkan-${LINUX_ARCH_SUFFIX}.tar.gz" || true
fi

# 2) Windows x64 CPU + Vulkan külön mappákba (bin/llama-win-cpu, bin/llama-win-vulkan)
[ "$WANT_WIN_CPU" -eq 1 ] && install_win_variant "llama-win-cpu" "bin-win-(cpu|avx2)-x64\.zip" "bin-win-cpu-x64.zip" || true
[ "$WANT_WIN_VULKAN" -eq 1 ] && install_win_variant "llama-win-vulkan" "bin-win-vulkan-x64\.zip" "bin-win-vulkan-x64.zip" || true

rm -rf "$TMP_DL"

# 3. Opcionális LM Studio (grafikus GUI eszköz Linux AppImage + Windows link)
# EN: 3. Optional LM Studio GUI companion (Linux AppImage + Windows installer info)
LMSTUDIO_DIR="$BASE_DIR/lmstudio"
mkdir -p "$LMSTUDIO_DIR"
LMS_APPIMAGE="$LMSTUDIO_DIR/LM-Studio-x64.AppImage"
DOWNLOAD_LMS="${DOWNLOAD_LMS_ARG:-n}"
if [ -s "$LMS_APPIMAGE" ]; then
    echo "[+] LM Studio AppImage already exists / már létezik (kihagyva): $LMS_APPIMAGE"
    DOWNLOAD_LMS="n"
elif [ "$DOWNLOAD_LMS" != "y" ] && [ -t 0 ]; then
    echo ""
    echo "----------------------------------------------------------"
    if [ "$SELECTED_LANG" = "en" ]; then
        read -t 8 -r -p "[?] Download LM Studio Linux AppImage (~900 MB GUI tool) into lmstudio/? (y/N): " DOWNLOAD_LMS || DOWNLOAD_LMS="n"
    else
        read -t 8 -r -p "[?] Letöltsük az LM Studio Linux AppImage-et (~900 MB grafikus felület) az lmstudio/ mappába? (i/N): " DOWNLOAD_LMS || DOWNLOAD_LMS="n"
    fi
fi

if [ "$DOWNLOAD_LMS" = "y" ] || [ "$DOWNLOAD_LMS" = "Y" ] || [ "$DOWNLOAD_LMS" = "i" ] || [ "$DOWNLOAD_LMS" = "I" ]; then
    LMS_LINUX_URL="https://lmstudio.ai/download/latest/linux/x64?format=AppImage"
    echo "[*] Downloading LM Studio Linux AppImage..."
    echo "    URL: $LMS_LINUX_URL"
    rm -f "$LMS_APPIMAGE.part"
    if $DOWNLOAD_CMD "$LMS_APPIMAGE.part" "$LMS_LINUX_URL"; then
        mv -f "$LMS_APPIMAGE.part" "$LMS_APPIMAGE"
        chmod +x "$LMS_APPIMAGE"
        echo "[+] LM Studio ready / kész: $LMS_APPIMAGE"
    else
        rm -f "$LMS_APPIMAGE.part"
        echo "[!] Notice / Figyelem: Download failed, please download manually from https://lmstudio.ai"
    fi
fi

echo ""
echo "----------------------------------------------------------"
echo "LM Studio (Windows & Linux GUI):"
echo "  - Official site / Hivatalos oldal: https://lmstudio.ai"
echo "  - Linux CLI/Server install: curl -fsSL https://lmstudio.ai/install.sh | bash"
echo "  - Windows PowerShell install: irm https://lmstudio.ai/install.ps1 | iex"
echo "  - Tipp: Állítsd az LM Studio Models mappáját a pendrive '$MODELS_DIR' útvonalára,"
echo "          így ugyanazokat a GGUF fájlokat használja dupla tárhelyfoglalás nélkül!"
echo "----------------------------------------------------------"

echo ""
echo "=========================================================="
if [ "$SELECTED_LANG" = "en" ]; then
    echo "READY! BM_SmallLM (SysAdmin Rescue + offline AI Assistant) files ready to copy to your USB drive."
else
    echo "KÉSZ! A csomagod készen áll a pendrive-ra való másolásra."
fi
echo "=========================================================="
