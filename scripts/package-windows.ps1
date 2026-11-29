$ErrorActionPreference = "Stop"

$RootDir = Split-Path -Parent $PSScriptRoot
Set-Location $RootDir

Write-Host "==> Compiling main application (release)..."
cargo build --release

$DistDir = Join-Path $RootDir "dist"
$PortableDir = Join-Path $DistDir "portable"
New-Item -ItemType Directory -Force -Path $PortableDir | Out-Null

$MainExe = Join-Path $RootDir "target\release\app-oracion.exe"
$PortableExe = Join-Path $PortableDir "OracionConAmigos.exe"
Copy-Item $MainExe $PortableExe -Force

$DllCandidate = Get-ChildItem -Path (Join-Path $RootDir "target\release\build") -Filter "WebView2Loader.dll" -Recurse |
    Where-Object { $_.FullName -match "\\x64\\WebView2Loader\.dll$" } |
    Select-Object -First 1

if (-not $DllCandidate) {
    throw "Could not locate x64 WebView2Loader.dll under target\release\build"
}
Copy-Item $DllCandidate.FullName (Join-Path $PortableDir "WebView2Loader.dll") -Force

$PortableZip = Join-Path $DistDir "OracionConAmigos-Portable-win64.zip"
if (Test-Path $PortableZip) {
    Remove-Item $PortableZip -Force
}
Compress-Archive -Path (Join-Path $PortableDir "*") -DestinationPath $PortableZip -CompressionLevel Optimal

Write-Host "==> Compiling Windows Setup installer (release)..."
cargo build --manifest-path (Join-Path $RootDir "installer\Cargo.toml") --release

$SetupExe = Join-Path $RootDir "installer\target\release\OracionConAmigos-Setup.exe"
Copy-Item $SetupExe (Join-Path $DistDir "OracionConAmigos-Setup.exe") -Force

Write-Host "==> Windows packages ready in dist/:"
Get-ChildItem $DistDir -File | Select-Object Name, Length
