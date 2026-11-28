# Useful on-site rescue & AI commands / Hasznos helyszíni mentő- és AI-parancsok

Copy-paste ready command reference for Live Linux & Windows PE rescues.  
Közvetlenül másolható parancsgyűjtemény Live Linux és Windows PE mentésekhez.

[Magyar parancsgyűjtemény](#magyar) | [English command reference](#english)

---

<a id="magyar"></a>

## Magyar parancsgyűjtemény (csak másold és futtasd)

### 1. NTFS / exFAT csatolás, `noexec` vs. `ro` (törlés, írás, másolás, futtatás)

#### A) Mi van most felcsatolva és milyen módban (`ro`, `rw`, `noexec`)?

```bash
lsblk -f
mount | grep -E "ntfs|fuseblk|exfat|vfat"
```

#### B) Biztonságos, csak olvasható (`ro`) csatolás vizsgálathoz / mentéshez

```bash
sudo mkdir -p /mnt/win
sudo mount -o ro /dev/sdXY /mnt/win
```

#### C) Ha a pendrive `noexec` módban csatolt (és binárist futtatnál róla)

*(Megjegyzés: a `noexec` NEM tiltja a törlést `rm`, másolást `cp` vagy írást — csak programok közvetlen indítását!)*

```bash
# 1. megoldás: újracsatolás exec joggal (ha exFAT/NTFS támogatja)
sudo mount -o remount,rw,exec /mnt/usb

# 2. megoldás (mindig működik): bináris + .so fájlok áttétele /tmp-be
mkdir -p /tmp/bm_bin
cp /mnt/usb/BM_SmallLM/bin/llama-tux-cpu/* /tmp/bm_bin/
chmod +x /tmp/bm_bin/llama-cli
LD_LIBRARY_PATH=/tmp/bm_bin /tmp/bm_bin/llama-cli --version

# 3. Ha Linux .tar.gz csomagot / szimbolikus linket tartalmazó mappát másolnál exFAT/FAT32 pendrive-ra:
# (Az exFAT nem támogat symlinket -> bontsd ki /tmp-be, majd 'cp -fL' vagy 'cp -rL' oldja fel valódi fájllá!)
mkdir -p /tmp/ex && tar -xzf llama-b*-bin-ubuntu-x64.tar.gz -C /tmp/ex
cp -fL /tmp/ex/*/llama-cli /tmp/ex/*/*.so* /mnt/usb/BM_SmallLM/bin/llama-tux-cpu/ 2>/dev/null || cp -rL /tmp/ex/*/* /mnt/usb/BM_SmallLM/bin/llama-tux-cpu/
```

#### D) Ha NTFS-ről törölni / ráírni szeretnél, de `ro` (csak olvasható) módban van

> [!CAUTION]
> **S.M.A.R.T. hibás szektor (`05 Reallocated` / `197 Pending` > 0) esetén SOHA ne írj az NTFS lemezre!** Előbb készíts nyers képfájlt `ddrescue`-val!

```bash
# 1. Ellenőrizd a dirty flaget (NEM ír a lemezre!)
sudo ntfsfix -n /dev/sdXY

# 2. Próbáld meg írhatóra újracsatolni (kernel ntfs3 vagy ntfs-3g)
sudo mount -o remount,rw /mnt/win

# 3. Ha még mindig read-only: lecsatolás és kifejezett ntfs-3g / ntfs3 rw csatolás
sudo umount /mnt/win
sudo mount -t ntfs-3g -o rw /dev/sdXY /mnt/win
# (Vagy modern kernelen, ha nincs ntfs-3g):
sudo mount -t ntfs3 -o rw /dev/sdXY /mnt/win

# 4. Ha Windows Fast Startup / hibernáció (hiberfil.sys) zárja le az NTFS-t:
# FIGYELEM: a remove_hiberfile eldobja a mentett Windows alvásállapotot!
sudo umount /mnt/win
sudo mount -t ntfs-3g -o remove_hiberfile,rw /dev/sdXY /mnt/win

# 5. Ha csak a 'dirty' bit miatt tiltja (és nincs nálad Windows chkdsk):
# FIGYELEM: előbb ments, ha fontos adat van rajta!
sudo ntfsfix -d /dev/sdXY
sudo mount -t ntfs-3g -o rw /dev/sdXY /mnt/win
```

---

### 2. `llama-cli` + AI modell indítása (kézi és automatikus parancsok)

Állítsd be az útvonalat, ahol a pendrive csatolva van (pl. `/mnt/usb/BM_SmallLM`):

```bash
USB="/mnt/usb/BM_SmallLM"
export LD_LIBRARY_PATH="$USB/bin/llama-tux-cpu:$LD_LIBRARY_PATH"
```

#### A) Teljes csomag (hardverdiagnosztika + menü + AI indítás)

```bash
sudo bash "$USB/linux/run_ai.sh"
```

#### B) Csak hardver-, S.M.A.R.T.- és licencriport mentése `saves/`-be (AI nélkül, 32 biten is)

```bash
sudo bash "$USB/linux/triage.sh"
```

#### C) Kézi beszélgetés különböző modellekkel

```bash
# Magyar általános rendszergazda (Gemma 2 2B — szebb magyar nyelv, 4+ GB RAM):
"$USB/bin/llama-tux-cpu/llama-cli" -m "$USB/models/bartowski/gemma-2-2b-it-GGUF/gemma-2-2b-it-Q4_K_M.gguf" \
  --system-prompt-file "$USB/prompts/sysadmin_system_hu.txt" \
  -c 4096 -t "$(nproc)" -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35

# Parancs- és szkriptspecialista (Qwen 2.5 Coder 1.5B):
"$USB/bin/llama-tux-cpu/llama-cli" -m "$USB/models/Qwen/Qwen2.5-Coder-1.5B-Instruct-GGUF/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf" \
  --system-prompt-file "$USB/prompts/sysadmin_system_hu.txt" \
  -c 4096 -t "$(nproc)" -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.25

# Erős gép / GPU Vulkan gyorsítással (Llama 3.2 3B, >=4 GB VRAM):
LD_LIBRARY_PATH="$USB/bin/llama-tux-vulkan" "$USB/bin/llama-tux-vulkan/llama-cli" \
  -m "$USB/models/bartowski/Llama-3.2-3B-Instruct-GGUF/llama-3.2-3b-instruct-q4_k_m.gguf" \
  --system-prompt-file "$USB/prompts/sysadmin_system_hu.txt" \
  -c 4096 -t "$(nproc)" -ngl 99 -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35

# Régi / 1–2 GB RAM-os gép (SmolLM2 360M + ismétlésgátló):
"$USB/bin/llama-tux-cpu/llama-cli" -m "$USB/models/bartowski/SmolLM2-360M-Instruct-GGUF/smollm2-360m-instruct-q4_k_m.gguf" \
  --system-prompt-file "$USB/prompts/sysadmin_system_hu.txt" \
  -c 2048 -t "$(nproc)" -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35

# Diagnosztikai adatlap (saves/latest.txt) beadása közvetlen elemzésre:
{ cat "$USB/prompts/sysadmin_system_hu.txt"; echo -e "\nDIAGNOSZTIKA:\n"; cat "$USB/saves/latest.txt"; } > /tmp/ai_ctx.txt
"$USB/bin/llama-tux-cpu/llama-cli" -m "$USB/models/bartowski/gemma-2-2b-it-GGUF/gemma-2-2b-it-Q4_K_M.gguf" \
  --system-prompt-file /tmp/ai_ctx.txt -c 4096 -t "$(nproc)" -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35

# Valódi 32-bites (`bin/i686/llama-cli`) vagy No-AVX (`bin/noavx/llama-cli`) binárissal:
"$USB/bin/i686/llama-cli" -m "$USB/models/bartowski/SmolLM2-360M-Instruct-GGUF/smollm2-360m-instruct-q4_k_m.gguf" --no-mmap -c 2048 -t "$(nproc)" -cnv --repeat-penalty 1.15
"$USB/bin/noavx/llama-cli" -m "$USB/models/bartowski/gemma-2-2b-it-GGUF/gemma-2-2b-it-Q4_K_M.gguf" -c 4096 -t "$(nproc)" -cnv --repeat-penalty 1.15
```

---

### 3. S.M.A.R.T., hibás szektorok és `ddrescue` lemezmentés

```bash
# Gyors állapot és kritikus attribútumok (05, 197, 198, 199):
sudo smartctl -H /dev/sdX
sudo smartctl -A /dev/sdX | grep -E "Reallocated|Pending|Uncorrectable|UDMA_CRC|Power_On|Temperature"

# NVMe SSD egészség:
sudo smartctl -a /dev/nvme0n1 | grep -iE "health|warning|spare|percentage|integrity"

# Kétlépcsős biztonságos klónozás (ELŐSZÖR a jó szektorok, utána a hibásak!):
# 1. lépés (gyors, nem ragad le rossz szektoron):
sudo ddrescue -f -n /dev/sdX /mnt/backup/disk.img /mnt/backup/disk.map
# 2. lépés (3x újrapróbálja a kihagyott hibás blokkokat a map fájl segítségével):
sudo ddrescue -f -d -r3 /dev/sdX /mnt/backup/disk.img /mnt/backup/disk.map
```

---

### 4. Teli lemez (`100%`) és fájlrendszer-javítás

```bash
# Telítettség és legnagyobb mappák megkeresése (a csatolt céldiszken):
df -hT
sudo du -xhd1 /mnt/linux_root | sort -h

# Ext4 root-tartalék csökkentése 5%-ról 1%-ra (azonnal felszabadít helyet):
sudo tune2fs -m 1 /dev/sdXY

# Ext4 javítása (CSAK lecsatolt partíción!):
sudo umount /mnt/linux_root
sudo fsck -f -y /dev/sdXY
```

---

### 5. Boot helyreállítás (Linux GRUB & Windows BCD)

```bash
# Linux GRUB javítása chrootból (cseréld az sdXY / EFI partíciót a sajátodra!):
sudo mount /dev/sdX2 /mnt
# UEFI esetén csatold az EFI partíciót is:
sudo mount /dev/sdX1 /mnt/boot/efi
for i in dev dev/pts proc sys run; do sudo mount --bind /$i /mnt/$i; done
sudo chroot /mnt /bin/bash
# Chrooton belül:
grub-install /dev/sdX          # Legacy BIOS esetén
# VAGY UEFI esetén:
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB
update-grub
```

```bat
:: Windows PE (Hiren's / telepítő CMD) boot helyreállítás:
bootrec /fixmbr
bootrec /fixboot
bootrec /rebuildbcd

:: UEFI Windows EFI partíció újraírása (ha S: betűjellel csatoltad a FAT32 EFI partíciót):
bcdboot C:\Windows /s S: /f UEFI
```

---

### 6. Offline Windows kulcsok, jelszó törlés, BitLocker / LUKS & hálózat

```bash
# Windows kulcsok + nyers SOFTWARE hive mentése:
sudo python3 "$USB/linux/extract_keys.py" /mnt/win --backup "$USB/saves"
sudo python3 "$USB/linux/extract_keys.py" /mnt/win --search "Embarcadero"

# Elfelejtett helyi Windows jelszó törlése (chntpw):
sudo chntpw -i /mnt/win/Windows/System32/config/SAM

# BitLocker partíció megnyitása Linux alól (48 jegyű recovery kulccsal):
sudo mkdir -p /mnt/bitlocker /mnt/win_dec
sudo dislocker -V /dev/sdXY -p111111-222222-333333-444444-555555-666666-777777-888888 -- /mnt/bitlocker
sudo mount -o loop,ro /mnt/bitlocker/dislocker-file /mnt/win_dec

# LUKS titkosított Linux partíció megnyitása:
sudo cryptsetup luksOpen /dev/sdXY cryptroot
sudo mount -o ro /dev/mapper/cryptroot /mnt/linux_root

# Gyors hálózat-ellenőrzés / DHCP kérés:
ip -br addr
sudo dhclient -v
```

---

<a id="english"></a>

## English command reference (copy & run)

### 1. NTFS / exFAT mounting, `noexec` vs. `ro` (deleting, writing, copying, executing)

#### A) Inspect active mounts & flags (`ro`, `rw`, `noexec`)

```bash
lsblk -f
mount | grep -E "ntfs|fuseblk|exfat|vfat"
```

#### B) Safe read-only (`ro`) mount for inspection / recovery

```bash
sudo mkdir -p /mnt/win
sudo mount -o ro /dev/sdXY /mnt/win
```

#### C) Bypass `noexec` when executing binaries from USB

*(Note: `noexec` does NOT block deleting `rm`, copying `cp`, or writing files — it only blocks direct binary execution!)*

```bash
# Option 1: remount USB with exec permission
sudo mount -o remount,rw,exec /mnt/usb

# Option 2 (always works): stage binary + .so libs to /tmp
mkdir -p /tmp/bm_bin
cp /mnt/usb/BM_SmallLM/bin/llama-tux-cpu/* /tmp/bm_bin/
chmod +x /tmp/bm_bin/llama-cli
LD_LIBRARY_PATH=/tmp/bm_bin /tmp/bm_bin/llama-cli --version

# Option 3: Extracting/copying Linux llama-tux-* (.tar.gz / symlinks) onto an exFAT/FAT32 USB drive:
# (exFAT does not support symlinks -> extract to /tmp first, then dereference symlinks via 'cp -fL' / 'cp -rL'!)
mkdir -p /tmp/ex && tar -xzf llama-b*-bin-ubuntu-x64.tar.gz -C /tmp/ex
cp -fL /tmp/ex/*/llama-cli /tmp/ex/*/*.so* /mnt/usb/BM_SmallLM/bin/llama-tux-cpu/ 2>/dev/null || cp -rL /tmp/ex/*/* /mnt/usb/BM_SmallLM/bin/llama-tux-cpu/
```

#### D) Allow deleting / writing on NTFS mounted `ro` (read-only)

> [!CAUTION]
> **If S.M.A.R.T. shows bad sectors (`05 Reallocated` / `197 Pending` > 0), NEVER write to the NTFS disk!** Clone with `ddrescue` first!

```bash
# 1. Check dirty flag safely (does NOT modify disk)
sudo ntfsfix -n /dev/sdXY

# 2. Try simple remount read-write
sudo mount -o remount,rw /mnt/win

# 3. Explicit unmount & rw mount via ntfs-3g (or kernel ntfs3)
sudo umount /mnt/win
sudo mount -t ntfs-3g -o rw /dev/sdXY /mnt/win
# (Alternative on newer kernels without ntfs-3g):
sudo mount -t ntfs3 -o rw /dev/sdXY /mnt/win

# 4. If locked by Windows Fast Startup / hibernation (hiberfil.sys):
# WARNING: remove_hiberfile discards saved Windows sleep/hibernation state!
sudo umount /mnt/win
sudo mount -t ntfs-3g -o remove_hiberfile,rw /dev/sdXY /mnt/win

# 5. Last resort if dirty bit prevents rw mount (backup critical files first):
sudo ntfsfix -d /dev/sdXY
sudo mount -t ntfs-3g -o rw /dev/sdXY /mnt/win
```

---

### 2. Running `llama-cli` + AI models directly

Set your USB path once (adjust mount point as needed):

```bash
USB="/mnt/usb/BM_SmallLM"
export LD_LIBRARY_PATH="$USB/bin/llama-tux-cpu:$LD_LIBRARY_PATH"
```

#### A) Full launcher (triage + model menu + AI)

```bash
sudo bash "$USB/linux/run_ai.sh"
```

#### B) Save hardware, S.M.A.R.T., and license report to `saves/` only (works on 32-bit too)

```bash
sudo bash "$USB/linux/triage.sh"
```

#### C) Direct `llama-cli` launches by model tier

```bash
# Fast general assistant (Llama 3.2 1B, 2.5–4+ GB RAM):
"$USB/bin/llama-tux-cpu/llama-cli" -m "$USB/models/bartowski/Llama-3.2-1B-Instruct-GGUF/llama-3.2-1b-instruct-q4_k_m.gguf" \
  --system-prompt-file "$USB/prompts/sysadmin_system_en.txt" \
  -c 4096 -t "$(nproc)" -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35

# Command & shell scripting specialist (Qwen 2.5 Coder 1.5B):
"$USB/bin/llama-tux-cpu/llama-cli" -m "$USB/models/Qwen/Qwen2.5-Coder-1.5B-Instruct-GGUF/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf" \
  --system-prompt-file "$USB/prompts/sysadmin_system_en.txt" \
  -c 4096 -t "$(nproc)" -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.25

# High-RAM / GPU with Vulkan (Llama 3.2 3B, >=4 GB VRAM):
LD_LIBRARY_PATH="$USB/bin/llama-tux-vulkan" "$USB/bin/llama-tux-vulkan/llama-cli" \
  -m "$USB/models/bartowski/Llama-3.2-3B-Instruct-GGUF/llama-3.2-3b-instruct-q4_k_m.gguf" \
  --system-prompt-file "$USB/prompts/sysadmin_system_en.txt" \
  -c 4096 -t "$(nproc)" -ngl 99 -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35

# Legacy 1–2 GB RAM PC (SmolLM2 360M + repeat penalty):
"$USB/bin/llama-tux-cpu/llama-cli" -m "$USB/models/bartowski/SmolLM2-360M-Instruct-GGUF/smollm2-360m-instruct-q4_k_m.gguf" \
  --system-prompt-file "$USB/prompts/sysadmin_system_en.txt" \
  -c 2048 -t "$(nproc)" -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35

# Feed saved triage report (saves/latest.txt) directly into AI context:
{ cat "$USB/prompts/sysadmin_system_en.txt"; echo -e "\nDIAGNOSTIC REPORT:\n"; cat "$USB/saves/latest.txt"; } > /tmp/ai_ctx.txt
"$USB/bin/llama-tux-cpu/llama-cli" -m "$USB/models/bartowski/Llama-3.2-1B-Instruct-GGUF/llama-3.2-1b-instruct-q4_k_m.gguf" \
  --system-prompt-file /tmp/ai_ctx.txt -c 4096 -t "$(nproc)" -cnv --color --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35

# Custom 32-bit (bin/i686/llama-cli) or No-AVX (bin/noavx/llama-cli) builds:
"$USB/bin/i686/llama-cli" -m "$USB/models/bartowski/SmolLM2-360M-Instruct-GGUF/smollm2-360m-instruct-q4_k_m.gguf" --no-mmap -c 2048 -t "$(nproc)" -cnv --repeat-penalty 1.15
"$USB/bin/noavx/llama-cli" -m "$USB/models/bartowski/Llama-3.2-1B-Instruct-GGUF/llama-3.2-1b-instruct-q4_k_m.gguf" -c 4096 -t "$(nproc)" -cnv --repeat-penalty 1.15
```

---

### 3. S.M.A.R.T. health, bad sectors & two-pass `ddrescue`

```bash
# Quick SATA/ATA health & critical attributes (05, 197, 198, 199):
sudo smartctl -H /dev/sdX
sudo smartctl -A /dev/sdX | grep -E "Reallocated|Pending|Uncorrectable|UDMA_CRC|Power_On|Temperature"

# NVMe SSD health:
sudo smartctl -a /dev/nvme0n1 | grep -iE "health|warning|spare|percentage|integrity"

# Two-pass recovery clone (good blocks first, bad blocks retried second):
sudo ddrescue -f -n /dev/sdX /mnt/backup/disk.img /mnt/backup/disk.map
sudo ddrescue -f -d -r3 /dev/sdX /mnt/backup/disk.img /mnt/backup/disk.map
```

---

### 4. Full disk (`100%`) & ext4 repair

```bash
df -hT
sudo du -xhd1 /mnt/linux_root | sort -h

# Free 4% root reserved space immediately on ext4:
sudo tune2fs -m 1 /dev/sdXY

# Check & repair ext4 (ONLY while unmounted!):
sudo umount /mnt/linux_root
sudo fsck -f -y /dev/sdXY
```

---

### 5. Boot repair (Linux GRUB & Windows BCD)

```bash
sudo mount /dev/sdX2 /mnt
sudo mount /dev/sdX1 /mnt/boot/efi   # Only for UEFI systems
for i in dev dev/pts proc sys run; do sudo mount --bind /$i /mnt/$i; done
sudo chroot /mnt /bin/bash
# Inside chroot:
grub-install /dev/sdX                # Legacy BIOS
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB   # UEFI
update-grub
```

```bat
:: Windows PE (Hiren's / recovery CMD):
bootrec /fixmbr
bootrec /fixboot
bootrec /rebuildbcd

:: UEFI Windows EFI rebuild (with EFI partition assigned to S:):
bcdboot C:\Windows /s S: /f UEFI
```

---

### 6. Offline Windows keys, password clear, BitLocker / LUKS & network

```bash
# Extract software licenses + raw SOFTWARE hive backup:
sudo python3 "$USB/linux/extract_keys.py" /mnt/win --backup "$USB/saves"
sudo python3 "$USB/linux/extract_keys.py" /mnt/win --search "Embarcadero"

# Clear/unlock local Windows account password (chntpw):
sudo chntpw -i /mnt/win/Windows/System32/config/SAM

# Unlock BitLocker partition under Linux (with 48-digit recovery key):
sudo mkdir -p /mnt/bitlocker /mnt/win_dec
sudo dislocker -V /dev/sdXY -p111111-222222-333333-444444-555555-666666-777777-888888 -- /mnt/bitlocker
sudo mount -o loop,ro /mnt/bitlocker/dislocker-file /mnt/win_dec

# Unlock LUKS encrypted Linux partition:
sudo cryptsetup luksOpen /dev/sdXY cryptroot
sudo mount -o ro /dev/mapper/cryptroot /mnt/linux_root

# Quick network check / DHCP lease:
ip -br addr
sudo dhclient -v
```
