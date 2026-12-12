# BM_SmallLM :: SysAdmin Rescue + offline AI Assistant (100% nyílt forráskódú és ingyenes)

> [!NOTE]
>
> - **Eredeti tároló/kódbázis (GitLab):** <https://gitlab.com/dabzse/BM_SmallLM>
> - **Tükrözött tároló/kódbázis (GitHub):** <https://github.com/dabzse/BM_SmallLM> *(csak olvasásra tükrözve; a fejlesztés, hibajegyek és pull requestek az eredeti GitLab repóban zajlanak)*

Egy offline, bootolható mentőrendszerbe (Ventoy pendrive-ra) tervezett helyi segéd, amely **100%-ban nyílt forráskódú és 200%-ban ingyenes** eszközökre (`Ventoy`, nyílt Linux/DOS mentő-ISO-k, `llama.cpp`, nyílt súlyú GGUF modellek) épül. Képes átnézni a célszámítógép hardveres, firmware és fájlrendszer állapotát, és pontos parancssori tanácsokkal segíti a hibaelhárítást (particionálás, GRUB/UEFI helyreállítás, hálózat, jogosultságok, `tune2fs`, `fsck`, `diskpart`).

---

## 1. Mappaszerkezet a pendrive-on

Másold át ezt a teljes könyvtárat a Ventoy **1. (nagy adat-) partíciójára** (a gyökérbe `BM_SmallLM` néven):

> [!TIP]
> **Ventoy menü gyorsítása:** Hozz létre egy üres `.ventoyignore` fájlt a `BM_SmallLM/` mappán belül (`touch BM_SmallLM/.ventoyignore`), így a Ventoy bootmenü teljesen figyelmen kívül hagyja a mappát!

```text
/ (Ventoy adatpartíció — 100% nyílt forráskódú / ingyenes mentő ISO készlet : ez csak minta!)
├── Fedora-[any]-Live-[latest].x86_64.iso             <- Modern 64 bites Fedora Live (~2.3-8.5 GB)
├── Fedora-Security-Live-i386-25-1.3.iso              <- Utolsó 32 bites Fedora Security Lab (F25-nél megállt; ~1.2 GB)
├── FreeDOS.iso                                       <- Nyílt DOS rendszer régi BIOS/firmware frissítéshez (~280-418 MB)
├── TinyCorePure64-current.iso                        <- Ultra-minimális 64 bites RAM-ban futó Linux (~44 MB)
├── CorePlus-current.iso                              <- Minimális 32 bites moduláris Linux Wi-Fi-vel (~290 MB)
├── KNOPPIX_V9.1[CD/DVD]-[DATE]-EN.iso                <- Klasszikus svájcibicska, hibrid 32+64 bit (~668 MB CD / ~4.4-4.6 GB DVD)
├── Porteus-[DESKTOP]-v5.01-[i586|x86_64].iso         <- Ultragyors Slackware Live RAM-OS 32+64 biten (~510-617 MB)
├── alpine-extended-[latest]-[x86|x86_64].iso         <- Offline csomagtáras Alpine 32+64 bit (~953 MB-1.11 GB; standard ~240-268 MB)
├── archbang-[DDMMYY]-x86_64.iso                      <- Könnyűsúlyú Arch + Openbox 64 bites Live (~1.4 GB)
├── archez-xfce-[YYYY.MM.DD]-x86_64.iso               <- Arch-alapú könnyű Xfce Live (~3.5 GB)
├── boron-1-240124-i386.hybrid.iso                    <- Utolsó 32 bites BunsenLabs (~1.25 GB; 64-bit Carbon: ~2.1-2.3 GB)
├── clonezilla-live-3.2.0-5-i686.iso                  <- Régi 32 bites non-PAE lemezklónozó (fagyasztott verzió; ~388 MB)
├── clonezilla-live-3.2.0-5-i686-pae.iso              <- Régi 32 bites PAE lemezklónozó (>4 GB RAM-os 32 bit; ~389 MB)
├── clonezilla-live-[latest]-amd64.iso                <- Modern 64 bites lemezklónozó/mentő (~525 MB)
├── debian-live-11.11.0-i386-[DESKTOP].iso            <- Utolsó 32 bites Debian 11 Bullseye Live (kivezetve; ~2.4-2.7 GB + standard ~957MB)
├── ezarcher-[DESKTOP]-[latest].iso                   <- Azonnal használható Arch Linux Live (~3.6-4.3 GB)
├── finnix-[latest].iso                               <- Puritán Debian CLI sysadmin Live CD 64 bit (~528 MB; régi 32 bit <200 MB)
├── gparted-live-1.6.0-10-i686.iso                    <- Utolsó 32 bites non-PAE partíciószerkesztő (v1.6.0-10; ~525 MB)
├── gparted-live-1.6.0-10-i686-pae.iso                <- Utolsó 32 bites PAE partíciószerkesztő (~525 MB)
├── gparted-live-[latest]-6-amd64.iso                 <- Modern 64 bites GParted Live (~720 MB)
├── grml32-full_2024.02.iso                           <- Utolsó 32 bites Grml sysadmin CLI svájcibicska (~859 MB; small ~458 MB)
├── grml-full-[latest]-amd64.iso                      <- Modern 64 bites Grml CLI mentő (~996 MB; small ~583 MB)
├── ipfire-[VERSION]-core[XXX]-x86_64.iso             <- Hardened FOSS Linux tűzfal/router telepítő ISO (~557 MB)
├── linuxmint-19.3-[DESKTOP]-32bit.iso                <- Utolsó 32 bites Linux Mint kiadás (19.3 után megszűnt; ~2.0-2.1 GB)
├── lmde-6-cinnamon-32bit.iso                         <- Utolsó 32 bites LMDE (Linux Mint Debian Edition 6; ~2.6 GB)
├── lmde-[latest]-cinnamon-64bit.iso                  <- Modern 64 bites LMDE Cinnamon Live (~3.0 GB)
├── mabox-linux-[VERSION]-[DATE]-[kernel].iso         <- Gyors Manjaro-alapú 64 bites Openbox asztal (~2.7-3.6 GB)
├── manjaro-[DESKTOP]-[latest]-x86_64.iso             <- Modern 64 bites Manjaro (Arch-alapú Live; ~3.0-3.8 GB)
├── memtest86+-[latest].iso                           <- Nyílt (GPLv2) RAM-hibatesztelő ISO (<1-5 MB; nem a zárt PassMark!)
├── q4os-[VERSION]-i386-instcd.r1.iso                 <- Könnyű Debian + Trinity 32 bites telepítő/mentő (~314-703 MB)
├── reactos-[VERSION]-live.iso                        <- 100% FOSS Windows-kompatibilis 32 bites Live OS (~80-160 MB)
├── redorescue-[latest].iso                           <- Grafikus 64 bites Debian lemezmentő és klónozó (~726 MB)
├── shredos-[latest].iso                              <- Nyílt DBAN-utód biztonságos adattörléshez 32+64 biten (~150-300 MB)
├── sparkylinux-[VERSION]-[i686|amd64]-rescue.iso     <- Openbox mentőrendszer (régi 32 bit: ~1.2-1.3 GB; 64 bit: ~1.5-2.1 GB)
├── supergrub2-classic-2.06s4-multiarch-CD.iso        <- Többarchitektúrás bootloader-indító sérült GRUB-hoz (~25 MB)
├── systemrescue-9.03-i686.iso                        <- Utolsó 32 bites SystemRescue (9.03 után megszűnt; ~795 MB)
├── systemrescue-[latest]-amd64.iso                   <- Modern 64 bites Linux mentőrendszer (~1.4 GB)
│
├── (Opcionális / Vegyes vagy zárt licencű ISO-k — nem tisztán 100% FOSS):
│   ├── (ubcd539.iso)                                 <- Ultimate Boot CD v5.3.9 (Freeware: FOSS alap + zárt gyártói HDD/BIOS tesztek; ~842 MB)
│   ├── (Hirens.BootCD.15.2.iso)                      <- Klasszikus pre-PE Hiren's (7.0 / 8.5 / ... / 15.2: Mini WinXP + DOS régi gépekhez; ~100-592 MB)
│   └── (HBCD_PE_x64.iso)                             <- Zárt Windows 10/11 PE; opcionális a 64 bites windows/*.bat + AI futtatásához (~3.3 GB)
│
└── BM_SmallLM/
    ├── .ventoyignore            <- Megakadályozza, hogy a Ventoy ISO-t keressen itt
    ├── LICENSE                  <- GNU GPLv3 licenc
    ├── README.md
    ├── README_hu.md             <- Magyar útmutató
    ├── README_en.md             <- Angol útmutató
    ├── BUILD_32BIT.md           <- Kétnyelvű fordítási útmutató: 32-bit i686 & No-AVX llama.cpp (HU/EN)
    ├── USEFUL_COMMANDS.md       <- Másolható parancsgyűjtemény: NTFS/noexec, llama-cli + modellek, mentés (HU/EN)
    ├── REGISTRY_hu.md           <- Részletes útmutató: offline Registry, Wine, kulcsok (HU)
    ├── REGISTRY_en.md           <- Részletes útmutató: offline Registry, Wine, kulcsok (EN)
    ├── bin/
    │   ├── llama-tux-cpu/       <- Linux x64 CPU FOSS futtatható bináris (+ *.so*)
    │   ├── llama-tux-vulkan/    <- Linux x64 Vulkan GPU gyorsított bináris (+ *.so*)
    │   ├── llama-win-cpu/       <- Windows x64 CPU FOSS futtatható bináris (+ *.dll; 32-bit x86 nincs!)
    │   └── llama-win-vulkan/    <- Windows x64 Vulkan GPU gyorsított bináris (+ *.dll)
    ├── lmstudio/                <- [Opcionális / Zárt forráskódú freeware GUI] LM-Studio-x64.AppImage (a llama-cli 100% FOSS)
    ├── models/                  <- Nyílt GGUF modellek 2-szintes LM Studio mappaszerkezetben (<kiadó>/<repó>/*.gguf)
    │   ├── Qwen/
    │   │   ├── Qwen2.5-1.5B-Instruct-GGUF/qwen2.5-1.5b-instruct-q4_k_m.gguf        (~986 MB | ~1.5 GB RAM)
    │   │   ├── Qwen2.5-Coder-1.5B-Instruct-GGUF/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf (~986 MB | ~1.5 GB RAM)
    │   │   └── Qwen2.5-0.5B-Instruct-GGUF/qwen2.5-0.5b-instruct-q4_k_m.gguf        (~398 MB | ~650 MB RAM; mikromodell)
    │   ├── bartowski/
    │   │   ├── Llama-3.2-1B-Instruct-GGUF/llama-3.2-1b-instruct-q4_k_m.gguf        (~770 MB | ~1.2 GB RAM)
    │   │   ├── Llama-3.2-3B-Instruct-GGUF/llama-3.2-3b-instruct-q4_k_m.gguf        (~2.02 GB | ~3.0 GB RAM)
    │   │   ├── gemma-2-2b-it-GGUF/gemma-2-2b-it-Q4_K_M.gguf                        (~1.63 GB | ~2.6 GB RAM; jobb magyar!)
    │   │   └── SmolLM2-360M-Instruct-GGUF/smollm2-360m-instruct-q4_k_m.gguf        (~271 MB | ~400 MB RAM; mikromodell)
    │   └── lmstudio-community/
    │       └── gemma-3-1b-it-GGUF/gemma-3-1b-it-Q4_K_M.gguf                        (~806 MB | ~1.3 GB RAM)
    ├── prompts/
    │   ├── sysadmin_system_hu.txt <- Magyar rendszergazda szabályok
    │   └── sysadmin_system_en.txt <- Angol rendszergazda szabályok
    ├── saves/                   <- ELSŐDLEGES MENTÉSI HELY (biztonságos akkor is, ha a gépben nincs, hibás, teli vagy csak olvasható a lemez)
    │   ├── 2026-11-24_21-45-00.txt   <- Időbélyeges mentések (saves/datetime.txt)
    │   └── latest.txt                <- Legutolsó gép adata a villámgyors indításhoz
    ├── linux/
    │   ├── triage.sh            <- Bővített Linux szonda (mentés: saves/datetime.txt)
    │   ├── extract_keys.py      <- Offline Windows/Office/Nero/ACDSee kulcskinyerő (Zero-dependency)
    │   └── run_ai.sh            <- Linux indító (Ventoy-tudatos RW csatolás, nyelvválasztó, GPU/RAM profil)
    ├── windows/
    │   ├── triage.bat           <- Bővített Windows / WinPE diagnosztika (MSDM kulcs, SMART, dirty, RAM, GPU)
    │   └── run_ai.bat           <- Windows / WinPE indító script (nyelvválasztó, intelligens modellkeresés)
    └── setup/
        └── download_tools.sh    <- Automatikus letöltő script (modellek, binárisok, opcionális LM Studio)
```

---

## 2. Régi 32 bites ISO-k, PAE vs. sima és tárhely-kalkuláció

### Miért vannak konkrét verziószámok a 32 bites ISO-knál?

A legtöbb modern Linux disztribúció és mentőrendszer az elmúlt években teljesen kivezette a 32 bites (`i386` / `i486` / `i586` / `i686`) kiadásokat. A fenti listában szereplő pontos verziószámok (`Fedora 25`, `Mint 19.3`, `SystemRescue 9.03`, `Debian 11.11`, `LMDE 6`, `Clonezilla 3.2.0-5`, `GParted 1.6.0-10`, `Grml 2024.02`, `BunsenLabs Boron`) **szándékosan fagyasztottak**: ezek voltak az utolsó hivatalos 32 bites kiadások, amelyekből már várhatóan nem készül újabb 32 bites változat.

### Mi a különbség a sima (`i686` / non-PAE) és a `PAE` (`i686-pae`) között?

- **Sima (`i686` / non-PAE):** Olyan nagyon régi 32 bites processzorokhoz való, amelyek hardveresen nem támogatják vagy tiltják a PAE kiterjesztést (pl. Pentium III, korai Pentium M / Celeron M, VIA C3/C7). Ezek legfeljebb **4 GB RAM**-ot látnak. Ha ezekre PAE kernelt indítasz, az rögtön megáll ezzel a hibával: *"This kernel requires the following features not present on the CPU: pae"*.
- **PAE (`i686-pae` — Physical Address Extension):** Olyan 32 bites hardveres memóriacímzési kiterjesztés, amellyel a 32 bites rendszer **4 GB feletti RAM**-ot is képes megcímezni (akár 64 GB-ot is összességében, egy-egy 32 bites alkalmazásonként ~3–4 GB korláttal), valamint biztosítja a modern kernelekhez szükséges **NX (No-Execute)** hardveres védelmi bitet. Újabb Pentium 4 / Atom / Core Duo gépeknél ezt használd; ha nem bootol, válts a sima `i686`-ra!

### Részletek a fenti mintából, plusz mentő-, CLI- és régi gépes disztribúciók (kb. méretekkel)

Az alábbi táblázat röviden összefoglalja a fenti mintában szereplő 32 bites, hibrid és cél-ISO-kat, valamint a régi/kevés RAM-os gépeken vagy rendszergazdai mentésben bevált eszközöket (túlnyomórészt 100% FOSS, az ettől eltérő licenc külön jelölve):

| Disztribúció / eszköz                                       | Mire legjobb mentéshez / régi hardveren?                                                                       |                       Kb. ISO-méret (32 / 64 bit)                        |
| :---------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------- | :----------------------------------------------------------------------: |
| **Memtest86+** (`GPLv2`, 100% FOSS)                         | Nyílt forráskódú RAM-tesztelő (BIOS+UEFI) *(a PassMark MemTest86 Free zárt/UEFI-only, a Parted Magic fizetős)* |                              **< 1 – 5 MB**                              |
| **SliTaz** (`Base` / `Core` / `Core-Firefox`)               | Extrém apró, teljes egészében RAM-ban futó grafikus 32 bites Linux (64–256 MB RAM)                             |                             **~18 – 135 MB**                             |
| **TinyCorePure64** / **CorePlus**                           | Moduláris ultra-minimális mentők (`TinyCorePure64`: 64 bit, `CorePlus`: 32 bit + Wi-Fi/X)                      |                         **~44 MB** / **~290 MB**                         |
| **Super Grub2 Disk** (`2.06s4-multiarch`)                   | Sérült GRUB / bootloader alatti operációs rendszerek közvetlen elindítása                                      |                             **~25 – 100 MB**                             |
| **ShredOS** (`x86` / `x86_64`)                              | Aktív, nyílt forráskódú DBAN-utód biztonságos adatmegsemmisítéshez                                             |                            **~150 – 300 MB**                             |
| **Slax** (32 bites Debian/Slackware)                        | Zsebméretű grafikus Fluxbox rendszer (~256–512 MB RAM)                                                         |                            **~237 – 273 MB**                             |
| **Clonezilla Live** (`3.2.0-5 i686` / `pae` / `amd64`)      | Teljes lemez- és partícióklónozás, képfájl-mentés                                                              |                   **~388–389 MB** *(64 bit: ~525 MB)*                    |
| **Puppy Linux** (pl. `BookwormPup32` / régi)                | Villámgyors, RAM-ba töltődő asztali környezet 512 MB – 2 GB RAM-os gépekre                                     |                            **~300 – 800 MB**                             |
| **ReactOS** (`LiveCD` / `BootCD`, `x86` FOSS `GPL`)         | 100% nyílt forráskódú Windows-kompatibilis 32 bites környezet gyenge/régi gépekhez                             |                       **~78 – 160 MB** *(ISO/ZIP)*                       |
| **Hiren's BootCD (pre-PE `7.0` / `8.5` – `15.2`)** *(zárt)* | Mini Windows 98/XP + DOS eszközök régi, 32 bites/kevés RAM-os gépekre (ahol a PE x64 már nem fut)              |                       **~100 – 592 MB** *(v15.2)*                        |
| **Porteus** (`5.01`, `i586` / `x86_64`)                     | Ultragyors Slackware-alapú moduláris RAM-OS, több asztali felülettel                                           |                    **~520–605 MB** / **~510–617 MB**                     |
| **GParted Live** (`1.6.0-10 i686` / `pae` / `amd64`)        | Grafikus partíciószerkesztő és fájlrendszer-javító                                                             |                     **~525 MB** *(64 bit: ~720 MB)*                      |
| **Finnix** (`250+` / régi `109`)                            | Kompakt Debian CLI rendszergazdai Live CD hibakereséshez                                                       |              **~528 MiB** *(64 bit)* / *(<200 MiB régi 32)*              |
| **IPFire** (`x86_64`) *(tűzfal/router telepítő)*            | Hardened 100% FOSS tűzfal-/átjáró-disztribúció, ha helyszíni routert kell újratelepíteni                       |                          **~557 MB** *(64 bit)*                          |
| **Q4OS (Trinity)** (`i386` / `amd64`)                       | Klasszikus, kevés RAM-ot igénylő Debian + Trinity asztal (32 és 64 bit)                                        |                         **~314 – 703 MB** *(CD)*                         |
| **Rescuezilla** (`v1.0.6` 32 bit / modern 64 bit)           | Grafikus Clonezilla-alternatíva (`v1.0.6` az utolsó 32 bites kiadás)                                           |                   **~667 MB** *(64 bit: ~1.0–1.7 GB)*                    |
| **Redo Rescue** (`4.0.0`, `amd64`)                          | Egyszerű, kattintgatós grafikus Debian lemezmentő és helyreállító                                              |                          **~726 MB** *(64 bit)*                          |
| **CrunchBang** (`#! 11`) / **BunsenLabs** / **#!++**        | Gyors Debian + Openbox (`Boron i386` az utolsó 32 bites; `Carbon amd64` a modern)                              | **~771 MB** (`#!`) / **~1.25 GB** (`Boron`) / **~2.1–2.3 GB** (`Carbon`) |
| **SystemRescue** (`9.03 i686` / modern `amd64`)             | Teljes értékű parancssoros/grafikus Linux mentősvájcibicska                                                    |                     **~795 MB** *(64 bit: ~1.4 GB)*                      |
| **Ultimate Boot CD** (`ubcd539.iso`) *(Freeware / vegyes)*  | DOS/Linux hardvertesztelő csomag — FOSS alap, de zárt gyártói HDD/BIOS eszközöket is tartalmaz                 |                               **~842 MB**                                |
| **Grml** (`2024.02 i686` / modern `amd64`)                  | Professzionális Zsh/CLI sysadmin Live (RAID, LVM, ZFS, `ddrescue`, SSH)                                        |           **~458–859 MB** *(32 bit)* / **~583–996 MB** *(64)*            |
| **Alpine Linux** (`Standard` / `Extended`, `x86` / `64`)    | Könnyű musl/BusyBox alapú Live; az *Extended* csomagban offline mentőeszközök is vannak                        |          **~240–268 MB** *(Std)* / **~953 MB–1.11 GB** *(Ext)*           |
| **antiX** (32 bites `Core` / `Base` / `Full`)               | Systemd-mentes, kifejezetten 256 MB–1 GB RAM-os régi PC-kre készült Debian                                     |               **~660 MB** (`Core`) – **~2.2 GB** (`Full`)                |
| **SparkyLinux Rescue** (`i686` legacy / `amd64`)            | Debian + Openbox Live grafikus és konzolos javítóeszközökkel                                                   |           **~1.2–1.3 GB** *(32 bit)* / **~1.5–2.1 GB** *(64)*            |
| **MX Linux** (32 bites Xfce/Fluxbox)                        | Stabil, jól felszerelt 32 bites asztali és Live USB mentőeszköz-csomag                                         |                            **~1.4 – 2.1 GB**                             |
| **Knoppix** (`9.1 CD` / `9.1–9.3 DVD`, **hibrid 32+64**)    | A klasszikus Debian „svájcibicska” — egyetlen ISO 32 és 64 bites gépeken is elindul!                           |             **~668 MiB** (`CD`) / **~4.4 – 4.6 GiB** (`DVD`)             |
| **Linux Mint 19.3** (32 bit) / **LMDE 6** (32 bit)          | Teljes értékű, ismerős asztali környezet az utolsó 32 bites Mint kiadásokkal                                   |                      **~2.0–2.1 GB** / **~2.6 GB**                       |
| **Debian Live 11.11** (`i386`)                              | Az utolsó Debian 11 32 bites Live asztali kiadások *(standard ~957 MB)*                                        |                     **~2.4 – 2.7 GB** *(+ ~957 MB)*                      |
| **Mabox Linux** (`x86_64`)                                  | Villámgyors, jól testreszabott Manjaro-alapú Openbox asztal modern 64 bites gépekre                            |                       **~2.7 – 3.6 GB** *(64 bit)*                       |

> [!TIP]
> **Hol találhatók megbízhatóan régi / megszűnt Linux verziók?**
> Ha egy régi géphez már megszűnt vagy archivált 32 bites Linux kiadást keresel (történelmi/legacy disztrók), nézd meg az **ArchiveOS** gyűjteményét:
>
> - Főoldal: <https://archiveos.org/>
> - Letöltési tükör: <https://sourceforge.net/projects/archiveos/files/>
>
> **Helykalkuláció:** Egy **64 GB-os** pendrive-ra válogatott 32/64 bites alapcsomag (~25–30 GB ISO + ~7.8 GB `BM_SmallLM/`) kényelmesen felfér, ~25 GB mentési hellyel. Ha viszont a fenti *teljes* kibővített gyűjteményt mind felrakod (DVD Knoppixszal és az összes asztali kiadással: ~45–60 GB ISO + ~7.8 GB modell), **128 GB-os** Ventoy pendrive ajánlott, hogy bőséges hely maradjon az ügyfélmentésekre!

---

## 3. Hová menti az adatokat a rendszer — és MIÉRT?

### Miért mentünk MINDIG elsődlegesen a pendrive `saves/` mappájába?

Szervizesként alapszabály, hogy egy beteg gép belső meghajtóját **nem terheljük és nem módosítjuk feleslegesen**, amíg nem tudjuk, mi a baja:

- **Nincs lemez / halott meghajtó / vezérlőhiba:** Üres gépnél vagy elromlott HDD/SSD-nél fizikailag nincs írható belső tárhely — a diagnosztika és az ügyfél-adatlap ekkor is megmarad a pendrive-on.
- **100%-ig megtelt lemez (`0 byte free`):** Sokszor épp a teli rendszerlemez okozza a boot-hibát. Ilyenkor a gépre írás amúgy is meghiúsulna, mielőtt felszabadítanánk a helyet (`tune2fs -m 1 /dev/sdX` Linuxon, vagy `Temp` mappa törlése Windowson).
- **Sérült / "dirty" fájlrendszer (`chkdsk /f` vagy `fsck` vár rá):** Sérült NTFS/ext4 partícióra írni adatvesztést vagy további fájlrendszer-hibát okozhat, ráadásul egy későbbi `chkdsk /f` / `fsck` futtatás törölheti vagy a `FOUND.000` / `lost+found` mappába teheti az odamentett fájlokat.
- **Fizikailag hibás szektorok (S.M.A.R.T. 05 / 197):** Ha a lemezen `Reallocated` vagy `Pending` bad sectorok vannak, azonnali mentés (`ddrescue`) előtt **szigorúan tilos** bármit ráírni.
- **Read-only (`ro`) lemez (pl. Windows Fast Startup / Hibernáció):** Ha a Windows nem állt le teljesen, Linux alatt a meghajtó csak olvashatóként csatolható — az írás kényszerítése adatvesztéssel járna.

### Ha a gépben NINCS használható, írható belső lemez (vagy az túl kockázatos)

- **Kizárólag a pendrive-ra ment!**
- A pendrive-on a `saves/` könyvtárba menti az időbélyeges fájlt:
  `BM_SmallLM/saves/ÉÉÉÉ-HH-NN_ÓÓ-PP-MP.txt` (pl. `saves/2026-11-24_21-45-00.txt`) és (ha nincs `--no-secrets`) a nyers `SOFTWARE_hive.bak` mentést.
- Az indító (`run_ai.sh`) csak a cserélhető/USB eszközöket és Ventoy mapper partíciókat kezeli, a `triage.sh` pedig kizárja a saját mentő pendrive-ot és az USB lemezeket a belső SMART-vizsgálatból, így a cél-PC belső lemezeit alapértelmezés szerint **soha** nem írja.

### Ha kifejezetten szeretnél másolatot a cél gép belső Windows lemezére (`--copy-to-disk`)

- Alapértelmezés szerint biztonsági okból csak a pendrive `saves/` mappája kap mentést. Ha a `--copy-to-disk` kapcsolóval kéred (és a meghajtón **nincs** SMART hiba vagy dirty NTFS jelzés!), akkor helyezi el a másolatot itt is:
  - `C:\Gep_Diagnosztika_es_Kulcsok.txt`
  - és a felhasználó Asztalára (`Desktop\Gep_Diagnosztika_es_Kulcsok.txt`).

---

## 4. Mit tartalmaz a mentett `saves/datetime.txt` fájl?

A fájl elején egy letisztult, **kétnyelvű (HU/EN) Szerviz adatlap** található, amit közvetlenül át lehet adni az ügyfélnek:

1. **Gépazonosítók:** Gyártó, pontos modell, gép gyári sorozatszáma (S/N), alaplap és ház sorozatszáma, UUID, leltári szám.
2. **Firmware és licenc:** BIOS verzió, és a beágyazott gyári **Windows licenckulcs (ACPI MSDM)**.
3. **Hardver specifikáció:** Processzor, fizikai RAM modulok bontása (slot, órajel, típus DDR3/4/5, gyártó, cikkszám), GPU-k és VRAM kapacitás, fizikai MAC címek.
4. **Műszaki naplók:** Teljes blokkeszköz lista, partíciók, mély S.M.A.R.T. attribútumok (05, 197, 198, 199, NVMe), fájlrendszer telítettség / dirty bitek, Windows `SrtTrail.txt` boot-javítási napló, felcsatolt Linux `/etc/fstab` UUID ellenőrzés és deduplikált `dmesg` hibák.
5. **Tömörített és maszkolt AI-kontextus:** Míg a pendrive-on megmarad a teljes adatlap, az AI (`llama-cli`) egy tömörített, termékkulcsoktól maszkolt (`[REDACTED_FOR_AI]`) kivonatot kap, hogy `2048`–`8192` tokenes ablakban is maradjon hely a beszélgetésre.

---

## 5. Dinamikus modellbetöltés, nyelvek és opcionális GUI

- **Hardverhez igazított modellválasztás (6 mp-es interaktív menüvel):**
  - **< 2.5 GB RAM (öreg gépek, netbookok):** Automatikusan a **SmolLM2-360M** vagy **Qwen2.5-0.5B** vészhelyzeti mikromodellt ajánlja *(megjegyzés: 0.5B–1.5B méretben a magyar nyelvtan gyengébb — ezen a szinten célszerűbb angolul vagy rövid parancsokra kérdezni; a `run_ai.sh` / `run_ai.bat` `--repeat-penalty 1.15`-tel akadályozza meg a beragadást)*.
  - **2.5 – 7.5 GB RAM:** Magyar nyelven 4.2+ GB RAM-nál a **Gemma 2 2B**, alatta a **Gemma 3 1B / Llama 3.2 1B** az alapértelmezett ajánlás (vagy választható a Qwen Coder / Qwen 1.5B).
  - **>= 7.5 GB RAM / >= 4 GB VRAM:** Automatikusan a nagyobb **3B / 4B / 7B / 8B** (14+ GB RAM-nál akár **12B / 14B / 26B MoE** GGUF és `8192` kontextusablak) modellt ajánlja — ez adja a legtisztább magyar és kódolási válaszokat!
- **GPU gyorsítás és régi CPU-k:**
  - **Ha van erős GPU (>= 4GB VRAM) és működő Vulkan:** Teljes GPU gyorsítás (`-ngl 99`). Nyílt `nouveau` vagy szoftveres `llvmpipe` Vulkan esetén automatikusan stabilabb CPU módra vált (felülbírálható a `--vulkan` kapcsolóval).
  - **32 bites (x86) és No-AVX korlátozás:** A `ggml-org/llama.cpp` hivatalosan nem ad ki előrefordított 32 bites (`i386`/`i686`) Linux vagy Windows binárisokat. Ha 32 bites Linuxon vagy AVX nélküli 64 bites CPU-n (pl. Core 2 Duo) is AI-t szeretnél futtatni, lásd a [BUILD_32BIT.md](BUILD_32BIT.md) fordítási útmutatót (`bin/i686/llama-cli`, `bin/noavx/llama-cli`)! Valódi 32 bites CPU-n a `triage.sh` / `triage.bat` és az `extract_keys.py` természetesen fordítás nélkül is tökéletesen lefut és ment a `saves/`-be.
- **LM Studio (opcionális, zárt forráskódú freeware GUI):** Nem kötelező (a `llama-cli` 100%-ban nyílt forráskódú), de ha grafikus felületet szeretnél Linux asztalon vagy Windowson, indítható az `lmstudio/` mappából (`https://lmstudio.ai`). **Fontos:** az LM Studio **csak 2-szintes (`models/<kiadó>/<repó>/*.gguf`)** mappából látja a modelleket — a `download_tools.sh` eleve így tölti le (és a régi lapos `.gguf`-okat is automatikusan átteszi ide!), így elég az LM Studio *Models Directory* útvonalát a pendrive `models/` mappájára állítani!
- **S.M.A.R.T. és fájlrendszer mélyvizsgálat:**
  - Attribútum 05 (`Reallocated_Sector_Ct`) és 197 (`Current_Pending_Sector`) automatikus piros riasztás.
  - Lemezfoglaltság (>=95% telítettség) figyelmeztetés `tune2fs -m 1` tanáccsal.
  - NTFS dirty flag és ext4 integrity felmérés.

---

## 6. Előkészítés és használat

### Előkészítés (közvetlenül a pendrive-on futtatva — helytakarékos!)

Ha kevés a szabad hely a munkagépeden, másold át a `BM_SmallLM/` mappát a pendrive-ra, és **ott futtasd a letöltőt** (így a gigabájtok egyenesen az USB-re mennek):

```bash
cd /ahol_a_pendrive_csatolva_van/BM_SmallLM
bash ./setup/download_tools.sh
```

A script **nem destruktív**: ami már megvan az USB-n (`.gguf` modellek, `bin/llama-*` mappák, `lmstudio/`), azt **automatikusan átugorja**, így utólag is biztonsággal pótolhatsz vele egy-egy hiányzó modellt anélkül, hogy felülírná vagy újra letöltené a meglévőket:

- **Modellek választása (`[0]`–`[6]`):**
  - `[1]`–`[5]`: előre összeállított csomagok (Teljes ~7.8 GB, Általános/Llama, Standard, Csak Gemma, Ultra-Light `SmolLM2-360M`).
  - `[6]` (`--custom`): egyedi válogatás — ami már fent van, kihagyja; csak a hiányzóknál kérdez rá egyenként (`i/N`).
  - `[0]` (`--skip-models` / `--binaries-only`): egyetlen modellt sem tölt le.
- **`llama.cpp` binárisok kezelése (`[1]`–`[4]`):**
  - `[1]` Csak a hiányzó mappák (`llama-tux-*`, `llama-win-*`) letöltése *(a meglévőkhöz nem nyúl)*.
  - `[2]` Egyenkénti kiválasztás (`i/N`).
  - `[3]` (`--skip-bins` / `--models-only`): egyáltalán nem tölt/frissít binárist.
  - `[4]` (`--force-bins`): meglévő `bin/` mappák frissítése is a legújabb kiadásra.
- **Példa (ha csak 1 új modellt pótolnál meglévő binárisok mellé):** `bash ./setup/download_tools.sh --custom --skip-bins`
- **Offline ellenőrzés USB-re másolás után:** `bash ./setup/download_tools.sh --list` vagy `--verify` *(ellenőrzi a `.gguf` fejléceket, fájlméreteket és a `llama-cli` futtathatóságát)*.

### Live Linux alatti használat (100% nyílt forráskód — Fedora, Debian, Arch, SystemRescue, stb.)

```bash
bash /ahol_csatolva_van/BM_SmallLM/linux/run_ai.sh
```

Hasznos kapcsolók vészhelyzetben (`--help` listázza az összest): `--hu` / `--en`, `--fast`, `--fresh`, `--skip-triage`, `--cpu`, `--model <minta>`, `--analyze <naplófájl>`, `--copy-to-disk`, `--no-secrets`.

### (Opcionális) Windows / Hiren's BootCD PE x64 / pre-PE & ReactOS alatt

- **64 bites Windows / WinPE (`HBCD_PE_x64.iso`):** Sajátgép -> Pendrive -> `BM_SmallLM\windows` -> Dupla kattintás a **`run_ai.bat`**-ra *(teljes diagnosztika + 64 bites helyi AI)*.
- **Régi, gyenge gépeken (pre-PE Hiren's `7.0` / `8.5` – `15.2` Mini Windows XP, vagy 100% FOSS 32 bites ReactOS):** ha nem indul el a nehéz Win10/11 PE x64, ezek a könnyű 32 bites környezetek gond nélkül bootolnak! A `windows\triage.bat` / `run_ai.bat` 32 bites védelemmel elmenti a diagnosztikát a `saves/` mappába *(helyi 64 bites `llama-cli.exe` viszont 32 biten nem fut)*.

---

## 7. Terepi praktikák és vészhelyzeti parancspuska

*(Részletes, közvetlenül másolható parancsgyűjteményért — NTFS/`noexec` csatolás, kézi `llama-cli` + modellek, `ddrescue`, `chroot` GRUB, BitLocker/LUKS — lásd a [USEFUL_COMMANDS.md](USEFUL_COMMANDS.md) fájlt!)*

- **Ventoy + UEFI Secure Boot (`Enroll Key / MOK`):** Ha egy újabb gép nem bootol be a Ventoy pendrive-ról Secure Boot hiba miatt, engedélyezd a Ventoy *Secure Boot Support* opcióját, és első bootnál válaszd az `Enroll Key from Disk` -> `ENROLL_THIS_KEY_IN_MOKMANAGER.cer` lehetőséget (vagy kapcsold ki átmenetileg a Secure Bootot a BIOS-ban).
- **Láthatatlan NVMe SSD Linux alatt (`Intel VMD / RST`):** Ha modern laptopon a `triage.sh` nem látja a belső NVMe meghajtót, kapcsold át a BIOS/UEFI Storage menüjében a vezérlőt **Intel VMD / RAID**-ről **AHCI** módra *(vagy használj új kerneles 64 bites ISO-t, amiben már benne van a `vmd` modul)*.
- **NTFS `noexec` vs. `ro` (törlés, írás, másolás Linux alatt):**
  - A **`noexec`** önmagában **NEM tiltja** a törlést (`rm`), írást vagy másolást (`cp`) — csak közvetlen programfuttatást tilt (`run_ai.sh` ezért automatikusan `/tmp`-be másolja a binárisokat exFAT/NTFS USB-ről).
  - Ha NTFS-re mégsem tudsz törölni/írni, akkor általában **`ro` (read-only)** módban van csatolva (Windows Fast Startup / `hiberfil.sys` vagy *dirty* kötet miatt). Ha S.M.A.R.T.-on nincs hibás szektor: `mount -t ntfs-3g -o rw /dev/sdXY /mnt/win` *(hibernált Windowsnál végső esetben `-o remove_hiberfile,rw`, ami eldobja a mentett alvásállapotot)*. Hibás szektoroknál előbb **`ddrescue`**!
- **Gyors mentőparancsok (ha adott gépen az AI nem indítható):**
  - Biztonságos csak-olvasható csatolás: `mount -o ro /dev/sdXY /mnt/win`
  - Hibás lemez mentése képbe: `ddrescue -f -n /dev/sdX /mnt/backup/disk.img /mnt/backup/map.log`
  - Ext4 fájlrendszer javítása: `fsck -f /dev/sdXY` (teli lemeznél 1% tartalék felszabadítása: `tune2fs -m 1 /dev/sdXY`)
  - GRUB javítása chrootból: `mount /dev/sdXY /mnt && for i in dev proc sys run; do mount --bind /$i /mnt/$i; done && chroot /mnt`
  - Windows PE boot-javítás: `bootrec /fixmbr && bootrec /fixboot && bootrec /rebuildbcd` (UEFI-nél: `bcdboot C:\Windows`)

---

## 8. Licenc

- A projekt saját szkriptjei, promptjai és dokumentációja **GNU General Public License v3 (`GPL-3.0-or-later`)** alatt állnak — lásd a [LICENSE](LICENSE) fájlt.
- A letöltő szkript által beszerzett külső összetevők megtartják saját eredeti licencüket (`llama.cpp`: MIT; `Ventoy`: GPLv3+; a nyílt súlyú GGUF modellek: saját Apache-2.0 / Llama / Gemma / Qwen licencfeltételeik). Opcionális zárt/vegyes eszközöket (pl. LM Studio, Hiren's) a tároló nem tartalmaz.
