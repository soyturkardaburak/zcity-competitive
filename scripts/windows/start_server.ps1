#Requires -Version 5.1
<#
.SYNOPSIS
  Launches the local dedicated server on LAN only.
#>
param(
    [string]$ServerDir = "",
    [string]$Map = "gm_construct",
    [int]$MaxPlayers = 16,
    [int]$Port = 27015,
    [int]$TickRate = 66
)

$ErrorActionPreference = "Stop"
$Repo = Resolve-Path (Join-Path $PSScriptRoot "..\..")
if (-not $ServerDir) { $ServerDir = Join-Path $Repo "server" }
$srcds = Join-Path $ServerDir "srcds.exe"
if (-not (Test-Path $srcds)) {
    throw "srcds.exe was not found. Run scripts\windows\install_server.ps1 first."
}

Write-Host "Starting a LAN-only server on UDP $Port. This script does not open the firewall."
Write-Host "In Garry's Mod, open the console and run: connect 127.0.0.1:$Port"
Write-Host "Unsubscribe from workshop item 3657285193. Content is mounted from Z-City Content (3657294321)."

$args = @(
    "-console",
    "-condebug",
    "-game", "garrysmod",
    "-tickrate", "$TickRate",
    "-port", "$Port",
    "+gamemode", "zcity",
    "+map", $Map,
    "+maxplayers", "$MaxPlayers",
    "+sv_lan", "1",
    "+exec", "server_dev.cfg"
)
Start-Process -FilePath $srcds -ArgumentList $args -WorkingDirectory $ServerDir
