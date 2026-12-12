# Windows Registry útmutató és kulcskinyerés (offline mentéshez)

Ez az útmutató bemutatja, hogyan lehet hozzáférni és kinyerni az információkat, termékkulcsokat és licenceket egy **nem induló, sérült Windows rendszerből** offline környezetben (Live Linux vagy Windows PE alól).

---

## 1. Hol vannak a Registry fájlok a merevlemezen?

A Windows nem egyetlen fájlban tárolja a beállításait, hanem úgynevezett **Hive** (kaptár) fájlokban:

| Hive fájl útvonala                     | Tartalom                                                                                         |
| :------------------------------------- | :----------------------------------------------------------------------------------------------- |
| `C:\Windows\System32\config\SOFTWARE`  | Telepített programok, szoftverlicencek (Office, Windows, Nero, ACDSee, játékok), Uninstall lista |
| `C:\Windows\System32\config\SYSTEM`    | Gépnév, illesztőprogramok, hardver konfiguráció, hálózati beállítások                            |
| `C:\Windows\System32\config\SAM`       | Helyi Windows felhasználói fiókok és jelszó-hashek (itt törölhető a jelszó)                      |
| `C:\Windows\System32\config\SECURITY`  | Helyi biztonsági szabályzatok, LSA titkok                                                        |
| `C:\Users\<Felhasználónév>\NTUSER.DAT` | Felhasználó-specifikus programbeállítások, egyedi licencek, előzmények                           |

> **Fontos szabály:** Ha a Windows partíciót Linux alatt csatolod fel, a fájlrendszert érdemes **olvasási módban (`-o ro`)** csatolni, hogy egy sérült vagy teli lemezen a Linux ne okozzon további hibát!

---

## 2. Grafikus Registry Editor (Regedit) Linux alá

Ha nincs internetkapcsolat a Live Linux alatt (így a `dnf`, `apt`, `pacman` nem működik), az alábbi lehetőségeid vannak:

### A) A legegyszerűbb: `wine regedit` (ha a Live lemezen van Wine)

Sok Live rendszer (vagy testreszabott mentőlemez) tartalmaz Wine-t. A terminálba írd be:

```bash
wine regedit
```

Megnyílik a jól ismert Windowsos Registry Editor ablak.

1. Kattints a bal oldalon a **`HKEY_LOCAL_MACHINE`** ágra.
2. A felső menüben: **Fájl (File) -> Hive betöltése... (Load Hive...)**.
3. Keresd meg a csatolt lemezen a `Windows/System32/config/SOFTWARE` fájlt.
4. Adj neki egy nevet (pl. `OFFLINE_SW`).
5. Megjelenik a fában a kulcs, és a megszokott **Ctrl+F** keresővel vagy kattintással böngészheted az összes kulcsot!
6. **Kilépés előtt:** Jelöld ki a betöltött ágat, majd **Fájl -> Hive eltávolítása (Unload Hive)**.

### B) Ha nincs grafikus felület / nincs Wine (konzolos eszközök)

A legtöbb Live Linux (pl. SystemRescue, Arch) tartalmazza a `chntpw` csomagot:

```bash
chntpw -e /mnt/windows/Windows/System32/config/SOFTWARE
# Belső parancsok:
# cd Microsoft\Windows NT\CurrentVersion
# cat DigitalProductId
# q (kilépés)
```

---

## 3. Grafikus kezelés Hiren's BootCD (Windows PE) alatt

Windows PE alatt két kattintással elérhető minden:

1. **Beépített Windows Regedit:**
   - Indítsd el a `regedit.exe`-t.
   - Jelöld ki a `HKEY_LOCAL_MACHINE`-t -> **Fájl -> Hive betöltése**.
   - Tallózd be: `C:\Windows\System32\config\SOFTWARE`.
2. **NirSoft ProduKey (a leggyorsabb kulcskereső):**
   - A Hiren's Start menüjében keresd meg a **ProduKey**-t.
   - Nyomd meg az **F9**-et (vagy *File -> Select Source*).
   - Válaszd a következőt: **"Load keys from external Windows directory"**.
   - Add meg az elérési utat: `C:\Windows`.
   - **Eredmény:** Azonnal listázza a gép Windows és Office (2003–2016) termékkulcsait.

---

## 4. Hol találhatók a leggyakoribb programok kulcsai?

Ha kézzel böngészed a betöltött `SOFTWARE` ágat:

### 1. Windows és Office kulcsok (bináris formában)

- **Windows telepített kulcs:** `Microsoft\Windows NT\CurrentVersion` -> `DigitalProductId`
- **Microsoft Office:** `Microsoft\Office\<Verzió>\Registration\<GUID>` -> `DigitalProductId`
*(A DigitalProductId egy 24-bites kódolt tömb, ezt a `linux/extract_keys.py` scriptünk automatikusan szöveges termékkulccsá alakítja).*

### 2. Régi fejlesztői, multimédiás és képszerkesztő szoftverek

- **Embarcadero / CodeGear / Borland (Delphi, C++Builder):**
  - *Történet:* 2006 és 2008 között a Borland fejlesztőeszköz ága **CodeGear** néven futott (pl. Delphi 2007, 2009, C++Builder 2007), mielőtt az Embarcadero felvásárolta volna.
  - `SOFTWARE\Embarcadero\BDS\<Verzió>\Registration`
  - `SOFTWARE\CodeGear\BDS\<Verzió>\Registration`
  - `SOFTWARE\Borland\Delphi\<Verzió>\...` vagy `SOFTWARE\Borland\BDS\...`
  - **Fontos `.slip` licencfájlok:** A Delphi/C++Builder gyakran nemcsak a registrybe ír, hanem egy digitálisan aláírt `*.slip` fájlba aktivál (pl. `reg*.slip`). Helyei a lemezen:
    - `C:\ProgramData\Embarcadero\*.slip` vagy `C:\ProgramData\CodeGear\*.slip`
    - `C:\Users\<Név>\.embarcadero\*.slip` vagy `C:\Users\<Név>\.borland\*.slip`
    *(A mentő scriptünk ezeket a `.slip` fájlokat is automatikusan felkutatja és listázza!)*
- **Adobe (Photoshop, Illustrator, Acrobat, Premiere CS2–CS6):**
  - `SOFTWARE\Adobe\Photoshop\<Verzió>\Registration` -> `SERIAL`
  - `SOFTWARE\Adobe\Adobe Photoshop \<Verzió>\Registration`
  - `SOFTWARE\Adobe\Illustrator\<Verzió>\Registration`
- **Sony Creative Software / MAGIX (Sound Forge, Vegas Pro, ACID):**
  - `SOFTWARE\Sony Creative Software\Sound Forge Pro\<Verzió>\License`
  - `SOFTWARE\Sonic Foundry\Sound Forge\...` (nagyon régi verziók)
  - `SOFTWARE\MAGIX\Sound Forge Pro\<Verzió>\...` (újabb verziók)
  - `SOFTWARE\Sony Creative Software\Vegas Pro\<Verzió>\License`
- **Blumentals (WeBuilder, Rapid PHP, HTMLPad):**
  - `SOFTWARE\Blumentals\<Program neve>`
  - Felhasználói szinten: `C:\Users\<Név>\AppData\Roaming\Blumentals\<Program>`
- **Nero Burning ROM:**
  - `Ahead\Nero - Burning ROM\Info` -> `Serial`
  - `Nero\Shared\NL...` -> `Serial...`
- **ACDSee:**
  - `ACD Systems\ACDSee\<Verzió>\...` -> `LicenseKey` vagy `RegKey`
- **Corel (CorelDRAW, PaintShop Pro):**
  - `SOFTWARE\Corel\CorelDRAW\<Verzió>` vagy `Registration`
- **Total Commander:**
  - Nem a registryben van, hanem sima szöveges kulcsfájl: `C:\totalcmd\wincmd.key` vagy `C:\Program Files\totalcmd\wincmd.key`.
- **WinRAR:**
  - `C:\Program Files\WinRAR\rarreg.key`

### 3. Visual Studio és JetBrains fejlesztői környezetek

- **Microsoft Visual Studio:**
  - *Klasszikus verziók (VS 2005, 2008, 2010, 2012, 2013, 2015):*
    A kulcs a standard `SOFTWARE` kaptárban van: `SOFTWARE\Microsoft\VisualStudio\<Verzió>\Registration` (PID, MPC, ProductKey).
  - *Modern verziók (VS 2017, 2019, 2022):*
    A Microsoft áttért az izolált registry használatára! Nem a központi kaptárba ír, hanem egy privát bináris adatbázisba:
    `C:\Users\<Név>\AppData\Local\Microsoft\VisualStudio\<InstanceID>\privateregistry.bin`
    Ha felhős Microsoft Account (MSA) bejelentkezést használtak, a tokenek itt vannak:
    `C:\Users\<Név>\AppData\Local\.IdentityService`
- **JetBrains termékek (IntelliJ IDEA, PhpStorm, PyCharm, WebStorm, Rider, CLion, ReSharper):**
  - A JetBrains nem a registrybe, hanem fájlokba ment:
    - Régebbi verziók licencfájljai (`*.key`):
      `C:\Users\<Név>\AppData\Roaming\JetBrains\<Termék><Verzió>\*.key`
      `C:\Users\<Név>\.IntelliJIdea*\config\*.key`
    - Újabb előfizetéses / offline aktivációs ticketek:
      `C:\Users\<Név>\AppData\Roaming\JetBrains\<Termék><Verzió>\cbe.key` vagy `bl.key`
    *(A mentő scriptünk ezeket a JetBrains `.key` fájlokat automatikusan felkutatja és listázza!)*

---

### 4. Fejlesztői API kulcsok és hitelesítő állományok (secrets and tokens)

Egy összeomlott fejlesztői gépen a legértékesebb dolgok a mentett API kulcsok és titkok:

1. **Rendszer és felhasználói környezeti változók (environment variables):**
   - Rendszer szintű változók: `C:\Windows\System32\config\SYSTEM` -> `ControlSet001\Control\Session Manager\Environment`
   - Felhasználói változók: `C:\Users\<Név>\NTUSER.DAT` -> `Environment`
   - *Gyakori változónevek:* `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `GITHUB_TOKEN`, `HF_TOKEN`, `DATABASE_URL`.
2. **Kritikus hitelesítő fájlok a felhasználó mappájában (`C:\Users\<Név>\`):**
   - **AWS:** `C:\Users\<Név>\.aws\credentials` (AWS hozzáférési kulcsok és titkok)
   - **Git / GitHub:** `C:\Users\<Név>\.git-credentials` és `.config\gh\hosts.yml` (személyes hozzáférési tokenek / PAT)
   - **NPM:** `C:\Users\<Név>\.npmrc` (privát registry authToken-ek)
   - **SSH privát kulcsok:** `C:\Users\<Név>\.ssh\id_rsa`, `id_ed25519` (szerver-hozzáférések!)
   - **Projekt `.env` fájlok:** A Desktopon, Dokumentumokban lévő projektek `.env` fájljai.

*(A `linux/extract_keys.py` scriptünk automatikusan átfésüli ezeket a hitelesítő fájlokat, és maszkolva jelzi a megtalált OpenAI, Claude, AWS, GitHub és Google Cloud kulcsokat).*

---

### 5. Játékok CD-kulcsai

- **Electronic Arts játékok (`Need for Speed`, `Battlefield`, `Sims`, `FIFA`, `C&C`):** `SOFTWARE\[WOW6432Node\]Electronic Arts\EA Games\<Játék>\ergc` vagy `SOFTWARE\[WOW6432Node\]EA GAMES\<Játék>\ergc` -> a `(Default)` értéke maga a CD-kulcs *(az `extract_keys.py` a valódi `regf` hive-bejáróval közvetlenül kiolvassa a `SOFTWARE` és `NTUSER.DAT` kaptárból is)*.
- **Ubisoft / LucasArts / Activision / Bethesda / Rockstar / Bohemia Interactive:** `SOFTWARE\[WOW6432Node\]<Kiadó>\<Játék>` (`Registration`, `Serial`, `CODKey`, `CDKey`, `KEY`).
- **Steam:** `SOFTWARE\[WOW6432Node\]Valve\Steam` + `Steam\config\loginusers.vdf` / `libraryfolders.vdf` *(bejelentkezett fióknév és könyvtárútvonalak)*.

### 6. Elterjedt segédprogramok és formázás előtti „mentendő” fájlok

Az `extract_keys.py` az alábbi gyakoribb programkulcsokat, távoli elérési adatokat és veszélyeztetett felhasználói profilokat is listázza újratelepítés előtt:

- **Hard Disk Sentinel / AIDA64 / IDM / VMware / Autodesk:** `HDSentinel.key`, `AIDA64\pkey.txt`, `NTUSER.DAT\Software\DownloadManager` (`Serial`), `VMware` licencek, `ProgramData\Autodesk\Adlm\*.pit`.
- **AnyDesk / TeamViewer / FTP / VPN:** `ProgramData\AnyDesk\service.conf` (`AnyDesk ID`), `TeamViewer` (`ClientID`), FileZilla (`sitemanager.xml`), `WinSCP.ini`, PuTTY/WinSCP `NTUSER.DAT` sessionök, OpenVPN `.ovpn`, WireGuard `.conf`.
- **Formázás előtti figyelmeztetés (`preformat_backup_alerts`):** KeePass jelszószéfek (`*.kdbx`), Thunderbird profilok, helyi Outlook `*.pst` fájlok, Electrum tárcák és `.gnupg` útvonalak.

### 7. Wi-Fi jelszavak megmentése a gépről

A Windows nem a registryben, hanem XML fájlokban tárolja a mentett Wi-Fi hálózatokat:

- Útvonal: `C:\ProgramData\Microsoft\Wlansvc\Profiles\Interfaces\<Interface-GUID>\*.xml`
- A `<sharedKey><keyMaterial>` mező tartalmazza a jelszót (ha tiszta szövegként volt tárolva).

---

## 8. Automatikus hive-mentés és egyedi keresés a csomagunkkal

Hogy semmilyen kulcs ne vesszen el akkor sem, ha nincs a fenti listában:

### A) Automatikus nyers kaptár-mentés a pendrive-ra

Amikor a `linux/triage.sh` Windows partíciót talál (`--no-secrets` nélküli alap módban), automatikusan átmásolja a teljes nyers bináris `SOFTWARE` fájlt a pendrive-ra:
`BM_SmallLM/saves/SOFTWARE_hive.bak`

- **Miért ez a legjobb megoldás?**
  Mert a kaptár mérete általában csak 40–90 MB. Pár másodperc alatt átmásolódik a pendrive-ra, így a gép újratelepítése után, otthon a saját asztali gépeden kényelmesen betöltheted a `regedit`-be (*Fájl -> Hive betöltése*), és nyugodtan visszakereshetsz bármilyen elfelejtett szoftverkulcsot!

### B) Szöveges keresés tetszőleges programra (search mód)

Ha a helyszínen szeretnél rákeresni egy konkrét programra (pl. Embarcadero, Sound Forge, WeBuilder), használd a mellékelt scriptünket:

```bash
python3 linux/extract_keys.py /mnt/windows --search embarcadero
python3 linux/extract_keys.py /mnt/windows --search soundforge
python3 linux/extract_keys.py /mnt/windows --search webuilder
```

A script mindkét módszerrel dolgozik: valódi `regf` bináris fa-bejárással (`SOFTWARE` + `WOW6432Node` + `Users\*\NTUSER.DAT`) kiolvassa a tárolt értékeket, emellett szöveges kereséssel is átpásztázza a nyers kaptárat!

---

## 9. Miért az USB `saves/datetime.txt` mappájába mentünk MINDIG?

Szervizesként aranyszabály: **soha ne ments a célgép lemezére, ha nem feltétlenül muszáj!**

1. **Teli lemez veszélye (100% Disk Full):** Ha a Windows épp azért omlott össze, mert 0 bájt szabad hely maradt a lemezen, a lemezre írás sikertelen lesz vagy meghiúsítja az utolsó esélyt.
2. **Fájlrendszer hiba és CHKDSK:** Ha a partíció sérült, a ráírás még jobban összekeverheti az inode-okat. Később a `chkdsk /f` futtatása letörölheti az új fájlokat.
3. **Ezért a mi rendszerünk:** A pendrive `BM_SmallLM/saves/datetime.txt` fájljába ment mindent, így az adatok garantáltan biztonságban megmaradnak nálad!
