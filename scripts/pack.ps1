<#
.SYNOPSIS
  Builds the release zips in dist\:
    stay-fullscreen-<version>.zip   the extension, for the Chrome Web Store
    stay-fullscreen-setup.zip       the one-time Windows setup scripts

.DESCRIPTION
  The extension zip holds only the files the extension needs at runtime. The
  setup scripts, docs and repository files are left out.
#>
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$root     = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content -Raw -LiteralPath (Join-Path $root 'manifest.json') | ConvertFrom-Json
$dist     = Join-Path $root 'dist'
New-Item -ItemType Directory -Force -Path $dist | Out-Null

# Zips the given repo-relative files and folders. Entry names are relative to
# $base and get $prefix in front.
function New-Zip([string]$name, [string[]]$include, [string]$base = $root, [string]$prefix = '') {
  $zipPath = Join-Path $dist $name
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
      $entry = $prefix + $file.FullName.Substring($base.Length + 1).Replace('\', '/')
      [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $entry, 'Optimal') | Out-Null
      Write-Host "  $entry"
    }
  } finally {
    $zip.Dispose()
  }
  Write-Host "Packed $($files.Count) files into $zipPath" -ForegroundColor Green
}

New-Zip "stay-fullscreen-$($manifest.version).zip" `
  'manifest.json', 'background.js', 'defaults.js', 'options.html', 'options.js', '_locales', 'icons'

New-Zip 'stay-fullscreen-setup.zip' 'setup' (Join-Path $root 'setup') 'stay-fullscreen-setup/'
