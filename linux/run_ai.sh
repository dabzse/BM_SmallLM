#!/usr/bin/env bash
# ==============================================================================
# BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Bővített Linux Indító Script
# BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Advanced Linux Launcher Script
#
# HU: Automata pendrive-keresés (RW módban), saves/datetime.txt kezelés és intelligens modellindítás
# EN: Automated USB discovery (RW mode), persistent saves/datetime.txt handling, and intelligent LLM startup
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

BIN_DIR="$BASE_DIR/bin"
MODELS_DIR="$BASE_DIR/models"
PROMPTS_DIR="$BASE_DIR/prompts"
SAVES_DIR="$BASE_DIR/saves"
mkdir -p "$SAVES_DIR" 2>/dev/null || true

TRIAGE_SCRIPT="$SCRIPT_DIR/triage.sh"
TRIAGE_OUT="/tmp/sysadmin_triage.txt"

# HU: Parancssori kapcsolók / EN: CLI flags
SELECTED_LANG=""
FAST_MODE=0
FRESH_MODE=0
SKIP_TRIAGE=0
FORCE_CPU=0
FORCE_VULKAN=0
MODEL_PATTERN=""
ANALYZE_FILE=""
TRIAGE_FLAGS=()

show_help() {
    cat <<EOF
BM_SmallLM :: SysAdmin Rescue + offline AI Assistant (Linux)

Használat / Usage:
  bash linux/run_ai.sh [kapcsolók / options]

Kapcsolók / Options:
  --hu / --en           Nyelv megadása (várakozás átugrása) / Set language immediately
  --fast                Előző saves/latest.txt azonnali használata / Use cached triage
  --fresh               Új hardver- és lemezdiagnosztika futtatása / Force fresh triage
  --skip-triage         Diagnosztika kihagyása (gyors chat) / Skip triage step
  --cpu                 CPU mód kényszerítése (Vulkan tiltása) / Force CPU binary
  --vulkan              Vulkan GPU mód kényszerítése / Force Vulkan binary
  --model <minta>       Modell kiválasztása névrészlet alapján / Auto-pick matching model
  --analyze <fájl>      Extra log/fájl (pl. dmesg, SrtTrail.txt) átadása az AI-nak
  --copy-to-disk        Diagnosztika másolása egészséges belső lemezre is
  --no-secrets          Kulcs- és kaptármentés kihagyása a diagnosztikában
  -h, --help            Súgó megjelenítése / Show this help
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        -h|--help)
            show_help
            exit 0
            ;;
        --hu) SELECTED_LANG="hu"; shift ;;
        --en) SELECTED_LANG="en"; shift ;;
        --fast) FAST_MODE=1; shift ;;
        --fresh) FRESH_MODE=1; shift ;;
        --skip-triage) SKIP_TRIAGE=1; shift ;;
        --cpu) FORCE_CPU=1; shift ;;
        --vulkan) FORCE_VULKAN=1; shift ;;
        --model)
            if [ "$#" -lt 2 ]; then
                echo "[!] Hiba / Error: --model requires a pattern argument." >&2
                exit 1
            fi
            MODEL_PATTERN="$2"
            shift 2
            ;;
        --analyze)
            if [ "$#" -lt 2 ]; then
                echo "[!] Hiba / Error: --analyze requires a file path." >&2
                exit 1
            fi
            ANALYZE_FILE="$2"
            if [ ! -r "$ANALYZE_FILE" ]; then
                echo "[!] Hiba / Error: Cannot read analyze file: $ANALYZE_FILE" >&2
                exit 1
            fi
            shift 2
            ;;
        --copy-to-disk) TRIAGE_FLAGS+=("--copy-to-disk"); shift ;;
        --no-secrets) TRIAGE_FLAGS+=("--no-secrets"); shift ;;
        *)
            echo "[!] Ismeretlen kapcsoló / Unknown option: $1 (próbáld / try: --help)" >&2
            exit 1
            ;;
    esac
done

# HU: 0. Nyelvválasztás / EN: 0. Language selection
if [ -z "$SELECTED_LANG" ]; then
    SELECTED_LANG="hu"
    if [ -t 0 ]; then
        echo "=========================================================="
        echo "  Válasszon nyelvet / Choose a language:"
        echo "  [1] Magyar (Hungarian) [Alapértelmezett / Default in 5s]"
        echo "  [2] English"
        echo "=========================================================="
        read -t 5 -r -p "Választás / Choice (1/2, default: 1): " USER_LANG || USER_LANG="1"
        if [ "$USER_LANG" = "2" ] || [ "$USER_LANG" = "en" ] || [ "$USER_LANG" = "EN" ]; then
            SELECTED_LANG="en"
        else
            SELECTED_LANG="hu"
        fi
    fi
fi

if [ "$SELECTED_LANG" = "en" ]; then
    echo "[+] Language selected: English"
    SYSTEM_PROMPT_FILE="$PROMPTS_DIR/sysadmin_system_en.txt"
else
    echo "[+] Kiválasztott nyelv: Magyar"
    SYSTEM_PROMPT_FILE="$PROMPTS_DIR/sysadmin_system_hu.txt"
fi

if [ ! -f "$SYSTEM_PROMPT_FILE" ]; then
    SYSTEM_PROMPT_FILE=$(find "$PROMPTS_DIR" -type f -name "sysadmin_system*.txt" | head -n 1 || echo "")
fi

echo "=========================================================="
if [ "$SELECTED_LANG" = "en" ]; then
    echo "   BM_SmallLM :: SysAdmin Rescue + offline AI Assistant  "
else
    echo "   BM_SmallLM :: SysAdmin Rescue + offline AI Assistant  "
fi
echo "=========================================================="

# 1. Biztonságos, Ventoy-kompatibilis pendrive keresés és RW csatolás
# EN: 1. Safe, Ventoy-aware USB discovery and read-write mount handling
set_usb_base_dir() {
    local found="$1"
    BASE_DIR="$found"
    BIN_DIR="$BASE_DIR/bin"
    MODELS_DIR="$BASE_DIR/models"
    PROMPTS_DIR="$BASE_DIR/prompts"
    SAVES_DIR="$BASE_DIR/saves"
    mkdir -p "$SAVES_DIR" 2>/dev/null || true
    if [ "$SELECTED_LANG" = "en" ]; then
        SYSTEM_PROMPT_FILE="$PROMPTS_DIR/sysadmin_system_en.txt"
    else
        SYSTEM_PROMPT_FILE="$PROMPTS_DIR/sysadmin_system_hu.txt"
    fi
    if [ ! -f "$SYSTEM_PROMPT_FILE" ]; then
        SYSTEM_PROMPT_FILE=$(find "$PROMPTS_DIR" -maxdepth 1 -type f -name "sysadmin_system*.txt" 2>/dev/null | head -n 1 || true)
    fi
}

if [ ! -d "$MODELS_DIR" ] || ! find "$MODELS_DIR" -maxdepth 3 -type f -name "*.gguf" 2>/dev/null | grep -q .; then
    if [ "$SELECTED_LANG" = "en" ]; then
        echo "[*] Searching for BM_SmallLM / SysAdmin_AI on mounted paths & Ventoy USB..."
    else
        echo "[*] Keresem a BM_SmallLM / SysAdmin_AI mappát a csatolt helyeken és Ventoy USB-n..."
    fi

    FOUND_PATH=""
    # A) Már felcsatolt Live / Ventoy útvonalak (mountolás nélkül, biztonságosan)
    for mp in /mnt /media /run/media /run/archiso /run/initramfs /lib/live/mount /livemnt /ventoy; do
        [ -d "$mp" ] || continue
        CAND=$(find "$mp" -maxdepth 3 -type d \( -name "BM_SmallLM" -o -name "SysAdmin_AI" \) 2>/dev/null | head -n 1 || true)
        if [ -n "$CAND" ] && [ -d "$CAND/models" ] && [ -d "$CAND/prompts" ]; then
            FOUND_PATH="$CAND"
            echo "[+] Megtalálva (csatolt) / Found mounted: $FOUND_PATH"
            MNT_ROOT=$(df -P "$FOUND_PATH" 2>/dev/null | awk 'NR==2{print $6}' || true)
            [ -n "$MNT_ROOT" ] && mount -o remount,rw "$MNT_ROOT" 2>/dev/null || true
            set_usb_base_dir "$FOUND_PATH"
            break
        fi
    done

    # B) Ventoy device-mapper (/dev/mapper/VentoyPart, /dev/dm-*) és CSAK USB/cserélhető partíciók
    # EN: Probe Ventoy mapper nodes and USB/removable partitions only (never internal HDD/NVMe!)
    if [ -z "$FOUND_PATH" ]; then
        USB_DEVS=()
        for d in /dev/mapper/*Ventoy* /dev/dm-*; do
            [ -b "$d" ] && USB_DEVS+=("$d")
        done
        if command -v lsblk >/dev/null 2>&1; then
            while IFS= read -r disk_name; do
                [ -n "$disk_name" ] || continue
                while IFS= read -r part_path; do
                    [ -n "$part_path" ] && [ -b "$part_path" ] && USB_DEVS+=("$part_path")
                done < <(lsblk -P -p -o NAME,TYPE "/dev/$disk_name" 2>/dev/null | grep 'TYPE="part"' | sed -n 's/.*NAME="\([^"]*\)".*/\1/p' || true)
            done < <(lsblk -P -o NAME,TRAN,RM,TYPE 2>/dev/null | grep 'TYPE="disk"' | grep -E 'TRAN="usb"|RM="1"' | sed -n 's/.*NAME="\([^"]*\)".*/\1/p' || true)
        fi

        if [ "${#USB_DEVS[@]}" -gt 0 ]; then
            mkdir -p /mnt/sysadmin_usb 2>/dev/null || true
            for dev in "${USB_DEVS[@]}"; do
                if mount -o ro "$dev" /mnt/sysadmin_usb 2>/dev/null; then
                    CAND=$(find /mnt/sysadmin_usb -maxdepth 2 -type d \( -name "BM_SmallLM" -o -name "SysAdmin_AI" \) 2>/dev/null | head -n 1 || true)
                    if [ -n "$CAND" ] && [ -d "$CAND/models" ] && [ -d "$CAND/prompts" ]; then
                        echo "[+] Pendrive / Ventoy: $dev -> $CAND"
                        mount -o remount,rw /mnt/sysadmin_usb 2>/dev/null || true
                        set_usb_base_dir "$CAND"
                        FOUND_PATH="$CAND"
                        break
                    fi
                    umount /mnt/sysadmin_usb 2>/dev/null || true
                fi
            done
        fi
    fi
else
    # HU: Ha már a pendrive-ról indult, próbáljuk meg biztosítani az RW módot / EN: Ensure RW on current mount
    MNT_ROOT=$(df -P "$BASE_DIR" 2>/dev/null | awk 'NR==2{print $6}' || true)
    [ -n "$MNT_ROOT" ] && mount -o remount,rw "$MNT_ROOT" 2>/dev/null || true
fi

# 2. Diagnosztika / Korábbi mentés ellenőrzése (még az AI előtt, 32-biten is!)
# EN: 2. Machine diagnostics / cached report (runs first, even on 32-bit without llama-cli)
LATEST_SAVE="$SAVES_DIR/latest.txt"
RUN_FRESH_TRIAGE=1
if [ "$SKIP_TRIAGE" -eq 1 ]; then
    RUN_FRESH_TRIAGE=0
    if [ -f "$LATEST_SAVE" ]; then
        cp "$LATEST_SAVE" "$TRIAGE_OUT"
    else
        : > "$TRIAGE_OUT"
    fi
elif [ "$FRESH_MODE" -eq 1 ]; then
    RUN_FRESH_TRIAGE=1
elif [ -f "$LATEST_SAVE" ]; then
    if [ "$FAST_MODE" -eq 1 ]; then
        echo "[+] Loading cached triage (--fast): $LATEST_SAVE"
        cp "$LATEST_SAVE" "$TRIAGE_OUT"
        RUN_FRESH_TRIAGE=0
    elif [ -t 0 ]; then
        echo ""
        echo "----------------------------------------------------------"
        if [ "$SELECTED_LANG" = "en" ]; then
            echo "[?] Found a cached triage report in saves/:"
            echo "    $LATEST_SAVE"
            echo "    [1] Load cached report immediately (Fast start) [Enter]"
            echo "    [2] Run fresh machine diagnostics & create new saves/datetime.txt"
            read -t 5 -r -p "Choice (1/2, default: 1): " USER_CHOICE || USER_CHOICE="1"
        else
            echo "[?] Találtam egy korábbi mentést a 'saves/' mappában:"
            echo "    $LATEST_SAVE"
            echo "    [1] Korábbi adatlap betöltése azonnal (Gyors indítás) [Enter]"
            echo "    [2] Teljesen új felmérés futtatása és új saves/datetime.txt készítése"
            read -t 5 -r -p "Választás (1/2, alapértelmezett: 1): " USER_CHOICE || USER_CHOICE="1"
        fi
        echo "----------------------------------------------------------"
        if [ "$USER_CHOICE" != "2" ]; then
            echo "[+] Loading cached triage: $LATEST_SAVE"
            cp "$LATEST_SAVE" "$TRIAGE_OUT"
            RUN_FRESH_TRIAGE=0
        fi
    else
        cp "$LATEST_SAVE" "$TRIAGE_OUT"
        RUN_FRESH_TRIAGE=0
    fi
fi

if [ "$RUN_FRESH_TRIAGE" -eq 1 ]; then
    if [ "$SELECTED_LANG" = "en" ]; then
        echo "[*] Running machine diagnostics and saving to USB saves/ folder..."
    else
        echo "[*] Részletes diagnosztika futtatása és mentése a pendrive 'saves/' mappájába..."
    fi
    bash "$TRIAGE_SCRIPT" "$TRIAGE_OUT" "$SAVES_DIR" ${TRIAGE_FLAGS[@]+"${TRIAGE_FLAGS[@]}"}
fi

# 3. GPU és VRAM detektálás / GPU and VRAM detection
GPU_OFFLOAD_LAYERS=0
GPU_NAME=""
VRAM_MB=0
HAS_VULKAN=0
VULKAN_USABLE=0

if [ "$FORCE_CPU" -eq 0 ]; then
    if ldconfig -p 2>/dev/null | grep -q 'libvulkan\.so\.1' || find /usr/lib /usr/lib64 /lib /lib64 -maxdepth 3 -name 'libvulkan.so.1*' 2>/dev/null | grep -q .; then
        HAS_VULKAN=1
    fi
fi

GPU_DRIVER=""
if command -v nvidia-smi >/dev/null 2>&1; then
    NVIDIA_MEM=$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits 2>/dev/null | head -n 1 || true)
    if [ -n "$NVIDIA_MEM" ]; then
        GPU_NAME=$(echo "$NVIDIA_MEM" | cut -d',' -f1 | xargs)
        VRAM_MB=$(echo "$NVIDIA_MEM" | cut -d',' -f2 | tr -d ' ' || echo 0)
        GPU_DRIVER="nvidia"
    fi
fi

if [ -z "$GPU_NAME" ] && command -v lspci >/dev/null 2>&1; then
    while IFS= read -r gpu_line; do
        [ -n "$gpu_line" ] || continue
        slot=$(echo "$gpu_line" | cut -d' ' -f1)
        cand_name=$(echo "$gpu_line" | cut -d':' -f3- | sed -e 's/^[ \t]*//')
        cand_details=$(lspci -nnk -s "$slot" 2>/dev/null || true)
        cand_drv=$(echo "$cand_details" | awk -F':' '/Kernel driver in use:/{print $2}' | xargs | head -n 1 || true)
        max_bar=$(lspci -v -s "$slot" 2>/dev/null | grep -oE "size=[0-9]+[MG]" | sed 's/size=//' | sort -V | tail -n 1 || echo "")
        cand_mb=0
        if echo "$max_bar" | grep -q "G"; then
            cand_mb=$(($(echo "$max_bar" | tr -d 'G') * 1024))
        elif echo "$max_bar" | grep -q "M"; then
            cand_mb=$(echo "$max_bar" | tr -d 'M')
        fi
        if [ -z "$GPU_NAME" ] || [ "$cand_mb" -gt "$VRAM_MB" ]; then
            GPU_NAME="$cand_name"
            GPU_DRIVER="$cand_drv"
            VRAM_MB="$cand_mb"
        fi
    done < <(lspci 2>/dev/null | grep -iE "^[0-9a-f:.]+ (VGA compatible|3D|Display) controller" || true)
fi

if [ "$HAS_VULKAN" -eq 1 ]; then
    VULKAN_USABLE=1
    # HU: nouveau alatt a Vulkan compute általában hiányzik/instabil -> inkább CPU (kivéve --vulkan)
    # EN: Under nouveau, Vulkan compute is missing/unstable -> prefer CPU unless --vulkan forced
    if [ "$GPU_DRIVER" = "nouveau" ] && [ "$FORCE_VULKAN" -eq 0 ]; then
        VULKAN_USABLE=0
        echo "[i] NVIDIA 'nouveau' driver észlelve -> CPU mód előnyben (használd a --vulkan opciót kényszerítéshez)."
    elif command -v vulkaninfo >/dev/null 2>&1 && [ "$FORCE_VULKAN" -eq 0 ]; then
        VK_SUM=$(vulkaninfo --summary 2>/dev/null || true)
        if echo "$VK_SUM" | grep -qi "deviceType" && ! echo "$VK_SUM" | grep -qE "DISCRETE_GPU|INTEGRATED_GPU"; then
            VULKAN_USABLE=0
            echo "[i] Csak szoftveres Vulkan (llvmpipe) érhető el -> CPU mód aktiválva."
        fi
    fi
fi

# 4. llama-cli bináris kiválasztása elkülönített mappákból (llama-tux-vulkan / llama-tux-cpu / i686 / noavx)
# EN: Select llama-cli binary from isolated subfolders
ARCH=$(uname -m 2>/dev/null || echo "x86_64")
LLAMA_BIN=""

if echo "$ARCH" | grep -qE '^i[3-6]86$'; then
    if [ -f "$BIN_DIR/i686/llama-cli" ]; then
        LLAMA_BIN="$BIN_DIR/i686/llama-cli"
        echo "[+] 32-bit ($ARCH) kernel detected -> using custom $LLAMA_BIN"
    else
        echo "[!] HIBA / ERROR: 32-bit ($ARCH) Linux kernel detected, and default binaries are 64-bit."
        echo "    HU: A hardver/S.M.A.R.T./licenc adatlap ettől függetlenül elkészült a 'saves/' mappába!"
        echo "        Ha 32 biten AI chatet is szeretnél, fordíts statikus binárist (BUILD_32BIT.md -> $BIN_DIR/i686/llama-cli)."
        echo "    EN: Your hardware/SMART/license triage report was still saved to 'saves/'!"
        echo "        To run AI chat on 32-bit Linux, compile a static binary per BUILD_32BIT.md to: $BIN_DIR/i686/llama-cli"
        exit 0
    fi
else
    CPU_FLAGS=$(grep -m 1 "^flags" /proc/cpuinfo 2>/dev/null || echo "")
    if ! echo "$CPU_FLAGS" | grep -q "avx"; then
        echo "[!] FIGYELEM / NOTICE: CPU does not support AVX instruction set!"
        if [ -f "$BIN_DIR/noavx/llama-cli" ]; then
            echo "[+] Activating No-AVX (baseline) binary: $BIN_DIR/noavx/llama-cli"
            LLAMA_BIN="$BIN_DIR/noavx/llama-cli"
        else
            echo "    HU: Ha a bináris Illegal instruction hibával leáll, fordíts No-AVX verziót (BUILD_32BIT.md -> bin/noavx/llama-cli)."
            echo "    EN: If execution fails with Illegal instruction, compile a No-AVX binary (BUILD_32BIT.md -> bin/noavx/llama-cli)."
        fi
    fi

    if [ -z "$LLAMA_BIN" ]; then
        if [ "$FORCE_CPU" -eq 0 ] && [ "$FORCE_VULKAN" -eq 1 ] && [ -f "$BIN_DIR/llama-tux-vulkan/llama-cli" ]; then
            LLAMA_BIN="$BIN_DIR/llama-tux-vulkan/llama-cli"
            echo "[+] Vulkan GPU acceleration forced (--vulkan) -> bin/llama-tux-vulkan/llama-cli"
        elif [ "$FORCE_CPU" -eq 0 ] && [ "$VULKAN_USABLE" -eq 1 ] && [ "$VRAM_MB" -ge 1800 ] && [ -f "$BIN_DIR/llama-tux-vulkan/llama-cli" ]; then
            LLAMA_BIN="$BIN_DIR/llama-tux-vulkan/llama-cli"
            echo "[+] Vulkan GPU acceleration active -> bin/llama-tux-vulkan/llama-cli"
        elif [ -f "$BIN_DIR/llama-tux-cpu/llama-cli" ]; then
            LLAMA_BIN="$BIN_DIR/llama-tux-cpu/llama-cli"
            echo "[+] Using isolated Linux CPU binary -> bin/llama-tux-cpu/llama-cli"
        elif [ "$FORCE_CPU" -eq 0 ] && [ -f "$BIN_DIR/llama-tux-vulkan/llama-cli" ] && [ "$VULKAN_USABLE" -eq 1 ]; then
            LLAMA_BIN="$BIN_DIR/llama-tux-vulkan/llama-cli"
            echo "[+] Using Vulkan binary -> bin/llama-tux-vulkan/llama-cli"
        elif [ -f "$BIN_DIR/llama-cli" ]; then
            LLAMA_BIN="$BIN_DIR/llama-cli"
        elif command -v llama-cli >/dev/null 2>&1; then
            LLAMA_BIN="$(command -v llama-cli)"
        else
            echo "[!] HIBA / ERROR: llama-cli binary not found in $BIN_DIR/llama-tux-cpu/ or $BIN_DIR/llama-tux-vulkan/"
            echo "    Triage report saved to 'saves/'. Run setup/download_tools.sh to install AI binaries."
            exit 1
        fi
    fi
fi

# Csak akkor állítunk GPU offload réteget, ha valóban Vulkan/GPU bináris fut!
if echo "$LLAMA_BIN" | grep -q "vulkan"; then
    if [ "$VRAM_MB" -ge 4000 ]; then
        GPU_OFFLOAD_LAYERS=99
        echo "[+] GPU offload enabled (-ngl 99)."
    elif [ "$VRAM_MB" -ge 1800 ]; then
        GPU_OFFLOAD_LAYERS=16
        echo "[+] Partial GPU offload enabled (-ngl 16)."
    else
        GPU_OFFLOAD_LAYERS=0
    fi
else
    GPU_OFFLOAD_LAYERS=0
    echo "[+] CPU execution mode."
fi

echo "[*] GPU: ${GPU_NAME:-Integrated / None}${GPU_DRIVER:+ [driver: $GPU_DRIVER]}${VRAM_MB:+ (VRAM: ${VRAM_MB} MB)}"

# Ventoy exFAT / NTFS 'noexec' kezelése: CSAK a választott almappa fájltait másoljuk /tmp-be!
# EN: Handle exFAT/NTFS 'noexec' mounts cleanly by staging ONLY the selected binary folder in /tmp
LLAMA_LIB_DIR=$(dirname "$LLAMA_BIN")
EXTRA_LIB_DIR=""
MNT_TARGET=$(df -P "$LLAMA_BIN" 2>/dev/null | awk 'NR==2{print $6}' || echo "")
IS_NOEXEC=0
if [ -n "$MNT_TARGET" ] && grep -E "[[:space:]]${MNT_TARGET}[[:space:]]" /proc/mounts 2>/dev/null | grep -qE '(^|[,[:space:]])noexec([,[:space:]]|$)'; then
    IS_NOEXEC=1
fi
chmod +x "$LLAMA_BIN" 2>/dev/null || true
if [ "$IS_NOEXEC" -eq 1 ] || [ ! -x "$LLAMA_BIN" ]; then
    NEEDED_MB=$(du -sm "$LLAMA_LIB_DIR" 2>/dev/null | awk '{print $1}' || echo 150)
    AVAIL_TMP_MB=$(df -Pm /tmp 2>/dev/null | awk 'NR==2{print $4}' || echo 9999)
    STAGE_ROOT="/tmp"
    if [ "$AVAIL_TMP_MB" -lt $((NEEDED_MB + 25)) ]; then
        AVAIL_SHM_MB=$(df -Pm /dev/shm 2>/dev/null | awk 'NR==2{print $4}' || echo 0)
        SHM_NOEXEC=$(grep -E "[[:space:]]/dev/shm[[:space:]]" /proc/mounts 2>/dev/null | grep -qE '(^|[,[:space:]])noexec([,[:space:]]|$)' && echo 1 || echo 0)
        if [ "$SHM_NOEXEC" -eq 0 ] && [ "$AVAIL_SHM_MB" -ge $((NEEDED_MB + 25)) ]; then
            STAGE_ROOT="/dev/shm"
        elif echo "$LLAMA_BIN" | grep -q "vulkan" && [ -f "$BIN_DIR/llama-tux-cpu/llama-cli" ]; then
            echo "[!] Kevés a szabad hely /tmp alatt (${AVAIL_TMP_MB} MB) a Vulkan binárishoz -> váltás kisebb CPU binárisra."
            LLAMA_BIN="$BIN_DIR/llama-tux-cpu/llama-cli"
            LLAMA_LIB_DIR=$(dirname "$LLAMA_BIN")
            GPU_OFFLOAD_LAYERS=0
        else
            echo "[!] Figyelem / Warning: Kevés a szabad hely /tmp alatt (${AVAIL_TMP_MB} MB, szükséges ~${NEEDED_MB} MB)!"
        fi
    fi
    TMP_BIN_DIR="$STAGE_ROOT/bm_smalllm_bin"
    rm -rf "$TMP_BIN_DIR" && mkdir -p "$TMP_BIN_DIR"
    cp -f "$LLAMA_BIN" "$TMP_BIN_DIR/llama-cli"
    find "$LLAMA_LIB_DIR" -maxdepth 1 \( -type f -o -type l \) -name "*.so*" -exec cp -fL {} "$TMP_BIN_DIR/" \; 2>/dev/null || true
    chmod +x "$TMP_BIN_DIR/llama-cli"
    LLAMA_BIN="$TMP_BIN_DIR/llama-cli"
    EXTRA_LIB_DIR="$TMP_BIN_DIR:"
    echo "[*] USB mount is noexec/non-executable (exFAT/NTFS) -> staged isolated libs to $TMP_BIN_DIR"
fi

# 5. Rendszermemória (RAM) és Modell kiválasztása / System RAM & Model selection
TOTAL_RAM_KB=$(grep MemTotal /proc/meminfo 2>/dev/null | awk '{print $2}' || echo "4000000")
TOTAL_RAM_MB=$((TOTAL_RAM_KB / 1024))
echo "[*] RAM: ${TOTAL_RAM_MB} MB"

AVAILABLE_MODELS=()
while IFS= read -r -d $'\0' file; do
    AVAILABLE_MODELS+=("$file")
done < <(find "$MODELS_DIR" -type f -name "*.gguf" -print0 2>/dev/null | sort -z)

if [ "${#AVAILABLE_MODELS[@]}" -eq 0 ]; then
    echo "[!] HIBA / ERROR: No GGUF models found in '$MODELS_DIR'!"
    echo "    Run setup/download_tools.sh to download models."
    exit 1
fi

DEFAULT_MODEL=""
if [ -n "$MODEL_PATTERN" ]; then
    for m in "${AVAILABLE_MODELS[@]}"; do
        if echo "$m" | grep -iqF "$MODEL_PATTERN"; then
            DEFAULT_MODEL="$m"
            break
        fi
    done
    if [ -z "$DEFAULT_MODEL" ]; then
        echo "[!] Figyelem / Warning: '$MODEL_PATTERN' mintára nincs egyező modell, hardver szerinti alapértelmezett lép életbe."
    fi
fi

if [ -z "$DEFAULT_MODEL" ] && [ "$TOTAL_RAM_MB" -lt 2500 ]; then
    for m in "${AVAILABLE_MODELS[@]}"; do
        if echo "$m" | grep -iqE "360m|135m"; then DEFAULT_MODEL="$m"; break; fi
    done
    if [ -z "$DEFAULT_MODEL" ]; then
        for m in "${AVAILABLE_MODELS[@]}"; do
            if echo "$m" | grep -iqE "0.5b|500m"; then DEFAULT_MODEL="$m"; break; fi
        done
    fi
elif [ -z "$DEFAULT_MODEL" ] && [ "$TOTAL_RAM_MB" -ge 14000 ]; then
    for m in "${AVAILABLE_MODELS[@]}"; do
        if echo "$m" | grep -iqE "26b|14b|12b|8b|7b"; then DEFAULT_MODEL="$m"; break; fi
    done
    if [ -z "$DEFAULT_MODEL" ]; then
        for m in "${AVAILABLE_MODELS[@]}"; do
            if echo "$m" | grep -iqE "4b|3b"; then DEFAULT_MODEL="$m"; break; fi
        done
    fi
elif [ -z "$DEFAULT_MODEL" ] && { [ "$TOTAL_RAM_MB" -ge 7500 ] || [ "$VRAM_MB" -ge 4000 ]; }; then
    for m in "${AVAILABLE_MODELS[@]}"; do
        if echo "$m" | grep -iqE "8b|7b"; then DEFAULT_MODEL="$m"; break; fi
    done
    if [ -z "$DEFAULT_MODEL" ]; then
        for m in "${AVAILABLE_MODELS[@]}"; do
            if echo "$m" | grep -iqE "4b|3b"; then DEFAULT_MODEL="$m"; break; fi
        done
    fi
fi

if [ -z "$DEFAULT_MODEL" ]; then
    if [ "$SELECTED_LANG" = "en" ]; then
        for m in "${AVAILABLE_MODELS[@]}"; do
            if echo "$m" | grep -iqE "llama.*1b"; then DEFAULT_MODEL="$m"; break; fi
        done
    else
        # HU: Magyar nyelven a Gemma 2 2B / Gemma 3 / Llama általában tisztább nyelvtant ad, mint az apró Qwen2.5-1.5B
        if [ "$TOTAL_RAM_MB" -ge 4200 ]; then
            for m in "${AVAILABLE_MODELS[@]}"; do
                if echo "$m" | grep -iqE "gemma.*2b"; then DEFAULT_MODEL="$m"; break; fi
            done
        fi
        if [ -z "$DEFAULT_MODEL" ]; then
            for m in "${AVAILABLE_MODELS[@]}"; do
                if echo "$m" | grep -iqE "gemma.*1b|llama.*1b"; then DEFAULT_MODEL="$m"; break; fi
            done
        fi
        if [ -z "$DEFAULT_MODEL" ]; then
            for m in "${AVAILABLE_MODELS[@]}"; do
                if echo "$m" | grep -iqE "qwen.*1.5b-instruct" && ! echo "$m" | grep -iq "coder"; then DEFAULT_MODEL="$m"; break; fi
            done
        fi
    fi
fi
if [ -z "$DEFAULT_MODEL" ]; then
    for m in "${AVAILABLE_MODELS[@]}"; do
        if echo "$m" | grep -iqE "1.5b|1b|2b"; then DEFAULT_MODEL="$m"; break; fi
    done
fi
if [ -z "$DEFAULT_MODEL" ]; then
    DEFAULT_MODEL="${AVAILABLE_MODELS[0]}"
fi

SELECTED_MODEL="$DEFAULT_MODEL"

# HU: Modell választó menü / EN: Model selection menu (kihagyva ha --model megadva)
if [ -z "$MODEL_PATTERN" ] && [ "${#AVAILABLE_MODELS[@]}" -gt 1 ] && [ -t 0 ]; then
    echo ""
    echo "----------------------------------------------------------"
    if [ "$SELECTED_LANG" = "en" ]; then
        echo "Available AI models on USB drive:"
    else
        echo "Elérhető AI modellek a pendrive-on:"
    fi
    idx=1
    def_idx=1
    for m in "${AVAILABLE_MODELS[@]}"; do
        m_name=$(basename "$m")
        if [ "$m" = "$DEFAULT_MODEL" ]; then
            if [ "$SELECTED_LANG" = "en" ]; then
                echo "  [$idx] $m_name (Recommended for this hardware - DEFAULT)"
            else
                echo "  [$idx] $m_name (Ajánlott ehhez a géphez - ALAPÉRTELMEZETT)"
            fi
            def_idx=$idx
        else
            echo "  [$idx] $m_name"
        fi
        idx=$((idx + 1))
    done
    echo "----------------------------------------------------------"
    if [ "$SELECTED_LANG" = "en" ]; then
        read -t 6 -r -p "Select model (1-$((idx - 1)), default: $def_idx): " MODEL_PICK || MODEL_PICK="$def_idx"
    else
        read -t 6 -r -p "Válassz modellt (1-$((idx - 1)), alapértelmezett: $def_idx): " MODEL_PICK || MODEL_PICK="$def_idx"
    fi
    # HU: Csak tiszta decimális számokat fogadunk el - a "08" jellegű bevitelnél
    #     a bash '[' aritmetika octálisnak értelmezné és elszállna.
    # EN: Accept only plain decimal input - values like "08" would crash bash's
    #     '[' arithmetic (invalid octal) without normalization.
    case "$MODEL_PICK" in
        ''|*[!0-9]*) MODEL_PICK="$def_idx" ;;
    esac
    MODEL_PICK=$((10#$MODEL_PICK))
    if [ "$MODEL_PICK" -ge 1 ] && [ "$MODEL_PICK" -le "${#AVAILABLE_MODELS[@]}" ]; then
        SELECTED_MODEL="${AVAILABLE_MODELS[$((MODEL_PICK - 1))]}"
    fi
fi

echo "[+] Model: $(basename "$SELECTED_MODEL")"

# 6. Prompt és kontextus összeállítása / Assemble prompt and context
CTX_SIZE=4096
if [ "$TOTAL_RAM_MB" -lt 3500 ] && [ "$GPU_OFFLOAD_LAYERS" -eq 0 ]; then
    CTX_SIZE=2048
    if [ "$SELECTED_LANG" = "en" ]; then
        echo "[*] RAM < 4GB: context window optimized to 2048 tokens."
    else
        echo "[*] 4GB alatti RAM: kontextusablak 2048 tokenre optimalizálva."
    fi
elif [ "$TOTAL_RAM_MB" -ge 12000 ] || [ "$VRAM_MB" -ge 6000 ]; then
    CTX_SIZE=8192
    echo "[*] Large RAM/VRAM detected -> context window expanded to 8192 tokens."
fi

# 6. Prompt és tömör, kulcs-maszkolt kontextus összeállítása / Assemble redacted concise prompt
build_ai_triage_summary() {
    local src="$1"
    local max_lines="$2"
    [ -s "$src" ] || return 0
    awk -v max_l="$max_lines" '
        BEGIN { count=0; in_blk=0; in_net=0; in_srt=0; in_fstab=0 }
        /=== OFFLINE WINDOWS ÉS SZOFTVER LICENCEK/ { in_blk=0; in_net=0; in_srt=0; in_fstab=0; skip_licenses=1; next }
        /=== KRITIKUS HIBANAPLÓ/ { skip_licenses=0; in_blk=1 }
        /=== WINDOWS BOOT JAVÍTÁSI NAPLÓ/ { skip_licenses=0; in_srt=1 }
        /=== LINUX FSTAB UUID ELLENŐRZÉS/ { skip_licenses=0; in_fstab=1 }
        /=== HÁTTÉRTÁRAK ÉS BLOKKESZKÖZÖK ===/ { skip_licenses=0; in_blk=1 }
        /=== SMART MEREVLEMEZ/ { in_blk=0 }
        /=== FÁJLRENDSZER INTEGRITÁS/ { in_blk=0 }
        skip_licenses { next }
        /Gyári Windows Kulcs|MSDM Key|Product Key|API kulcsok|API Keys/ {
            sub(/:.*/, ": [REDACTED_FOR_AI]")
        }
        NR <= 34 || in_blk || in_srt || in_fstab || /\[!\]|KRITIKUS|RIASZTÁS|CRITICAL|WARNING|ALERT|DIRTY|corrupt|Error|FAIL|BitLocker|crypto_LUKS|VMD|not .*clean/ {
            print
            count++
            if (count >= max_l) exit
        }
    ' "$src"
}

TRIAGE_SUMMARY_LIMIT=85
[ "$CTX_SIZE" -eq 2048 ] && TRIAGE_SUMMARY_LIMIT=45
[ "$CTX_SIZE" -ge 8192 ] && TRIAGE_SUMMARY_LIMIT=130

PROMPT_PAYLOAD="/tmp/sysadmin_init_prompt.txt"
cat "$SYSTEM_PROMPT_FILE" > "$PROMPT_PAYLOAD"

if [ -s "$TRIAGE_OUT" ]; then
    if [ "$SELECTED_LANG" = "en" ]; then
        echo -e "\n\nCURRENT MACHINE CONCISE DIAGNOSTIC SUMMARY (full report in saves/latest.txt):\n" >> "$PROMPT_PAYLOAD"
    else
        echo -e "\n\nAKTUÁLIS GÉP TÖMÖR DIAGNOSZTIKAI KIVONATA (teljes adatlap a saves/latest.txt-ben):\n" >> "$PROMPT_PAYLOAD"
    fi
    build_ai_triage_summary "$TRIAGE_OUT" "$TRIAGE_SUMMARY_LIMIT" >> "$PROMPT_PAYLOAD"
fi

if [ -n "$ANALYZE_FILE" ]; then
    echo -e "\n\nEXTRA ANALYZED FILE ($ANALYZE_FILE):\n" >> "$PROMPT_PAYLOAD"
    tail -n 100 "$ANALYZE_FILE" >> "$PROMPT_PAYLOAD" 2>/dev/null || true
    echo "[+] Csatolt elemzendő fájl / Attached extra file: $ANALYZE_FILE"
fi

if [ "$SELECTED_LANG" = "en" ]; then
    echo -e "\n\nIMPORTANT: Please communicate and respond with the user strictly in English.\n" >> "$PROMPT_PAYLOAD"
else
    echo -e "\n\nFONTOS: Kérlek, hogy a felhasználóval magyar nyelven kommunikálj és magyarul válaszolj.\n" >> "$PROMPT_PAYLOAD"
fi

THREADS=$(nproc 2>/dev/null || echo 2)

echo "=========================================================="
if [ "$SELECTED_LANG" = "en" ]; then
    echo "[+] BM_SmallLM (SysAdmin Rescue + offline AI Assistant) is ready!"
    echo "    All diagnostics persisted to USB 'saves/' folder."
    echo "    Feel free to ask about hardware issues or recovery commands. Exit: Ctrl+C"
else
    echo "[+] A BM_SmallLM (SysAdmin Rescue + offline AI Assistant) indításra kész!"
    echo "    Minden diagnosztikai adat elmentve a pendrive 'saves/' mappájába."
    echo "    Kérdezz bátran a hibáról vagy a gépről. Kilépés: Ctrl+C"
fi
echo "=========================================================="

export LD_LIBRARY_PATH="${EXTRA_LIB_DIR}${LLAMA_LIB_DIR}:${LD_LIBRARY_PATH:-}"

exec "$LLAMA_BIN" \
    -m "$SELECTED_MODEL" \
    --system-prompt-file "$PROMPT_PAYLOAD" \
    -c "$CTX_SIZE" \
    -t "$THREADS" \
    -ngl "$GPU_OFFLOAD_LAYERS" \
    -cnv \
    --color \
    --repeat-penalty 1.15 \
    --repeat-last-n 128 \
    --temp 0.35
