#Requires -Version 5.1
<#
.SYNOPSIS
  Installs a local Windows Garry's Mod dedicated server and copies this modified Z-City build into it.
.NOTES
  The development server is started with sv_lan 1 by scripts/windows/start_server.ps1.
  This script does not open firewall ports and does not store Steam credentials.
#>
param(
    [string]$SteamPath = "",
    [string]$ServerDir = "",
    [string]$SteamCmdDir = ""
)

$ErrorActionPreference = "Stop"
$Repo = Resolve-Path (Join-Path $PSScriptRoot "..\..")
if (-not $ServerDir) { $ServerDir = Join-Path $Repo "server" }
if (-not $SteamCmdDir) { $SteamCmdDir = Join-Path $PSScriptRoot "steamcmd" }

function Find-SteamPath {
    if ($SteamPath -and (Test-Path $SteamPath)) { return $SteamPath }
    $reg = Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue
    if ($reg -and $reg.SteamPath -and (Test-Path $reg.SteamPath)) { return $reg.SteamPath }
    foreach ($candidate in @(
        "${env:ProgramFiles(x86)}\Steam",
        "$env:ProgramFiles\Steam"
    )) {
        if (Test-Path $candidate) { return $candidate }
    }
    return ""
}

$SteamPath = Find-SteamPath
New-Item -ItemType Directory -Force -Path $SteamCmdDir, $ServerDir | Out-Null

$SteamCmdExe = Join-Path $SteamCmdDir "steamcmd.exe"
if (-not (Test-Path $SteamCmdExe)) {
    $zip = Join-Path $SteamCmdDir "steamcmd.zip"
    Write-Host "Downloading SteamCMD..."
    Invoke-WebRequest -Uri "https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip" -OutFile $zip
    Expand-Archive -Path $zip -DestinationPath $SteamCmdDir -Force
}

Write-Host "Installing Garry's Mod dedicated server (app 4020) into $ServerDir"
& $SteamCmdExe +force_install_dir $ServerDir +login anonymous +app_update 4020 validate +quit
if ($LASTEXITCODE -ne 0) { throw "SteamCMD app_update 4020 failed with exit $LASTEXITCODE" }

$addonDest = Join-Path $ServerDir "garrysmod\addons\zcity"
if (Test-Path $addonDest) { Remove-Item -Recurse -Force $addonDest }
New-Item -ItemType Directory -Force -Path $addonDest | Out-Null

$robocopyArgs = @(
    $Repo, $addonDest, "/E",
    "/XD", ".git", "server", "garrysmod_ds", "zccomp_runtime", "data", "steamcmd",
    "/XF", "*.log", "*.mdmp", "steam_token.txt",
    "/NFL", "/NDL", "/NJH", "/NJS", "/nc", "/ns", "/np"
)
& robocopy @robocopyArgs | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Failed to copy the gamemode into the server addon folder." }

$cfgDest = Join-Path $ServerDir "garrysmod\cfg"
New-Item -ItemType Directory -Force -Path $cfgDest | Out-Null
Copy-Item (Join-Path $Repo "configs\server_dev.cfg") (Join-Path $cfgDest "server_dev.cfg") -Force

@"
Steam path: $SteamPath
Server path: $ServerDir
Copied addon: $addonDest

Do not add workshop item 3657285193. That item is the original gamemode and can overwrite this copy.
Content workshop items to mount: 3657897364 and 3257937532.
Optional, unused by the competitive round: 3389728250, 3389795738, 2916561591.

Start the LAN server with:
  powershell -ExecutionPolicy Bypass -File scripts\windows\start_server.ps1
"@ | Set-Content (Join-Path $ServerDir "INSTALL_NOTES.txt")

Write-Host "Installed. Steam path detected: $(if ($SteamPath) { $SteamPath } else { 'not found; the dedicated server does not need the client path' })"
Write-Host "Next: powershell -ExecutionPolicy Bypass -File scripts\windows\start_server.ps1"
