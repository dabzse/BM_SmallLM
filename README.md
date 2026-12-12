# BM_SmallLM :: SysAdmin Rescue + offline AI Assistant

[Magyar nyelvű leírás / Hungarian Documentation (README_hu.md)](README_hu.md) | [English Documentation (README_en.md)](README_en.md)

> [!NOTE]
>
> * **Original repo / Eredeti tároló/kódbázis (GitLab):** <https://gitlab.com/dabzse/BM_SmallLM>
> * **Mirror repo / Tükrözött tároló/kódbázis (GitHub):** <https://github.com/dabzse/BM_SmallLM> *(read-only mirror; development, issues, and PRs live on GitLab / a fejlesztés és a hibajegyek a GitLabon történnek)*

---

## Quick overview / Gyors áttekintés

**BM_SmallLM** (*SysAdmin Rescue + offline AI Assistant*) is a **100% open-source and free** portable offline AI toolkit designed to run from a bootable USB (Ventoy + FOSS Live Linux / UBCD / FreeDOS, with optional Windows/WinPE scripts). It performs deep hardware and filesystem diagnostics, extracts software licenses from broken Windows installations, and provides an offline local LLM (`llama-cli`) to assist technicians with precise commands.

A **BM_SmallLM** (*SysAdmin Rescue + offline AI Assistant*) egy **100%-ban nyílt forráskódú és ingyenes**, offline, hordozható mentőrendszerbe (Ventoy USB + nyílt Live Linux / UBCD / FreeDOS, opcionális Windows/WinPE szkriptekkel) tervezett AI eszköztár, amely részletes hardver- és fájlrendszer-diagnosztikát végez, kinyeri a szoftverlicenceket a nem induló Windows rendszerekből, és helyi nyelvi modellel (`llama-cli`) segíti a rendszergazdai helyreállítást.

### Documentation / Dokumentáció

* **User guides:**
  * [README_hu.md](README_hu.md) – Teljes magyar nyelvű útmutató (particionálás, modellek, indítás, használat)
  * [README_en.md](README_en.md) – Complete English guide (partitioning, model tiers, startup, usage)
* **Windows Registry & license extraction / Registry és licenckinyerés:**
  * [REGISTRY_hu.md](REGISTRY_hu.md) – Részletes magyar registry leírás (Wine regedit, chntpw, NirSoft, kulcsútvonalak)
  * [REGISTRY_en.md](REGISTRY_en.md) – Detailed English registry guide (Wine regedit, chntpw, NirSoft, key paths)
* **32-bit & No-AVX `llama.cpp` Build / 32 bites és No-AVX fordítás:**
  * [BUILD_32BIT.md](BUILD_32BIT.md) – Kétnyelvű (`HU`/`EN`) útmutató és CMake parancsok 32 bites (`i686`) és AVX nélküli binárisokhoz
* **Useful Rescue & AI Commands / Hasznos mentő- és AI-parancsok:**
  * [USEFUL_COMMANDS.md](USEFUL_COMMANDS.md) – Másolható kétnyelvű (`HU`/`EN`) parancsgyűjtemény: NTFS/`noexec` csatolás, kézi `llama-cli` + modellek, `ddrescue`, GRUB/BCD, BitLocker/LUKS
* **License / Licenc:**
  * [LICENSE](LICENSE) – **GNU GPLv3 (`GPL-3.0-or-later`)** *(scripts, prompts, and docs; downloaded models & binaries keep their own upstream licenses)*
