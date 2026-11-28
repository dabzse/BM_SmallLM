#!/usr/bin/env python3

"""
BM_SmallLM :: SysAdmin Rescue + offline AI Assistant – offline windows registry és szoftverlicenc-kinyerő eszköz.
(Offline Windows registry and software license extraction tool).

HU: Teljesen offline, kizárólag a Python standard könyvtárát használja.
EN: Completely offline, uses only the Python standard library.
"""

from __future__ import annotations

import glob
import os
import re
import shutil
import sys
from typing import TypedDict, cast

KNOWN_VENDORS: dict[str, list[bytes]] = {
    "Embarcadero / CodeGear / Borland (Delphi, C++Builder)": [
        rb"Embarcadero\\BDS\\[^\x00\r\n]+",
        rb"CodeGear\\BDS\\[^\x00\r\n]+",
        rb"CodeGear\\[^\x00\r\n]+",
        rb"Borland\\Delphi\\[^\x00\r\n]+",
        rb"Borland\\C\+\+Builder\\[^\x00\r\n]+",
        rb"Borland\\BDS\\[^\x00\r\n]+",
    ],
    "Adobe (Photoshop, Illustrator, Acrobat)": [
        rb"Adobe\\Photoshop\\[^\x00\r\n]+",
        rb"Adobe\\Illustrator\\[^\x00\r\n]+",
        rb"Adobe\\Acrobat\\[^\x00\r\n]+",
        rb"Adobe\\Registration\\[^\x00\r\n]+",
    ],
    "Sony / MAGIX (Sound Forge, Vegas)": [
        rb"Sony Creative Software\\Sound Forge[^\x00\r\n]+",
        rb"Sony Creative Software\\Vegas[^\x00\r\n]+",
        rb"Sonic Foundry\\Sound Forge[^\x00\r\n]+",
        rb"MAGIX\\Sound Forge[^\x00\r\n]+",
    ],
    "Blumentals (WeBuilder, Rapid PHP, HTMLPad)": [
        rb"Blumentals\\[^\x00\r\n]+",
    ],
    "Corel (CorelDRAW, PaintShop Pro)": [
        rb"Corel\\CorelDRAW\\[^\x00\r\n]+",
        rb"Corel\\PaintShop[^\x00\r\n]+",
    ],
    "Microsoft Visual Studio": [
        rb"Microsoft\\VisualStudio\\[0-9.]+\\Registration\\[^\x00\r\n]+",
        rb"Microsoft\\VisualStudio\\[0-9.]+\\Licenses\\[^\x00\r\n]+",
    ],
    "Ahead / Nero": [
        rb"Ahead\\Nero - Burning ROM\\[^\x00\r\n]+",
        rb"Nero\\Shared\\[^\x00\r\n]+",
    ],
    "ACD Systems (ACDSee)": [
        rb"ACD Systems\\ACDSee\\[^\x00\r\n]+",
    ],
}


class ScanResults(TypedDict, total=False):
    """A bináris SOFTWARE kaptár vizsgálatának típusos eredménye."""

    windows_keys: list[str]
    office_keys: list[str]
    nero_keys: list[str]
    acdsee_keys: list[str]
    vendor_matches: dict[str, list[str]]
    custom_matches: list[str]
    error: str


class ExtraFiles(TypedDict):
    """A fájlrendszerben talált önálló licenc- és konfigurációs fájlok."""

    totalcmd: list[str]
    winrar: list[str]
    blumentals: list[str]
    embarcadero_slip: list[str]
    jetbrains_keys: list[str]
    dev_credentials: list[str]
    detected_api_keys: list[str]
    wifi_profiles: list[str]


def decode_digital_product_id(
    raw_bytes: bytes, offset: int = 52
) -> str | None:
    """Visszafejti a Microsoft DigitalProductId adatot termékkulccsá."""
    if len(raw_bytes) < offset + 15:
        return None

    digits = "BCDFGHJKMPQRTVWXY2346789"
    key_bytes = bytearray(raw_bytes[offset : offset + 15])

    is_win8 = 0
    if len(raw_bytes) > offset + 14:
        is_win8 = (raw_bytes[offset + 14] >> 3) & 1

    key_bytes[14] = key_bytes[14] & 0xF7

    decoded: list[str] = []
    for _ in range(25):
        cur = 0
        for j in reversed(range(15)):
            cur = (cur << 8) | key_bytes[j]
            key_bytes[j] = cur // 24
            cur = cur % 24
        decoded.append(digits[cur])

    decoded.reverse()

    if is_win8 != 0 and digits[0] in decoded:
        first_char_pos = decoded.index(digits[0])
        decoded[first_char_pos] = "N"

    return "-".join("".join(decoded[i : i + 5]) for i in range(0, 25, 5))


def search_text_in_hive(data: bytes, search_term: str) -> list[str]:
    """Keres egy kulcsszót a nyers kaptárban."""
    term_bytes = search_term.encode("latin-1", errors="ignore").lower()
    matches: list[str] = []

    for m in re.finditer(re.escape(term_bytes), data.lower()):
        pos = m.start()
        start_ctx = max(0, pos - 40)
        end_ctx = min(len(data), pos + 200)
        chunk = data[start_ctx:end_ctx]
        printable = "".join(
            chr(b) if 32 <= b <= 126 else (" " if b == 0 else ".")
            for b in chunk
        )
        clean = re.sub(r"\.{2,}", " ... ", printable)
        clean = re.sub(r"\s+", " ", clean).strip()
        if clean and clean not in matches:
            matches.append(clean)
            if len(matches) >= 15:
                break
    return matches


def _extract_digital_keys(data: bytes) -> tuple[list[str], list[str]]:
    """Kinyeri a Windows és Office DigitalProductId kulcsokat."""
    win_keys: list[str] = []
    office_keys: list[str] = []
    valid_pat = (
        r"^[BCDFGHJKMPQRTVWXY2346789]{5}"
        + r"(-[BCDFGHJKMPQRTVWXY2346789]{5}){4}$"
    )

    for match in re.finditer(b"DigitalProductId", data):
        start = match.start()
        chunk = data[start : start + 300]
        max_scan = min(120, len(chunk) - 67)
        for off in range(30, max_scan):
            sub = chunk[off : off + 67]
            key = decode_digital_product_id(sub, offset=0)
            if not key or not re.match(valid_pat, key):
                continue
            context = data[max(0, start - 100) : start].lower()
            if b"office" in context:
                if key not in office_keys:
                    office_keys.append(key)
            elif key not in win_keys:
                win_keys.append(key)

    return win_keys, office_keys


def _extract_nero_keys(data: bytes) -> list[str]:
    """Kinyeri a Nero sorozatszámokat."""
    found: list[str] = []
    pattern = rb"([0-9A-Z]{4}(?:-[0-9A-Z]{4}){5,7})"
    raw_matches = re.findall(pattern, data)
    matches: list[bytes] = cast(list[bytes], raw_matches)
    for nm in matches:
        try:
            s: str = nm.decode("ascii")
            if s not in found and len(s) >= 24:
                found.append(s)
        except UnicodeDecodeError:
            continue
    return found


def _extract_acdsee_keys(data: bytes) -> list[str]:
    """Kinyeri az ACDSee kulcsokat."""
    found: list[str] = []
    pat = rb"(ACD[0-9A-Z]{2,4}-[0-9A-Z]{4,6}-[0-9A-Z]{4,6}-[0-9A-Z]{4,6})"
    raw_matches = re.findall(pat, data, re.IGNORECASE)
    matches: list[bytes] = cast(list[bytes], raw_matches)
    for am in matches:
        try:
            s: str = am.decode("ascii")
            if s not in found:
                found.append(s)
        except UnicodeDecodeError:
            continue
    return found


def _scan_patterns_for_vendor(patterns: list[bytes], data: bytes) -> list[str]:
    """Megkeresi egy adott gyártó kulcsmintáit a bináris adatfolyamban."""
    found: list[str] = []
    for pat in patterns:
        for m in re.finditer(pat, data, re.IGNORECASE):
            raw = m.group(0).decode("latin-1", errors="ignore")
            clean_val = re.sub(r"[^\x20-\x7E]", "", raw).strip()
            if clean_val and clean_val not in found:
                found.append(clean_val)
    return found


def _extract_vendor_matches(data: bytes) -> dict[str, list[str]]:
    """Kinyeri az ismert szoftvergyártók bejegyzéseit."""
    vendor_matches: dict[str, list[str]] = {}
    for vendor, patterns in KNOWN_VENDORS.items():
        found = _scan_patterns_for_vendor(patterns, data)
        if found:
            vendor_matches[vendor] = found[:5]
    return vendor_matches


def scan_raw_software_hive(
    hive_path: str, custom_query: str | None = None
) -> ScanResults:
    """Átpásztázza a bináris SOFTWARE kaptárat kulcsok után."""
    if not os.path.isfile(hive_path):
        return {
            "windows_keys": [],
            "office_keys": [],
            "nero_keys": [],
            "acdsee_keys": [],
            "vendor_matches": {},
            "custom_matches": [],
        }

    try:
        with open(hive_path, "rb") as f:
            data = f.read()
    except OSError as err:
        return {
            "windows_keys": [],
            "office_keys": [],
            "nero_keys": [],
            "acdsee_keys": [],
            "vendor_matches": {},
            "custom_matches": [],
            "error": str(err),
        }

    win_keys, off_keys = _extract_digital_keys(data)
    custom_res = (
        search_text_in_hive(data, custom_query) if custom_query else []
    )

    return {
        "windows_keys": win_keys,
        "office_keys": off_keys,
        "nero_keys": _extract_nero_keys(data),
        "acdsee_keys": _extract_acdsee_keys(data),
        "vendor_matches": _extract_vendor_matches(data),
        "custom_matches": custom_res,
    }


def _find_matching_files(
    patterns: list[str], must_be_file: bool = True
) -> list[str]:
    """Megkeresi a mintáknak megfelelő létező fájlokat."""
    found: list[str] = []
    for p in patterns:
        for f in glob.glob(p):
            check = os.path.isfile(f) if must_be_file else os.path.exists(f)
            if check:
                found.append(f)
    return found


def _scan_file_for_api_keys(
    file_path: str, api_patterns: list[tuple[str, str]]
) -> list[str]:
    """Kinyeri az API kulcsokat egyetlen hitelesítő fájlból."""
    detected: list[str] = []
    try:
        with open(file_path, "r", encoding="utf-8", errors="ignore") as cf:
            content = cf.read()
    except OSError:
        return detected

    base = os.path.basename(file_path)
    for pat, label in api_patterns:
        for m in re.finditer(pat, content):
            val = m.group(1)
            masked = (
                val[:8] + "..." + val[-4:]
                if len(val) > 14
                else val[:4] + "..."
            )
            entry = f"{label} ({base} -> {masked})"
            if entry not in detected:
                detected.append(entry)
    return detected


def _extract_api_keys_from_files(cred_files: list[str]) -> list[str]:
    """Kinyeri az API kulcsokat az összes hitelesítő fájlból."""
    api_patterns = [
        (r"(sk-[a-zA-Z0-9]{20,}|sk-proj-[a-zA-Z0-9-_]{30,})", "OpenAI Key"),
        (r"(sk-ant-[a-zA-Z0-9-_]{30,})", "Anthropic Claude Key"),
        (r"(AKIA[0-9A-Z]{16})", "AWS Access Key ID"),
        (
            r"(ghp_[a-zA-Z0-9]{36}|github_pat_[a-zA-Z0-9_]{40,})",
            "GitHub Token",
        ),
        (r"(AIza[0-9A-Za-z-_]{35})", "Google Cloud API Key"),
        (r"(hf_[a-zA-Z0-9]{34})", "HuggingFace Token"),
    ]
    all_detected: list[str] = []
    for cred_file in cred_files:
        for entry in _scan_file_for_api_keys(cred_file, api_patterns):
            if entry not in all_detected:
                all_detected.append(entry)
    return all_detected


def _find_wifi_profiles(win_root: str) -> list[str]:
    """Kinyeri a mentett Wi-Fi profilokat XML fájlokból."""
    profiles: list[str] = []
    pattern = os.path.join(
        win_root,
        "ProgramData",
        "Microsoft",
        "Wlansvc",
        "Profiles",
        "Interfaces",
        "*",
        "*.xml",
    )
    for xml_path in glob.glob(pattern):
        try:
            with open(xml_path, "r", encoding="utf-8", errors="ignore") as f:
                content = f.read()
                ssid_match = re.search(r"<name>(.*?)</name>", content)
                key_match = re.search(
                    r"<keyMaterial>(.*?)</keyMaterial>", content
                )
                if ssid_match:
                    ssid = ssid_match.group(1)
                    key = (
                        key_match.group(1) if key_match else "(Rejtett/Védett)"
                    )
                    profiles.append(f"SSID: {ssid} | Kulcs: {key}")
        except OSError:
            continue
    return profiles


def find_extra_license_files(win_root: str) -> ExtraFiles:
    """Megkeresi a merevlemezen lévő önálló kulcsfájlokat és hitelesítőket."""
    slip_patterns = [
        os.path.join(win_root, "ProgramData", "Embarcadero", "*.slip"),
        os.path.join(win_root, "ProgramData", "CodeGear", "*.slip"),
        os.path.join(win_root, "Users", "*", ".borland", "*.slip"),
        os.path.join(win_root, "Users", "*", ".embarcadero", "*.slip"),
        os.path.join(win_root, "Users", "*", ".codegear", "*.slip"),
        os.path.join(
            win_root,
            "Users",
            "*",
            "AppData",
            "Roaming",
            "Embarcadero",
            "*.slip",
        ),
    ]

    jb_patterns = [
        os.path.join(
            win_root,
            "Users",
            "*",
            "AppData",
            "Roaming",
            "JetBrains",
            "*",
            "*.key",
        ),
        os.path.join(
            win_root,
            "Users",
            "*",
            "AppData",
            "Roaming",
            "JetBrains",
            "*",
            "bl.key",
        ),
        os.path.join(
            win_root,
            "Users",
            "*",
            "AppData",
            "Roaming",
            "JetBrains",
            "*",
            "cbe.key",
        ),
        os.path.join(
            win_root, "Users", "*", ".IntelliJIdea*", "config", "*.key"
        ),
        os.path.join(win_root, "Users", "*", ".WebStorm*", "config", "*.key"),
        os.path.join(win_root, "Users", "*", ".PhpStorm*", "config", "*.key"),
        os.path.join(win_root, "Users", "*", ".PyCharm*", "config", "*.key"),
        os.path.join(win_root, "Users", "*", ".Rider*", "config", "*.key"),
    ]

    cred_patterns = [
        os.path.join(win_root, "Users", "*", ".aws", "credentials"),
        os.path.join(win_root, "Users", "*", ".git-credentials"),
        os.path.join(win_root, "Users", "*", ".config", "gh", "hosts.yml"),
        os.path.join(win_root, "Users", "*", ".npmrc"),
        os.path.join(win_root, "Users", "*", ".ssh", "id_*"),
    ]

    tc_pats = [
        os.path.join(win_root, "totalcmd*", "wincmd.key"),
        os.path.join(win_root, "Program Files*", "totalcmd*", "wincmd.key"),
        os.path.join(win_root, "Windows", "wincmd.key"),
    ]
    rar_pats = [
        os.path.join(win_root, "Program Files*", "WinRAR", "rarreg.key"),
        os.path.join(
            win_root,
            "Users",
            "*",
            "AppData",
            "Roaming",
            "WinRAR",
            "rarreg.key",
        ),
    ]
    blu_pats = [
        os.path.join(
            win_root, "Users", "*", "AppData", "Roaming", "Blumentals", "*"
        ),
        os.path.join(win_root, "Program Files*", "Blumentals*", "*license*"),
    ]

    creds = _find_matching_files(cred_patterns, must_be_file=True)
    clean_creds = [f for f in creds if not f.endswith(".pub")]

    return {
        "totalcmd": _find_matching_files(tc_pats, must_be_file=True),
        "winrar": _find_matching_files(rar_pats, must_be_file=True),
        "blumentals": _find_matching_files(blu_pats, must_be_file=False),
        "embarcadero_slip": _find_matching_files(
            slip_patterns, must_be_file=True
        ),
        "jetbrains_keys": _find_matching_files(jb_patterns, must_be_file=True),
        "dev_credentials": clean_creds,
        "detected_api_keys": _extract_api_keys_from_files(clean_creds),
        "wifi_profiles": _find_wifi_profiles(win_root),
    }


def parse_arguments() -> tuple[str, str | None, str | None]:
    """Feldolgozza a parancssori argumentumokat."""
    if "--help" in sys.argv or "-h" in sys.argv:
        print(
            "Használat: extract_keys.py [cél_könyvtár] "
            + "[--search KIFEJEZÉS] [--backup MENTÉS_MAPPA]"
        )
        print("Példa: python3 extract_keys.py /mnt --backup /mnt/usb/saves")
        sys.exit(0)

    target_dir = "/mnt"
    custom_search: str | None = None
    backup_to: str | None = None

    args = sys.argv[1:]
    i = 0
    while i < len(args):
        if args[i] == "--search" and i + 1 < len(args):
            custom_search = args[i + 1]
            i += 2
        elif args[i] == "--backup" and i + 1 < len(args):
            backup_to = args[i + 1]
            i += 2
        else:
            target_dir = args[i]
            i += 1
    return target_dir, custom_search, backup_to


def locate_windows_hive(
    target_dir: str,
) -> tuple[str | None, str | None]:
    """Megkeresi a Windows SOFTWARE kaptárat és a gyökérkönyvtárat."""
    for root, _dirs, files in os.walk(target_dir):
        for f in files:
            is_sw = f.lower() == "software"
            is_cfg = "system32" in root.lower() and "config" in root.lower()
            if is_sw and is_cfg:
                software_hive = os.path.join(root, f)
                windows_root = os.path.abspath(os.path.join(root, "../../.."))
                return software_hive, windows_root
    return None, None


def backup_hive(software_hive: str, backup_to: str) -> None:
    """Biztonsági másolatot készít a nyers kaptárról."""
    os.makedirs(backup_to, exist_ok=True)
    dst = os.path.join(backup_to, "SOFTWARE_hive.bak")
    try:
        _ = shutil.copy2(software_hive, dst)
        msg = (
            "[+] SIKERES BIZTONSÁGI MENTÉS: Nyers kaptár átmásolva ide:\n"
            + f"    -> {dst}"
        )
        print(msg)
    except OSError as err:
        print(f"[!] Hiba a registry másolásakor: {err}")


def _print_section(
    title: str,
    items: list[str] | None,
    limit: int | None = None,
    prefix: str = "  -> ",
) -> None:
    """
        HU: Segédfüggvény elemek formázott kiírásához
        EN: Formatted printer helper.
    """
    if not items:
        return
    print(f"\n{title}:")
    display_items = items[:limit] if limit else items
    for item in display_items:
        print(f"{prefix}{item}")


def _print_vendor_matches(scan_res: ScanResults) -> None:
    """
        HU: Kiírja a szoftvergyártók bejegyzéseit
        EN: Prints vendor entries.
    """
    vm = scan_res.get("vendor_matches")
    if not vm:
        return
    print("\nTelepített szoftverek / Installed Professional Software Entries:")
    for vname, vitems in vm.items():
        print(f"  * {vname}:")
        for item in vitems:
            print(f"      - {item}")


def _print_custom_matches(
    scan_res: ScanResults, custom_search: str | None
) -> None:
    """
        HU: Kiírja a keresési találatokat
        EN: Prints custom search matches.
    """
    if not custom_search:
        return
    print(
        "\nEgyedi keresési találatok / Custom matches in hive "
        + f"('{custom_search}'):"
    )
    custom_matches = scan_res.get("custom_matches")
    if custom_matches:
        for m in custom_matches:
            print(f"  [+] {m}")
    else:
        print("  (Nincs közvetlen szöveges találat / No direct text matches).")


def print_results(
    scan_res: ScanResults, extras: ExtraFiles, custom_search: str | None
) -> None:
    """
        HU: Kiírja a strukturált eredményeket
        EN: Prints structured results.
    """
    header_line = "=" * 80
    print("\n" + header_line)
    print("   OFFLINE WINDOWS ÉS SZOFTVER LICENC TALÁLATOK / LICENSE FINDINGS")
    print(header_line)

    _print_section(
        "Telepített Windows termékkulcs(ok) / Windows Product Key(s)",
        scan_res.get("windows_keys"),
    )
    _print_section(
        "Microsoft Office termékkulcs(ok) / Office Product Key(s)",
        scan_res.get("office_keys"),
    )
    _print_vendor_matches(scan_res)
    _print_section(
        "Nero Burning ROM sorozatszám(ok) / Serial Number(s)",
        scan_res.get("nero_keys"),
        limit=5,
    )
    _print_section(
        "ACDSee licenckulcs(ok) / License Key(s)",
        scan_res.get("acdsee_keys"),
        limit=5,
    )
    _print_section(
        "Embarcadero / CodeGear / Borland .slip licencfájl(ok) / Slip File(s)",
        extras.get("embarcadero_slip"),
    )
    _print_section(
        "JetBrains licencfájl(ok) / License File(s)",
        extras.get("jetbrains_keys"),
    )
    _print_section(
        "Észlelt API kulcsok / Detected Developer API Keys & Tokens",
        extras.get("detected_api_keys"),
    )
    _print_section(
        "Fejlesztői hitelesítő állományok / Credentials (SSH / AWS / Git)",
        extras.get("dev_credentials"),
        limit=8,
    )
    _print_section(
        "Total Commander kulcsfájl(ok) / Key File(s)", extras.get("totalcmd")
    )
    _print_section("WinRAR kulcsfájl(ok) / Key File(s)", extras.get("winrar"))
    _print_section(
        "Blumentals WeBuilder / Program Fájlok / Program Files",
        extras.get("blumentals"),
        limit=5,
    )
    _print_section(
        "Mentett Wi-Fi hálózatok a gépről / Saved Machine Wi-Fi Networks",
        extras.get("wifi_profiles"),
    )
    _print_custom_matches(scan_res, custom_search)

    print("\n" + header_line + "\n")


def main() -> None:
    """
        HU: Fő belépési pont
        EN: Main entry point.
    """
    target_dir, custom_search, backup_to = parse_arguments()
    software_hive, windows_root = locate_windows_hive(target_dir)

    if not software_hive or not windows_root:
        print(
            "[i] Nem található offline Windows 'SOFTWARE' hive / "
            + "No offline Windows 'SOFTWARE' hive found."
        )
        return

    print(
        f"[+] Megtalált Windows SOFTWARE kaptár / Found hive: {software_hive}"
    )

    if backup_to:
        backup_hive(software_hive, backup_to)

    scan_res = scan_raw_software_hive(
        software_hive, custom_query=custom_search
    )
    extras = find_extra_license_files(windows_root)
    print_results(scan_res, extras, custom_search)


if __name__ == "__main__":
    main()
