<#
.SYNOPSIS
  Packs the extension into dist\stay-fullscreen-<version>.zip for the
  Chrome Web Store.

.DESCRIPTION
  Only the files the extension needs at runtime go into the zip. The setup
  scripts, docs and repository files are left out.
#>
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$root     = Split-Path -Parent $PSScriptRoot
$include  = 'manifest.json', 'background.js', 'defaults.js', 'options.html', 'options.js', '_locales', 'icons'
$manifest = Get-Content -Raw -LiteralPath (Join-Path $root 'manifest.json') | ConvertFrom-Json
$dist     = Join-Path $root 'dist'
$zipPath  = Join-Path $dist "stay-fullscreen-$($manifest.version).zip"

New-Item -ItemType Directory -Force -Path $dist | Out-Null
if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath }

$files = foreach ($item in $include) {
  $path = Join-Path $root $item
  if (-not (Test-Path -LiteralPath $path)) { throw "Missing: $item" }
  Get-ChildItem -LiteralPath $path -File -Recurse
}

$zip = [System.IO.Compression.ZipFile]::Open($zipPath, 'Create')
try {
  foreach ($file in $files) {
    # Zip entries need forward slashes, also when packed on Windows.
    $entry = $file.FullName.Substring($root.Length + 1).Replace('\', '/')
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $entry, 'Optimal') | Out-Null
    Write-Host "  $entry"
  }
} finally {
  $zip.Dispose()
}

Write-Host "Packed $($files.Count) files into $zipPath" -ForegroundColor Green
