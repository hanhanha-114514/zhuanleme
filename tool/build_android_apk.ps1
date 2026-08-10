$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$flutterBat = 'C:\Users\Hanhanha\AppData\Local\CodexTools\flutter-3.44.9\flutter\bin\flutter.bat'

if (-not (Test-Path -LiteralPath $flutterBat)) {
    throw "Flutter SDK not found: $flutterBat"
}

Push-Location $projectRoot
try {
    & $flutterBat --no-version-check build apk --release
    if ($LASTEXITCODE -ne 0) { throw 'Android release APK build failed.' }
} finally {
    Pop-Location
}
