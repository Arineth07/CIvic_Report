# PowerShell script to find and run Flutter
Write-Host "Looking for Flutter installation..." -ForegroundColor Green

# Common Flutter installation paths
$flutterPaths = @(
    "C:\flutter\bin\flutter.bat",
    "C:\src\flutter\bin\flutter.bat",
    "$env:USERPROFILE\flutter\bin\flutter.bat",
    "$env:LOCALAPPDATA\flutter\bin\flutter.bat",
    "C:\Program Files\flutter\bin\flutter.bat",
    "C:\Program Files (x86)\flutter\bin\flutter.bat"
)

# Try to find Flutter
foreach ($path in $flutterPaths) {
    if (Test-Path $path) {
        Write-Host "Found Flutter at: $path" -ForegroundColor Green
        Write-Host "Running: $path $args" -ForegroundColor Yellow
        & $path $args
        exit $LASTEXITCODE
    }
}

# If not found, try to find it in PATH
try {
    $flutterInPath = Get-Command flutter -ErrorAction SilentlyContinue
    if ($flutterInPath) {
        Write-Host "Found Flutter in PATH: $($flutterInPath.Source)" -ForegroundColor Green
        Write-Host "Running: flutter $args" -ForegroundColor Yellow
        & flutter $args
        exit $LASTEXITCODE
    }
} catch {
    # Flutter not in PATH
}

Write-Host "Flutter not found!" -ForegroundColor Red
Write-Host ""
Write-Host "Please install Flutter or add it to your PATH:" -ForegroundColor Yellow
Write-Host "1. Download from https://flutter.dev/docs/get-started/install/windows" -ForegroundColor Cyan
Write-Host "2. Extract to C:\flutter" -ForegroundColor Cyan
Write-Host "3. Add C:\flutter\bin to your PATH" -ForegroundColor Cyan
Write-Host ""
Write-Host "Or run this command in PowerShell as Administrator:" -ForegroundColor Yellow
Write-Host '[Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\flutter\bin", "Machine")' -ForegroundColor Cyan
Write-Host ""
Write-Host "After installing Flutter, run:" -ForegroundColor Green
Write-Host "flutter doctor" -ForegroundColor White
Write-Host "flutter pub get" -ForegroundColor White
Write-Host "flutter run" -ForegroundColor White

