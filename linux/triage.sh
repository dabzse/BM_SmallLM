#!/usr/bin/env bash
# ==============================================================================
# BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Bővített Linux Triage & Szerviz Adatlap Készítő
# BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Advanced Linux Triage & Hardware Diagnostic Report Engine
# 
# HU: Készít egy ügyfélbarát összefoglalót és részletes műszaki diagnosztikát.
#     Ha nincs HDD/SSD a gépben, kizárólag a pendrive 'saves/datetime.txt' fájljába ment.
# EN: Generates a customer-ready service summary and detailed technical diagnostics.
#     If no internal HDD/SSD exists, saves strictly to USB 'saves/datetime.txt'.
# ==============================================================================

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

COPY_TO_DISK=0
NO_SECRETS=0
POS_ARGS=()
for arg in "$@"; do
    case "$arg" in
        --copy-to-disk) COPY_TO_DISK=1 ;;
        --no-secrets) NO_SECRETS=1 ;;
        *) POS_ARGS+=("$arg") ;;
    esac
done

OUT_FILE="${POS_ARGS[0]:-/tmp/sysadmin_triage.txt}"
SAVES_DIR="${POS_ARGS[1]:-$BASE_DIR/saves}"
mkdir -p "$SAVES_DIR" 2>/dev/null || true
rm -f "$OUT_FILE"

log_section() {
    echo -e "\n--------------------------------------------------------------------------------" >> "$OUT_FILE"
    echo "=== $1 ===" >> "$OUT_FILE"
    echo "--------------------------------------------------------------------------------" >> "$OUT_FILE"
}

read_sysfs() {
    local path="$1"
    if [ -r "$path" ]; then
        local val
        val=$(cat "$path" 2>/dev/null | tr -d '\r\n' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
        if [ -n "$val" ] && [ "$val" != "None" ] && [ "$val" != "Default string" ] && [ "$val" != "To be filled by O.E.M." ]; then
            echo "$val"
            return 0
        fi
    fi
    return 1
}

# 1. Alapadatok begyűjtése
SYS_VENDOR=$(read_sysfs /sys/class/dmi/id/sys_vendor || (command -v dmidecode >/dev/null 2>&1 && dmidecode -s system-manufacturer 2>/dev/null) || echo "Ismeretlen")
PROD_NAME=$(read_sysfs /sys/class/dmi/id/product_name || (command -v dmidecode >/dev/null 2>&1 && dmidecode -s system-product-name 2>/dev/null) || echo "Ismeretlen")
PROD_VERSION=$(read_sysfs /sys/class/dmi/id/product_version || echo "")
PROD_SERIAL=$(read_sysfs /sys/class/dmi/id/product_serial || (command -v dmidecode >/dev/null 2>&1 && dmidecode -s system-serial-number 2>/dev/null) || echo "Nem elérhető / Nincs jogosultság")
BOARD_SERIAL=$(read_sysfs /sys/class/dmi/id/board_serial || (command -v dmidecode >/dev/null 2>&1 && dmidecode -s baseboard-serial-number 2>/dev/null) || echo "Nem elérhető")
CHASSIS_SERIAL=$(read_sysfs /sys/class/dmi/id/chassis_serial || (command -v dmidecode >/dev/null 2>&1 && dmidecode -s chassis-serial-number 2>/dev/null) || echo "Nem elérhető")
PROD_UUID=$(read_sysfs /sys/class/dmi/id/product_uuid || (command -v dmidecode >/dev/null 2>&1 && dmidecode -s system-uuid 2>/dev/null) || echo "Nem elérhető")
ASSET_TAG=$(read_sysfs /sys/class/dmi/id/chassis_asset_tag || echo "")

BIOS_VER=$(read_sysfs /sys/class/dmi/id/bios_version || echo "Ismeretlen")
BIOS_DATE=$(read_sysfs /sys/class/dmi/id/bios_date || echo "")

# Boot mód (UEFI vs. Legacy BIOS) és Secure Boot ellenőrzése
if [ -d /sys/firmware/efi ]; then
    BOOT_MODE="UEFI"
    SB_STATE="Ismeretlen / Unknown"
    if command -v mokutil >/dev/null 2>&1; then
        MOK_OUT=$(mokutil --sb-state 2>/dev/null || true)
        if echo "$MOK_OUT" | grep -iq "enabled"; then
            SB_STATE="Bekapcsolva / Enabled"
        elif echo "$MOK_OUT" | grep -iq "disabled"; then
            SB_STATE="Kikapcsolva / Disabled"
        fi
    else
        SB_VAR=$(ls /sys/firmware/efi/efivars/SecureBoot-* 2>/dev/null | head -n 1 || true)
        if [ -n "$SB_VAR" ] && [ -r "$SB_VAR" ] && command -v od >/dev/null 2>&1; then
            SB_BYTE=$(od -An -t u1 "$SB_VAR" 2>/dev/null | awk '{print $NF}' || true)
            if [ "$SB_BYTE" = "1" ]; then
                SB_STATE="Bekapcsolva / Enabled"
            elif [ "$SB_BYTE" = "0" ]; then
                SB_STATE="Kikapcsolva / Disabled"
            fi
        fi
    fi
else
    BOOT_MODE="Legacy BIOS (CSM / MBR)"
    SB_STATE="N/A (Legacy)"
fi

# Windows kulcs kiolvasása (ACPI MSDM)
if [ "$NO_SECRETS" -eq 1 ]; then
    WIN_KEY="[Kihagyva (--no-secrets) / Skipped]"
else
    WIN_KEY="Nem található ACPI táblában"
    if [ -f /sys/firmware/acpi/tables/MSDM ]; then
        FOUND_KEY=$(tail -c 29 /sys/firmware/acpi/tables/MSDM 2>/dev/null | grep -E "^[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}$" || true)
        if [ -n "$FOUND_KEY" ]; then
            WIN_KEY="$FOUND_KEY"
        fi
    fi
fi

CPU_SUMMARY=$(grep -m 1 "model name" /proc/cpuinfo 2>/dev/null | cut -d':' -f2 | xargs || echo "Ismeretlen CPU")
RAM_TOTAL=$(awk '/^MemTotal:/{printf "%.1f GiB (%d MB)\n", $2/1048576, $2/1024}' /proc/meminfo 2>/dev/null || free -m 2>/dev/null | awk '/^Mem:/{printf "%d MB\n", $2}' || echo "Ismeretlen")
GPU_SUMMARY=$(lspci 2>/dev/null | grep -iE "^[0-9a-f:.]+ (VGA compatible|3D|Display) controller" | cut -d':' -f3- | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | awk 'NF{printf "%s%s", (c++ ? " | " : ""), $0} END{if(c) printf "\n"}' || true)
[ -n "$GPU_SUMMARY" ] || GPU_SUMMARY="Integrált / Alaplapi"
PRIMARY_MAC=$(ip -br link show 2>/dev/null | awk '$1!="lo"{print $3; exit}' || true)
[ -n "$PRIMARY_MAC" ] || PRIMARY_MAC="Nem elérhető / N/A"

BATTERY_SUMMARY=""
for bat in /sys/class/power_supply/BAT*; do
    [ -d "$bat" ] || continue
    b_full=$(cat "$bat/energy_full" 2>/dev/null || cat "$bat/charge_full" 2>/dev/null || echo "")
    b_des=$(cat "$bat/energy_full_design" 2>/dev/null || cat "$bat/charge_full_design" 2>/dev/null || echo "")
    b_cap=$(cat "$bat/capacity" 2>/dev/null || echo "")
    if [ -n "$b_full" ] && [ -n "$b_des" ] && [ "$b_des" -gt 0 ] 2>/dev/null; then
        b_health=$(awk -v f="$b_full" -v d="$b_des" 'BEGIN{printf "%.0f", (f/d)*100}')
        BATTERY_SUMMARY="${BATTERY_SUMMARY}$(basename "$bat"): ${b_health}% health${b_cap:+ (${b_cap}% charged)} "
    fi
done
[ -n "$BATTERY_SUMMARY" ] || BATTERY_SUMMARY="N/A (Asztali gép / Desktop vagy nincs akku)"

TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")

# ==============================================================================
# ÜGYFÉL ÁTADÓ LAP ÉS SZERVIZ ADATLAP (A JELENTÉS ELEJE)
# BILINGUAL SERVICE SHEET & HARDWARE REPORT (TOP OF REPORT)
# ==============================================================================
cat <<EOF > "$OUT_FILE"
================================================================================
          SZERVIZ ÉS GÉP DIAGNOSZTIKAI ADATLAP / SERVICE & HARDWARE REPORT
================================================================================
Dátum / Date:                      $TIMESTAMP
Gép Gyártó / Modell (Model):       $SYS_VENDOR $PROD_NAME $PROD_VERSION
Gép Gyári Száma (System S/N):      $PROD_SERIAL
Alaplap Gyári Száma (Board S/N):   $BOARD_SERIAL
Ház Sorozatszám (Chassis S/N):     $CHASSIS_SERIAL
Rendszer UUID (System UUID):       $PROD_UUID
Leltári szám (Asset Tag):          ${ASSET_TAG:-N/A}

--------------------------------------------------------------------------------
FIRMWARE & GYÁRI LICENCKULCSOK / FIRMWARE & OEM LICENSES
--------------------------------------------------------------------------------
BIOS / UEFI Verzió (Version):      $BIOS_VER ($BIOS_DATE)
Boot Mód / Boot Mode:              $BOOT_MODE (Secure Boot: $SB_STATE)
Gyári Windows Kulcs (MSDM Key):    $WIN_KEY

--------------------------------------------------------------------------------
FŐ HARDVERKOMPONENSEK / MAIN HARDWARE COMPONENTS
--------------------------------------------------------------------------------
Processzor / Processor (CPU):      $CPU_SUMMARY ($(nproc 2>/dev/null || echo 1) threads)
Rendszermemória / Total RAM:       $RAM_TOTAL
Grafikus vezérlő / Graphics (GPU): $GPU_SUMMARY
Akkumulátor / Battery Health:      $BATTERY_SUMMARY
Elsődleges MAC / Primary MAC:      $PRIMARY_MAC
================================================================================
(Részletes technikai napló és blokkeszközök / Detailed technical logs below)

EOF

# 2. Részletes CPU adatok / Detailed CPU info
log_section "PROCESSZOR RÉSZLETES ADATAI / DETAILED CPU INFO"
if command -v lscpu >/dev/null 2>&1; then
    lscpu | grep -E "Model name|Architecture|CPU\(s\):|Thread\(s\) per core|Core\(s\) per socket|CPU max MHz|CPU min MHz|Virtualization|L3 cache|Flags" | head -n 14 >> "$OUT_FILE"
fi

# 3. Részletes RAM modulok / Detailed RAM modules
log_section "MEMÓRIAMODULOK (FOGLALATOK, CHIPEK) / MEMORY MODULES & SLOTS"
echo "(értékek MiB / MB-ban):" >> "$OUT_FILE"
free -m >> "$OUT_FILE" 2>/dev/null || true
echo -e "\nFizikai modulok bontása (Slot / Gyártó / Típus / Sorozatszám):" >> "$OUT_FILE"
if command -v dmidecode >/dev/null 2>&1 && [ "$(id -u)" -eq 0 ]; then
    dmidecode -t memory 2>/dev/null | awk '
        /Memory Device$/ {in_dev=1; size=""; locator=""; type=""; speed=""; mfr=""; sn=""; pn=""}
        in_dev && /Locator:/ && !/Bank/ {locator=$2}
        in_dev && /Size:/ {size=$2" "$3}
        in_dev && /Type:/ && !/Detail/ {type=$2}
        in_dev && /Speed:/ && !/Configured/ {speed=$2" "$3}
        in_dev && /Manufacturer:/ {mfr=$2}
        in_dev && /Serial Number:/ {sn=$3}
        in_dev && /Part Number:/ {pn=$3}
        in_dev && (/^$/ || /Handle/) {
            if (size != "" && size !~ /No Module/) {
                print "  [Slot: " locator "] Méret: " size " | Típus: " type " " speed " | Gyártó: " mfr " | P/N: " pn " | S/N: " sn
            }
            in_dev=0
        }
    ' >> "$OUT_FILE"
else
    echo "  (Részletes moduladatok lekérdezéséhez root jogosultság szükséges)" >> "$OUT_FILE"
fi

# 4. GPU és VRAM részletek
log_section "GRAFIKUS VEZÉRLŐK (GPU) ÉS VRAM MEMÓRIA"
if command -v lspci >/dev/null 2>&1; then
    lspci -nnk 2>/dev/null | grep -iA3 -E "vga|3d|display" >> "$OUT_FILE"
fi
if command -v nvidia-smi >/dev/null 2>&1; then
    echo -e "\nNVIDIA Driver & VRAM infó:" >> "$OUT_FILE"
    nvidia-smi --query-gpu=name,memory.total,memory.free,driver_version --format=csv,noheader 2>/dev/null >> "$OUT_FILE"
fi

# 5. Hálózat és MAC címek
log_section "HÁLÓZATI CSATOLÓK ÉS MAC CÍMEK"
if command -v ip >/dev/null 2>&1; then
    echo "Fizikai és virtuális interfészek:" >> "$OUT_FILE"
    NET_IFACES=$(ip -br link show 2>/dev/null | awk '$1!="lo"{printf "  Csatoló: %s | Állapot: %s | Fizikai MAC: %s\n", $1, $2, $3}')
    if [ -n "$NET_IFACES" ]; then
        echo "$NET_IFACES" >> "$OUT_FILE"
    else
        echo "  (Nincs aktív nem-lo hálózati csatoló / Only loopback)" >> "$OUT_FILE"
    fi
    echo -e "\nIP címek és átjáró:" >> "$OUT_FILE"
    ip -br addr show 2>/dev/null >> "$OUT_FILE"
    ip route show default 2>/dev/null >> "$OUT_FILE"
fi

# 6. Háttértárak és Partíciók
log_section "HÁTTÉRTÁRAK ÉS BLOKKESZKÖZÖK"
SELF_DISK=""
if command -v df >/dev/null 2>&1 && command -v lsblk >/dev/null 2>&1; then
    SELF_SRC=$(df -P "$BASE_DIR" 2>/dev/null | awk 'NR==2{print $1}' || true)
    if [ -n "$SELF_SRC" ] && [ -b "$SELF_SRC" ]; then
        SELF_DISK=$(lsblk -no PKNAME "$SELF_SRC" 2>/dev/null | head -n 1 || true)
        [ -n "$SELF_DISK" ] || SELF_DISK=$(basename "$SELF_SRC")
    fi
fi

INTERNAL_DISKS=()
OTHER_USB_DISKS=()
DISK_WRITE_RISKY=0
INTERNAL_DISKS_FOUND=0
if command -v lsblk >/dev/null 2>&1; then
    # HU: MOUNTPOINT az utolsó oszlop (szinguláris), hogy ne csússzanak el a táblázat oszlopai
    # EN: Keep singular MOUNTPOINT as the final column so columns stay aligned without bind-mount floods
    lsblk -o NAME,SIZE,TYPE,PTTYPE,FSTYPE,MODEL,SERIAL,UUID,MOUNTPOINT 2>/dev/null >> "$OUT_FILE" || \
        lsblk -o NAME,SIZE,TYPE,FSTYPE,MODEL,SERIAL,UUID,MOUNTPOINT 2>/dev/null >> "$OUT_FILE" || true

    # HU: Belső diszkek szétválasztása a mentő pendrive-tól és egyéb USB/cserélhető/loop eszközöktől
    # EN: Separate internal disks from rescue USB and other USB/removable/virtual devices
    while IFS= read -r dname; do
        [ -n "$dname" ] || continue
        case "$dname" in
            loop*|ram*|zram*|sr*|fd*) continue ;;
        esac
        [ "$dname" = "$SELF_DISK" ] && continue
        d_tran=$(lsblk -dno TRAN "/dev/$dname" 2>/dev/null | xargs || true)
        d_rm=$(lsblk -dno RM "/dev/$dname" 2>/dev/null | xargs || true)
        if [ "$d_tran" = "usb" ] || [ "$d_rm" = "1" ]; then
            OTHER_USB_DISKS+=("$dname")
        else
            INTERNAL_DISKS+=("$dname")
        fi
    done < <(lsblk -dno NAME,TYPE 2>/dev/null | awk '$2=="disk"{print $1}' || true)

    if [ "${#INTERNAL_DISKS[@]}" -gt 0 ]; then
        INTERNAL_DISKS_FOUND=1
    fi
    if [ -n "$SELF_DISK" ]; then
        echo -e "\n[i] Mentő pendrive / Rescue USB (kizárva a céllemez-vizsgálatból): /dev/$SELF_DISK" >> "$OUT_FILE"
    fi
    if [ "${#OTHER_USB_DISKS[@]}" -gt 0 ]; then
        echo "[i] Egyéb USB/cserélhető meghajtó(k) / Other USB/removable drive(s): ${OTHER_USB_DISKS[*]}" >> "$OUT_FILE"
    fi

    # Titkosítás / Speciális tárolók (BitLocker, LUKS, LVM, mdadm RAID, Intel VMD)
    for bl_part in $(lsblk -lno NAME,FSTYPE 2>/dev/null | awk '$2=="BitLocker"{print $1}'); do
        echo -e "\n[!] TITKOSÍTÁS / ENCRYPTION: /dev/$bl_part BitLockerrel védett / protected by BitLocker!" >> "$OUT_FILE"
        echo "    -> Feloldás Linux alatt 'dislocker'-rel + 48 számjegyű helyreállító kulccsal lehetséges." >> "$OUT_FILE"
    done
    for luks_part in $(lsblk -lno NAME,FSTYPE 2>/dev/null | awk '$2=="crypto_LUKS"{print $1}'); do
        echo -e "\n[!] TITKOSÍTÁS / ENCRYPTION: /dev/$luks_part LUKS titkosított partíció / LUKS encrypted!" >> "$OUT_FILE"
        echo "    -> Feloldás: 'cryptsetup luksOpen /dev/$luks_part cryptroot'" >> "$OUT_FILE"
    done
fi

if [ -r /proc/mdstat ] && grep -qE '^md[0-9]+' /proc/mdstat 2>/dev/null; then
    echo -e "\n[i] Szoftveres RAID (mdadm /proc/mdstat):" >> "$OUT_FILE"
    cat /proc/mdstat >> "$OUT_FILE" 2>/dev/null || true
fi
if command -v lvs >/dev/null 2>&1; then
    LVM_OUT=$(lvs --noheadings 2>/dev/null || true)
    if [ -n "$LVM_OUT" ]; then
        echo -e "\n[i] LVM kötetek / LVM Logical Volumes:" >> "$OUT_FILE"
        echo "$LVM_OUT" >> "$OUT_FILE"
    fi
fi

if [ "$INTERNAL_DISKS_FOUND" -eq 0 ]; then
    echo -e "\n[!] FIGYELEM: A gépben NEM található beépített merevlemez vagy SSD!" >> "$OUT_FILE"
    echo "    (A gép diszk nélküli, vagy a meghajtó nem kap áramot / hibás a vezérlő)." >> "$OUT_FILE"
fi
if command -v lspci >/dev/null 2>&1; then
    VMD_CTRL=$(lspci -nn 2>/dev/null | grep -iE "Volume Management Device|VMD|RAID bus controller" || true)
    if [ -n "$VMD_CTRL" ]; then
        echo -e "\n[i] Tárolóvezérlő megjegyzés (Intel VMD / RAID): $VMD_CTRL" >> "$OUT_FILE"
        echo "    -> Ha egy modern NVMe SSD hiányzik a listából, kapcsold ki a BIOS-ban az Intel VMD / RST RAID-et (AHCI módba)!" >> "$OUT_FILE"
    fi
fi

if command -v smartctl >/dev/null 2>&1 && [ "$(id -u)" -eq 0 ] && [ "$INTERNAL_DISKS_FOUND" -eq 1 ]; then
    log_section "SMART MEREVLEMEZ ÉS SSD RÉSZLETES ÁLLAPOT / DETAILED S.M.A.R.T. STATUS"
    for dev in "${INTERNAL_DISKS[@]}"; do
        DEV_PATH="/dev/$dev"
        if [ ! -b "$DEV_PATH" ]; then continue; fi

        DISK_MODEL=$(lsblk -dno MODEL "$DEV_PATH" 2>/dev/null | xargs || echo "$dev")
        DISK_SIZE=$(lsblk -dno SIZE "$DEV_PATH" 2>/dev/null | xargs || echo "")
        echo -e "\nMeghajtó / Drive: $DEV_PATH ($DISK_MODEL, $DISK_SIZE)" >> "$OUT_FILE"

        # 1. Általános egészség / Overall health
        HEALTH=$(smartctl -H "$DEV_PATH" 2>/dev/null | grep -iE "overall-health|result:" | awk -F':' '{print $2}' | xargs || echo "Nem lekérdezhető / N/A")
        echo "   * Általános SMART státusz / Health: $HEALTH" >> "$OUT_FILE"
        if echo "$HEALTH" | grep -iqE "failed|bad"; then
            DISK_WRITE_RISKY=1
        fi

        # 2. NVMe vagy SATA/ATA elágazás / NVMe vs SATA/ATA branch
        if echo "$dev" | grep -q "nvme"; then
            NVME_LOG=$(smartctl -a "$DEV_PATH" 2>/dev/null || true)
            CRIT_WARN=$(echo "$NVME_LOG" | grep -i "Critical Warning:" | awk '{print $NF}' || echo "")
            AVAIL_SPARE=$(echo "$NVME_LOG" | grep -i "Available Spare:" | head -n 1 | awk '{print $NF}' || echo "")
            PERCENT_USED=$(echo "$NVME_LOG" | grep -i "Percentage Used:" | awk '{print $NF}' || echo "")
            MEDIA_ERRS=$(echo "$NVME_LOG" | grep -i "Media and Data Integrity Errors:" | awk '{print $NF}' | sed 's/[^0-9].*//' || echo "")

            if [ -n "$PERCENT_USED" ]; then
                echo "   * NVMe Elhasználódás / Wear: $PERCENT_USED | Tartalék / Spare: $AVAIL_SPARE" >> "$OUT_FILE"
            fi
            if [ -n "$MEDIA_ERRS" ] && [ "$MEDIA_ERRS" -gt 0 ] 2>/dev/null; then
                DISK_WRITE_RISKY=1
                echo "   [!] KRITIKUS SSD HIBA / CRITICAL SSD ERROR: Media Integrity Errors = $MEDIA_ERRS!" >> "$OUT_FILE"
                echo "       -> Az SSD memóriachipjei hibásak, azonnali mentés/csere javasolt / Backup & replace SSD!" >> "$OUT_FILE"
            fi
            if [ -n "$CRIT_WARN" ] && [ "$CRIT_WARN" != "0x00" ] && [ "$CRIT_WARN" != "0" ]; then
                DISK_WRITE_RISKY=1
                echo "   [!] KRITIKUS NVMe FIGYELMEZTETÉS / CRITICAL NVMe WARNING: $CRIT_WARN!" >> "$OUT_FILE"
            fi
        else
            SMART_ATTRS=$(smartctl -A "$DEV_PATH" 2>/dev/null || true)
            RAW_05=$(echo "$SMART_ATTRS" | awk '$1=="5" || $2=="Reallocated_Sector_Ct" {print $10}' | head -n 1 | sed 's/[^0-9].*//' || echo "")
            RAW_197=$(echo "$SMART_ATTRS" | awk '$1=="197" || $2=="Current_Pending_Sector" {print $10}' | head -n 1 | sed 's/[^0-9].*//' || echo "")
            RAW_198=$(echo "$SMART_ATTRS" | awk '$1=="198" || $2=="Offline_Uncorrectable" {print $10}' | head -n 1 | sed 's/[^0-9].*//' || echo "")
            RAW_199=$(echo "$SMART_ATTRS" | awk '$1=="199" || $2=="UDMA_CRC_Error_Count" {print $10}' | head -n 1 | sed 's/[^0-9].*//' || echo "")
            RAW_09=$(echo "$SMART_ATTRS" | awk '$1=="9" || $2=="Power_On_Hours" {print $10}' | head -n 1 | sed 's/[^0-9].*//' || echo "")
            RAW_TEMP=$(echo "$SMART_ATTRS" | awk '($1=="194" || $2=="Temperature_Celsius") {print $10}' | head -n 1 | sed 's/[^0-9].*//' || echo "")

            if [ -n "$RAW_09" ] && [ "$RAW_09" -gt 0 ] 2>/dev/null; then
                echo "   * Üzemóra / Power-On Hours: $RAW_09 h (~$((RAW_09 / 24)) nap / days)" >> "$OUT_FILE"
            fi
            if [ -n "$RAW_TEMP" ]; then
                echo "   * Hőmérséklet / Temp: $RAW_TEMP °C" >> "$OUT_FILE"
            fi

            # Kritikus attribútumok kiértékelése / Critical attribute checks
            if [ -z "$RAW_05" ]; then
                echo "   * Áthelyezett szektorok (05 Reallocated): N/A (nem támogatott / USB-híd)" >> "$OUT_FILE"
            elif [ "$RAW_05" -gt 0 ] 2>/dev/null; then
                DISK_WRITE_RISKY=1
                echo "   [!] KRITIKUS HARDVERHIBA / CRITICAL DISK ERROR: Reallocated Sector Count (ID 05) = $RAW_05!" >> "$OUT_FILE"
                echo "       -> A lemez felülete fizikailag sérült / Physical surface damage (BAD SECTORS)." >> "$OUT_FILE"
                echo "       -> Azonnali adatmentés (ddrescue), írás és chkdsk TILOS! / Backup via ddrescue, DO NOT write/chkdsk!" >> "$OUT_FILE"
            else
                echo "   * Áthelyezett szektorok (05 Reallocated): 0 (Tiszta / Clean)" >> "$OUT_FILE"
            fi

            if [ -n "$RAW_197" ] && [ "$RAW_197" -gt 0 ] 2>/dev/null; then
                DISK_WRITE_RISKY=1
                echo "   [!] KRITIKUS VESZÉLY / CRITICAL DANGER: Current Pending Sectors (ID 197) = $RAW_197!" >> "$OUT_FILE"
                echo "       -> Olvashatatlan szektorok, fagyást/sérülést okoz! / Unreadable unstable sectors!" >> "$OUT_FILE"
            fi

            if [ -n "$RAW_198" ] && [ "$RAW_198" -gt 0 ] 2>/dev/null; then
                DISK_WRITE_RISKY=1
                echo "   [!] KRITIKUS HIBA / CRITICAL ERROR: Offline Uncorrectable (ID 198) = $RAW_198!" >> "$OUT_FILE"
            fi

            if [ -n "$RAW_199" ] && [ "$RAW_199" -gt 0 ] 2>/dev/null; then
                echo "   [i] SATA ADATKÁBEL FIGYELMEZTETÉS / SATA CABLE WARNING: UDMA CRC Errors (ID 199) = $RAW_199!" >> "$OUT_FILE"
                echo "       -> Sérült SATA kábel vagy laza csatlakozó / Replace SATA cable or switch port!" >> "$OUT_FILE"
            fi
        fi
    done
fi

# Lemezterület és foglaltság ellenőrzése / Disk capacity and usage checks
log_section "LEMEZFOGLALTSÁG ÉS KAPACITÁS / DISK USAGE & CAPACITY (DF)"
if command -v df >/dev/null 2>&1; then
    df -hT -x tmpfs -x devtmpfs -x squashfs -x overlay -x iso9660 2>/dev/null >> "$OUT_FILE" || true
    df -hP -x tmpfs -x devtmpfs -x squashfs -x overlay -x iso9660 2>/dev/null | awk 'NR>1 {gsub("%","",$5); if ($5>=95) print $6 " (" $5 "% használt / used, dev: " $1 ")"}' | while read -r full_part; do
        if [ -n "$full_part" ]; then
            echo -e "\n[!] FIGYELEM / WARNING: A partíció majdnem vagy teljesen betelt / Partition nearly or completely full: $full_part" >> "$OUT_FILE"
            echo "    -> Linux: root lemezen 'tune2fs -m 1 /dev/sdX' felszabadít 4% tartalékot / frees 4% reserved blocks." >> "$OUT_FILE"
            echo "    -> Windows: C:\\Windows\\Temp vagy SoftwareDistribution törlése / Clean temp folders." >> "$OUT_FILE"
        fi
    done
fi

# Fájlrendszer integritás és Dirty flag / Filesystem integrity and dirty flags
log_section "FÁJLRENDSZER INTEGRITÁS ÉS DIRTY FLAGEK / FILESYSTEM INTEGRITY & DIRTY FLAGS"
for part in $(lsblk -lno NAME,FSTYPE 2>/dev/null | awk '$2=="ntfs"{print $1}'); do
    part_pk=$(lsblk -no PKNAME "/dev/$part" 2>/dev/null | head -n 1 || true)
    [ -n "$SELF_DISK" ] && [ "$part_pk" = "$SELF_DISK" ] && continue
    if command -v ntfsfix >/dev/null 2>&1; then
        NTFS_TEST=$(ntfsfix -n "/dev/$part" 2>&1 || true)
        # HU: Ha a meghajtó meg sem nyitható (jogosultság, foglalt eszköz, nem root),
        #     az ntfsfix "Error opening"/"FAILED"/"Volume is corrupt" üzenetet nyomtat -
        #     ez NEM jelent dirty kötetet, csak ellenőrizhetetlen állapotot.
        # EN: If the device cannot be opened (permissions, busy, non-root), ntfsfix prints
        #     "Error opening"/"FAILED"/"Volume is corrupt" - that is NOT a dirty volume,
        #     only an unverifiable state. Skip the alert in that case.
        if echo "$NTFS_TEST" | grep -qiE "error opening|permission denied|failed to startup|no such file|usage:"; then
            echo "[i] /dev/$part (NTFS): nem ellenőrizhető / could not be checked (hozzáférés megtagadva, eszköz foglalt vagy nem root)." >> "$OUT_FILE"
        elif echo "$NTFS_TEST" | grep -iqE "dirty|corrupt"; then
            DISK_WRITE_RISKY=1
            echo "[!] RIASZTÁS / ALERT: /dev/$part (NTFS): A kötet DIRTY vagy sérült / Volume is dirty or corrupt!" >> "$OUT_FILE"
            echo "    -> A Windows nem szabályosan állt le, vagy chkdsk /f szükséges / chkdsk /f needed." >> "$OUT_FILE"
            echo "    -> FONTOS / IMPORTANT: Linux alatt csak 'mount -o ro' módban csatold! / Mount read-only in Linux!" >> "$OUT_FILE"
        else
            echo "[+] /dev/$part (NTFS): Tiszta állapot / Clean status." >> "$OUT_FILE"
        fi
    fi
done
for part in $(lsblk -lno NAME,FSTYPE 2>/dev/null | awk '$2=="ext4"{print $1}'); do
    part_pk=$(lsblk -no PKNAME "/dev/$part" 2>/dev/null | head -n 1 || true)
    [ -n "$SELF_DISK" ] && [ "$part_pk" = "$SELF_DISK" ] && continue
    if command -v tune2fs >/dev/null 2>&1; then
        FS_STATE=$(tune2fs -l "/dev/$part" 2>/dev/null | grep -i "Filesystem state" | awk -F':' '{print $2}' | xargs || true)
        if [ -n "$FS_STATE" ]; then
            echo "[*] /dev/$part (ext4) állapot / state: $FS_STATE" >> "$OUT_FILE"
            if echo "$FS_STATE" | grep -iqv "clean"; then
                DISK_WRITE_RISKY=1
                echo "    [!] Figyelem / Warning: Fájlrendszer nem 'clean'. 'fsck -f /dev/$part' javasolt!" >> "$OUT_FILE"
            fi
        fi
    fi
done

# 6b. Felcsatolt Windows SrtTrail.txt és Linux /etc/fstab UUID ellenőrzés
# EN: Check mounted Windows boot repair log (SrtTrail.txt) and Linux /etc/fstab UUID mismatches
for target_mp in /mnt/* /media/* /run/media/*; do
    [ -d "$target_mp" ] || continue
    SRT_LOG=$(find "$target_mp" -maxdepth 4 -ipath "*/Windows/System32/Logfiles/Srt/SrtTrail.txt" 2>/dev/null | head -n 1 || true)
    if [ -n "$SRT_LOG" ] && [ -r "$SRT_LOG" ]; then
        log_section "WINDOWS BOOT JAVÍTÁSI NAPLÓ (SrtTrail.txt)"
        echo "Forrás / Source: $SRT_LOG" >> "$OUT_FILE"
        grep -v '^[[:space:]]*$' "$SRT_LOG" 2>/dev/null | tail -n 25 >> "$OUT_FILE" || true
    fi
    if [ -r "$target_mp/etc/fstab" ] && command -v lsblk >/dev/null 2>&1; then
        ALL_SYS_UUIDS=$(lsblk -lno UUID,PARTUUID 2>/dev/null | tr ' ' '\n' | grep -v '^$' || true)
        BAD_FSTAB=""
        while IFS= read -r fstab_id; do
            [ -n "$fstab_id" ] || continue
            if ! echo "$ALL_SYS_UUIDS" | grep -Fxq "$fstab_id"; then
                BAD_FSTAB="${BAD_FSTAB}  [!] Hiányzó/hibás UUID az fstab-ban ($target_mp/etc/fstab): $fstab_id\n"
            fi
        done < <(grep -v '^[[:space:]]*#' "$target_mp/etc/fstab" 2>/dev/null | grep -oE '(PART)?UUID=[^[:space:]]+' | cut -d'=' -f2 | tr -d '"' || true)
        if [ -n "$BAD_FSTAB" ]; then
            log_section "LINUX FSTAB UUID ELLENŐRZÉS / FSTAB UUID CHECK"
            printf "%b" "$BAD_FSTAB" >> "$OUT_FILE"
        fi
    fi
done

# 7. Offline Windows Kulcsok és Licenszek / Offline Windows Keys and Licenses
if [ "$NO_SECRETS" -eq 1 ]; then
    log_section "OFFLINE WINDOWS ÉS SZOFTVER LICENCEK / OFFLINE SOFTWARE LICENSES (REGISTRY)"
    echo "[i] Kulcskinyerés és kaptármentés kihagyva (--no-secrets mód) / Skipped due to --no-secrets." >> "$OUT_FILE"
elif [ -f "$SCRIPT_DIR/extract_keys.py" ]; then
    log_section "OFFLINE WINDOWS ÉS SZOFTVER LICENCEK / OFFLINE SOFTWARE LICENSES (REGISTRY)"
    if ! command -v python3 >/dev/null 2>&1; then
        echo "[i] 'python3' nem elérhető ezen a minimális Live rendszeren — a kulcskinyerő kihagyva." >> "$OUT_FILE"
        echo "    (Teljesebb Live ISO-ról, pl. SystemRescue/Debian/Knoppix alól automatikusan lefut)." >> "$OUT_FILE"
    else
        FOUND_WIN=0
        for win_mount in /mnt/* /media/* /run/media/*; do
            if [ -d "$win_mount/Windows/System32/config" ] || [ -d "$win_mount/windows/system32/config" ]; then
                python3 -B "$SCRIPT_DIR/extract_keys.py" "$win_mount" --backup "$SAVES_DIR" >> "$OUT_FILE" 2>/dev/null || true
                FOUND_WIN=1
                break
            fi
        done
        if [ "$FOUND_WIN" -eq 0 ]; then
            echo "Nem található felcsatolt Windows partíció / No mounted Windows partition found." >> "$OUT_FILE"
            if command -v lsblk >/dev/null 2>&1 && lsblk -lno FSTYPE 2>/dev/null | grep -qi "^ntfs$"; then
                echo "    [i] Megjegyzés: Van NTFS partíció a gépen, de nincs felcsatolva (biztonsági okból nem csatoljuk automatikusan)." >> "$OUT_FILE"
                echo "        Csatold csak olvasható módban: 'mount -o ro /dev/sdXY /mnt/win', majd futtasd újra!" >> "$OUT_FILE"
            fi
        fi
    fi
fi

# 7b. UEFI Boot Sorrend / UEFI Boot Entries (if booted in UEFI mode)
if [ -d /sys/firmware/efi ] && command -v efibootmgr >/dev/null 2>&1; then
    log_section "UEFI BOOT BEJEGYZÉSEK / UEFI BOOT ENTRIES (EFIBOOTMGR)"
    efibootmgr -v 2>/dev/null >> "$OUT_FILE" || true
fi

# 8. Kritikus naplóhibák / Critical dmesg log
log_section "KRITIKUS HIBANAPLÓ (DMESG UTOLSÓ SOROK) / CRITICAL SYSTEM LOG (DMESG)"
if command -v dmesg >/dev/null 2>&1; then
    # HU: Ismétlődő kernelüzenetek (pl. e1000e ULP hibák) kiszűrése -
    #     azonos üzenetből csak az első előfordulás maradjon meg.
    # EN: Deduplicate repeated kernel messages (e.g. e1000e ULP errors) -
    #     keep only the first occurrence of each unique message.
    dmesg -l err,warn 2>/dev/null | tail -n 300 | awk '{ msg=$0; sub(/^\[[0-9.]+\][[:space:]]*/,"",msg); key=msg; gsub(/[0-9]+/,"#",key); if (!seen[key]++) print }' | tail -n 25 >> "$OUT_FILE" || dmesg 2>/dev/null | grep -iE "error|fail|corrupt|fault" | tail -n 25 >> "$OUT_FILE"
fi

echo -e "\n======================= DIAGNOSZTIKA VÉGE / END OF TRIAGE =======================" >> "$OUT_FILE"

# HU: Felesleges sorvégi szóközök eltávolítása a teljes jelentésből
# EN: Strip trailing whitespace from all lines in the generated report
sed -i 's/[[:space:]]*$//' "$OUT_FILE" 2>/dev/null || true

# ==============================================================================
# 9. MENTÉS A PENDRIVE 'saves/datetime.txt' MAPPÁJÁBA
# SAVE TO USB DRIVE 'saves/datetime.txt' FOLDER (GUARANTEED PERSISTENT SAVE)
# ==============================================================================
DATETIME_NAME=$(date "+%Y-%m-%d_%H-%M-%S")
USB_SAVE_FILE="$SAVES_DIR/${DATETIME_NAME}.txt"
LATEST_SAVE_FILE="$SAVES_DIR/latest.txt"

if cp "$OUT_FILE" "$USB_SAVE_FILE" 2>/dev/null; then
    cp "$OUT_FILE" "$LATEST_SAVE_FILE" 2>/dev/null || true
    echo "[+] SIKER / SUCCESS: Az adatlap elmentve a pendrive-ra / Report saved to USB: $USB_SAVE_FILE"
else
    echo "[!] Figyelem / Warning: A pendrive $SAVES_DIR mappája nem írható / USB saves directory not writable."
fi

# ==============================================================================
# 10. MENTÉS A GÉP BELSŐ LEMEZÉRE (CSAK --copy-to-disk MÓDBAN ÉS HA NEM KOCKÁZATOS)
# SAVE TO INTERNAL TARGET DISK (OPT-IN ONLY AND NEVER ON RISKY/DIRTY DISKS)
# ==============================================================================
SAVED_TO_INTERNAL=0
if [ "$COPY_TO_DISK" -eq 1 ]; then
    if [ "$DISK_WRITE_RISKY" -eq 1 ]; then
        echo "[!] BIZTONSÁGI VÉDELEM / SAFETY LOCK: Belső lemezre írás letiltva (SMART hiba vagy dirty fájlrendszer észlelve)!"
        echo "    Refusing --copy-to-disk because internal disk has SMART errors or dirty filesystem."
    else
        for mount_point in /mnt/* /media/* /run/media/*; do
            if [ -d "$mount_point" ] && [ -w "$mount_point" ]; then
                if [ -d "$mount_point/Windows" ] || [ -d "$mount_point/Users" ]; then
                    TARGET_FILE="$mount_point/Gep_Diagnosztika_es_Kulcsok.txt"
                    if cp "$OUT_FILE" "$TARGET_FILE" 2>/dev/null; then
                        echo "[+] Másolat elhelyezve a belső lemezre / Copy saved to disk: $TARGET_FILE"
                        SAVED_TO_INTERNAL=1
                    fi
                    find "$mount_point/Users" -maxdepth 2 -type d -name "Desktop" 2>/dev/null | while read -r dtop; do
                        if [ -w "$dtop" ]; then
                            cp "$OUT_FILE" "$dtop/Gep_Diagnosztika_es_Kulcsok.txt" 2>/dev/null || true
                        fi
                    done
                fi
            fi
        done
    fi
fi

if [ "$SAVED_TO_INTERNAL" -eq 0 ]; then
    if [ "$COPY_TO_DISK" -eq 0 ]; then
        echo "[i] Biztonsági alapértelmezés: belső lemezre írás kihagyva (--copy-to-disk nélkül)."
        echo "    Safe default: internal disk kept read-only (pass --copy-to-disk to copy report)."
    else
        echo "[i] Nincs elérhető biztonságosan írható belső Windows lemez / No safely writable Windows disk found."
    fi
    echo "    Mentés kizárólag a pendrive-on / Report safely persisted on USB only:"
    echo "    $USB_SAVE_FILE"
fi

chmod 644 "$OUT_FILE"
echo "[+] Triage kész / Triage complete."
