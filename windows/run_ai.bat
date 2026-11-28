@echo off
chcp 65001 >nul
:: ==============================================================================
:: BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Bővített Windows PE Indító Script (Hiren's BootCD-hez)
:: BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Advanced Windows PE Launcher Script (for Hiren's BootCD)
:: 
:: HU: Automatikus hardverdetektálás, GPU gyorsítás, saves/datetime.txt kezelés és intelligens modellindítás
:: EN: Hardware auto-detection, GPU acceleration, persistent saves/datetime.txt, and intelligent LLM startup
:: ==============================================================================

set SCRIPT_DIR=%~dp0
set BASE_DIR=%SCRIPT_DIR%..
set BIN_DIR=%BASE_DIR%\bin
set MODELS_DIR=%BASE_DIR%\models
set PROMPTS_DIR=%BASE_DIR%\prompts
set SAVES_DIR=%BASE_DIR%\saves
if not exist "%SAVES_DIR%" mkdir "%SAVES_DIR%" 2>nul

set TRIAGE_BAT=%SCRIPT_DIR%triage.bat
set LLAMA_CPU_EXE=%BIN_DIR%\llama-win-cpu\llama-cli.exe
set LLAMA_VULKAN_EXE=%BIN_DIR%\llama-win-vulkan\llama-cli.exe
set LLAMA_LEGACY_EXE=%BIN_DIR%\llama-cli.exe
set LLAMA_EXE=
set TRIAGE_OUT=%TEMP%\sysadmin_triage_win.txt
set INIT_PROMPT=%TEMP%\sysadmin_init_prompt_win.txt

cls
echo ==========================================================
echo  Valasszon nyelvet / Choose a language:
echo  [1] Magyar (HU) [Alapertelmezett / Default in 5s]
echo  [2] English (EN)
echo ==========================================================
set SELECTED_LANG=hu
choice /c 12 /n /t 5 /d 1 /m "Valasztas / Choice (1/2): "
if errorlevel 2 (
    set SELECTED_LANG=en
    set SYS_PROMPT_FILE=%PROMPTS_DIR%\sysadmin_system_en.txt
    echo [+] Language selected: English
) else (
    set SELECTED_LANG=hu
    set SYS_PROMPT_FILE=%PROMPTS_DIR%\sysadmin_system_hu.txt
    echo [+] Kivalasztott nyelv: Magyar
)
if not exist "%SYS_PROMPT_FILE%" set SYS_PROMPT_FILE=%PROMPTS_DIR%\sysadmin_system_hu.txt

echo.
echo ==========================================================
if "%SELECTED_LANG%"=="en" (
    echo   BM_SmallLM :: SysAdmin Rescue + offline AI Assistant
) else (
    echo   BM_SmallLM :: SysAdmin Rescue + offline AI Assistant
)
echo ==========================================================

:: 1. Korábbi mentés / Hardver-diagnosztika futtatása ELŐSZÖR (32-biten is ment a saves\-be!)
:: EN: 1. Run diagnostics / load saves\latest.txt FIRST (persists report even without 64-bit AI)
if not exist "%SAVES_DIR%\latest.txt" goto :RunFreshTriage
echo.
echo ----------------------------------------------------------
if "%SELECTED_LANG%"=="en" (
    echo [?] Found previous triage report in saves\ folder.
    echo     [1] Load cached report immediately ^(Fast start^)
    echo     [2] Run fresh diagnostics and create new report
) else (
    echo [?] Talaltam egy korabbi mentest a 'saves\' mappaban.
    echo     [1] Korabbi adatlap betoltese azonnal ^(Gyors inditas^)
    echo     [2] Uj felmeres futtatasa es uj saves\datetime.txt keszitese
)
echo ----------------------------------------------------------
set USER_TRIAGE_CHOICE=1
set /p USER_TRIAGE_CHOICE="Valasztas / Choice (1/2, default: 1): "
if not "%USER_TRIAGE_CHOICE%"=="2" (
    copy /y "%SAVES_DIR%\latest.txt" "%TRIAGE_OUT%" >nul
    goto :AfterTriage
)

:RunFreshTriage
echo [*] Running hardware and disk diagnostics...
call "%TRIAGE_BAT%"

:AfterTriage
:: 2. 32-bit x86, GPU Vulkan vs. CPU bináris kiválasztása
:: EN: Check 32-bit Windows & select isolated llama-win-vulkan vs. llama-win-cpu
if /i "%PROCESSOR_ARCHITECTURE%"=="x86" if not defined PROCESSOR_ARCHITEW6432 (
    echo [!] FIGYELEM / NOTICE: 32-bit Windows detected. Official llama-cli.exe requires 64-bit ^(x64^).
    echo     Diagnosztika elmentve ide / Report saved to: %SAVES_DIR%
    pause
    exit /b 0
)

set GPU_LAYERS=0
set HAS_GPU_DRIVER=0
nvidia-smi >nul 2>&1
if %ERRORLEVEL% EQU 0 set HAS_GPU_DRIVER=1
if "%HAS_GPU_DRIVER%"=="0" (
    powershell -NoProfile -Command "$g = Get-CimInstance Win32_VideoController | Where-Object {$_.Name -notmatch 'Basic Display' -and $_.AdapterRAM -ge 1500000000}; if ($g) { exit 0 } else { exit 1 }" >nul 2>&1
    if %ERRORLEVEL% EQU 0 set HAS_GPU_DRIVER=1
)

if "%HAS_GPU_DRIVER%"=="1" if exist "%SystemRoot%\System32\vulkan-1.dll" if exist "%LLAMA_VULKAN_EXE%" (
    set LLAMA_EXE=%LLAMA_VULKAN_EXE%
    set GPU_LAYERS=99
    echo [+] Hardware GPU + Vulkan detected! Using bin\llama-win-vulkan\llama-cli.exe ^(-ngl 99^).
)
if "%LLAMA_EXE%"=="" if exist "%LLAMA_CPU_EXE%" (
    set LLAMA_EXE=%LLAMA_CPU_EXE%
    echo [*] Using isolated Windows CPU binary: bin\llama-win-cpu\llama-cli.exe
)
if "%LLAMA_EXE%"=="" if exist "%LLAMA_LEGACY_EXE%" set LLAMA_EXE=%LLAMA_LEGACY_EXE%
if "%LLAMA_EXE%"=="" if exist "%LLAMA_VULKAN_EXE%" set LLAMA_EXE=%LLAMA_VULKAN_EXE%

if "%LLAMA_EXE%"=="" (
    echo [!] HIBA / ERROR: llama-cli.exe not found in '%BIN_DIR%\llama-win-cpu\' or '%BIN_DIR%\llama-win-vulkan\'!
    echo     Triage report was still saved to '%SAVES_DIR%'. Run setup\download_tools.sh to download binaries!
    pause
    exit /b 1
)

for %%I in ("%LLAMA_EXE%") do set LLAMA_BIN_DIR=%%~dpI
set PATH=%LLAMA_BIN_DIR%;%PATH%

:: 3. RAM detektálás / System RAM detection

set TOTAL_RAM_MB=4096
where wmic >nul 2>&1
if errorlevel 1 (
    :: wmic eltávolított (újabb Win11 / egyes WinPE image-ek) - PowerShell CIM fallback
    for /f %%R in ('powershell -NoProfile -Command "Get-CimInstance Win32_OperatingSystem ^| Select-Object -ExpandProperty TotalVisibleMemorySize" 2^>nul') do (
        for /f %%A in ("%%R") do set /a TOTAL_RAM_MB=%%A/1024
    )
) else (
    for /f "tokens=2 delims==" %%R in ('wmic OS get TotalVisibleMemorySize /value 2^>nul ^| find "="') do (
        for /f %%A in ("%%R") do set /a TOTAL_RAM_MB=%%A/1024
    )
)
echo [*] Detected RAM: %TOTAL_RAM_MB% MB

set CTX_SIZE=4096
set LOW_RAM=0
if %TOTAL_RAM_MB% LSS 2500 (
    set LOW_RAM=1
    set CTX_SIZE=2048
    echo [*] Low RAM ^(<2.5 GB^): context window optimized to 2048 tokens, selecting micro-model.
)

:: 4. Modell kiválasztása RAM-hoz igazítva / RAM-aware recursive search (LM Studio kompatibilis almappákban is!)
set SELECTED_MODEL=
if "%LOW_RAM%"=="1" (
    for /r "%MODELS_DIR%" %%F in (*360m*.gguf) do (
        set SELECTED_MODEL=%%F
        goto :FoundModel
    )
    for /r "%MODELS_DIR%" %%F in (*0.5b*.gguf) do (
        set SELECTED_MODEL=%%F
        goto :FoundModel
    )
)
if %TOTAL_RAM_MB% GEQ 7500 (
    for /r "%MODELS_DIR%" %%F in (*4b*.gguf *3b*.gguf) do (
        set SELECTED_MODEL=%%F
        goto :FoundModel
    )
)
if "%GPU_LAYERS%"=="99" (
    for /r "%MODELS_DIR%" %%F in (*4b*.gguf *3b*.gguf) do (
        set SELECTED_MODEL=%%F
        goto :FoundModel
    )
)
if "%SELECTED_LANG%"=="en" (
    for /r "%MODELS_DIR%" %%F in (*llama*1b*.gguf) do (
        set SELECTED_MODEL=%%F
        goto :FoundModel
    )
)
if "%SELECTED_LANG%"=="hu" if %TOTAL_RAM_MB% GEQ 4200 (
    for /r "%MODELS_DIR%" %%F in (*gemma*2b*.gguf) do (
        set SELECTED_MODEL=%%F
        goto :FoundModel
    )
)
for /r "%MODELS_DIR%" %%F in (*gemma*1b*.gguf *llama*1b*.gguf) do (
    set SELECTED_MODEL=%%F
    goto :FoundModel
)
for /r "%MODELS_DIR%" %%F in (*qwen*1.5b-instruct*.gguf) do (
    set SELECTED_MODEL=%%F
    goto :FoundModel
)
for /r "%MODELS_DIR%" %%F in (*1.5b*.gguf) do (
    set SELECTED_MODEL=%%F
    goto :FoundModel
)
for /r "%MODELS_DIR%" %%F in (*0.5b*.gguf) do (
    set SELECTED_MODEL=%%F
    goto :FoundModel
)
for /r "%MODELS_DIR%" %%F in (*360m*.gguf) do (
    set SELECTED_MODEL=%%F
    goto :FoundModel
)
for /r "%MODELS_DIR%" %%F in (*.gguf) do (
    set SELECTED_MODEL=%%F
    goto :FoundModel
)

:FoundModel
if "%SELECTED_MODEL%"=="" (
    echo [!] HIBA / ERROR: No GGUF models found in '%MODELS_DIR%'!
    pause
    exit /b 1
)

echo [+] Model: %SELECTED_MODEL%

:SkipTriage
:: 5. Prompt előkészítése / Prepare prompt payload
type "%SYS_PROMPT_FILE%" > "%INIT_PROMPT%"
echo. >> "%INIT_PROMPT%"
echo. >> "%INIT_PROMPT%"
if "%SELECTED_LANG%"=="en" (
    echo CURRENT MACHINE DETAILED DIAGNOSTIC REPORT ^(WINDOWS PE^): >> "%INIT_PROMPT%"
    type "%TRIAGE_OUT%" >> "%INIT_PROMPT%"
    echo. >> "%INIT_PROMPT%"
    echo Please communicate and respond with the user strictly in English. >> "%INIT_PROMPT%"
) else (
    echo AKTUALIS GEP RESZLETES DIAGNOSZTIKAI ADATLAPJA ^(WINDOWS PE^): >> "%INIT_PROMPT%"
    type "%TRIAGE_OUT%" >> "%INIT_PROMPT%"
    echo. >> "%INIT_PROMPT%"
    echo Kerlek, hogy a felhasznaloval magyar nyelven kommunikalj es magyarul valaszolj. >> "%INIT_PROMPT%"
)

echo ==========================================================
if "%SELECTED_LANG%"=="en" (
    echo [+] BM_SmallLM ^(SysAdmin Rescue + offline AI Assistant^) is ready!
    echo     Diagnostics saved to USB 'saves\' folder.
    echo     Type your question or hardware issue. Exit: Ctrl+C
) else (
    echo [+] Indul a BM_SmallLM ^(SysAdmin Rescue + offline AI Assistant^) Windows alatt!
    echo     Minden diagnosztikai adat elmentve a pendrive 'saves\' mappajaba.
    echo     Ird be a kerdesed / hibajelenseget. Kilepes: Ctrl+C
)
echo ==========================================================

pushd "%LLAMA_BIN_DIR%"
pushd "%LLAMA_BIN_DIR%"
"%LLAMA_EXE%" -m "%SELECTED_MODEL%" --system-prompt-file "%INIT_PROMPT%" -c %CTX_SIZE% -ngl %GPU_LAYERS% -cnv --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35
popd
popd
