# Deployment

The dedicated server is the official Garry's Mod server from SteamCMD app `4020`. Install scripts copy the gamemode to `garrysmod/gamemodes/zcity` and the Lua addon to `garrysmod/addons/zcity`. They do not download workshop item `3657285193`.

## Windows development

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\install_server.ps1
powershell -ExecutionPolicy Bypass -File scripts\windows\start_server.ps1
```

`install_server.ps1` reads the Steam client location from `HKCU:\Software\Valve\Steam\SteamPath`, then `%ProgramFiles(x86)%\Steam` and `%ProgramFiles%\Steam`. Pass `-SteamPath` if it should look somewhere else. The dedicated-server install does not require the client, but the detected path is written to `server/INSTALL_NOTES.txt`.

The server directory defaults to `server/` inside this repository. That directory is gitignored. Override it with `-ServerDir`.

`start_server.ps1` runs:

```text
srcds.exe -console -game garrysmod -tickrate 66 -port 27015 +gamemode zcity +map gm_construct +maxplayers 16 +sv_lan 1 +exec server_dev.cfg
```

Connect from Garry's Mod:

```text
connect localhost:27015
```

`sv_lan 1` is what makes `connect 127.0.0.1:27015` work. Garry's Mod rejects that address when the server is in public Steam mode and bound only to loopback. The script does not add a firewall rule. Subscribe to the content workshop items in Steam. A LAN server will not download them for the client.

## Linux production

```bash
bash scripts/linux/install_server.sh
```

The script uses `STEAM_PATH` when set, otherwise `~/.steam/steam` or `~/.local/share/Steam`. It installs app `4020` with an anonymous SteamCMD login.

For a LAN check:

```bash
bash scripts/linux/start_server.sh
```

For a public server, copy `configs/server_prod.example.cfg` to the server's `garrysmod/cfg/server_prod.cfg`, set `zccomp_source_url`, and put any password in a file that is not committed. Then:

```bash
PUBLIC=1 EXEC=server_prod.cfg bash scripts/linux/start_server.sh
```

Open UDP `27015` only when you want players outside the machine to connect. This repository does not do that for you.

## Workshop collection

Create a Steam Workshop collection that contains:

- `3657294321` — Z-City Content
- `3257937532` — distac content

Start the public server with `+host_workshop_collection <collection id>`. Leave `3657285193` out of the collection. Glide (`3389728250`, `3389795738`) and wOS dynabase (`2916561591`) are optional and are not required for the competitive round.

`hg_loadcontent 1` also calls `resource.AddWorkshop` for the two content items. Clients still need those addons, or the collection, for models and sounds.

## Mounted games

The dedicated server includes the content it ships with. Counter-Strike: Source or other game assets must be mounted by an administrator who owns them, using Garry's Mod's mount configuration. Do not copy those files into this repository.

## Updates

1. Update app `4020` by running the install script again. It uses `app_update 4020 validate`.
2. Pull this source repository and let the install script copy it over `garrysmod/addons/zcity`.
3. Follow `UPSTREAM_SYNC.md` before merging a new Z-City commit.
4. Change the map or restart `srcds` after replacing Lua.

## Backups

Copy these locations before an update:

- `garrysmod/data/zccomp/` — bans, reports, and security logs
- `garrysmod/data/zbattle/` — Z-City map points
- the server cfg files, especially any secret file

Restore by copying those directories back after the new server files are in place. Do not commit them.

## Credentials

SteamCMD uses `+login anonymous` for app `4020`. A GSLT or server password, if you use one, belongs in a gitignored config. `configs/server_secret.cfg`, `cfg/server.cfg`, and `steam_token.txt` are ignored.
