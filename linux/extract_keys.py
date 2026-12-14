#!/usr/bin/env python3

"""
BM_SmallLM :: SysAdmin Rescue + offline AI Assistant – offline windows registry és szoftverlicenc-kinyerő eszköz.
(Offline Windows registry and software license extraction tool).

HU: Teljesen offline, kizárólag a Python standard könyvtárát használja.
EN: Completely offline, uses only the Python standard library.
"""

from __future__ import annotations

import glob
import importlib
import os
import re
import shutil
import struct
import sys
from typing import TypedDict, cast

if __package__:
    kp = importlib.import_module(".key_patterns", __package__)
else:
    import key_patterns as kp  # type: ignore[import-not-found,no-redef]


class ScanResults(TypedDict, total=False):
    """A bináris SOFTWARE kaptár vizsgálatának típusos eredménye."""

    windows_keys: list[str]
    office_keys: list[str]
    nero_keys: list[str]
    acdsee_keys: list[str]
    game_keys: list[str]
    software_registry_keys: list[str]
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
    system_tools_keys: list[str]
    remote_vpn_configs: list[str]
    preformat_backup_alerts: list[str]
    system_info: list[str]
    user_registry_findings: list[str]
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
    for vendor, patterns in kp.KNOWN_VENDORS.items():
        found = _scan_patterns_for_vendor(patterns, data)
        if found:
            vendor_matches[vendor] = found[:5]
    return vendor_matches


_HBIN_OFFSET = 0x1000
_INVALID_OFF = 0xFFFFFFFF


class RegHive:
    """Csak olvasható, külső függőség nélküli Windows regf hive-bejáró."""

    def __init__(self, data: bytes) -> None:
        self.data = data
        self.root_off: int | None = None
        if len(data) >= _HBIN_OFFSET + 32 and data[:4] == b"regf":
            root = struct.unpack_from("<I", data, 0x24)[0]
            if root != _INVALID_OFF:
                self.root_off = root

    def _read_cell(self, rel_off: int) -> bytes | None:
        if rel_off in (0, _INVALID_OFF):
            return None
        pos = _HBIN_OFFSET + rel_off
        if pos < _HBIN_OFFSET or pos + 4 > len(self.data):
            return None
        raw_sz = struct.unpack_from("<i", self.data, pos)[0]
        size = abs(raw_sz)
        if size < 8 or pos + size > len(self.data):
            return None
        return self.data[pos + 4 : pos + size]

    @staticmethod
    def _decode_name(raw: bytes, is_ascii: bool) -> str:
        if is_ascii:
            return raw.decode("latin-1", errors="ignore").rstrip("\x00")
        return raw.decode("utf-16-le", errors="ignore").rstrip("\x00")

    def _nk_name(self, nk: bytes) -> str:
        if len(nk) < 0x4C or nk[:2] != b"nk":
            return ""
        flags = struct.unpack_from("<H", nk, 0x02)[0]
        nlen = struct.unpack_from("<H", nk, 0x48)[0]
        raw = nk[0x4C : 0x4C + nlen]
        return self._decode_name(raw, bool(flags & 0x0020))

    @staticmethod
    def _read_u32_entries(
        cell: bytes, count: int, stride: int
    ) -> list[int]:
        out: list[int] = []
        for i in range(count):
            off = 4 + i * stride
            if off + 4 > len(cell):
                break
            out.append(struct.unpack_from("<I", cell, off)[0])
        return out

    def _iter_subkey_offs(
        self, list_off: int, depth: int = 0
    ) -> list[int]:
        if depth > 6:
            return []
        cell = self._read_cell(list_off)
        if not cell or len(cell) < 4:
            return []
        sig = cell[:2]
        count = struct.unpack_from("<H", cell, 0x02)[0]
        if sig in (b"lf", b"lh"):
            return self._read_u32_entries(cell, count, 8)
        if sig == b"li":
            return self._read_u32_entries(cell, count, 4)
        if sig == b"ri":
            out: list[int] = []
            for sub_off in self._read_u32_entries(cell, count, 4):
                out.extend(self._iter_subkey_offs(sub_off, depth + 1))
            return out
        return []

    def get_subkeys(self, nk_off: int) -> list[tuple[str, int]]:
        """Visszaadja egy kulcs alkulcsait (név, cell_offset) párokként."""
        nk = self._read_cell(nk_off)
        if not nk or len(nk) < 0x4C or nk[:2] != b"nk":
            return []
        sub_cnt = struct.unpack_from("<I", nk, 0x14)[0]
        sub_off = struct.unpack_from("<I", nk, 0x1C)[0]
        if sub_cnt == 0 or sub_off == _INVALID_OFF:
            return []
        res: list[tuple[str, int]] = []
        for child_off in self._iter_subkey_offs(sub_off):
            child = self._read_cell(child_off)
            if child and child[:2] == b"nk":
                res.append((self._nk_name(child), child_off))
        return res

    def _decode_vk_value(
        self, vk: bytes
    ) -> tuple[str, int, bytes] | None:
        if len(vk) < 0x14 or vk[:2] != b"vk":
            return None
        nlen = struct.unpack_from("<H", vk, 0x02)[0]
        raw_len = struct.unpack_from("<I", vk, 0x04)[0]
        data_off = struct.unpack_from("<I", vk, 0x08)[0]
        val_type = struct.unpack_from("<I", vk, 0x0C)[0]
        flags = struct.unpack_from("<H", vk, 0x10)[0]
        name_raw = vk[0x14 : 0x14 + nlen]
        name = (
            "(Default)"
            if nlen == 0
            else self._decode_name(name_raw, bool(flags & 0x0001))
        )
        is_inline = (raw_len & 0x80000000) != 0
        dlen = raw_len & 0x7FFFFFFF
        raw_data = b""
        if dlen > 0:
            if is_inline and dlen <= 4:
                raw_data = vk[0x08 : 0x08 + dlen]
            else:
                dcell = self._read_cell(data_off)
                if dcell and not (dcell[:2] == b"db" and dlen > len(dcell)):
                    raw_data = dcell[:dlen]
        return name, val_type, raw_data

    def get_values(self, nk_off: int) -> dict[str, tuple[int, bytes]]:
        """Visszaadja a kulcs értékeit {név: (típus, nyers_bájtok)} alakban."""
        nk = self._read_cell(nk_off)
        if not nk or len(nk) < 0x4C or nk[:2] != b"nk":
            return {}
        val_cnt = struct.unpack_from("<I", nk, 0x24)[0]
        vals_off = struct.unpack_from("<I", nk, 0x28)[0]
        if val_cnt == 0 or vals_off == _INVALID_OFF:
            return {}
        vlist = self._read_cell(vals_off)
        if not vlist:
            return {}
        out: dict[str, tuple[int, bytes]] = {}
        for i in range(val_cnt):
            off = i * 4
            if off + 4 > len(vlist):
                break
            vk_off = struct.unpack_from("<I", vlist, off)[0]
            vk = self._read_cell(vk_off)
            if not vk:
                continue
            parsed = self._decode_vk_value(vk)
            if parsed:
                name, vtype, raw = parsed
                out[name] = (vtype, raw)
        return out

    @staticmethod
    def format_value(val_type: int, raw: bytes) -> str:
        """Szöveggé alakít egy regf értéket (REG_SZ, DWORD, BINARY)."""
        if not raw:
            return ""
        if val_type in (1, 2):
            text = raw.decode("utf-16-le", errors="ignore").split("\x00", 1)[0]
            return text.strip()
        if val_type == 7:
            parts = raw.decode("utf-16-le", errors="ignore").split("\x00")
            return ", ".join(p.strip() for p in parts if p.strip())
        if val_type == 4 and len(raw) >= 4:
            num = struct.unpack_from("<I", raw, 0)[0]
            return f"{num} (0x{num:08X})"
        if val_type == 3:
            if len(raw) <= 32:
                return raw.hex().upper()
            return raw[:24].hex().upper() + "..."
        return raw.decode("latin-1", errors="ignore").strip("\x00 ").strip()

    def _match_subkeys_for_node(
        self, prefix: str, off: int, seg_l: str, remaining: int
    ) -> list[tuple[str, int]]:
        matched: list[tuple[str, int]] = []
        for cname, coff in self.get_subkeys(off):
            if seg_l not in ("*", cname.lower()):
                continue
            full = f"{prefix}\\{cname}" if prefix else cname
            matched.append((full, coff))
            if len(matched) >= remaining:
                break
        return matched

    def find_paths(
        self, segments: list[str], start_off: int | None = None
    ) -> list[tuple[str, int]]:
        """Wildcard-os (*) útvonalkeresés a hive-fában (kis/nagybetű független)."""
        if self.root_off is None:
            return []
        cur = [("", self.root_off if start_off is None else start_off)]
        for seg in segments:
            nxt: list[tuple[str, int]] = []
            seg_l = seg.lower()
            for prefix, off in cur:
                rem = 120 - len(nxt)
                if rem <= 0:
                    break
                nxt.extend(
                    self._match_subkeys_for_node(prefix, off, seg_l, rem)
                )
            cur = nxt
            if not cur:
                break
        return cur


def _format_node_values(
    hive: RegHive, nk_off: int, want_lower: set[str]
) -> list[str]:
    """Kiválasztja és szöveggé alakítja egy kulcs releváns értékeit."""
    picked: list[str] = []
    for vname, (vtype, raw) in hive.get_values(nk_off).items():
        if want_lower and vname.lower() not in want_lower:
            continue
        txt = hive.format_value(vtype, raw)
        if txt and len(txt) <= 120:
            picked.append(f"{vname}={txt}")
    return picked


def _query_software_paths(
    hive: RegHive,
    paths: list[list[str]],
    want_names: set[str],
    prefix_label: str = "",
) -> list[str]:
    """Lekérdez több útvonalat (WOW6432Node-ot is!) strukturáltan."""
    results: list[str] = []
    expanded = [
        cand for p in paths for cand in (p, ["WOW6432Node", *p])
    ]
    want_lower = {w.lower() for w in want_names}
    tag = f"{prefix_label}: " if prefix_label else ""

    for path_segs in expanded:
        for full_path, nk_off in hive.find_paths(path_segs):
            picked = _format_node_values(hive, nk_off, want_lower)
            if not picked:
                continue
            entry = f"{tag}{full_path} -> " + ", ".join(picked[:5])
            if entry not in results:
                results.append(entry)
    return results


def _decode_digital_ids_from_node(hive: RegHive, nk_off: int) -> list[str]:
    """Kiolvas és dekódol minden DigitalProductId értéket egy kulcsból."""
    keys: list[str] = []
    for vname, (_vt, raw) in hive.get_values(nk_off).items():
        if "digitalproductid" not in vname.lower() or len(raw) < 67:
            continue
        k = decode_digital_product_id(raw)
        if k and k not in keys:
            keys.append(k)
    return keys


def _collect_digital_ids(
    hive: RegHive, paths: list[list[str]]
) -> list[str]:
    """Összegyűjti a DigitalProductId kulcsokat a megadott útvonalakról."""
    keys: list[str] = []
    for p in paths:
        for _fp, off in hive.find_paths(p):
            for k in _decode_digital_ids_from_node(hive, off):
                if k not in keys:
                    keys.append(k)
    return keys


def _extract_structured_software(hive: RegHive) -> dict[str, list[str]]:
    """Strukturált Windows/Office, játék és alkalmazáskulcsok kiolvasása."""
    win_keys = _collect_digital_ids(hive, kp.WIN_KEY_PATHS)
    office_keys = _collect_digital_ids(hive, kp.OFFICE_KEY_PATHS)
    game_keys = _query_software_paths(hive, kp.GAME_PATHS, kp.GAME_VALS)
    app_keys = _query_software_paths(hive, kp.APP_PATHS, kp.APP_VALS)

    return {
        "win_keys": win_keys,
        "office_keys": office_keys,
        "game_keys": game_keys[:25],
        "software_registry_keys": app_keys[:25],
    }


def _mask_secret(val: str) -> str:
    """Maszkol egy API kulcsot biztonságos megjelenítéshez."""
    if len(val) > 14:
        return val[:8] + "..." + val[-4:]
    return val[:4] + "..."


def _match_api_label(val: str) -> str | None:
    """Visszaadja az illeszkedő API kulcs típusát, vagy None-t."""
    for pat, label in kp.API_PATTERNS:
        if re.search(pat, val):
            return label
    return None


def _scan_env_node(
    hive: RegHive, env_off: int, source_tag: str
) -> list[str]:
    """Kiolvas minden maszkolt API kulcsot egyetlen Environment csomópontból."""
    hits: list[str] = []
    for vname, (vtype, raw) in hive.get_values(env_off).items():
        val = hive.format_value(vtype, raw)
        if not val:
            continue
        label = _match_api_label(val)
        if label:
            hits.append(
                f"{label} ({source_tag}\\{vname} -> {_mask_secret(val)})"
            )
    return hits


def _scan_env_paths(
    hive: RegHive, env_paths: list[list[str]], source_tag: str
) -> list[str]:
    """Kinyeri a maszkolt API kulcsokat a megadott Environment ágakból."""
    hits = [
        entry
        for path in env_paths
        for _fp, env_off in hive.find_paths(path)
        for entry in _scan_env_node(hive, env_off, source_tag)
    ]
    return list(dict.fromkeys(hits))


def _scan_ntuser_env(hive: RegHive, user_name: str) -> list[str]:
    """Kinyeri a maszkolt API kulcsokat az NTUSER.DAT Environment ágból."""
    return _scan_env_paths(
        hive, [["Environment"]], f"NTUSER[{user_name}]\\Environment"
    )


def _scan_single_ntuser(nt_path: str) -> tuple[list[str], list[str]]:
    """Feldolgoz egyetlen NTUSER.DAT fájlt."""
    try:
        with open(nt_path, "rb") as f:
            hive = RegHive(f.read())
    except OSError:
        return [], []
    if hive.root_off is None:
        return [], []
    user_name = os.path.basename(os.path.dirname(nt_path))
    hits = _query_software_paths(
        hive,
        kp.NTUSER_PATHS,
        kp.NTUSER_VALS,
        prefix_label=f"User[{user_name}]",
    )
    apis = _scan_ntuser_env(hive, user_name)
    return hits, apis


def _scan_ntuser_hives(win_root: str) -> tuple[list[str], list[str]]:
    """Átnézi a Users\\*\\NTUSER.DAT kaptárakat (IDM, PuTTY, WinSCP, EA, ENV)."""
    findings: list[str] = []
    api_hits: list[str] = []
    ntuser_files = _find_matching_files(
        [os.path.join(win_root, "Users", "*", "NTUSER.DAT")],
        must_be_file=True,
    )
    for nt_path in ntuser_files:
        hits, apis = _scan_single_ntuser(nt_path)
        for h in hits:
            if h not in findings:
                findings.append(h)
        for a in apis:
            if a not in api_hits:
                api_hits.append(a)
    return findings[:25], api_hits


def _scan_system_hive(win_root: str) -> tuple[list[str], list[str]]:
    """Kiolvas Windows gépnevet és rendszer Environment API kulcsokat a SYSTEM hive-ból."""
    sys_files = _find_matching_files(
        [
            os.path.join(win_root, "Windows", "System32", "config", "SYSTEM"),
            os.path.join(win_root, "windows", "system32", "config", "system"),
        ],
        must_be_file=True,
    )
    if not sys_files:
        return [], []
    try:
        with open(sys_files[0], "rb") as f:
            hive = RegHive(f.read())
    except OSError:
        return [], []
    if hive.root_off is None:
        return [], []
    host_info = _query_software_paths(
        hive, kp.SYSTEM_HOST_PATHS, kp.SYSTEM_HOST_VALS, prefix_label="SYSTEM"
    )
    sys_apis = _scan_env_paths(hive, kp.SYSTEM_ENV_PATHS, "SYSTEM\\Env")
    return host_info[:6], sys_apis


def scan_raw_software_hive(
    hive_path: str, custom_query: str | None = None
) -> ScanResults:
    """Átpásztázza a bináris SOFTWARE kaptárat kulcsok után."""
    empty_res: ScanResults = {
        "windows_keys": [],
        "office_keys": [],
        "nero_keys": [],
        "acdsee_keys": [],
        "game_keys": [],
        "software_registry_keys": [],
        "vendor_matches": {},
        "custom_matches": [],
    }
    if not os.path.isfile(hive_path):
        return empty_res

    try:
        with open(hive_path, "rb") as f:
            data = f.read()
    except OSError as err:
        empty_res["error"] = str(err)
        return empty_res

    raw_win, raw_off = _extract_digital_keys(data)
    struct_res = _extract_structured_software(RegHive(data))

    win_keys = list(dict.fromkeys(struct_res["win_keys"] + raw_win))
    off_keys = list(dict.fromkeys(struct_res["office_keys"] + raw_off))
    custom_res = (
        search_text_in_hive(data, custom_query) if custom_query else []
    )

    return {
        "windows_keys": win_keys,
        "office_keys": off_keys,
        "nero_keys": _extract_nero_keys(data),
        "acdsee_keys": _extract_acdsee_keys(data),
        "game_keys": struct_res["game_keys"],
        "software_registry_keys": struct_res["software_registry_keys"],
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
            entry = f"{label} ({base} -> {_mask_secret(m.group(1))})"
            if entry not in detected:
                detected.append(entry)
    return detected


def _extract_api_keys_from_files(cred_files: list[str]) -> list[str]:
    """Kinyeri az API kulcsokat az összes hitelesítő fájlból."""
    all_detected: list[str] = []
    for cred_file in cred_files:
        for entry in _scan_file_for_api_keys(cred_file, kp.API_PATTERNS):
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


def _extract_anydesk_id_from_file(conf_path: str) -> str | None:
    """Kiolvas egy AnyDesk azonosítót egy konfigurációs fájlból."""
    try:
        with open(conf_path, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                if line.startswith("ad.anynet.id="):
                    ad_id = line.split("=", 1)[1].strip()
                    if ad_id:
                        return f"AnyDesk ID: {ad_id} ({conf_path})"
    except OSError:
        return None
    return None


def _read_anydesk_ids(win_root: str) -> list[str]:
    """Megkeresi az AnyDesk konfigurációs fájlokban tárolt azonosítókat."""
    confs = _find_matching_files(
        [
            os.path.join(win_root, "ProgramData", "AnyDesk", "service.conf"),
            os.path.join(win_root, "ProgramData", "AnyDesk", "system.conf"),
        ],
        must_be_file=True,
    )
    hits: list[str] = []
    for ad_conf in confs:
        hit = _extract_anydesk_id_from_file(ad_conf)
        if hit:
            hits.append(hit)
    return hits


def _read_steam_accounts(win_root: str) -> list[str]:
    """Kiolvas Steam fiókneveket a loginusers.vdf fájlból."""
    vdfs = _find_matching_files(
        [
            os.path.join(
                win_root, "Program Files*", "Steam", "config", "loginusers.vdf"
            )
        ],
        must_be_file=True,
    )
    hits: list[str] = []
    for vdf in vdfs:
        try:
            with open(vdf, "r", encoding="utf-8", errors="ignore") as f:
                txt = f.read()
        except OSError:
            continue
        accts = re.findall(r'"AccountName"\s+"([^"]+)"', txt)
        if accts:
            hits.append(
                "Steam fiók(ok) / Account(s): " + ", ".join(accts[:6])
            )
    return hits


def _read_anydesk_and_steam(win_root: str) -> list[str]:
    """Kiolvas AnyDesk azonosítót és Steam fiókneveket konfigurációs fájlokból."""
    return _read_anydesk_ids(win_root) + _read_steam_accounts(win_root)


def find_extra_license_files(win_root: str) -> ExtraFiles:
    """Megkeresi a merevlemezen lévő önálló kulcsfájlokat és hitelesítőket."""
    pats = kp.build_extra_file_patterns(win_root)
    creds = _find_matching_files(pats["creds"], must_be_file=True)
    clean_creds = [f for f in creds if not f.endswith(".pub")]
    sys_tools = _find_matching_files(
        pats["sys_tools"], must_be_file=True
    ) + _read_anydesk_and_steam(win_root)
    ntuser_findings, ntuser_apis = _scan_ntuser_hives(win_root)
    system_info, system_apis = _scan_system_hive(win_root)
    all_apis = list(
        dict.fromkeys(
            _extract_api_keys_from_files(clean_creds)
            + ntuser_apis
            + system_apis
        )
    )

    return {
        "totalcmd": _find_matching_files(pats["totalcmd"], must_be_file=True),
        "winrar": _find_matching_files(pats["winrar"], must_be_file=True),
        "blumentals": _find_matching_files(
            pats["blumentals"], must_be_file=False
        ),
        "embarcadero_slip": _find_matching_files(
            pats["slip"], must_be_file=True
        ),
        "jetbrains_keys": _find_matching_files(
            pats["jetbrains"], must_be_file=True
        ),
        "system_tools_keys": sys_tools,
        "remote_vpn_configs": _find_matching_files(
            pats["remote_vpn"], must_be_file=True
        ),
        "preformat_backup_alerts": _find_matching_files(
            pats["preformat"], must_be_file=False
        ),
        "system_info": system_info,
        "user_registry_findings": ntuser_findings,
        "dev_credentials": clean_creds,
        "detected_api_keys": all_apis,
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
    skip_dirs = {
        "winsxs",
        "windows.old",
        "$recycle.bin",
        "system volume information",
        "users",
        "programdata",
        "program files",
        "program files (x86)",
        "recovery",
        "boot",
        "perflogs",
    }
    base_depth = os.path.abspath(target_dir).rstrip(os.sep).count(os.sep)
    for root, dirs, files in os.walk(target_dir):
        cur_depth = os.path.abspath(root).rstrip(os.sep).count(os.sep)
        if cur_depth - base_depth >= 4:
            dirs[:] = []
        else:
            dirs[:] = [d for d in dirs if d.lower() not in skip_dirs]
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
    _print_section(
        "Játék kulcsok (EA Games / NFS, Ubisoft, Activision, Steam) / Game Keys",
        scan_res.get("game_keys"),
    )
    _print_section(
        "Szoftver registry kulcsok (Adobe, VMware, IDM, TeamViewer, stb.)",
        scan_res.get("software_registry_keys"),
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
        "Segédprogramok és licencfájlok (HDSentinel, AIDA64, AnyDesk, VMware, Steam)",
        extras.get("system_tools_keys"),
    )
    _print_section(
        "Windows Gépnév és hálózat (SYSTEM hive) / Machine Hostname",
        extras.get("system_info"),
    )
    _print_section(
        "Felhasználói Registry találatok (NTUSER.DAT: IDM, EA, WinSCP, PuTTY)",
        extras.get("user_registry_findings"),
        limit=15,
    )
    _print_section(
        "Távoli elérés és VPN konfigurációk (FileZilla, WinSCP, OpenVPN, WireGuard)",
        extras.get("remote_vpn_configs"),
        limit=12,
    )
    _print_section(
        "[!] Formázás előtt mentendő profilok (KeePass .kdbx, Thunderbird, Outlook .pst)",
        extras.get("preformat_backup_alerts"),
        limit=12,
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
