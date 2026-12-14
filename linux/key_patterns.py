"""
BM_SmallLM :: SysAdmin Rescue + offline AI Assistant – licenc- és útvonalkonstansok.
(Shared registry paths, vendor patterns, and file glob constants for extract_keys.py).
"""

from __future__ import annotations

import os

# Ismétlődő registry és fájlrendszer szegmensek / Repeated path segments
KEY_MS = "Microsoft"
KEY_OFFICE = "Office"
KEY_WIN_NT = "Windows NT"
KEY_CUR_VER = "CurrentVersion"
KEY_CS01 = "ControlSet001"
KEY_CS02 = "ControlSet002"
KEY_CTRL = "Control"
KEY_COMP_NAME = "ComputerName"
KEY_ENV = "Environment"
KEY_REG = "Registration"
KEY_WOW64 = "WOW6432Node"
KEY_SW = "Software"
KEY_EA = "Electronic Arts"
KEY_EA_GAMES = "EA Games"
KEY_ERGC = "ergc"
KEY_LIC = "License"
KEY_SERIAL = "serial"
KEY_STEAM = "Steam"
KEY_ADOBE = "Adobe"
KEY_VMWARE_INC = "VMware, Inc."

DIR_USERS = "Users"
DIR_PROGDATA = "ProgramData"
DIR_PROGFILES = "Program Files*"
DIR_APPDATA = "AppData"
DIR_ROAMING = "Roaming"
DIR_CONFIG = "config"
DIR_DOCS = "Documents"
DIR_EMBARCADERO = "Embarcadero"
DIR_CODEGEAR = "CodeGear"
DIR_JETBRAINS = "JetBrains"
DIR_WINRAR = "WinRAR"
DIR_ANYDESK = "AnyDesk"
DIR_OPENVPN = "OpenVPN"
DIR_FILEZILLA = "FileZilla"
DIR_OUTLOOK = "Outlook"

EXT_SLIP = "*.slip"
EXT_KEY = "*.key"
EXT_KDBX = "*.kdbx"
EXT_OVPN = "*.ovpn"
EXT_PST = "*.pst"

API_PATTERNS: list[tuple[str, str]] = [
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

WIN_KEY_PATHS: list[list[str]] = [
    [KEY_MS, KEY_WIN_NT, KEY_CUR_VER],
    [KEY_MS, KEY_WIN_NT, KEY_CUR_VER, "DefaultProductKey"],
]

OFFICE_KEY_PATHS: list[list[str]] = [
    [KEY_MS, KEY_OFFICE, "*", KEY_REG, "*"],
    [KEY_WOW64, KEY_MS, KEY_OFFICE, "*", KEY_REG, "*"],
]

GAME_PATHS: list[list[str]] = [
    [KEY_EA, KEY_EA_GAMES, "*", KEY_ERGC],
    [KEY_EA, "*", KEY_ERGC],
    ["EA GAMES", "*", KEY_ERGC],
    [KEY_EA, KEY_EA_GAMES, "*"],
    ["Ubisoft", "*", "*"],
    ["Ubisoft", "*"],
    ["Activision", "*"],
    ["LucasArts", "*", "*"],
    ["Bethesda Softworks", "*"],
    ["Rockstar Games", "*"],
    ["Bohemia Interactive", "*"],
    ["Bohemia Interactive Studio", "*"],
    ["Valve", KEY_STEAM],
]

GAME_VALS: set[str] = {
    "(default)",
    "cdkey",
    "codkey",
    KEY_SERIAL,
    "productkey",
    "key",
    "registration",
    "autologinuser",
    "steampath",
    "lastgamenameused",
}

APP_PATHS: list[list[str]] = [
    [KEY_ADOBE, "Photoshop", "*", KEY_REG],
    [KEY_ADOBE, "*", "*", KEY_REG],
    [DIR_EMBARCADERO, "BDS", "*", KEY_REG],
    [DIR_CODEGEAR, "BDS", "*", KEY_REG],
    ["Borland", "Delphi", "*", KEY_REG],
    ["Corel", "CorelDRAW", "*"],
    ["Sony Creative Software", "*", "*", KEY_LIC],
    ["MAGIX", "*", KEY_LIC],
    [KEY_VMWARE_INC, "VMware Workstation", "*"],
    [KEY_VMWARE_INC, "VMware Player", "*"],
    ["Autodesk", "AutoCAD", "*", "*"],
    ["TeamViewer"],
    ["TeamViewer", "*"],
    ["Internet Download Manager"],
    ["Ahead", "Nero - Burning ROM", "Info"],
    ["ACD Systems", "ACDSee", "*"],
]

APP_VALS: set[str] = {
    KEY_SERIAL,
    "serialnumber",
    "licensekey",
    "regkey",
    "productkey",
    "clientid",
    "fname",
    "email",
    "name",
    "company",
    "productname",
}

NTUSER_PATHS: list[list[str]] = [
    [KEY_SW, "DownloadManager"],
    [KEY_SW, KEY_EA, "*", KEY_ERGC],
    [KEY_SW, KEY_EA, KEY_EA_GAMES, "*", KEY_ERGC],
    [KEY_SW, "EA GAMES", "*", KEY_ERGC],
    [KEY_SW, "Martin Prikryl", "WinSCP 2", "Sessions", "*"],
    [KEY_SW, "SimonTatham", "PuTTY", "Sessions", "*"],
]

NTUSER_VALS: set[str] = {
    "(default)",
    KEY_SERIAL,
    "fname",
    "lname",
    "email",
    "hostname",
    "username",
    "cdkey",
}

SYSTEM_HOST_PATHS: list[list[str]] = [
    [KEY_CS01, KEY_CTRL, KEY_COMP_NAME, KEY_COMP_NAME],
    [KEY_CS02, KEY_CTRL, KEY_COMP_NAME, KEY_COMP_NAME],
    [KEY_CS01, "Services", "Tcpip", "Parameters"],
]

SYSTEM_HOST_VALS: set[str] = {"computername", "hostname", "domain"}

SYSTEM_ENV_PATHS: list[list[str]] = [
    [KEY_CS01, KEY_CTRL, "Session Manager", KEY_ENV],
    [KEY_CS02, KEY_CTRL, "Session Manager", KEY_ENV],
]


def build_extra_file_patterns(win_root: str) -> dict[str, list[str]]:
    """Összeállítja a külső licenc-, konfigurációs és mentendő útvonalakat."""
    roaming = os.path.join(win_root, DIR_USERS, "*", DIR_APPDATA, DIR_ROAMING)
    user_glob = os.path.join(win_root, DIR_USERS, "*")
    wincmd = "wincmd.key"
    rarreg = "rarreg.key"

    return {
        "slip": [
            os.path.join(win_root, DIR_PROGDATA, DIR_EMBARCADERO, EXT_SLIP),
            os.path.join(win_root, DIR_PROGDATA, DIR_CODEGEAR, EXT_SLIP),
            os.path.join(user_glob, ".borland", EXT_SLIP),
            os.path.join(user_glob, ".embarcadero", EXT_SLIP),
            os.path.join(user_glob, ".codegear", EXT_SLIP),
            os.path.join(roaming, DIR_EMBARCADERO, EXT_SLIP),
        ],
        "jetbrains": [
            os.path.join(roaming, DIR_JETBRAINS, "*", EXT_KEY),
            os.path.join(roaming, DIR_JETBRAINS, "*", "bl.key"),
            os.path.join(roaming, DIR_JETBRAINS, "*", "cbe.key"),
            os.path.join(user_glob, ".IntelliJIdea*", DIR_CONFIG, EXT_KEY),
            os.path.join(user_glob, ".WebStorm*", DIR_CONFIG, EXT_KEY),
            os.path.join(user_glob, ".PhpStorm*", DIR_CONFIG, EXT_KEY),
            os.path.join(user_glob, ".PyCharm*", DIR_CONFIG, EXT_KEY),
            os.path.join(user_glob, ".Rider*", DIR_CONFIG, EXT_KEY),
        ],
        "creds": [
            os.path.join(user_glob, ".aws", "credentials"),
            os.path.join(user_glob, ".git-credentials"),
            os.path.join(user_glob, ".config", "gh", "hosts.yml"),
            os.path.join(user_glob, ".npmrc"),
            os.path.join(user_glob, ".ssh", "id_*"),
        ],
        "totalcmd": [
            os.path.join(win_root, "totalcmd*", wincmd),
            os.path.join(win_root, DIR_PROGFILES, "totalcmd*", wincmd),
            os.path.join(win_root, "Windows", wincmd),
        ],
        "winrar": [
            os.path.join(win_root, DIR_PROGFILES, DIR_WINRAR, rarreg),
            os.path.join(roaming, DIR_WINRAR, rarreg),
        ],
        "blumentals": [
            os.path.join(roaming, "Blumentals", "*"),
            os.path.join(win_root, DIR_PROGFILES, "Blumentals*", "*license*"),
        ],
        "sys_tools": [
            os.path.join(
                win_root, DIR_PROGFILES, "Hard Disk Sentinel", "HDSentinel.key"
            ),
            os.path.join(
                win_root, DIR_PROGFILES, "FinalWire", "AIDA64*", "pkey.txt"
            ),
            os.path.join(win_root, DIR_PROGDATA, "VMware", "*", "license*"),
            os.path.join(win_root, DIR_PROGDATA, "Autodesk", "Adlm", "*.pit"),
            os.path.join(
                win_root,
                DIR_PROGFILES,
                KEY_STEAM,
                DIR_CONFIG,
                "libraryfolders.vdf",
            ),
        ],
        "remote_vpn": [
            os.path.join(roaming, DIR_FILEZILLA, "sitemanager.xml"),
            os.path.join(roaming, DIR_FILEZILLA, "recentservers.xml"),
            os.path.join(roaming, "WinSCP.ini"),
            os.path.join(win_root, DIR_PROGFILES, DIR_OPENVPN, DIR_CONFIG, EXT_OVPN),
            os.path.join(user_glob, DIR_OPENVPN, DIR_CONFIG, EXT_OVPN),
            os.path.join(win_root, DIR_PROGDATA, "WireGuard", "*.conf"),
            os.path.join(user_glob, ".kube", DIR_CONFIG),
            os.path.join(user_glob, ".docker", "config.json"),
        ],
        "preformat": [
            os.path.join(user_glob, DIR_DOCS, EXT_KDBX),
            os.path.join(user_glob, DIR_DOCS, "*", EXT_KDBX),
            os.path.join(user_glob, "Desktop", EXT_KDBX),
            os.path.join(roaming, "Thunderbird", "Profiles", "*"),
            os.path.join(user_glob, DIR_DOCS, "Outlook Files", EXT_PST),
            os.path.join(
                user_glob,
                DIR_APPDATA,
                "Local",
                KEY_MS,
                DIR_OUTLOOK,
                EXT_PST,
            ),
            os.path.join(roaming, "Electrum", "wallets", "*"),
            os.path.join(roaming, "gnupg"),
        ],
    }
