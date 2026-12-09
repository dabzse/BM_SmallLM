@echo off
chcp 65001 >nul
:: ==============================================================================
:: BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Bővített Windows PE Triage & Szerviz Adatlap Készítő
:: BM_SmallLM :: SysAdmin Rescue + offline AI Assistant - Advanced Windows PE Triage & Hardware Diagnostic Engine
:: 
:: HU: Ha nincs merevlemez a gépben, kizárólag a pendrive 'saves\datetime.txt' fájljába ment!
:: EN: If no internal drive exists, saves strictly to USB 'saves\datetime.txt'!
:: ==============================================================================

set SCRIPT_DIR=%~dp0
set BASE_DIR=%SCRIPT_DIR%..
set SAVES_DIR=%BASE_DIR%\saves
if not exist "%SAVES_DIR%" mkdir "%SAVES_DIR%" 2>nul

set COPY_TO_DISK=0
set NO_SECRETS=0
for %%A in (%*) do (
    if /i "%%~A"=="--copy-to-disk" set COPY_TO_DISK=1
    if /i "%%~A"=="/copy-to-disk" set COPY_TO_DISK=1
    if /i "%%~A"=="--no-secrets" set NO_SECRETS=1
    if /i "%%~A"=="/no-secrets" set NO_SECRETS=1
)

set OUT_FILE=%TEMP%\sysadmin_triage_win.txt
del "%OUT_FILE%" 2>nul

echo ================================================================================ > "%OUT_FILE%"
echo           SZERVIZ ÉS GÉP DIAGNOSZTIKAI ADATLAP / SERVICE & HARDWARE REPORT >> "%OUT_FILE%"
echo ================================================================================ >> "%OUT_FILE%"
echo Dátum / Date: %date% %time% >> "%OUT_FILE%"

echo. >> "%OUT_FILE%"
echo --- GÉP AZONOSÍTÓK ÉS SOROZATSZÁMOK / MACHINE IDENTIFIERS ^& SERIALS --- >> "%OUT_FILE%"
wmic bios get serialnumber,manufacturer,smbiosbiosversion /format:list >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_BIOS | Select-Object SerialNumber,Manufacturer,SMBIOSBIOSVersion | Format-List" >> "%OUT_FILE%" 2>nul
wmic csproduct get name,identifyingnumber,uuid /format:list >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_ComputerSystemProduct | Select-Object Name,IdentifyingNumber,UUID | Format-List" >> "%OUT_FILE%" 2>nul
wmic baseboard get product,serialnumber /format:list >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_BaseBoard | Select-Object Product,SerialNumber | Format-List" >> "%OUT_FILE%" 2>nul

echo. >> "%OUT_FILE%"
echo --- BEÁGYAZOTT GYÁRI WINDOWS LICENCKULCS (MSDM) / OEM WINDOWS KEY --- >> "%OUT_FILE%"
if "%NO_SECRETS%"=="1" (
    echo [i] Kihagyva ^(--no-secrets^) / Skipped due to --no-secrets. >> "%OUT_FILE%"
) else (
    wmic path softwarelicensingservice get OA3xOriginalProductKey /format:list >> "%OUT_FILE%" 2>nul
    powershell -NoProfile -Command "(Get-CimInstance -Query 'select * from SoftwareLicensingService').OA3xOriginalProductKey" >> "%OUT_FILE%" 2>nul
)

echo. >> "%OUT_FILE%"
echo --- PROCESSZOR (CPU) / PROCESSOR --- >> "%OUT_FILE%"
wmic cpu get name,NumberOfCores,NumberOfLogicalProcessors,MaxClockSpeed /format:list >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors,MaxClockSpeed | Format-List" >> "%OUT_FILE%" 2>nul

echo. >> "%OUT_FILE%"
echo --- MEMÓRIAMODULOK (RAM CHIPEK BONTÁSA) / PHYSICAL MEMORY MODULES --- >> "%OUT_FILE%"
wmic memorychip get BankLabel,DeviceLocator,Capacity,Speed,Manufacturer,PartNumber,SerialNumber /format:table >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_PhysicalMemory | Select-Object BankLabel,DeviceLocator,Capacity,Speed,Manufacturer,PartNumber,SerialNumber | Format-Table -AutoSize" >> "%OUT_FILE%" 2>nul
wmic OS get TotalVisibleMemorySize,FreePhysicalMemory /format:list >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_OperatingSystem | Select-Object TotalVisibleMemorySize,FreePhysicalMemory | Format-List" >> "%OUT_FILE%" 2>nul

echo. >> "%OUT_FILE%"
echo --- GRAFIKUS VEZÉRLŐK (GPU) ÉS VRAM / GRAPHICS CONTROLLERS ^& VRAM --- >> "%OUT_FILE%"
wmic path win32_VideoController get Name,AdapterRAM,DriverVersion,VideoProcessor /format:table >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_VideoController | Select-Object Name,AdapterRAM,DriverVersion,VideoProcessor | Format-Table -AutoSize" >> "%OUT_FILE%" 2>nul

echo. >> "%OUT_FILE%"
echo --- HÁLÓZATI CSATOLÓK ÉS FIZIKAI MAC CÍMEK / NETWORK ^& PHYSICAL MAC --- >> "%OUT_FILE%"
getmac /v /fo list >> "%OUT_FILE%" 2>nul
wmic nic where "PhysicalAdapter=True" get Name,MACAddress,Speed /format:table >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_NetworkAdapter -Filter 'PhysicalAdapter=True' | Select-Object Name,MACAddress,Speed | Format-Table -AutoSize" >> "%OUT_FILE%" 2>nul

echo. >> "%OUT_FILE%"
echo ================================================================================ >> "%OUT_FILE%"
echo (Részletes technikai és lemezadatok lejjebb / Detailed logs below) >> "%OUT_FILE%"
echo. >> "%OUT_FILE%"
echo === S.M.A.R.T. ÉS FIZIKAI LEMEZ ÁLLAPOT / PHYSICAL DISK STATUS === >> "%OUT_FILE%"
wmic diskdrive get model,status,statusinfo,size,serialnumber /format:table >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_DiskDrive | Select-Object Model,Status,Size,SerialNumber | Format-Table -AutoSize" >> "%OUT_FILE%" 2>nul
powershell -NoProfile -Command "Get-PhysicalDisk | Select-Object DeviceId, FriendlyName, MediaType, OperationalStatus, HealthStatus | Format-Table -AutoSize" >> "%OUT_FILE%" 2>nul

echo. >> "%OUT_FILE%"
echo === KÖTETEK SZABAD HELYE ÉS FÁJLRENDSZERE / VOLUMES ^& FREE SPACE === >> "%OUT_FILE%"
wmic logicaldisk get caption,description,freespace,size,filesystem,volumename /format:table >> "%OUT_FILE%" 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_LogicalDisk | Select-Object Caption,Description,FreeSpace,Size,FileSystem,VolumeName | Format-Table -AutoSize" >> "%OUT_FILE%" 2>nul

set DISK_WRITE_RISKY=0
echo. >> "%OUT_FILE%"
echo === DIRTY VOLUME (LEZÁRATLAN / SÉRÜLT PARTÍCIÓK) / DIRTY VOLUMES === >> "%OUT_FILE%"
for %%D in (C D E F G H) do (
    if exist %%D:\ (
        fsutil dirty query %%D: >> "%OUT_FILE%" 2>nul
        fsutil dirty query %%D: 2>nul | findstr /v /i "not dirty" | findstr /i "dirty" >nul && set DISK_WRITE_RISKY=1
    )
)
powershell -NoProfile -Command "if (Get-PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.HealthStatus -ne 'Healthy' }) { exit 1 } else { exit 0 }" >nul 2>&1
if errorlevel 1 set DISK_WRITE_RISKY=1

echo. >> "%OUT_FILE%"
echo === WINDOWS BOOT JAVÍTÁSI NAPLÓ (SrtTrail.txt) / STARTUP REPAIR LOG === >> "%OUT_FILE%"
set FOUND_SRT=0
for %%D in (C D E F G H) do (
    if exist "%%D:\Windows\System32\Logfiles\Srt\SrtTrail.txt" (
        set FOUND_SRT=1
        echo Forrás / Source: %%D:\Windows\System32\Logfiles\Srt\SrtTrail.txt >> "%OUT_FILE%"
        powershell -NoProfile -Command "Get-Content '%%D:\Windows\System32\Logfiles\Srt\SrtTrail.txt' -ErrorAction SilentlyContinue | Where-Object { $_.Trim() -ne '' } | Select-Object -Last 25" >> "%OUT_FILE%" 2>nul
    )
)
if "%FOUND_SRT%"=="0" echo [i] Nem található SrtTrail.txt napló / No SrtTrail.txt found. >> "%OUT_FILE%"

echo. >> "%OUT_FILE%"
echo === LEMEZPARTÍCIÓK ÉS KÖTETEK (DISKPART) / PARTITIONS (DISKPART) === >> "%OUT_FILE%"
set DISKPART_SCRIPT=%TEMP%\dp_temp.txt
echo list disk > "%DISKPART_SCRIPT%"
echo list volume >> "%DISKPART_SCRIPT%"
diskpart /s "%DISKPART_SCRIPT%" >> "%OUT_FILE%" 2>nul
del "%DISKPART_SCRIPT%" 2>nul

echo. >> "%OUT_FILE%"
echo === BOOT CONFIGURATION (BCDEDIT ^& SECURE BOOT) === >> "%OUT_FILE%"
powershell -NoProfile -Command "try { 'SecureBootUEFI: ' + (Confirm-SecureBootUEFI) } catch { 'SecureBootUEFI: N/A (Legacy or unsupported)' }" >> "%OUT_FILE%" 2>nul
bcdedit /enum all >> "%OUT_FILE%" 2>nul

echo. >> "%OUT_FILE%"
echo === BITLOCKER ÁLLAPOT / BITLOCKER STATUS === >> "%OUT_FILE%"
manage-bde -status >> "%OUT_FILE%" 2>nul

echo. >> "%OUT_FILE%"
echo === HÁLÓZAT RÉSZLETESEN (IPCONFIG) / NETWORK DETAILS (IPCONFIG) === >> "%OUT_FILE%"
ipconfig /all >> "%OUT_FILE%" 2>nul

echo. >> "%OUT_FILE%"
echo === DIAGNOSZTIKA VÉGE / END OF TRIAGE === >> "%OUT_FILE%"

:: HU: 1. Nyelvtől független időbélyeg (YYYY-MM-DD_HH-MM-SS) és mentés a pendrive-ra
:: EN: 1. Locale-independent timestamp and guaranteed persistent save to USB
set DATETIME_STR=
for /f "usebackq delims=" %%T in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'" 2^>nul`) do set DATETIME_STR=%%T
if "%DATETIME_STR%"=="" (
    for /f "tokens=2 delims==" %%L in ('wmic os get LocalDateTime /value 2^>nul ^| find "="') do set LDT=%%L
)
if "%DATETIME_STR%"=="" if defined LDT (
    set DATETIME_STR=%LDT:~0,4%-%LDT:~4,2%-%LDT:~6,2%_%LDT:~8,2%-%LDT:~10,2%-%LDT:~12,2%
)
if "%DATETIME_STR%"=="" set DATETIME_STR=winpe_report

set SAVE_FILE=%SAVES_DIR%\%DATETIME_STR%.txt
set LATEST_FILE=%SAVES_DIR%\latest.txt

copy /y "%OUT_FILE%" "%SAVE_FILE%" >nul 2>&1
copy /y "%OUT_FILE%" "%LATEST_FILE%" >nul 2>&1
echo [+] SIKER / SUCCESS: Az adatlap elmentve / Report saved: %SAVE_FILE%

:: HU: 2. Offline SOFTWARE Registry kaptár mentése és opcionális másolat a belső lemezre (CSAK --copy-to-disk esetén és ha nem hibás/dirty!)
:: EN: 2. Backup raw SOFTWARE hive and optionally copy report to internal disk (ONLY with --copy-to-disk and healthy/clean disks!)
set SAVED_TO_DISK=0
for %%D in (C D E F G H) do (
    if "%NO_SECRETS%"=="0" if exist "%%D:\Windows\System32\config\SOFTWARE" (
        copy /y "%%D:\Windows\System32\config\SOFTWARE" "%SAVES_DIR%\SOFTWARE_hive.bak" >nul 2>&1
    )
    if "%COPY_TO_DISK%"=="1" if "%DISK_WRITE_RISKY%"=="0" if exist "%%D:\Windows" (
        copy /y "%OUT_FILE%" "%%D:\Gep_Diagnosztika_es_Kulcsok.txt" >nul 2>&1
        if exist "%%D:\Gep_Diagnosztika_es_Kulcsok.txt" (
            echo [+] Másolat elmentve / Copy saved: %%D:\Gep_Diagnosztika_es_Kulcsok.txt
            set SAVED_TO_DISK=1
        )
        for /d %%U in ("%%D:\Users\*") do (
            if exist "%%U\Desktop" (
                copy /y "%OUT_FILE%" "%%U\Desktop\Gep_Diagnosztika_es_Kulcsok.txt" >nul 2>&1
                echo [+] Másolat kihelyezve az Asztalra / Desktop copy: %%U\Desktop\Gep_Diagnosztika_es_Kulcsok.txt
                set SAVED_TO_DISK=1
            )
        )
    )
)
if "%NO_SECRETS%"=="0" if not exist "%SAVES_DIR%\SOFTWARE_hive.bak" (
    reg save HKLM\SOFTWARE "%SAVES_DIR%\SOFTWARE_hive.bak" /y >nul 2>&1
)
if "%NO_SECRETS%"=="0" if exist "%SAVES_DIR%\SOFTWARE_hive.bak" (
    echo [+] Registry SOFTWARE hive mentve / backed up: %SAVES_DIR%\SOFTWARE_hive.bak
)

if "%SAVED_TO_DISK%"=="0" (
    if "%COPY_TO_DISK%"=="1" if "%DISK_WRITE_RISKY%"=="1" (
        echo [!] BIZTONSÁGI VÉDELEM / SAFETY LOCK: Belső lemezre írás letiltva ^(dirty kötet vagy lemezhiba miatt^)!
    ) else if "%COPY_TO_DISK%"=="0" (
        echo [i] Biztonsági alapértelmezés: belső lemezre írás kihagyva ^(--copy-to-disk nélkül^).
    ) else (
        echo [i] Nincs elérhető belső lemez / No internal disk available.
    )
    echo     Mentés kizárólag a pendrive-on / Saved strictly to USB: %SAVE_FILE%
)

echo [+] Windows diagnosztika kész / Windows triage finished.
