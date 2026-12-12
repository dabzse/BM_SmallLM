# Windows Registry guide & license extraction (offline rescue)

This guide explains how to access, inspect, and extract product keys, configuration settings, and software licenses from an unbootable or broken Windows installation using an offline recovery environment (Live Linux or Windows PE).

---

## 1. Where are Windows Registry files located?

Windows does not store all settings in a single file. Instead, it uses binary database files called **Hives**:

| Hive file path                         | Content description                                                                               |
| :------------------------------------- | :------------------------------------------------------------------------------------------------ |
| `C:\Windows\System32\config\SOFTWARE`  | Installed programs, software licenses (Office, Windows, Nero, ACDSee, games), Uninstall registry  |
| `C:\Windows\System32\config\SYSTEM`    | Computer name, drivers, hardware configuration, network device configurations                     |
| `C:\Windows\System32\config\SAM`       | Local Windows user accounts and password hashes (used for password reset/clearing)                |
| `C:\Windows\System32\config\SECURITY`  | Local security policies, LSA secrets                                                              |
| `C:\Users\<Username>\NTUSER.DAT`       | User-specific software settings, individual software licenses, recent file history                |

> **Safety warning:** When mounting the Windows partition in Linux, mount it in **read-only mode (`-o ro`)** to prevent accidental corruption or data loss on a degraded disk or pending `chkdsk /f` filesystem!

---

## 2. Graphical Registry editors (Regedit) under Linux

When working in an offline Live Linux environment without active internet access (where `apt`, `dnf`, or `pacman` cannot download packages), you have the following options:

### A) The recommended solution: `wine regedit`

Many Live Linux systems (and customized rescue media) include Wine. In the terminal, execute:

```bash
wine regedit
```

This launches the standard Windows Registry Editor window:

1. Click on the **`HKEY_LOCAL_MACHINE`** branch in the left tree.
2. In the top menu: **File -> Load Hive...**.
3. Browse to the mounted disk: `Windows/System32/config/SOFTWARE`.
4. Enter a temporary key name (e.g., `OFFLINE_SW`).
5. The hive will appear in the tree, allowing full browsing and searching with **Ctrl+F**.
6. **Before closing:** Select the loaded branch, then navigate to **File -> Unload Hive**.

### B) Console-based inspection: `chntpw`

Most Live Linux distributions (e.g., SystemRescue, Arch Linux) include `chntpw`:

```bash
chntpw -e /mnt/windows/Windows/System32/config/SOFTWARE
# Internal commands:
# cd Microsoft\Windows NT\CurrentVersion
# cat DigitalProductId
# q (exit)
```

---

## 3. Graphical inspection under Hiren's BootCD (Windows PE)

Under Windows PE, inspection is immediate:

1. **Native Windows Regedit:**
   - Launch `regedit.exe`.
   - Highlight `HKEY_LOCAL_MACHINE` -> **File -> Load Hive**.
   - Browse to: `C:\Windows\System32\config\SOFTWARE`.
2. **NirSoft ProduKey:**
   - Open **ProduKey** from Hiren's Start Menu.
   - Press **F9** (or *File -> Select Source*).
   - Choose: **"Load keys from external Windows directory"**.
   - Set the path to: `C:\Windows`.
   - **Result:** Automatically lists Windows and Office product keys.

---

## 4. Key locations for popular software products

### 1. Windows and Microsoft Office keys (binary)

- **Windows product key:** `Microsoft\Windows NT\CurrentVersion` -> `DigitalProductId`
- **Microsoft Office:** `Microsoft\Office\<Version>\Registration\<GUID>` -> `DigitalProductId`
*(The `DigitalProductId` is a 24-byte encoded structure decoded automatically by our `linux/extract_keys.py` script).*

### 2. Professional & legacy software keys

- **Embarcadero / CodeGear / Borland (Delphi, C++Builder):**
  - *History:* Between 2006 and 2008, Borland's developer tools operated under the **CodeGear** brand name (Delphi 2007, C++Builder 2007) before being acquired by Embarcadero.
  - `SOFTWARE\Embarcadero\BDS\<Version>\Registration`
  - `SOFTWARE\CodeGear\BDS\<Version>\Registration`
  - `SOFTWARE\Borland\Delphi\<Version>\...` or `SOFTWARE\Borland\BDS\...`
  - **License files (`.slip`):** Delphi and C++Builder also store digitally signed activation slip files:
    - `C:\ProgramData\Embarcadero\*.slip` or `C:\ProgramData\CodeGear\*.slip`
    - `C:\Users\<Name>\.embarcadero\*.slip` or `C:\Users\<Name>\.borland\*.slip`
    *(Our `extract_keys.py` script automatically searches and lists these `.slip` files).*
- **Adobe (Photoshop, Illustrator, Acrobat, Premiere CS2–CS6):**
  - `SOFTWARE\Adobe\Photoshop\<Version>\Registration` -> `SERIAL`
  - `SOFTWARE\Adobe\Adobe Photoshop \<Version>\Registration`
  - `SOFTWARE\Adobe\Illustrator\<Version>\Registration`
- **Sony Creative Software / MAGIX (Sound Forge, Vegas Pro, ACID):**
  - `SOFTWARE\Sony Creative Software\Sound Forge Pro\<Version>\License`
  - `SOFTWARE\Sonic Foundry\Sound Forge\...`
  - `SOFTWARE\MAGIX\Sound Forge...`
- **Blumentals (WeBuilder, Rapid PHP, HTMLPad):**
  - Older Blumentals software stores licenses under: `SOFTWARE\Blumentals\<Program>` -> `LicenseKey` or in license files inside `Program Files\Blumentals`.
- **Visual Studio & JetBrains developer environments:**
  - **Classic Visual Studio (2005–2015):** Stored under `SOFTWARE\Microsoft\VisualStudio\<Version>\Registration`.
  - **Modern Visual Studio (2017–2022):** Uses an isolated private binary registry: `C:\Users\<User>\AppData\Local\Microsoft\VisualStudio\<InstanceID>\privateregistry.bin` and `.IdentityService` tokens.
  - **JetBrains (IntelliJ IDEA, PhpStorm, PyCharm, WebStorm, Rider, CLion):** Stored in `C:\Users\<User>\AppData\Roaming\JetBrains\<IDE>\*.key` (or `cbe.key` / `bl.key`) and legacy `.IntelliJIdea*\config\*.key`. *(Automatically detected by `extract_keys.py`!)*
- **Developer API keys & credentials (secrets):**
  - **AWS:** `C:\Users\<User>\.aws\credentials`
  - **Git / GitHub:** `C:\Users\<User>\.git-credentials` and `.config\gh\hosts.yml`
  - **NPM / SSH / `.env`:** `.npmrc`, `.ssh\id_rsa`, `id_ed25519`, Desktop/Documents project `.env` files.
  *(Automatically scanned and masked by `linux/extract_keys.py`!)*
- **Game CD-keys (`WOW6432Node` + `NTUSER.DAT` supported via pure-Python `regf` parser):**
  - **EA Games (`Need for Speed`, `Battlefield`, `Sims`, `FIFA`, `C&C`):** `SOFTWARE\[WOW6432Node\]Electronic Arts\EA Games\<Game>\ergc` or `EA GAMES\<Game>\ergc` -> `(Default)` value.
  - **Ubisoft / LucasArts / Activision / Bethesda / Rockstar / Bohemia Interactive:** `SOFTWARE\[WOW6432Node\]<Publisher>\<Game>` (`Registration`, `Serial`, `CODKey`, `CDKey`, `KEY`).
  - **Steam:** `Valve\Steam` + `Steam\config\loginusers.vdf` / `libraryfolders.vdf` *(account names and library folders)*.
- **Common utilities, remote tools & pre-format backup alerts:**
  - **Hard Disk Sentinel / AIDA64 / IDM / VMware / Autodesk:** `HDSentinel.key`, `AIDA64\pkey.txt`, `NTUSER.DAT\Software\DownloadManager` (`Serial`), `VMware` license files, `Autodesk\Adlm\*.pit`.
  - **AnyDesk / TeamViewer / FTP / VPN:** `ProgramData\AnyDesk\service.conf` (`AnyDesk ID`), `TeamViewer` (`ClientID`), FileZilla (`sitemanager.xml`), `WinSCP.ini`, PuTTY/WinSCP `NTUSER.DAT` sessions, `.ovpn`, WireGuard `.conf`.
  - **Pre-format safety reminders:** KeePass vaults (`*.kdbx`), Thunderbird profiles, Outlook `*.pst` archives, Electrum wallets, and `.gnupg`.
- **Nero Burning ROM:**
  - `SOFTWARE\Ahead\Nero - Burning ROM\Info` -> `Serial<Version>`
- **Total Commander & WinRAR:**
  - `totalcmd.key` or `wincmd.key` in Total Commander installation directory.
  - `rarreg.key` in WinRAR folder or `%APPDATA%\WinRAR`.
- **Saved Wi-Fi profiles:**
  - Stored in cleartext XML files under: `C:\ProgramData\Microsoft\Wlansvc\Profiles\Interfaces\*\*.xml`.

---

## 5. Automated hive backup & custom key search

1. **Raw hive backup (`BM_SmallLM/saves/SOFTWARE_hive.bak`):** When `linux/triage.sh` detects a Windows partition (without `--no-secrets`), `extract_keys.py` copies the raw `SOFTWARE` hive (~40–90 MB) to the USB drive so you can inspect anything later at home via `regedit` (*Load Hive*).
2. **Structured `regf` traversal & custom search (`extract_keys.py`):** Zero third-party dependencies, standard Python 3 — walks real `regf` trees across `SOFTWARE` (`WOW6432Node` included) and `Users\*\NTUSER.DAT`, plus heuristic search:

```bash
# General scan and automatic backup:
python3 linux/extract_keys.py /mnt/windows --backup /mnt/usb/saves

# Custom string search inside the hive:
python3 linux/extract_keys.py /mnt/windows --search "Corel"
```

---

## 6. Why always save to USB `saves/datetime.txt`?

1. **100% disk full hazard:** Writing to a completely full client partition fails or prevents recovery cleanup (`tune2fs` / Temp cleanup).
2. **Corrupted NTFS & CHKDSK:** Writing to a dirty partition before `chkdsk /f` can worsen corruption or get erased by recovery. Saving to USB keeps diagnostics 100% safe.
