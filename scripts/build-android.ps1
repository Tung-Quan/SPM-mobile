param(
    [string]$ApiBaseUrl = '',
    [switch]$Release,
    [switch]$SplitPerAbi
)

$ErrorActionPreference = 'Stop'
$workspace = Split-Path -Parent $PSScriptRoot
$previousWindows = $env:FLUTTER_WINDOWS
$previousLinux = $env:FLUTTER_LINUX

# Android builds do not need desktop plugin symlinks. Scope this override to
# the current process; leave Windows Developer Mode and Flutter config alone.
$env:FLUTTER_WINDOWS = 'false'
$env:FLUTTER_LINUX = 'false'
Push-Location $workspace
try {
    flutter pub get --enforce-lockfile
    if ($LASTEXITCODE -ne 0) { throw 'Flutter dependency/plugin registration failed.' }
    $buildArgs = @('build', 'apk', '--no-pub')
    if ($Release) { $buildArgs += '--release' } else { $buildArgs += '--debug' }
    if ($SplitPerAbi) { $buildArgs += '--split-per-abi' }
    if ($ApiBaseUrl) { $buildArgs += "--dart-define=API_BASE_URL=$ApiBaseUrl" }
    & flutter @buildArgs
    if ($LASTEXITCODE -ne 0) { throw 'Android APK build failed.' }
} finally {
    Pop-Location
    $env:FLUTTER_WINDOWS = $previousWindows
    $env:FLUTTER_LINUX = $previousLinux
}
