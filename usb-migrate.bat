@echo off
setlocal
title USB data migration - copy DATA only (this PC is read-only)

echo ============================================================
echo  USB data migration
echo.
echo  Copies, from %%USERPROFILE%% and from %%USERPROFILE%%\OneDrive* :
echo    Desktop Documents Pictures Videos Music Downloads "Saved Games"
echo      normal folders      -^> USB:\backup\^<folder^>
echo      OneDrive-moved ones -^> USB:\backup\^<folder^>_OneDrive
echo.
echo  NEVER copied - EXECUTABLES / ARCHIVES:
echo    exe msi msix bat cmd ps1 vbs js jse hta scr lnk jar
echo    zip 7z rar iso img vhd bak
echo  NEVER copied - FOLDERS:
echo    AppData  Program Files  ProgramData
echo    $RECYCLE.BIN  System Volume Information
echo    "Google Drive"  node_modules  .git
echo.
echo  This PC is only READ. Nothing is deleted or changed.
echo  Cloud-only files (cloud icon = no local copy) are NOT copied.
echo  Re-download those on the new PC. A Google Drive folder with a
echo  non-English name may still be copied as-is - check it after.
echo ============================================================
echo.

echo [1] USB drive letter - type it like:  E:
set /p DEST=Drive letter: 
if "%DEST%"=="" ( echo Cancelled. & pause & exit /b )
if not "%DEST:~1,1%"==":" set DEST=%DEST%:
set DEST=%DEST:\=%
if not exist "%DEST%\" ( echo "%DEST%" is not available. Check the letter in Explorer. & pause & exit /b )

set LOG=%DEST%\migrate_%COMPUTERNAME%.log
echo.
echo [2] Destination: %DEST%\backup\   (log: %LOG%)
if not exist "%DEST%\backup" mkdir "%DEST%\backup"
echo.

for %%F in (Desktop Documents Pictures Videos Music Downloads "Saved Games") do call :copy "%%~F"

echo.
echo ============================================================
echo  Risky file types found above (NOT copied - just listed)
echo ============================================================
call :listroot "%USERPROFILE%"
for /d %%D in ("%USERPROFILE%\OneDrive*") do call :listroot "%%~fD"
echo.
echo ============================================================
echo  Done. Log: %LOG%
echo.
echo  NEXT STEPS
echo   1. Compare COUNTS: right-click each source folder, then the
echo      matching folder on the USB, and check "Contains".
echo   2. Eject the USB safely (taskbar -^> eject).
echo   3. Do NOT initialize / reset / discard this PC yet.
echo   4. On the NEW PC: put the copy in a quarantine folder, run a
echo      FULL scan, then move the files where you want them.
echo ============================================================
pause
exit /b

:copy
set DSTDIR=%DEST%\backup\%~1
call :one "%USERPROFILE%\%~1" "%DSTDIR%"
for /d %%D in ("%USERPROFILE%\OneDrive*") do call :one "%%~fD\%~1" "%DSTDIR%_OneDrive"
exit /b

:one
if not exist "%~1" ( echo   [skip] not found : %~1 & exit /b )
if not exist "%~2" mkdir "%~2"
echo   [copy] %~1
robocopy "%~1" "%~2" /E /XJ /R:1 /W:1 /NP /NDL /XF *.exe *.msi *.msix *.zip *.7z *.rar *.iso *.img *.vhd *.bak *.js *.jse *.vbs *.bat *.cmd *.lnk *.scr *.ps1 *.hta *.jar /XD "$RECYCLE.BIN" "System Volume Information" "Google Drive" node_modules .git /LOG+:"%LOG%"
if errorlevel 8 ( echo   [ERROR] %~1  (robocopy code %ERRORLEVEL%) ) else ( echo   [ok]    %~1 )
exit /b

:listroot
dir /s /b "%~1\Desktop" "%~1\Documents" "%~1\Downloads" "%~1\Pictures" "%~1\Videos" "%~1\Music" "%~1\Saved Games" 2>nul | findstr /i /e ".exe .msi .msix .bat .cmd .ps1 .vbs .js .jse .hta .scr .lnk .jar .iso .zip .7z .rar"
exit /b
