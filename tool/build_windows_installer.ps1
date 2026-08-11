param(
    [string]$FlutterSdk = $env:FLUTTER_ROOT,
    [switch]$SkipBuild
)

$ErrorActionPreference = 'Stop'

$projectRoot = [System.IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$pubspec = Get-Content -LiteralPath (Join-Path $projectRoot 'pubspec.yaml') -Raw
$versionMatch = [regex]::Match($pubspec, '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+[0-9]+)?\s*$')
if (-not $versionMatch.Success) {
    throw 'Unable to read the package version from pubspec.yaml.'
}
$packageVersion = $versionMatch.Groups[1].Value
$flutterCandidates = @()
if ($FlutterSdk) {
    $flutterCandidates += Join-Path $FlutterSdk 'bin\flutter.bat'
}
$flutterCandidates += 'C:\Users\Hanhanha\AppData\Local\CodexTools\flutter-3.44.9\flutter\bin\flutter.bat'
$flutterCommand = Get-Command flutter.bat -ErrorAction SilentlyContinue
if ($flutterCommand) {
    $flutterCandidates += $flutterCommand.Source
}
$flutterBat = $flutterCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

$innoCandidates = @(
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 7\ISCC.exe'),
    'C:\Program Files\Inno Setup 7\ISCC.exe',
    'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
    'C:\Program Files\Inno Setup 6\ISCC.exe'
)
$iscc = $innoCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'

if (-not $SkipBuild -and -not $flutterBat) {
    throw 'Flutter SDK not found. Pass -FlutterSdk or add flutter.bat to PATH.'
}
if (-not $iscc) {
    throw 'Inno Setup 7 or 6 is not installed.'
}
if (-not (Test-Path -LiteralPath $vswhere)) {
    throw "Visual Studio locator not found: $vswhere"
}

$vsWithAtl = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.ATL -property installationPath
if (-not $vsWithAtl) {
    throw 'Visual Studio C++ ATL component is required for the Windows plugins.'
}

$shortRoot = $projectRoot
$createdJunction = $false
if ($projectRoot -match '[^\x00-\x7F]' -or $projectRoot.Length -gt 40) {
    $candidate = Join-Path ([System.IO.Path]::GetPathRoot($projectRoot)) 'zlm'
    if (Test-Path -LiteralPath $candidate) {
        $item = Get-Item -LiteralPath $candidate -Force
        $target = if ($item.Target) { [System.IO.Path]::GetFullPath([string]$item.Target[0]) } else { '' }
        if ($item.LinkType -ne 'Junction' -or $target.TrimEnd('\') -ne $projectRoot.TrimEnd('\')) {
            throw "Short build path is occupied by another target: $candidate"
        }
    } else {
        New-Item -ItemType Junction -Path $candidate -Target $projectRoot | Out-Null
        $createdJunction = $true
    }
    $shortRoot = $candidate
}

try {
    if (-not $SkipBuild) {
        Push-Location $shortRoot
        try {
            & $flutterBat --no-version-check build windows --release
            if ($LASTEXITCODE -ne 0) { throw 'Flutter Windows release build failed.' }
        } finally {
            Pop-Location
        }
    }

    $releaseDir = Join-Path $projectRoot 'build\windows\x64\runner\Release'
    $appExe = Join-Path $releaseDir 'zhuanleme.exe'
    if (-not (Test-Path -LiteralPath $appExe)) {
        throw "Windows release executable not found: $appExe"
    }

    $vcRedistRoot = Join-Path $vsWithAtl 'VC\Redist\MSVC'
    $crtDirectory = Get-ChildItem -LiteralPath $vcRedistRoot -Directory |
        Sort-Object Name -Descending |
        ForEach-Object {
            Get-ChildItem -LiteralPath (Join-Path $_.FullName 'x64') -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -like 'Microsoft.VC*.CRT' } |
                Select-Object -First 1
        } |
        Select-Object -First 1
    if (-not $crtDirectory) {
        throw "Official x64 Visual C++ runtime directory not found below: $vcRedistRoot"
    }

    $runtimeFiles = @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')
    foreach ($runtimeFile in $runtimeFiles) {
        $source = Join-Path $crtDirectory.FullName $runtimeFile
        if (-not (Test-Path -LiteralPath $source)) {
            throw "Required Visual C++ runtime is missing: $source"
        }
        Copy-Item -LiteralPath $source -Destination (Join-Path $releaseDir $runtimeFile) -Force
    }

    & $iscc (Join-Path $projectRoot 'installer\zhuanleme.iss')
    if ($LASTEXITCODE -ne 0) { throw 'Windows installer compilation failed.' }

    $installer = Get-ChildItem -LiteralPath (Join-Path $projectRoot 'dist\windows') -Filter "*-Setup-$packageVersion.exe" |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if (-not $installer) {
        throw "Installer output matching version $packageVersion was not found."
    }
    $hash = Get-FileHash -LiteralPath $installer.FullName -Algorithm SHA256
    Write-Output "Installer: $($installer.FullName)"
    Write-Output "SHA256: $($hash.Hash)"
} finally {
    if ($createdJunction -and (Test-Path -LiteralPath $shortRoot)) {
        $item = Get-Item -LiteralPath $shortRoot -Force
        $target = if ($item.Target) { [System.IO.Path]::GetFullPath([string]$item.Target[0]) } else { '' }
        if ($item.LinkType -eq 'Junction' -and $target.TrimEnd('\') -eq $projectRoot.TrimEnd('\')) {
            Remove-Item -LiteralPath $shortRoot -Force
        }
    }
}
