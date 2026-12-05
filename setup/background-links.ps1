<#
.SYNOPSIS
  Makes links from other apps open as background tabs in Chromium browsers
  (Chrome, Brave, Edge, ...) so a fullscreen video is not interrupted.

.DESCRIPTION
  Adds the --open-in-background switch (Chromium 157+) to the link-handler
  command of every installed Chromium browser, for the current Windows user
  only. It writes a per-user override under HKCU\Software\Classes\<ProgId>,
  which takes precedence over the machine-wide entry. No admin rights needed.

  -Undo removes exactly what this script added.
  -DryRun only shows what would change.

  If links start interrupting fullscreen again after a browser update or
  after re-setting the default browser, just run it again.
#>
param(
  [switch]$Undo,
  [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$Switch   = '--open-in-background'
$Marker   = 'StayFullscreen'   # value written next to our override, used by -Undo
$MinMajor = 157

function Get-ChromiumProgIds {
  $ids = [ordered]@{}
  $roots = 'HKCU:\Software\Clients\StartMenuInternet',
           'HKLM:\Software\Clients\StartMenuInternet',
           'HKLM:\Software\WOW6432Node\Clients\StartMenuInternet'
  foreach ($root in $roots) {
    if (-not (Test-Path $root)) { continue }
    foreach ($client in Get-ChildItem $root) {
      $assoc = Join-Path $client.PSPath 'Capabilities\URLAssociations'
      if (-not (Test-Path $assoc)) { continue }
      $props = Get-ItemProperty $assoc
      foreach ($proto in 'https', 'http') {
        $id = $props.$proto
        if ($id -and -not $ids.Contains($id)) { $ids[$id] = $client.PSChildName }
      }
    }
  }
  $ids
}

function Get-OpenCommand([string]$progId) {
  $key = "Registry::HKEY_CLASSES_ROOT\$progId\shell\open\command"
  if (-not (Test-Path -LiteralPath $key)) { return $null }
  (Get-Item -LiteralPath $key).GetValue('')
}

function Get-MajorVersion([string]$command) {
  if ($command -notmatch '^\s*"([^"]+)"') { return $null }
  $exe = $Matches[1]
  if (-not (Test-Path -LiteralPath $exe)) { return $null }
  $v = (Get-Item -LiteralPath $exe).VersionInfo.ProductVersion
  if ($v -match '^(\d+)\.') { return [int]$Matches[1] }
  $null
}

function Write-Action([string]$text) {
  if ($DryRun) { Write-Host "  [dry run] $text" -ForegroundColor DarkYellow }
  else { Write-Host "  $text" -ForegroundColor Green }
}

function Enable-Switch([string]$progId, [string]$name) {
  $command = Get-OpenCommand $progId
  if (-not $command -or $command -notmatch '--single-argument') {
    return   # not a Chromium browser (Firefox etc.)
  }
  Write-Host "$name ($progId)"
  if ($command -match [regex]::Escape($Switch)) { Write-Host '  already enabled'; return }

  $major = Get-MajorVersion $command
  if ($null -eq $major) { Write-Host '  skipped: could not read the browser version' -ForegroundColor Yellow; return }
  if ($major -lt $MinMajor) {
    Write-Host "  skipped: version $major is too old, $MinMajor or newer is needed" -ForegroundColor Yellow
    return
  }

  # The switch must come before --single-argument; everything after it is the URL.
  $newCommand = $command.Replace(' --single-argument', " $Switch --single-argument")
  $progKey = "HKCU:\Software\Classes\$progId"
  $cmdKey  = "$progKey\shell\open\command"
  $created = -not (Test-Path $progKey)

  Write-Action "set link handler to: $newCommand"
  if ($DryRun) { return }

  if ($created) {
    # Copy the ProgId's own values (name, AppUserModelId) so the per-user key
    # doesn't hide them.
    New-Item -Path $progKey -Force | Out-Null
    $machineKey = "HKLM:\Software\Classes\$progId"
    if (Test-Path $machineKey) {
      $src = Get-Item $machineKey
      foreach ($valueName in $src.GetValueNames()) {
        $target = if ($valueName -eq '') { '(default)' } else { $valueName }
        Set-ItemProperty -Path $progKey -Name $target -Value $src.GetValue($valueName)
      }
    }
  }
  if (-not (Test-Path $cmdKey)) { New-Item -Path $cmdKey -Force | Out-Null }
  # Keep an existing marker: on a re-run after the command was rewritten, a
  # key this script created must still be removed completely by -Undo.
  $existing = (Get-Item $cmdKey).GetValue($Marker)
  Set-ItemProperty -Path $cmdKey -Name '(default)' -Value $newCommand
  $markerValue = if ($existing) { $existing } elseif ($created) { 'created' } else { 'modified' }
  Set-ItemProperty -Path $cmdKey -Name $Marker -Value $markerValue
}

function Disable-Switch([string]$progId, [string]$name) {
  $progKey = "HKCU:\Software\Classes\$progId"
  $cmdKey  = "$progKey\shell\open\command"
  if (-not (Test-Path $cmdKey)) { return }
  $marker = (Get-Item $cmdKey).GetValue($Marker)
  if (-not $marker) { return }   # not ours

  Write-Host "$name ($progId)"
  if ($marker -eq 'created') {
    Write-Action "remove per-user override $progKey"
    if (-not $DryRun) { Remove-Item -Path $progKey -Recurse -Force }
  } else {
    $command = (Get-Item $cmdKey).GetValue('')
    $restored = $command.Replace(" $Switch", '')
    Write-Action "restore link handler to: $restored"
    if (-not $DryRun) {
      Set-ItemProperty -Path $cmdKey -Name '(default)' -Value $restored
      Remove-ItemProperty -Path $cmdKey -Name $Marker
    }
  }
}

$progIds = Get-ChromiumProgIds
if ($progIds.Count -eq 0) { Write-Host 'No registered browsers found.' -ForegroundColor Yellow; exit 1 }

foreach ($id in $progIds.Keys) {
  if ($Undo) { Disable-Switch $id $progIds[$id] } else { Enable-Switch $id $progIds[$id] }
}

# The setup only matters for the browser Windows actually opens links with.
# Newer Windows 11 builds keep the current choice in UserChoiceLatest\ProgId.
$assoc = 'HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https'
$default = $null
foreach ($key in "$assoc\UserChoiceLatest\ProgId", "$assoc\UserChoice") {
  if (Test-Path $key) {
    $value = (Get-ItemProperty $key).ProgId
    if ($value) { $default = $value; break }
  }
}
if (-not $Undo -and $default) {
  $defaultCommand = Get-OpenCommand $default
  if ($defaultCommand -notmatch '--single-argument') {
    Write-Host ''
    Write-Host "Note: your default browser is '$default', which is not a Chromium browser." -ForegroundColor Yellow
    Write-Host 'Links from other apps only reach Chrome/Brave/Edge if one of them is the default browser' -ForegroundColor Yellow
    Write-Host '(Windows Settings > Apps > Default apps).' -ForegroundColor Yellow
  }
}

Write-Host ''
Write-Host $(if ($DryRun) { 'Dry run: nothing was changed.' } else { 'Done. No browser restart needed.' })
