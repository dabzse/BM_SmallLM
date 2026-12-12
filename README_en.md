# BM_SmallLM :: SysAdmin Rescue + offline AI Assistant (100% open-source & free)

> [!NOTE]
>
> - **Original repo (GitLab):** <https://gitlab.com/dabzse/BM_SmallLM>
> - **Mirror repo (GitHub):** <https://github.com/dabzse/BM_SmallLM> *(read-only mirror; primary development, issues, and pull requests belong on GitLab)*

An offline, bootable rescue assistant designed for Ventoy USB drives. Built around **100% open-source and 200% free** tooling (`Ventoy`, open-source rescue Linux/DOS ISOs, `llama.cpp`, and open-weight GGUF models), it analyzes the target machine's hardware, firmware, partitions, and filesystem health, providing concise recovery syntax (partitioning, GRUB/UEFI restoration, boot repair, networking, permissions, `tune2fs`, `fsck`, `diskpart`).

---

## 1. Directory layout on the USB drive

Copy this entire directory to the **1st (large data) partition** of your Ventoy USB drive (under the root as `BM_SmallLM`):

> [!TIP]
> **Speed up Ventoy boot menu:** Create an empty `.ventoyignore` file inside `BM_SmallLM/` (`touch BM_SmallLM/.ventoyignore`) so Ventoy skips scanning this directory for ISOs!

```text
/ (Ventoy data partition — 100% Open-Source / Free Rescue ISO Stack : sample layout!)
├── Fedora-[any]-Live-[latest].x86_64.iso             <- Modern 64-bit Fedora Live desktop & rescue (~2.3-8.5 GB)
├── Fedora-Security-Live-i386-25-1.3.iso              <- Final 32-bit Fedora Security Lab (frozen at F25; ~1.2 GB)
├── FreeDOS.iso                                       <- Open-source DOS environment for legacy BIOS/firmware updates (~280-418 MB)
├── TinyCorePure64-current.iso                        <- Ultra-minimal 64-bit Linux in RAM (~44 MB)
├── CorePlus-current.iso                              <- Minimalist 32-bit modular Linux with Wi-Fi & X tools (~290 MB)
├── KNOPPIX_V9.1[CD/DVD]-[DATE]-EN.iso                <- Classic Debian Swiss-army knife, hybrid 32+64-bit (~668 MiB CD / ~4.4-4.6 GiB DVD)
├── Porteus-[DESKTOP]-v5.01-[i586|x86_64].iso         <- Ultra-fast Slackware RAM-OS on 32+64-bit (~510-617 MB)
├── alpine-extended-[latest]-[x86|x86_64].iso         <- Offline-repo Alpine 32+64-bit (~953 MB-1.11 GB; standard ~240-268 MB)
├── archbang-[DDMMYY]-x86_64.iso                      <- Lightweight Arch + Openbox 64-bit live environment (~1.4 GB)
├── archez-xfce-[YYYY.MM.DD]-x86_64.iso               <- Lightweight Arch-based Xfce live environment (~3.5 GB)
├── boron-1-240124-i386.hybrid.iso                    <- Final 32-bit BunsenLabs (~1.25 GB; 64-bit Carbon: ~2.1-2.3 GB)
├── clonezilla-live-3.2.0-5-i686.iso                  <- Legacy 32-bit non-PAE disk cloning (frozen 32-bit build; ~388 MB)
├── clonezilla-live-3.2.0-5-i686-pae.iso              <- Legacy 32-bit PAE disk cloning (>4 GB RAM 32-bit; ~389 MB)
├── clonezilla-live-[latest]-amd64.iso                <- Modern 64-bit disk & partition cloning/imaging (~525 MB)
├── debian-live-11.11.0-i386-[DESKTOP].iso            <- Final 32-bit Debian 11 Bullseye Live (dropped; ~2.4-2.7 GB + standard ~957 MB)
├── ezarcher-[DESKTOP]-[latest].iso                   <- Ready-to-use Arch Linux live & installer (~3.6-4.3 GB)
├── finnix-[latest].iso                               <- Lean Debian CLI sysadmin live CD 64-bit (~528 MiB; legacy 32-bit <200 MiB)
├── gparted-live-1.6.0-10-i686.iso                    <- Final 32-bit non-PAE partition editor (v1.6.0-10 frozen; ~525 MB)
├── gparted-live-1.6.0-10-i686-pae.iso                <- Final 32-bit PAE partition editor (~525 MB)
├── gparted-live-[latest]-6-amd64.iso                 <- Modern 64-bit GParted Live partition editor (~720 MB)
├── grml32-full_2024.02.iso                           <- Final 32-bit Grml sysadmin CLI Swiss-army knife (~859 MB; small ~458 MB)
├── grml-full-[latest]-amd64.iso                      <- Modern 64-bit Grml CLI rescue (~996 MB; small ~583 MB)
├── ipfire-[VERSION]-core[XXX]-x86_64.iso             <- Hardened FOSS Linux firewall/router installer ISO (~557 MB)
├── linuxmint-19.3-[DESKTOP]-32bit.iso                <- Final 32-bit Linux Mint release (Tara/Tricia series ended 32-bit; ~2.0-2.1 GB)
├── lmde-6-cinnamon-32bit.iso                         <- Final 32-bit Linux Mint Debian Edition (LMDE 6; ~2.6 GB)
├── lmde-[latest]-cinnamon-64bit.iso                  <- Modern 64-bit LMDE Cinnamon live (~3.0 GB)
├── mabox-linux-[VERSION]-[DATE]-[kernel].iso         <- Fast Manjaro-based 64-bit Openbox desktop (~2.7-3.6 GB)
├── manjaro-[DESKTOP]-[latest]-x86_64.iso             <- Modern 64-bit Manjaro (Arch-based live; ~3.0-3.8 GB)
├── memtest86+-[latest].iso                           <- Open-source (GPLv2) RAM tester ISO (<1-5 MB; not proprietary PassMark!)
├── q4os-[VERSION]-i386-instcd.r1.iso                 <- Lightweight Debian + Trinity 32-bit setup/rescue (~314-703 MB)
├── reactos-[VERSION]-live.iso                        <- 100% FOSS Windows-compatible 32-bit live OS (~80-160 MB)
├── redorescue-[latest].iso                           <- GUI 64-bit Debian disk backup & bare-metal recovery (~726 MB)
├── shredos-[latest].iso                              <- Open-source DBAN successor for secure disk wiping 32+64-bit (~150-300 MB)
├── sparkylinux-[VERSION]-[i686|amd64]-rescue.iso     <- Openbox rescue suite (legacy 32-bit: ~1.2-1.3 GB; 64-bit: ~1.5-2.1 GB)
├── supergrub2-classic-2.06s4-multiarch-CD.iso        <- Multi-arch bootloader recovery for broken GRUB/OS boot (~25 MB)
├── systemrescue-9.03-i686.iso                        <- Final 32-bit SystemRescue (dropped after 9.03; ~795 MB)
├── systemrescue-[latest]-amd64.iso                   <- Modern 64-bit flagship Linux recovery suite (~1.4 GB)
│
├── (Optional / Mixed-License or Proprietary ISOs — not strictly 100% pure FOSS):
│   ├── (ubcd539.iso)                                 <- Ultimate Boot CD v5.3.9 (Freeware: FOSS base + proprietary vendor HDD/BIOS tools; ~842 MB)
│   ├── (Hirens.BootCD.15.2.iso)                      <- Legacy pre-PE Hiren's (7.0 / 8.5 / ... / 15.2: Mini WinXP + DOS for old PCs; ~100-592 MB)
│   └── (HBCD_PE_x64.iso)                             <- Proprietary Windows 10/11 PE; optional only if running 64-bit windows/*.bat + AI (~3.3 GB)
│
└── BM_SmallLM/
    ├── .ventoyignore            <- Prevents Ventoy from scanning this folder for ISOs
    ├── LICENSE                  <- GNU GPLv3 license
    ├── README.md                <- Language index / Entry point
    ├── README_en.md             <- English manual
    ├── README_hu.md             <- Hungarian manual
    ├── BUILD_32BIT.md           <- Bilingual build guide: 32-bit i686 & No-AVX llama.cpp (HU/EN)
    ├── USEFUL_COMMANDS.md       <- Copy-paste command reference: NTFS/noexec, llama-cli + models, recovery (HU/EN)
    ├── REGISTRY_en.md           <- Detailed guide: offline Windows Registry, Wine, keys (EN)
    ├── REGISTRY_hu.md           <- Detailed guide: offline Windows Registry, Wine, keys (HU)
    ├── bin/
    │   ├── llama-tux-cpu/       <- Linux x64 CPU FOSS binary (+ companion *.so* libs)
    │   ├── llama-tux-vulkan/    <- Linux x64 Vulkan GPU binary (+ companion *.so* libs)
    │   ├── llama-win-cpu/       <- Windows x64 CPU FOSS binary (+ *.dll; no 32-bit x86 exists)
    │   └── llama-win-vulkan/    <- Windows x64 Vulkan GPU binary (+ *.dll)
    ├── lmstudio/                <- [Optional / Closed-Source Freeware GUI] LM-Studio-x64.AppImage (not required; llama-cli is 100% FOSS)
    ├── models/                  <- Open-weight GGUF models in 2-level LM Studio layout (<publisher>/<repo>/*.gguf)
    │   ├── Qwen/
    │   │   ├── Qwen2.5-1.5B-Instruct-GGUF/qwen2.5-1.5b-instruct-q4_k_m.gguf        (~986 MB | ~1.5 GB RAM)
    │   │   ├── Qwen2.5-Coder-1.5B-Instruct-GGUF/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf (~986 MB | ~1.5 GB RAM)
    │   │   └── Qwen2.5-0.5B-Instruct-GGUF/qwen2.5-0.5b-instruct-q4_k_m.gguf        (~398 MB | ~650 MB RAM; micro)
    │   ├── bartowski/
    │   │   ├── Llama-3.2-1B-Instruct-GGUF/llama-3.2-1b-instruct-q4_k_m.gguf        (~770 MB | ~1.2 GB RAM)
    │   │   ├── Llama-3.2-3B-Instruct-GGUF/llama-3.2-3b-instruct-q4_k_m.gguf        (~2.02 GB | ~3.0 GB RAM)
    │   │   ├── gemma-2-2b-it-GGUF/gemma-2-2b-it-Q4_K_M.gguf                        (~1.63 GB | ~2.6 GB RAM)
    │   │   └── SmolLM2-360M-Instruct-GGUF/smollm2-360m-instruct-q4_k_m.gguf        (~271 MB | ~400 MB RAM; micro)
    │   └── lmstudio-community/
    │       └── gemma-3-1b-it-GGUF/gemma-3-1b-it-Q4_K_M.gguf                        (~806 MB | ~1.3 GB RAM)
    ├── prompts/
    │   ├── sysadmin_system_en.txt   <- English system prompt rules
    │   └── sysadmin_system_hu.txt   <- Hungarian system prompt rules
    ├── saves/                   <- PRIMARY PERSISTENT SAVES (safe even if target disk is missing, full, read-only, or failing)
    │   ├── 2026-11-24_21-45-00.txt   <- Timestamped reports (saves/datetime.txt)
    │   └── latest.txt                <- Last machine's report for fast startup
    ├── linux/
    │   ├── triage.sh            <- Linux triage probe (saves: saves/datetime.txt)
    │   ├── extract_keys.py      <- Zero-dependency offline license & registry extractor
    │   └── run_ai.sh            <- Linux launcher (Ventoy-aware RW mount, GPU/RAM model selection)
    ├── windows/
    │   ├── triage.bat           <- Windows / WinPE triage script (MSDM key, SMART, dirty, RAM, GPU)
    │   └── run_ai.bat           <- Windows / WinPE launcher script
    └── setup/
        └── download_tools.sh    <- Downloader script (GGUF models, llama.cpp binaries & optional LM Studio)
```

---

## 2. Legacy 32-bit ISOs, PAE vs. non-PAE & space planning

### Why are specific 32-bit versions pinned?

Almost all mainstream Linux projects dropped 32-bit (`i386` / `i486` / `i586` / `i686`) ISO builds over recent years. The explicit version numbers above (e.g., `Fedora 25`, `Mint 19.3`, `SystemRescue 9.03`, `Debian 11.11`, `LMDE 6`, `Clonezilla 3.2.0-5`, `GParted 1.6.0-10`, `Grml 2024.02`, `BunsenLabs Boron`) are **pinned intentionally**: those were the **final 32-bit releases** (or frozen legacy editions) unlikely to receive newer 32-bit builds.

### Plain (`i686` / non-PAE) vs. `i686-pae` (Physical Address Extension)

- **Non-PAE (`i686`):** Built for very old 32-bit processors lacking PAE support or keeping it disabled (e.g., Pentium III, early Pentium M / Celeron M Banias 400 MHz FSB, VIA C3/C7). Limited to **max 4 GB RAM**. Attempting to boot a PAE kernel on these CPUs halts immediately with: *"This kernel requires the following features not present on the CPU: pae"*.
- **PAE (`i686-pae` — Physical Address Extension):** Uses a 36-bit physical address extension on compatible 32-bit CPUs so a 32-bit kernel can address **more than 4 GB of RAM** (theoretically up to 64 GB total, while each 32-bit app still sees ~3–4 GB max) and enables the **NX (No-Execute)** hardware security bit required by modern kernels. Use PAE on Pentium 4+ / Core Duo / Atom; fall back to plain `i686` on older laptops!

### Details on sample tools above & additional rescue / legacy distros (with approx. ISO sizes)

This table explains the 32-bit/legacy, hybrid, and specialized rescue distributions from the sample layout above alongside additional proven options (predominantly 100% FOSS, with non-FOSS exceptions explicitly marked):

| Distribution / tool                                          | Best use case for rescue / old hardware                                                                              |                      Approx. ISO size (32 / 64-bit)                      |
| :----------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------- | :----------------------------------------------------------------------: |
| **Memtest86+** (`GPLv2`, 100% FOSS)                          | Open-source RAM diagnostics (BIOS+UEFI) *(PassMark MemTest86 Free is closed-source/UEFI-only; Parted Magic is paid)* |                              **< 1 – 5 MB**                              |
| **SliTaz** (`Base` / `Core` / `Core-Firefox`)                | Ultra-tiny graphical 32-bit Linux running fully in RAM (64–256 MB RAM PCs)                                           |                             **~18 – 135 MB**                             |
| **TinyCorePure64** / **CorePlus**                            | Modular ultra-minimal rescue (`TinyCorePure64`: 64-bit, `CorePlus`: 32-bit + Wi-Fi/X)                                |                         **~44 MB** / **~290 MB**                         |
| **Super Grub2 Disk** (`2.06s4-multiarch`)                    | Booting any OS when GRUB/MBR/EFI bootloader is broken                                                                |                             **~25 – 100 MB**                             |
| **ShredOS** (`x86` / `x86_64`)                               | Active open-source DBAN successor for secure disk wiping                                                             |                            **~150 – 300 MB**                             |
| **Slax** (32-bit Debian/Slackware)                           | Portable pocket desktop OS with Fluxbox (~256–512 MB RAM PCs)                                                        |                            **~237 – 273 MB**                             |
| **Clonezilla Live** (`3.2.0-5 i686` / `pae` / `amd64`)       | Bare-metal disk/partition cloning & image backup                                                                     |                   **~388–389 MB** *(64-bit: ~525 MB)*                    |
| **Puppy Linux** (e.g. `BookwormPup32` / legacy)              | Fast RAM-resident desktop for 512 MB – 2 GB RAM laptops                                                              |                            **~300 – 800 MB**                             |
| **ReactOS** (`LiveCD` / `BootCD`, `x86` FOSS `GPL`)          | 100% open-source Windows-compatible 32-bit OS for weak/legacy hardware                                               |                       **~78 – 160 MB** *(ISO/ZIP)*                       |
| **Hiren's BootCD (pre-PE `7.0` / `8.5` – `15.2`)** *(prop.)* | Mini Windows 98/XP + DOS toolkit for old 32-bit / low-RAM machines where PE x64 won't boot                           |                       **~100 – 592 MB** *(v15.2)*                        |
| **Porteus** (`5.01`, `i586` / `x86_64`)                      | Ultra-fast Slackware modular RAM-OS with multiple desktop choices                                                    |                    **~520–605 MB** / **~510–617 MB**                     |
| **GParted Live** (`1.6.0-10 i686` / `pae` / `amd64`)         | Dedicated graphical partition & filesystem editor                                                                    |                     **~525 MB** *(64-bit: ~720 MB)*                      |
| **Finnix** (`250+` / legacy `109`)                           | Lean Debian CLI sysadmin live CD for fast troubleshooting                                                            |             **~528 MiB** *(64-bit)* / *(<200 MiB legacy 32)*             |
| **IPFire** (`x86_64`) *(firewall/router installer)*          | Hardened 100% FOSS Linux firewall/router installer for on-site gateway recovery                                      |                          **~557 MB** *(64-bit)*                          |
| **Q4OS (Trinity)** (`i386` / `amd64`)                        | Classic low-RAM Debian + Trinity desktop (32- and 64-bit)                                                            |                         **~314 – 703 MB** *(CD)*                         |
| **Rescuezilla** (`v1.0.6` 32-bit / modern 64-bit)            | Beginner-friendly GUI Clonezilla alternative (`v1.0.6` = last 32-bit build)                                          |                   **~667 MB** *(64-bit: ~1.0–1.7 GB)*                    |
| **Redo Rescue** (`4.0.0`, `amd64`)                           | Clean point-and-click Debian GUI bare-metal backup & recovery                                                        |                          **~726 MB** *(64-bit)*                          |
| **CrunchBang** (`#! 11`) / **BunsenLabs** / **#!++**         | Ultra-fast Debian + Openbox (`Boron i386` = final 32-bit; `Carbon amd64` = current)                                  | **~771 MB** (`#!`) / **~1.25 GB** (`Boron`) / **~2.1–2.3 GB** (`Carbon`) |
| **SystemRescue** (`9.03 i686` / modern `amd64`)              | Full Swiss-army CLI/GUI Linux recovery toolkit                                                                       |                     **~795 MB** *(64-bit: ~1.4 GB)*                      |
| **Ultimate Boot CD** (`ubcd539.iso`) *(Freeware / mixed)*    | DOS/Linux hardware diagnostics — FOSS base, but includes proprietary vendor HDD/BIOS tools                           |                               **~842 MB**                                |
| **Grml** (`2024.02 i686` / modern `amd64`)                   | Pro Zsh/CLI sysadmin live ISO (RAID, LVM, ZFS, `ddrescue`, SSH)                                                      |           **~458–859 MB** *(32-bit)* / **~583–996 MB** *(64)*            |
| **Alpine Linux** (`Standard` / `Extended`, `x86` / `64`)     | Lightweight musl/BusyBox live ISO; *Extended* bundles offline recovery/server packages                               |          **~240–268 MB** *(Std)* / **~953 MB–1.11 GB** *(Ext)*           |
| **antiX** (32-bit `Core` / `Base` / `Full`)                  | No-systemd lightweight Debian distro built specifically for 256 MB–1 GB RAM PCs                                      |               **~660 MB** (`Core`) – **~2.2 GB** (`Full`)                |
| **SparkyLinux Rescue** (`i686` legacy / `amd64`)             | Debian + Openbox live rescue loaded with GUI & CLI repair utilities                                                  |           **~1.2–1.3 GB** *(32-bit)* / **~1.5–2.1 GB** *(64)*            |
| **MX Linux** (32-bit Xfce/Fluxbox)                           | Polished, reliable mid-weight 32-bit desktop & live USB tools                                                        |                            **~1.4 – 2.1 GB**                             |
| **Knoppix** (`9.1 CD` / `9.1–9.3 DVD`, **hybrid 32+64**)     | Classic Debian Swiss-army knife — single ISO boots both 32-bit and 64-bit CPUs!                                      |             **~668 MiB** (`CD`) / **~4.4 – 4.6 GiB** (`DVD`)             |
| **Linux Mint 19.3** (32-bit) / **LMDE 6** (32-bit)           | Full familiar desktop experience on final 32-bit Mint releases                                                       |                      **~2.0–2.1 GB** / **~2.6 GB**                       |
| **Debian Live 11.11** (`i386`)                               | Final Debian 11 32-bit Live desktop editions *(standard ~957 MB)*                                                    |                     **~2.4 – 2.7 GB** *(+ ~957 MB)*                      |
| **Mabox Linux** (`x86_64`)                                   | Fast, finely tuned Manjaro-based Openbox desktop for modern 64-bit hardware                                          |                       **~2.7 – 3.6 GB** *(64-bit)*                       |

> [!TIP]
> **Where to find discontinued / legacy Linux ISOs reliably?**
> For archived 32-bit and historical Linux distributions no longer hosted on main distro mirrors, check **ArchiveOS**:
>
> - Main site: <https://archiveos.org/>
> - Direct downloads: <https://sourceforge.net/projects/archiveos/files/>
>
> **Capacity note:** A curated core 32/64-bit set (~25–30 GB of ISOs) plus the full `BM_SmallLM/` model bundle (~7.8 GB) fits easily on a **64 GB** USB drive with ~25 GB free for backups. If you load the *entire* expanded collection above (including DVD Knoppix and every desktop spin: ~45–60 GB of ISOs + ~7.8 GB models), a **128 GB** Ventoy drive is recommended!

---

## 3. Where are reports saved — and WHY?

### Why always save primarily to the USB `saves/` folder?

Golden rule in on-site diagnostics: **never rely on writing to a malfunctioning target disk** until its health is verified:

- **Diskless / dead drive / controller failure:** When there is no working internal drive, USB storage is the only place to persist diagnostics and client service sheets.
- **100% full disk (`0 bytes free`):** A completely full system drive is often the root cause of a boot failure. Writing to it would fail before cleanup (`tune2fs -m 1 /dev/sdX` on Linux or Temp cleanup on Windows).
- **Corrupted / "dirty" filesystem (`chkdsk /f` or `fsck` pending):** Writing to an unclean NTFS/ext4 volume risks worsening inode/MFT corruption, and running `chkdsk /f` or `fsck` afterwards could delete or quarantine newly written files into `FOUND.000` / `lost+found`.
- **Physically failing sectors (S.M.A.R.T. 05 / 197):** If bad sectors (`Reallocated` or `Pending`) exist, writing to the drive before cloning with `ddrescue` must be strictly avoided.
- **Read-only (`ro`) mounts (Windows Fast Startup / Hibernation):** Windows systems with `hiberfil.sys` lock NTFS to read-only under Linux; forcing writes risks data loss.

### If the machine has NO writable / safe internal disk (Default safe behavior)

- **Saved strictly to the USB drive!**
- Reports are persisted to the USB `saves/` folder:
  `BM_SmallLM/saves/YYYY-MM-DD_HH-MM-SS.txt` (e.g., `saves/2026-11-24_21-45-00.txt`) alongside `SOFTWARE_hive.bak` (unless `--no-secrets` is passed).
- `run_ai.sh` safely probes mounted Live/Ventoy paths, Ventoy mapper devices (`/dev/dm-*`), and removable USB partitions only, while `triage.sh` excludes the rescue USB and removable drives from internal disk S.M.A.R.T. checks — never writing to client disks by default.

### Copying to an internal Windows drive (opt-in `--copy-to-disk`)

- By default, internal target drives are left untouched. When `--copy-to-disk` is explicitly passed **and** no S.M.A.R.T. errors or dirty filesystems are detected, a secondary copy is also placed on:
  - `C:\Gep_Diagnosztika_es_Kulcsok.txt`
  - And on the user's desktop: `Desktop\Gep_Diagnosztika_es_Kulcsok.txt`.

---

## 4. What does the report contain?

The top of the file contains a clean **bilingual service sheet (HU/EN)** suitable for handing directly to clients or technicians:

1. **System identifiers:** Manufacturer, model name, machine serial number (S/N), motherboard and chassis serials, UUID, asset tag.
2. **Firmware & licensing:** BIOS version, and factory embedded **Windows ACPI MSDM license key**.
3. **Hardware breakdown:** CPU details, physical RAM module breakdown (slot, clock speed, DDR3/4/5 type, vendor, part number), GPUs and VRAM size, physical MAC addresses.
4. **Deep storage & S.M.A.R.T. health:**
   - Raw S.M.A.R.T. Attribute 05 (`Reallocated_Sector_Ct`) & Attribute 197 (`Current_Pending_Sector`) automatic red alerts.
   - SATA cable issues: Attribute 199 (`UDMA_CRC_Error_Count`).
   - NVMe health: Available Spare, Percentage Used, Media & Data Integrity Errors.
   - Filesystem capacity: Warnings when any partition is $\ge 95\%$ full, with `tune2fs -m 1` quick-recovery advice.
   - Filesystem integrity: NTFS dirty bit detection, ext4 state verification, Windows `SrtTrail.txt` startup repair logs, and mounted Linux `/etc/fstab` UUID checks.
5. **Concise & redacted AI prompt context:** While the USB report stores full details, the AI receives a condensed summary with license/API keys masked (`[REDACTED_FOR_AI]`) so small context windows (`2048`–`8192` tokens) keep plenty of room for Q&A.

---

## 5. Hardware tiers, dynamic model loading & optional GUI

- **Automatic RAM & GPU adaptation (with 6s interactive menu):**
  - **< 2.5 GB RAM (ancient PCs, netbooks):** Recommends **SmolLM2-360M** (~271 MB) or **Qwen2.5-0.5B** *(note: `run_ai.sh` / `run_ai.bat` enforce `--repeat-penalty 1.15 --repeat-last-n 128` to prevent infinite loop stalls on tiny 0.5B models)*.
  - **2.5 – 7.5 GB RAM:** Defaults to **Llama-3.2-1B** (English) or **Gemma 2 2B / Gemma 3 1B** (Hungarian at >= 4.2 GB RAM), with Qwen Coder selectable.
  - **$\ge$ 7.5 GB RAM / $\ge$ 4 GB VRAM:** Recommends **3B / 4B / 7B / 8B** models (and at $\ge$ 14 GB RAM prioritizes **12B / 14B / 26B MoE** GGUFs with an `8192`-token context window) for maximum reasoning & multilingual quality.
- **GPU acceleration & 32-bit note:**
  - Full GPU layer offloading (`-ngl 99`) when real hardware Vulkan/NVIDIA driver is active ($\ge$ 4 GB VRAM); automatically falls back to CPU if `nouveau` or software `llvmpipe` Vulkan is detected (override with `--vulkan`).
  - **32-bit (x86) & No-AVX limitation:** `ggml-org/llama.cpp` does not release prebuilt 32-bit (`i386`/`i686`) binaries for either Linux or Windows. To compile a standalone 32-bit or legacy 64-bit No-AVX binary from source (`bin/i686/llama-cli` or `bin/noavx/llama-cli`), see [BUILD_32BIT.md](BUILD_32BIT.md). On truly 32-bit-only CPUs, `triage.sh`, `triage.bat`, and `extract_keys.py` still run out of the box and persist reports to `saves/`.
- **LM Studio (optional, closed-source freeware GUI):** Not required (`llama-cli` is 100% open-source), but if you want a graphical UI on Live Linux desktop or Windows, run `lmstudio/LM-Studio-x64.AppImage` (`https://lmstudio.ai`). **Note:** LM Studio requires a **2-level `models/<publisher>/<repo>/*.gguf`** layout to detect models — `download_tools.sh` uses this structure automatically (and migrates older flat `.gguf` files cleanly!), so pointing LM Studio's *Models Directory* at `models/` detects every model with zero duplication.
- **Bilingual interface:**
  - Startup language prompt: `[1] Magyar (HU) / [2] English (EN)` with a 5-second automatic timeout.

---

## 6. Setup & usage

### Preparing the USB (run directly on USB to save local disk space!)

Copy the lightweight `BM_SmallLM/` skeleton onto your mounted USB drive and run the downloader directly inside it so all large GGUF files stream straight to the USB:

```bash
cd /path/to/mounted/USB/BM_SmallLM
bash ./setup/download_tools.sh
```

The script is **non-destructive**: any `.gguf` models, `bin/llama-*` folders, or LM Studio AppImage already present on the USB are **automatically skipped**, so you can safely add missing models later without overwriting or re-downloading existing binaries or models:

- **Model selection (`[0]`–`[6]`):**
  - `[1]`–`[5]`: preset bundles (Full ~7.8 GB, General & Llama 3, Standard, Gemma-only, Ultra-Light `SmolLM2-360M`).
  - `[6]` (`--custom`): picks one-by-one — skips existing models automatically and asks `y/N` only for missing ones.
  - `[0]` (`--skip-models` / `--binaries-only`): skips all model downloads.
- **`llama.cpp` binary handling (`[1]`–`[4]`):**
  - `[1]` Download **missing** folders only (`llama-tux-*`, `llama-win-*` — leaves existing folders untouched).
  - `[2]` Pick folders one-by-one (`y/N`).
  - `[3]` (`--skip-bins` / `--models-only`): skips all binary downloads/updates completely.
  - `[4]` (`--force-bins`): force-updates all 4 binary folders to the latest release.
- **Example (add a single missing model without touching existing binaries):** `bash ./setup/download_tools.sh --custom --skip-bins`
- **Offline verification after copying to USB:** `bash ./setup/download_tools.sh --list` or `--verify` *(checks GGUF headers, file sizes, and binary execution)*.

### Running under Live Linux (100% open source — Fedora, Debian, Arch, SystemRescue, etc.)

```bash
bash /path/to/mounted/USB/BM_SmallLM/linux/run_ai.sh
```

Useful emergency flags (`--help` lists all): `--hu` / `--en`, `--fast`, `--fresh`, `--skip-triage`, `--cpu`, `--model <pattern>`, `--analyze <logfile>`, `--copy-to-disk`, `--no-secrets`.

### (Optional) Running under Windows / Hiren's BootCD PE x64 / pre-PE & ReactOS

- **64-bit Windows / WinPE (`HBCD_PE_x64.iso`):** Open Explorer -> USB Drive -> `BM_SmallLM\windows` -> Double-click **`run_ai.bat`** *(full diagnostics + 64-bit local AI)*.
- **Older, low-RAM PCs (legacy pre-PE Hiren's `7.0` / `8.5` – `15.2` Mini Windows XP, or 100% FOSS 32-bit ReactOS):** When heavy Win10/11 PE x64 won't boot, these compact 32-bit environments still start easily. `windows\triage.bat` / `run_ai.bat` safely persist hardware diagnostics into `saves/` *(64-bit `llama-cli.exe` itself cannot run on 32-bit Windows)*.

---

## 7. On-site survival tips & emergency cheatsheet

*(For full copy-paste commands covering NTFS/`noexec` mounting, direct `llama-cli` + model launches, `ddrescue`, `chroot` GRUB, and BitLocker/LUKS, see [USEFUL_COMMANDS.md](USEFUL_COMMANDS.md)!)*

- **Ventoy + UEFI Secure Boot (`Enroll Key / MOK`):** If newer laptops block Ventoy boot, ensure Ventoy *Secure Boot Support* is enabled and choose `Enroll Key from Disk` -> `ENROLL_THIS_KEY_IN_MOKMANAGER.cer` on first boot (or temporarily toggle Secure Boot off in UEFI settings).
- **Missing NVMe drive under Linux (`Intel VMD / RST`):** If `triage.sh` lists no internal NVMe SSD on newer laptops, switch the BIOS storage controller from **Intel VMD / RAID** to **AHCI** *(or boot a newer-kernel 64-bit ISO with the `vmd` driver loaded)*.
- **NTFS `noexec` vs. `ro` (deleting, writing, copying under Linux):**
  - **`noexec`** by itself does **NOT** block deleting (`rm`), writing, or copying (`cp`) — it only blocks direct binary execution (`run_ai.sh` automatically stages binaries to `/tmp` when running off exFAT/NTFS USB drives).
  - If you cannot delete or write on NTFS, the volume is mounted **`ro` (read-only)** — usually due to Windows Fast Startup / `hiberfil.sys` or a *dirty* flag. If S.M.A.R.T. shows zero bad sectors: `mount -t ntfs-3g -o rw /dev/sdXY /mnt/win` *(last resort on hibernated Windows: `-o remove_hiberfile,rw`, discarding saved sleep state)*. Always run **`ddrescue`** first if failing sectors exist!
- **Quick emergency commands (if local AI cannot run on that box):**
  - Safe read-only inspection mount: `mount -o ro /dev/sdXY /mnt/win`
  - Sector-level recovery clone: `ddrescue -f -n /dev/sdX /mnt/backup/disk.img /mnt/backup/map.log`
  - Ext4 check / free 4% root reserve: `fsck -f /dev/sdXY` / `tune2fs -m 1 /dev/sdXY`
  - Chroot GRUB repair: `mount /dev/sdXY /mnt && for i in dev proc sys run; do mount --bind /$i /mnt/$i; done && chroot /mnt`
  - Windows PE boot repair: `bootrec /fixmbr && bootrec /fixboot && bootrec /rebuildbcd` (UEFI: `bcdboot C:\Windows`)

---

## 8. License

- Original scripts, prompts, and documentation in this repository are licensed under the **GNU General Public License v3 (`GPL-3.0-or-later`)** — see [LICENSE](LICENSE).
- External components fetched by `setup/download_tools.sh` retain their upstream licenses (`llama.cpp`: MIT; `Ventoy`: GPLv3+; open-weight GGUF models: their respective Apache-2.0 / Llama / Gemma / Qwen licenses). Proprietary/mixed optional tools (such as LM Studio or Hiren's) are never bundled in this repository.
