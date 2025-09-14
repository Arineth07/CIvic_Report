@echo off
echo Looking for Flutter installation...

REM Common Flutter installation paths
set FLUTTER_PATHS[0]=C:\flutter\bin\flutter.bat
set FLUTTER_PATHS[1]=C:\src\flutter\bin\flutter.bat
set FLUTTER_PATHS[2]=%USERPROFILE%\flutter\bin\flutter.bat
set FLUTTER_PATHS[3]=%LOCALAPPDATA%\flutter\bin\flutter.bat
set FLUTTER_PATHS[4]=C:\Program Files\flutter\bin\flutter.bat

REM Try to find Flutter
for /L %%i in (0,1,4) do (
    call set "FLUTTER_PATH=%%FLUTTER_PATHS[%%i]%%"
    if exist "!FLUTTER_PATH!" (
        echo Found Flutter at: !FLUTTER_PATH!
        echo Running: !FLUTTER_PATH! %*
        call "!FLUTTER_PATH!" %*
        goto :end
    )
)

echo Flutter not found in common locations.
echo Please install Flutter or add it to your PATH.
echo.
echo To install Flutter:
echo 1. Download from https://flutter.dev/docs/get-started/install/windows
echo 2. Extract to C:\flutter
echo 3. Add C:\flutter\bin to your PATH
echo.
echo Or run this command in PowerShell as Administrator:
echo [Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\flutter\bin", "Machine")

:end
pause

