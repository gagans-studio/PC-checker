@echo off
setlocal
title USB data migration (copy DATA only, read-only on this PC)

echo ============================================================
echo  USB migration  -  copies your DATA folders only
echo.
echo  Copies      : Desktop / Documents / Pictures / Videos /
echo                Music / Downloads / Saved Games
echo  Never copies: exe msi msix zip 7z rar iso js jse vbs bat
echo                cmd lnk scr ps1 hta jar
echo                AppData / Program Files / ProgramData
echo                OneDrive / Dropbox / Google Drive
echo.
echo  This PC is only READ from. Nothing is deleted or changed.
echo ============================================================
echo.

echo [1] Type the USB drive letter exactly like this:  E:
set /p DEST=Drive letter: 
if "%DEST%"=="" ( echo Cancelled. & pause & exit /b )
if not exist "%DEST%\" ( echo %DEST% is not available. Check the letter in Explorer. & pause & exit /b )

set LOG=%DEST%\migrate_%COMPUTERNAME%.log
echo.
echo [2] Destination: %DEST%\backup\    (log: %LOG%)
echo.
if not exist "%DEST%\backup" mkdir "%DEST%\backup"

call :copy "Desktop"
call :copy "Documents"
call :copy "Pictures"
call :copy "Videos"
call :copy "Music"
call :copy "Downloads"
call :copy "Saved Games"

echo.
echo ============================================================
echo  Risky file types found in your folders (NOT copied)
echo ============================================================
for %%E in (exe msi zip 7z rar iso js vbs bat cmd lnk scr ps1 hta) do call :list "%~E"
echo.
echo ============================================================
echo  Done. Log: %LOG%
echo.
echo  NEXT STEPS
echo   1. Safely eject the USB (taskbar -^> eject).
echo   2. Do NOT initialize / reset / discard this PC yet.
echo      Keep the original data until you have verified the copy
echo      on the new PC.
echo   3. On the NEW PC: copy the files into a quarantine folder,
echo      run a FULL scan, then move them where you want them.
echo ============================================================
pause
exit /b

:copy
set SRC=%USERPROFILE%\%~1
set DSTDIR=%DEST%\backup\%~1
if not exist "%SRC%" ( echo   [skip] not found : %~1 & exit /b )
if not exist "%DSTDIR%" mkdir "%DSTDIR%"
echo   [copy] %~1
robocopy "%SRC%" "%DSTDIR%" /E /XJ /R:1 /W:1 /NP /NDL /XF *.exe *.msi *.msix *.zip *.7z *.rar *.iso *.js *.jse *.vbs *.bat *.cmd *.lnk *.scr *.ps1 *.hta *.jar *.img *.vhd *.bak /XD "$RECYCLE.BIN" "System Volume Information" OneDrive Dropbox Google* node_modules .git /LOG+:"%LOG%"
if errorlevel 8 ( echo   [ERROR] %~1  (robocopy code %ERRORLEVEL%) ) else ( echo   [ok]    %~1 )
exit /b

:list
dir /s /b "%USERPROFILE%\Desktop\*.%~1" 2>nul
dir /s /b "%USERPROFILE%\Documents\*.%~1" 2>nul
dir /s /b "%USERPROFILE%\Downloads\*.%~1" 2>nul
exit /b
