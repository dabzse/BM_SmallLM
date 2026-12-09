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

set SELECTED_LANG=
set FAST_MODE=0
set FRESH_MODE=0
set SKIP_TRIAGE=0
set FORCE_CPU=0
set TRIAGE_ARGS=

:ParseArgs
if "%~1"=="" goto :ArgsDone
if /i "%~1"=="--help" goto :ShowHelp
if /i "%~1"=="-h" goto :ShowHelp
if "%~1"=="/?" goto :ShowHelp
if /i "%~1"=="--hu" set SELECTED_LANG=hu
if /i "%~1"=="--en" set SELECTED_LANG=en
if /i "%~1"=="--fast" set FAST_MODE=1
if /i "%~1"=="--fresh" set FRESH_MODE=1
if /i "%~1"=="--skip-triage" set SKIP_TRIAGE=1
if /i "%~1"=="--cpu" set FORCE_CPU=1
if /i "%~1"=="--copy-to-disk" set TRIAGE_ARGS=%TRIAGE_ARGS% --copy-to-disk
if /i "%~1"=="--no-secrets" set TRIAGE_ARGS=%TRIAGE_ARGS% --no-secrets
shift
goto :ParseArgs

:ShowHelp
echo BM_SmallLM :: SysAdmin Rescue + offline AI Assistant ^(Windows^)
echo Hasznalat / Usage: run_ai.bat [kapcsolok / options]
echo   --hu / --en         Nyelv megadasa / Set language
echo   --fast              saves\latest.txt azonnali betoltese / Use cached triage
echo   --fresh             Uj diagnosztika futtatasa / Force fresh triage
echo   --skip-triage       Diagnosztika kihagyasa / Skip triage
echo   --cpu               CPU mod kenyszeritese / Force CPU binary
echo   --copy-to-disk      Masolat egeszseges belso lemezre / Copy report to disk
echo   --no-secrets        Kulcsmentes kihagyasa / Skip product key extraction
exit /b 0

:ArgsDone
cls
if defined SELECTED_LANG goto :LangReady
echo ==========================================================
echo  Valasszon nyelvet / Choose a language:
echo  [1] Magyar (HU) [Alapertelmezett / Default in 5s]
echo  [2] English (EN)
echo ==========================================================
set SELECTED_LANG=hu
choice /c 12 /n /t 5 /d 1 /m "Valasztas / Choice (1/2): "
if errorlevel 2 set SELECTED_LANG=en

:LangReady
if "%SELECTED_LANG%"=="en" (
    set SYS_PROMPT_FILE=%PROMPTS_DIR%\sysadmin_system_en.txt
    echo [+] Language selected: English
) else (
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
if "%SKIP_TRIAGE%"=="1" (
    if exist "%SAVES_DIR%\latest.txt" (
        copy /y "%SAVES_DIR%\latest.txt" "%TRIAGE_OUT%" >nul
    ) else (
        type nul > "%TRIAGE_OUT%"
    )
    goto :AfterTriage
)
if "%FRESH_MODE%"=="1" goto :RunFreshTriage
if not exist "%SAVES_DIR%\latest.txt" goto :RunFreshTriage
if "%FAST_MODE%"=="1" (
    copy /y "%SAVES_DIR%\latest.txt" "%TRIAGE_OUT%" >nul
    echo [+] Cached triage loaded ^(--fast^): %SAVES_DIR%\latest.txt
    goto :AfterTriage
)
echo.
echo ----------------------------------------------------------
if "%SELECTED_LANG%"=="en" (
    echo [?] Found previous triage report in saves\ folder.
    echo     [1] Load cached report immediately ^(Fast start, 5s default^)
    echo     [2] Run fresh diagnostics and create new report
) else (
    echo [?] Talaltam egy korabbi mentest a 'saves\' mappaban.
    echo     [1] Korabbi adatlap betoltese azonnal ^(Gyors inditas, 5s^)
    echo     [2] Uj felmeres futtatasa es uj saves\datetime.txt keszitese
)
echo ----------------------------------------------------------
choice /c 12 /n /t 5 /d 1 /m "Valasztas / Choice (1/2): "
if not errorlevel 2 (
    copy /y "%SAVES_DIR%\latest.txt" "%TRIAGE_OUT%" >nul
    goto :AfterTriage
)

:RunFreshTriage
echo [*] Running hardware and disk diagnostics...
call "%TRIAGE_BAT%" %TRIAGE_ARGS%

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
if "%FORCE_CPU%"=="0" (
    nvidia-smi >nul 2>&1
    if %ERRORLEVEL% EQU 0 set HAS_GPU_DRIVER=1
)
if "%FORCE_CPU%"=="0" if "%HAS_GPU_DRIVER%"=="0" (
    powershell -NoProfile -Command "$g = Get-CimInstance Win32_VideoController | Where-Object {$_.Name -notmatch 'Basic Display' -and $_.AdapterRAM -ge 1500000000}; if ($g) { exit 0 } else { exit 1 }" >nul 2>&1
    if %ERRORLEVEL% EQU 0 set HAS_GPU_DRIVER=1
)

if "%FORCE_CPU%"=="0" if "%HAS_GPU_DRIVER%"=="1" if exist "%SystemRoot%\System32\vulkan-1.dll" if exist "%LLAMA_VULKAN_EXE%" (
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
) else if %TOTAL_RAM_MB% GEQ 12000 (
    set CTX_SIZE=8192
    echo [*] Large RAM ^(>=12 GB^): context window expanded to 8192 tokens.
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
if %TOTAL_RAM_MB% GEQ 14000 (
    for /r "%MODELS_DIR%" %%F in (*26b*.gguf *14b*.gguf *12b*.gguf *8b*.gguf *7b*.gguf) do (
        set SELECTED_MODEL=%%F
        goto :FoundModel
    )
)
if %TOTAL_RAM_MB% GEQ 7500 (
    for /r "%MODELS_DIR%" %%F in (*8b*.gguf *7b*.gguf *4b*.gguf *3b*.gguf) do (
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

:: Interaktív modellválasztó menü (Windows paritás a Linux scripttel)
setlocal enabledelayedexpansion
set M_COUNT=0
set DEF_IDX=1
for /r "%MODELS_DIR%" %%F in (*.gguf) do (
    set /a M_COUNT+=1
    set "M_PATH[!M_COUNT!]=%%F"
    set "M_NAME[!M_COUNT!]=%%~nxF"
    if /i "%%F"=="%SELECTED_MODEL%" set DEF_IDX=!M_COUNT!
)
if !M_COUNT! GTR 1 (
    echo.
    echo ----------------------------------------------------------
    if "%SELECTED_LANG%"=="en" (
        echo Available AI models on USB drive:
    ) else (
        echo Elerheto AI modellek a pendrive-on:
    )
    for /l %%I in (1,1,!M_COUNT!) do (
        if %%I EQU !DEF_IDX! (
            echo   [%%I] !M_NAME[%%I]! ^(DEFAULT^)
        ) else (
            echo   [%%I] !M_NAME[%%I]!
        )
    )
    echo ----------------------------------------------------------
    set "USER_M_PICK="
    set /p USER_M_PICK="Valassz modellt / Select model (1-!M_COUNT!, Enter = !DEF_IDX!): "
    if defined USER_M_PICK (
        if defined M_PATH[!USER_M_PICK!] (
            for %%X in (!USER_M_PICK!) do set "NEW_MODEL=!M_PATH[%%X]!"
        )
    )
)
if not defined NEW_MODEL set "NEW_MODEL=%SELECTED_MODEL%"
endlocal & set "SELECTED_MODEL=%NEW_MODEL%"

echo [+] Model: %SELECTED_MODEL%

:SkipTriage
:: 5. Prompt és tömör, kulcs-maszkolt diagnosztikai kivonat előkészítése / Redacted summary prompt
type "%SYS_PROMPT_FILE%" > "%INIT_PROMPT%"
echo. >> "%INIT_PROMPT%"
echo. >> "%INIT_PROMPT%"
if "%SELECTED_LANG%"=="en" (
    echo CURRENT MACHINE CONCISE DIAGNOSTIC SUMMARY ^(WINDOWS PE^): >> "%INIT_PROMPT%"
) else (
    echo AKTUALIS GEP TOMOR DIAGNOSZTIKAI KIVONATA ^(WINDOWS PE^): >> "%INIT_PROMPT%"
)
set MAX_TRIAGE_LINES=85
if "%CTX_SIZE%"=="2048" set MAX_TRIAGE_LINES=45
if "%CTX_SIZE%"=="8192" set MAX_TRIAGE_LINES=130
if exist "%TRIAGE_OUT%" (
    powershell -NoProfile -Command "$lines = Get-Content '%TRIAGE_OUT%' -ErrorAction SilentlyContinue; $out = New-Object System.Collections.Generic.List[string]; $idx=0; foreach($l in $lines){ $idx++; if($l -match 'OA3xOriginalProductKey|Product Key|API'){ $l = ($l -replace ':.*',': [REDACTED_FOR_AI]') }; if($idx -le 36 -or $l -match 'Dirty|FAIL|Error|Unhealthy|SrtTrail|SecureBoot|BitLocker|CRITICAL|ALERT'){ $out.Add($l) }; if($out.Count -ge %MAX_TRIAGE_LINES%){ break } }; $out" >> "%INIT_PROMPT%" 2>nul
    if errorlevel 1 type "%TRIAGE_OUT%" >> "%INIT_PROMPT%"
)
echo. >> "%INIT_PROMPT%"
if "%SELECTED_LANG%"=="en" (
    echo Please communicate and respond with the user strictly in English. >> "%INIT_PROMPT%"
) else (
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
"%LLAMA_EXE%" -m "%SELECTED_MODEL%" --system-prompt-file "%INIT_PROMPT%" -c %CTX_SIZE% -ngl %GPU_LAYERS% -cnv --repeat-penalty 1.15 --repeat-last-n 128 --temp 0.35
popd
