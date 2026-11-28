# Anti-cheat

This is a server-side filter for actions that contradict the competitive rules or the weapon and movement state. It is not a client scanner. It does not read unrelated files, collect personal information, or replace Steam and Garry's Mod VAC.

ESP, wallhacks, and aimbots cannot be fully prevented from a Lua gamemode. Clients that already received an entity can draw it. The mode limits some of that information: dead players follow teammates during a live round, free roam is off, and teammate markers require a line of sight. Enemy positions are still sent when the engine considers those players relevant. Do not describe this as anti-ESP.

## Checks

| Category | What is measured | Default result |
| --- | --- | --- |
| Speed | Horizontal speed above run speed times `zccomp_ac_speed_mul` | Flag |
| Teleport | Position jump over `zccomp_ac_teleport_dist` in the sample window | Reject and flag |
| Noclip | A living non-admin in noclip | Forced back to walking and flagged |
| Fire rate | Clip drop faster than about half of the weapon's RPM | Flag |
| Ammo | Clip above the weapon maximum by more than 5 | Flag |
| Weapon grant | A weapon appearing during freeze or the live round without a buy or pickup mark | Flag |
| Purchase spam | Repeated buy messages inside the rate limit | Flag |
| Admin command | A non-admin sending the admin net message | Flag |
| Aim | View change of at least `zccomp_ac_aim_snap` degrees while attacking | Log only |

Aim records never increment the strike counter and never satisfy the kick rule.

## Ignored movement

The speed and teleport samples skip ragdolls, vehicles, ladders, noclip used by an admin, the knockback window set by explosions and melee, spawn protection, and the teleport grace applied when the mode moves a player. Low tick rate and latency can still move a player farther than one sample expects. Raise `zccomp_ac_teleport_dist` or turn the teleport module off if a legitimate map produces flags.

## Enforcement

- Low: write a log row.
- Medium: write a log row and add one strike.
- High: write a log row, add two strikes, and reject the invalid state when the code has a safe rejection, such as clearing noclip.
- Kick: only when `zccomp_ac_kick` is 1 and the strike count reaches `zccomp_ac_kick_strikes`. The default is off.

A kick is not a permanent ban. Permanent bans are an admin action through `zccomp_ban`.

## Logs

Rows go to `garrysmod/data/zccomp/security.jsonl` and rotate near 1.5 MB. Each row stores SteamID64, name, time, category, severity, measured values, map, tick rate, player count, and the action taken.

Admins read the latest rows with `zccomp_logs security`. Damage and purchase logs use `zccomp_logs damage` and `zccomp_logs purchase`.

## What this does not do

- It does not ban from aim statistics.
- It does not prove that a flagged player cheated. Ragdoll recovery, a hitch, or a modded weapon RPM can look similar.
- It does not inspect the client filesystem.
- It was not validated against cheat tools or a full server. Treat the thresholds as starting values.
