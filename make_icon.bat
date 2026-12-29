@echo off
setlocal

:: Use first argument if provided, otherwise default to app.png in script directory
set "SRC=%~1"
if "%SRC%"=="" set "SRC=%~dp0app.png"

if not exist "%SRC%" (
    echo [ERROR] Source image not found: "%SRC%"
    exit /b 1
)

for %%F in ("%SRC%") do set "OUT=%%~dpnF.ico"

:: Verify magick.exe is available on PATH
where magick.exe >nul 2>&1
if errorlevel 1 (
    echo [ERROR] magick.exe not found in PATH. Install ImageMagick or add it to PATH.
    exit /b 1
)

:: Generate 32-bit RGBA multi-resolution .ico (256px max per ICO spec)
magick.exe "%SRC%" -background none -define icon:auto-resize=256,128,64,48,32,24,16 "%OUT%"
if errorlevel 1 (
    echo [ERROR] ImageMagick failed to generate "%OUT%".
    exit /b 1
)

echo Created "%OUT%":
magick.exe identify "%OUT%"
endlocal
