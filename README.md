# ZCity Competitive CT vs T

Modified Garry's Mod gamemode based on [Z-City](https://github.com/uzelezz123/Z-City) by uzelezz123 and contributors. This build keeps Z-City's weapon, injury, and movement systems and runs the server as a dedicated Counter-Terrorists versus Terrorists match.

The original project at the time of this modification was release 1.4.2, commit `a160845`. This copy is **ZCity Competitive 1.0.0**, modified on 2026-11-28. It is licensed under the GNU AGPL-3.0. The licence text is in `LICENSE`. A short modification notice is in `NOTICE`.

Do not subscribe to Steam Workshop item `3657285193` in the client while joining this server. That item is the original gamemode and replaces these Lua files. The models and materials are in [Z-City Content](https://steamcommunity.com/sharedfiles/filedetails/?id=3657294321) and [Zcity appearance content](https://steamcommunity.com/sharedfiles/filedetails/?id=3257937532). The dedicated server has to have those files mounted as well. A client subscription alone does not give the server the models.

## Features

- The `cstrike` sub-gamemode is forced on. Other Z-City modes stay in the repository but cannot launch or rotate in while `zccomp_exclusive` is 1.
- Teams are Terrorists (0), Counter-Terrorists (1), and spectator. Late joins during a live round wait for the next round. Reconnecting to the same match within 15 minutes restores team and money.
- Friendly fire is off by default and is blocked before Z-City injury, bleeding, and stun effects. Self-inflicted and world damage still apply.
- Movement speeds, stamina, air control, and camera bob are configurable and applied through Z-City's existing predicted movement code. Serious injury penalties remain.
- Round flow: waiting, warm-up, freeze and buy, live round, round end, halftime or overtime, then a map vote.
- Bomb and hostage rounds are used only when the map already has the Z-City point groups those modes require. Other maps use elimination.
- Server-side buy menu on B, with prices and permissions checked on the server.
- Competitive money: starting $1,000, cap $16,000, kill $300, win $3,250, first loss $1,400 growing by $500 up to $3,400.
- HUD, scoreboard, line-of-sight teammate markers, and teammate-only spectating during live rounds.
- Server-side checks for speed, noclip, teleports, fire rate, and suspicious purchases. Large aim snaps are logged only.
- Admin commands for rounds, teams, kicks, bans, mutes, logs, and map points. Player reports use `!report`.

## Requirements

- Garry's Mod dedicated server, SteamCMD app `4020`.
- This repository's `gamemodes/zcity` and `lua` addon. The 8bit module shipped by upstream in `lua/bin` is part of that addon.
- Workshop content, mounted by the server when `hg_loadcontent` is 1:
  - `3657294321` — Z-City Content
  - `3257937532` — distac content
- Optional workshop items that are not required for competitive rounds: `3389728250` and `3389795738` (Glide), `2916561591` (wOS dynabase).
- Counter-Strike maps and assets are not included. Mount a game you own through Garry's Mod's normal mount configuration. Do not redistribute those assets.

## Local Windows server

1. Install [SteamCMD](https://developer.valvesoftware.com/wiki/SteamCMD) through the script, or point it at an existing copy. The script looks up the Steam client path from `HKCU:\Software\Valve\Steam` and the usual Program Files locations. The dedicated server itself does not need that client path.
2. From this repository, run:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\install_server.ps1
powershell -ExecutionPolicy Bypass -File scripts\windows\start_server.ps1
```

3. The server listens on UDP `27015` with `sv_lan 1`. Connect with `connect 127.0.0.1:27015`. The script does not open a firewall port. The server install mounts workshop content `3657294321` and `3257937532` from the local Steam workshop folder when those subscriptions exist.
4. In Garry's Mod, enable the developer console and run:

```text
connect localhost:27015
```

The LAN server browser can also show the server. The development config sets `zccomp_min_players 1` so one player can walk the flow. A public server should use 2.

## Linux server

```bash
bash scripts/linux/install_server.sh
bash scripts/linux/start_server.sh
```

`start_server.sh` stays on LAN unless you start it with `PUBLIC=1` and a production config you created yourself. See `DEPLOYMENT.md`.

## Configuration

Every competitive value is a `zccomp_` ConVar. Defaults, ranges, and admin commands are in `CONFIGURATION.md`. Change them with `zccomp_set <key> <value>` or by editing the server config. Ordinary clients cannot change server settings.

Before a public server accepts players, confirm `zccomp_source_url` still points at the public modified source. The default is https://github.com/soyturkardaburak/zcity-competitive. Players can type `!source`.

## Play and administration

| Action | Input |
| --- | --- |
| Buy menu | B, during warm-up or the buy period |
| Scoreboard | Tab |
| Spectate next teammate | Mouse1 while dead |
| Spectate previous teammate | Mouse2 while dead |
| Report | `!report rdm\|cheat\|abuse\|bug\|other <text>` |
| Source offer | `!source` |
| Admin menu | `zccomp_menu` in the client console |
| Map point tool | `zccomp_maptool` in the client console |

Admin chat commands, for admin, superadmin, owner, or the listen-server host: `!restart`, `!match`, `!map`, `!team`, `!kick`, `!ban`, `!unban`, `!mute`, `!gag`, `!ff`, `!balance`, `!logs`. The same actions exist as `zccomp_*` console commands. Details are in `CONFIGURATION.md`.

## Maps

Team spawns, buy zones, and bomb or hostage sites come from Z-City map points. `MAP_SETUP.md` explains how to place them and how a map chooses its objective.

## Anti-cheat

The server rejects some impossible movement, weapon, and economy actions and writes a log. It does not stop ESP, wallhacks, or aimbots, and aim statistics never cause an automatic ban. Read `ANTICHEAT.md` before enabling kicks.

## Tests

`python tests/economy_check.py` checks the loss-bonus formula and that the competitive Lua files are present and structurally balanced. Inside the server, an admin can run `zccomp_selftest`. Neither of those is a multiplayer playtest. The manual list is in `TESTING.md`.

No 16–24 player load test was run in this development environment. `zccomp_perf` prints a live entity snapshot only.

## Updating Z-City

The `upstream` remote should remain `https://github.com/uzelezz123/Z-City`. Do not push to it. The procedure for bringing in later upstream commits is in `UPSTREAM_SYNC.md`.

## Known limits

- Other mode files are still in the tree. They are disabled at runtime while exclusive mode is on. Turning `zccomp_exclusive` off does not rebuild the original buy and round-list network receivers until the map changes.
- A map with a Counter-Strike bomb brush but no Z-City bomb points plays elimination. Place `BOMB_ZONE_A` and `BOMB_ZONE_B` before expecting a bomb round.
- Friendly fire, movement, buy validation, and round flow were implemented against the Z-City source. They were not executed inside Garry's Mod here.
- Rebuying a loadout that exceeds the grenade or medical cap stops at the first rejected item. Earlier items in that request stay purchased.

## More documentation

- `ARCHITECTURE.md`
- `CONFIGURATION.md`
- `DEPLOYMENT.md`
- `ANTICHEAT.md`
- `MAP_SETUP.md`
- `TESTING.md`
- `CHANGELOG.md`
- `UPSTREAM_SYNC.md`
