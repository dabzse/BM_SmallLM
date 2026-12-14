"""Zero-dependency unit tests for linux/extract_keys.py and linux/key_patterns.py."""

from __future__ import annotations

import os
import shutil
import struct
import tempfile
import unittest

from linux.extract_keys import (
    find_extra_license_files,
    locate_windows_hive,
    scan_raw_software_hive,
)


class _HiveBuilder:
    """Minimal synthetic Windows regf hive builder for offline tests."""

    def __init__(self) -> None:
        self.buf = bytearray(b"hbin" + b"\x00" * 28)

    def add_cell(self, payload: bytes) -> int:
        total = (4 + len(payload) + 7) & ~7
        rel = len(self.buf)
        pad = b"\x00" * (total - 4 - len(payload))
        self.buf += struct.pack("<i", -total) + payload + pad
        return rel

    def add_vk(self, name: str, val_type: int, raw: bytes) -> int:
        nb = name.encode("latin-1") if name else b""
        if len(raw) <= 4:
            raw_len = 0x80000000 | len(raw)
            doff = struct.unpack_from("<I", raw.ljust(4, b"\x00"), 0)[0]
        else:
            raw_len = len(raw)
            doff = self.add_cell(raw)
        vk = bytearray(0x14)
        vk[0:2] = b"vk"
        struct.pack_into(
            "<HIIIH", vk, 2, len(nb), raw_len, doff, val_type, 1 if nb else 0
        )
        return self.add_cell(bytes(vk) + nb)

    def add_nk(
        self,
        name: str,
        subkeys: list[int] | None = None,
        values: list[int] | None = None,
    ) -> int:
        subkeys = subkeys or []
        values = values or []
        sub_off = 0xFFFFFFFF
        if subkeys:
            lf = bytearray(4 + 8 * len(subkeys))
            lf[0:2] = b"lf"
            struct.pack_into("<H", lf, 2, len(subkeys))
            for i, coff in enumerate(subkeys):
                struct.pack_into("<II", lf, 4 + i * 8, coff, 0)
            sub_off = self.add_cell(bytes(lf))
        vals_off = 0xFFFFFFFF
        if values:
            vals_off = self.add_cell(
                b"".join(struct.pack("<I", v) for v in values)
            )
        nb = name.encode("latin-1")
        nk = bytearray(0x4C)
        nk[0:2] = b"nk"
        struct.pack_into("<H", nk, 0x02, 0x0020)
        struct.pack_into("<I", nk, 0x14, len(subkeys))
        struct.pack_into("<I", nk, 0x1C, sub_off)
        struct.pack_into("<I", nk, 0x24, len(values))
        struct.pack_into("<I", nk, 0x28, vals_off)
        struct.pack_into("<H", nk, 0x48, len(nb))
        return self.add_cell(bytes(nk) + nb)

    def build(self, root_off: int) -> bytes:
        hdr = bytearray(0x1000)
        hdr[0:4] = b"regf"
        struct.pack_into("<I", hdr, 0x24, root_off)
        return bytes(hdr) + bytes(self.buf)


class TestExtractKeys(unittest.TestCase):
    """Tests for hive discovery, regf traversal, and file extraction."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="bm_smalllm_test_")

    def tearDown(self) -> None:
        shutil.rmtree(self.tmp, ignore_errors=True)

    def test_locate_windows_hive_prunes_windows_old(self) -> None:
        old_cfg = os.path.join(
            self.tmp, "Windows.old", "Windows", "System32", "config"
        )
        os.makedirs(old_cfg)
        with open(os.path.join(old_cfg, "SOFTWARE"), "wb") as f:
            f.write(b"regf")
        self.assertEqual(locate_windows_hive(self.tmp), (None, None))

        real_cfg = os.path.join(
            self.tmp, "win", "Windows", "System32", "config"
        )
        os.makedirs(real_cfg)
        sw_path = os.path.join(real_cfg, "SOFTWARE")
        with open(sw_path, "wb") as f:
            f.write(b"regf")
        self.assertEqual(
            locate_windows_hive(self.tmp),
            (sw_path, os.path.join(self.tmp, "win")),
        )

    def test_software_ntuser_system_and_extra_files(self) -> None:
        cfg_dir = os.path.join(self.tmp, "Windows", "System32", "config")
        os.makedirs(cfg_dir)
        os.makedirs(
            os.path.join(self.tmp, "Program Files (x86)", "Steam", "config")
        )
        os.makedirs(os.path.join(self.tmp, "ProgramData", "AnyDesk"))
        os.makedirs(os.path.join(self.tmp, "Users", "Bob", "Documents"))

        hb = _HiveBuilder()
        vk_nfs = hb.add_vk(
            "", 1, "ABCD-EFGH-1234-5678-9012\x00".encode("utf-16-le")
        )
        nk_ergc = hb.add_nk("ergc", values=[vk_nfs])
        nk_ea = hb.add_nk(
            "Electronic Arts",
            subkeys=[
                hb.add_nk(
                    "EA Games",
                    subkeys=[
                        hb.add_nk("Need for Speed", subkeys=[nk_ergc])
                    ],
                )
            ],
        )
        vk_tv = hb.add_vk("ClientID", 4, struct.pack("<I", 987654321))
        nk_wow = hb.add_nk("WOW6432Node", subkeys=[nk_ea])
        nk_tv = hb.add_nk("TeamViewer", values=[vk_tv])
        sw_root = hb.add_nk("ROOT", subkeys=[nk_wow, nk_tv])
        sw_path = os.path.join(cfg_dir, "SOFTWARE")
        with open(sw_path, "wb") as f:
            f.write(hb.build(sw_root))

        sb = _HiveBuilder()
        vk_cn = sb.add_vk(
            "ComputerName", 1, "RESCUE-WS01\x00".encode("utf-16-le")
        )
        vk_gh = sb.add_vk(
            "GITHUB_TOKEN",
            1,
            "ghp_1234567890abcdefghijklmnopqrstuvwxyz\x00".encode("utf-16-le"),
        )
        nk_cn = sb.add_nk(
            "ComputerName", subkeys=[sb.add_nk("ComputerName", values=[vk_cn])]
        )
        nk_sm = sb.add_nk(
            "Session Manager", subkeys=[sb.add_nk("Environment", values=[vk_gh])]
        )
        nk_cs1 = sb.add_nk(
            "ControlSet001", subkeys=[sb.add_nk("Control", subkeys=[nk_cn, nk_sm])]
        )
        with open(os.path.join(cfg_dir, "SYSTEM"), "wb") as f:
            f.write(sb.build(sb.add_nk("SYS_ROOT", subkeys=[nk_cs1])))

        nb = _HiveBuilder()
        vk_idm = nb.add_vk(
            "Serial", 1, "IDM11-22222-33333-44444\x00".encode("utf-16-le")
        )
        nk_dm = nb.add_nk("DownloadManager", values=[vk_idm])
        nroot = nb.add_nk(
            "NTUSER_ROOT", subkeys=[nb.add_nk("Software", subkeys=[nk_dm])]
        )
        with open(os.path.join(self.tmp, "Users", "Bob", "NTUSER.DAT"), "wb") as f:
            f.write(nb.build(nroot))

        with open(
            os.path.join(self.tmp, "ProgramData", "AnyDesk", "service.conf"), "w"
        ) as f:
            f.write("ad.anynet.id=123456789\n")
        with open(
            os.path.join(
                self.tmp,
                "Program Files (x86)",
                "Steam",
                "config",
                "loginusers.vdf",
            ),
            "w",
        ) as f:
            f.write('"AccountName" "gamer_bob"\n')
        with open(
            os.path.join(self.tmp, "Users", "Bob", "Documents", "vault.kdbx"),
            "wb",
        ) as f:
            f.write(b"kdbx")

        scan = scan_raw_software_hive(sw_path)
        self.assertTrue(
            any("ABCD-EFGH-1234-5678-9012" in k for k in scan["game_keys"])
        )
        self.assertTrue(
            any("987654321" in k for k in scan["software_registry_keys"])
        )

        extras = find_extra_license_files(self.tmp)
        self.assertTrue(
            any("RESCUE-WS01" in s for s in extras["system_info"])
        )
        self.assertTrue(
            any("GitHub Token" in a for a in extras["detected_api_keys"])
        )
        self.assertTrue(
            any("IDM11-22222-33333-44444" in u for u in extras["user_registry_findings"])
        )
        self.assertTrue(
            any("123456789" in s for s in extras["system_tools_keys"])
        )
        self.assertTrue(
            any("gamer_bob" in s for s in extras["system_tools_keys"])
        )
        self.assertTrue(
            any("vault.kdbx" in p for p in extras["preformat_backup_alerts"])
        )


if __name__ == "__main__":
    unittest.main()
