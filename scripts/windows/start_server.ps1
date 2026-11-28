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

Write-Host "Starting a localhost-only server on UDP $Port."
Write-Host "sv_lan is off so Garry's Mod can download the Z-City workshop content. -ip 127.0.0.1 keeps it off other machines."
Write-Host "In Garry's Mod, open the console and run: connect localhost:$Port"
Write-Host "Unsubscribe from workshop item 3657285193 before connecting. It is the original gamemode."

$args = @(
    "-console",
    "-game", "garrysmod",
    "-tickrate", "$TickRate",
    "-port", "$Port",
    "-ip", "127.0.0.1",
    "+gamemode", "zcity",
    "+map", $Map,
    "+maxplayers", "$MaxPlayers",
    "+sv_lan", "0",
    "+exec", "server_dev.cfg"
)
Start-Process -FilePath $srcds -ArgumentList $args -WorkingDirectory $ServerDir
