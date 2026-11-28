# 32-bit & No-AVX `llama.cpp` build guide / 32 bites és No-AVX `llama.cpp` fordítási útmutató

[Magyar leírás](#magyar) | [English guide](#english)

---

<a id="magyar"></a>

## Magyar útmutató: 32 bites (`i686`) és AVX nélküli `llama.cpp` fordítása

### Miért van erre szükség?

A `ggml-org/llama.cpp` hivatalos GitHub-kiadásai Linuxra és Windowsra is kizárólag **64 bites** (`x86_64` / `amd64` és `aarch64`) binárisokat tartalmaznak. A `setup/download_tools.sh` által letöltött alapértelmezett `bin/llama-cli` **64 bites** futtatható állomány, így:

- **32 bites (`i386` / `i586` / `i686`) Live Linuxon** a 64 bites `bin/llama-cli` nem indul el (`Exec format error`).
- **Régi, AVX nélküli 64 bites CPU-kon** (pl. Core 2 Duo, Pentium Dual-Core, korai Athlon 64, első generációs Atom 64) egy AVX/AVX2-re fordított bináris `Illegal instruction` hibával állhat le.

Mivel a `llama.cpp` és a `ggml` szabványos C/C++ kódbázis, mindkét környezethez **lefordítható forrásból** külön hordozható bináris.

> [!IMPORTANT]
> **32 bites OS vs. valódi 32 bites CPU — fontos különbség!**
> A 2006 utáni gépek nagy része (Core 2 Duo, Pentium Dual-Core, Athlon 64, Atom N450+) **hardveresen 64 bites**, csak sokszor 32 bites rendszert telepítettek rájuk. Ezekre érdemes inkább **64 bites** Live Linuxot (`TinyCorePure64`, `Porteus x86_64`, `Grml amd64`, `SystemRescue amd64`) indítani — ilyenkor vagy simán megy a `bin/llama-cli`, vagy (ha nincs AVX a CPU-ban) a lenti **2. eset** szerinti `bin/noavx/llama-cli`!
> Valódi 32 bites CPU-kon a `linux/triage.sh` és a `linux/extract_keys.py` AI nélkül is 100%-ban lefut, és minden diagnosztikai / licencadatot elment a `saves/` mappába.

### Hardveres korlátok valódi 32 bites (`i686`) rendszereken

- **2–3 GB virtuális memóriakorlát folyamatonként:** 32 bites folyamaton belül az OS akkor sem tud ~2–3 GB-nál több címtartományt lefoglalni, ha a gépben PAE-val 8 GB RAM van.
- **Ajánlott modellek:** kizárólag a mikromodellek férnek be biztonsággal:
  - `smollm2-360m-instruct-q4_k_m.gguf` (~271 MB)
  - `qwen2.5-0.5b-instruct-q4_k_m.gguf` (~398 MB)
- **`mmap` megjegyzés:** ha a modellbetöltés `mmap` hibával elszáll 32 biten, add meg a `--no-mmap` kapcsolót a `llama-cli` indításakor.
- **Sebesség:** régebbi 32 bites processzorokon (AVX nélkül, csak SSE2-vel vagy anélkül) a generálás jellemzően **nagyon lassú** (~0.5–4 token/mp).

---

### 1. eset: Valódi 32 bites (`i686` + SSE2) Linux bináris fordítása

Két helyen fordíthatod le:

1. **64 bites Debian/Ubuntu munkagépen keresztfordítással (`-m32`)** *(ajánlott, gyorsabb)*:

```bash
sudo dpkg --add-architecture i386
sudo apt-get update
sudo apt-get install -y build-essential cmake git g++-multilib gcc-multilib
```

1. **Közvetlenül egy 32 bites (`i686`) Debian/Ubuntu/antiX gépen**:

```bash
sudo apt-get update
sudo apt-get install -y build-essential cmake git
```

#### Forráskód letöltése és 32 bites fordítási parancs

A `-DBUILD_SHARED_LIBS=OFF` és `-DLLAMA_CURL=OFF` kapcsolók **egyetlen, külső `.so` függőségektől mentes statikus binárist** állítanak elő, amit gond nélkül futtathatsz különböző mentő-ISO-k alól:

```bash
git clone --depth 1 https://github.com/ggml-org/llama.cpp.git
cd llama.cpp

rm -rf build-i686
cmake -B build-i686 \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="-m32 -msse2 -mfpmath=sse" \
  -DCMAKE_CXX_FLAGS="-m32 -msse2 -mfpmath=sse" \
  -DBUILD_SHARED_LIBS=OFF \
  -DLLAMA_CURL=OFF \
  -DGGML_NATIVE=OFF \
  -DGGML_SSE2=ON \
  -DGGML_AVX=OFF \
  -DGGML_AVX2=OFF \
  -DGGML_F16C=OFF \
  -DGGML_FMA=OFF

cmake --build build-i686 --config Release --target llama-cli -j "$(nproc)"
```

> [!NOTE]
> **Nagyon régi, SSE2 nélküli CPU-k (Pentium III, korai Athlon XP, VIA C3):**
> Próbáld meg eltávolítani a `-msse2 -mfpmath=sse` kapcsolókat és állítsd `-DGGML_SSE2=OFF`-ra. A modern `llama.cpp` / `ggml` verziók többsége azonban alapvetően elvárja legalább az **SSE2**-t (Pentium 4 / Pentium M és újabbak); ha SSE2 nélkül fordítási hibát kapsz, régebbi `llama.cpp` tagre van szükség, vagy használd a `linux/triage.sh`-t AI nélkül.

#### Ellenőrzés és másolás a pendrive-ra

```bash
file build-i686/bin/llama-cli
# Elvárt kimenet: ELF 32-bit LSB executable, Intel 80386 ...

mkdir -p /ahol_a_pendrive_van/BM_SmallLM/bin/i686
cp build-i686/bin/llama-cli /ahol_a_pendrive_van/BM_SmallLM/bin/i686/llama-cli
chmod +x /ahol_a_pendrive_van/BM_SmallLM/bin/i686/llama-cli
```

A `linux/run_ai.sh` 32 bites (`i386`–`i686`) kernel alatt automatikusan megkeresi a `bin/i686/llama-cli` fájlt. Kézi próba 32 biten (ha az `mmap` gondot okoz):

```bash
/ahol_a_pendrive_van/BM_SmallLM/bin/i686/llama-cli \
  -m /ahol_a_pendrive_van/BM_SmallLM/models/smollm2-360m-instruct-q4_k_m.gguf \
  --no-mmap -c 2048 -cnv -p "Szia!"
```

---

### 2. eset: 64 bites (`x86_64`), AVX nélküli CPU-hoz fordítás (`bin/noavx/llama-cli`)

Régi 64 bites gépekhez (pl. Intel Core 2 Duo, Pentium Dual-Core E2xxx–E6xxx, AMD Athlon 64), ahol nincs `avx` a `/proc/cpuinfo`-ban:

```bash
rm -rf build-noavx
cmake -B build-noavx \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=OFF \
  -DLLAMA_CURL=OFF \
  -DGGML_NATIVE=OFF \
  -DGGML_AVX=OFF \
  -DGGML_AVX2=OFF \
  -DGGML_F16C=OFF \
  -DGGML_FMA=OFF

cmake --build build-noavx --config Release --target llama-cli -j "$(nproc)"

mkdir -p /ahol_a_pendrive_van/BM_SmallLM/bin/noavx
cp build-noavx/bin/llama-cli /ahol_a_pendrive_van/BM_SmallLM/bin/noavx/llama-cli
chmod +x /ahol_a_pendrive_van/BM_SmallLM/bin/noavx/llama-cli
```

A `linux/run_ai.sh` automatikusan ellenőrzi az `avx` flaget, és hiánya esetén aktiválja a `bin/noavx/llama-cli` binárist.

---

<a id="english"></a>

## English guide: building 32-bit (`i686`) & No-AVX `llama.cpp` binaries

### Why is a custom build needed?

Official GitHub releases from `ggml-org/llama.cpp` provide **64-bit binaries only** (`x86_64` / `amd64` and `aarch64`) for both Linux and Windows. The default `bin/llama-cli` downloaded by `setup/download_tools.sh` is an `x86_64` executable, meaning:

- On **32-bit (`i386` / `i586` / `i686`) Live Linux**, `bin/llama-cli` cannot execute (`Exec format error`).
- On **legacy 64-bit CPUs without AVX** (e.g., Core 2 Duo, Pentium Dual-Core, early Athlon 64, early 64-bit Atom), an AVX/AVX2-compiled binary may crash with `Illegal instruction`.

Because `llama.cpp` and `ggml` are written in standard C/C++, you can compile standalone binaries for either target from source.

> [!IMPORTANT]
> **32-bit OS vs. true 32-bit CPU — check before compiling!**
> Most CPUs manufactured after 2006 (Core 2 Duo, Pentium Dual-Core, Athlon 64, Atom N450+) are **64-bit hardware**, even if an old 32-bit OS was previously installed on the machine. On those systems, boot a **64-bit** Live Linux ISO (`TinyCorePure64`, `Porteus x86_64`, `Grml amd64`, `SystemRescue amd64`) — then either the standard `bin/llama-cli` works directly, or (if AVX is absent) the **Case 2** `bin/noavx/llama-cli` build will run smoothly!
> On truly 32-bit-only hardware, `linux/triage.sh` and `linux/extract_keys.py` still run 100% natively without an LLM and persist all diagnostics and licenses to `saves/`.

### Limits on true 32-bit (`i686`) systems

- **2–3 GB virtual address space cap per process:** A 32-bit process cannot address more than ~2–3 GB of virtual memory even on a PAE kernel with 8 GB physical RAM.
- **Recommended models:** Only ultra-compact models fit reliably:
  - `smollm2-360m-instruct-q4_k_m.gguf` (~271 MB)
  - `qwen2.5-0.5b-instruct-q4_k_m.gguf` (~398 MB)
- **`mmap` note:** If model loading fails due to 32-bit `mmap` address fragmentation, pass `--no-mmap` when invoking `llama-cli`.
- **Speed:** Without AVX/AVX2, CPU token generation on legacy 32-bit hardware is slow (~0.5–4 tokens/s).

---

### Case 1: Building a true 32-bit (`i686` + SSE2) Linux binary

Choose either build host:

1. **Cross-compiling with `-m32` on a 64-bit Debian/Ubuntu host** *(faster, recommended)*:

```bash
sudo dpkg --add-architecture i386
sudo apt-get update
sudo apt-get install -y build-essential cmake git g++-multilib gcc-multilib
```

1. **Natively on a 32-bit (`i686`) Debian/Ubuntu/antiX system**:

```bash
sudo apt-get update
sudo apt-get install -y build-essential cmake git
```

#### Clone and build command

Setting `-DBUILD_SHARED_LIBS=OFF` and `-DLLAMA_CURL=OFF` produces a **single self-contained static binary** with no companion `.so` library headaches across different Live Linux ISOs:

```bash
git clone --depth 1 https://github.com/ggml-org/llama.cpp.git
cd llama.cpp

rm -rf build-i686
cmake -B build-i686 \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="-m32 -msse2 -mfpmath=sse" \
  -DCMAKE_CXX_FLAGS="-m32 -msse2 -mfpmath=sse" \
  -DBUILD_SHARED_LIBS=OFF \
  -DLLAMA_CURL=OFF \
  -DGGML_NATIVE=OFF \
  -DGGML_SSE2=ON \
  -DGGML_AVX=OFF \
  -DGGML_AVX2=OFF \
  -DGGML_F16C=OFF \
  -DGGML_FMA=OFF

cmake --build build-i686 --config Release --target llama-cli -j "$(nproc)"
```

> [!NOTE]
> **Ultra-old CPUs without SSE2 (Pentium III, early Athlon XP, VIA C3):**
> Try removing `-msse2 -mfpmath=sse` and setting `-DGGML_SSE2=OFF`. However, recent `llama.cpp` / `ggml` versions normally assume at least **SSE2** (Pentium 4 / Pentium M or newer); if compilation fails without SSE2, check out an older `llama.cpp` release tag or run `linux/triage.sh` alone for diagnostics.

#### Verify and install onto the USB drive

```bash
file build-i686/bin/llama-cli
# Expected output: ELF 32-bit LSB executable, Intel 80386 ...

mkdir -p /path/to/USB/BM_SmallLM/bin/i686
cp build-i686/bin/llama-cli /path/to/USB/BM_SmallLM/bin/i686/llama-cli
chmod +x /path/to/USB/BM_SmallLM/bin/i686/llama-cli
```

When booted under a 32-bit (`i386`–`i686`) kernel, `linux/run_ai.sh` automatically checks for `bin/i686/llama-cli`. Manual test run (with `--no-mmap` if needed):

```bash
/path/to/USB/BM_SmallLM/bin/i686/llama-cli \
  -m /path/to/USB/BM_SmallLM/models/smollm2-360m-instruct-q4_k_m.gguf \
  --no-mmap -c 2048 -cnv -p "Hello!"
```

---

### Case 2: Building a 64-bit (`x86_64`) No-AVX binary (`bin/noavx/llama-cli`)

For older 64-bit CPUs lacking the `avx` flag in `/proc/cpuinfo` (such as Intel Core 2 Duo, Pentium Dual-Core, or early AMD Athlon 64):

```bash
rm -rf build-noavx
cmake -B build-noavx \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=OFF \
  -DLLAMA_CURL=OFF \
  -DGGML_NATIVE=OFF \
  -DGGML_AVX=OFF \
  -DGGML_AVX2=OFF \
  -DGGML_F16C=OFF \
  -DGGML_FMA=OFF

cmake --build build-noavx --config Release --target llama-cli -j "$(nproc)"

mkdir -p /path/to/USB/BM_SmallLM/bin/noavx
cp build-noavx/bin/llama-cli /path/to/USB/BM_SmallLM/bin/noavx/llama-cli
chmod +x /path/to/USB/BM_SmallLM/bin/noavx/llama-cli
```

`linux/run_ai.sh` automatically detects missing CPU `avx` support and switches to `bin/noavx/llama-cli` when present.
