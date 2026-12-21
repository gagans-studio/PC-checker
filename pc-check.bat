@echo off
setlocal
cd /d "%~dp0"
echo ============================================================
echo  PC check (READ ONLY)  -  no internet needed
echo  Result: pc-check-^<PCNAME^>-^<TIME^>.txt in this folder
echo ============================================================
echo.
echo Running... (may take 1-2 minutes)
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p='%~dp0pc-check.ps1'; $o=Join-Path $env:TEMP 'pc-check-run.ps1'; [IO.File]::WriteAllText($o,[IO.File]::ReadAllText($p,[Text.Encoding]::UTF8),(New-Object Text.UTF8Encoding($true))); & $o -OutDir '%~dp0'; Remove-Item $o -Force"
echo.
echo Done. The report opens in Notepad.
pause
