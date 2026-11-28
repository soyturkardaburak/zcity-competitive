# Map setup

Competitive rounds use Z-City map points. A map does not need custom Lua if the points exist.

## How the objective is chosen

At round preparation the server checks the current map:

- Bomb, when `BOMB_ZONE_A` or `BOMB_ZONE_B` has at least two points.
- Hostage, when there is no bomb setup and `HOSTAGE_DELIVERY_ZONE` has at least two points.
- Elimination otherwise.

A Counter-Strike `func_bomb_target` without those point groups does not start a bomb round. The server tells admins to place the zones. Hostage spawning uses the existing Z-City hostage setup and falls back to elimination if that entity cannot be created.

## Point groups

| Group | Use |
| --- | --- |
| `HMCD_TDM_CT` | Counter-Terrorist spawns |
| `HMCD_TDM_T` | Terrorist spawns |
| `ZCCOMP_BUY_CT` | CT buy zone |
| `ZCCOMP_BUY_T` | T buy zone |
| `ZCCOMP_BUY_BOTH` | Buy zone for both teams |
| `BOMB_ZONE_A` | Two corners of site A |
| `BOMB_ZONE_B` | Two corners of site B |
| `HOSTAGE_DELIVERY_ZONE` | Two corners of the rescue zone |

Spawn points from opposite teams must be at least 72 units apart. The placement command rejects a new spawn that fails that check. `zccomp_validate_map` reports counts and a close-spawn warning.

Without team points, Z-City falls back to its existing spawn search. That is playable for a test and is not a competitive layout.

Buy zones are optional until `zccomp_buy_zone_required` is 1. With no points, purchases are allowed anywhere during the buy period. With points, the player must be within `zccomp_buy_radius` of their team's zone or a shared zone.

## Placing points

1. Join as an admin.
2. Run `zccomp_maptool` in the client console, stand on the spot, and click the group.
3. Or run `zccomp_point HMCD_TDM_CT` from the server or admin console while standing there.

Points are saved by Z-City under `garrysmod/data/zbattle/mappoints/<map>/<group>.json`. Back up that directory. The tool does not export or redistribute map geometry.

For a bomb site, place two points at opposite corners of the site. The existing `BombInSite` test uses those points. Do the same for the hostage zone.

## Adding a map

1. Put the BSP where the dedicated server already loads maps. Do not add copyrighted map files to this repository.
2. Start the map and place the groups above.
3. Run `zccomp_validate_map`.
4. Play one warm-up and one live round. Confirm both teams spawn apart and the intended objective appears in the status text.

Map votes list installed BSPs whose names start with `zc_`, `zb_`, `cs_`, `de_`, or `gm_`, plus the current map, up to seven choices. A tie stays on the current map.

There is no separate per-map config file. Round timing is global. The objective comes from the points on that map. Use `zccomp_set` before `changelevel` if one map needs a different round length, and put that command in a map cfg if you want it to stick:

`garrysmod/cfg/maps/<mapname>.cfg` can contain `zccomp_set round_time 150`. Garry's Mod executes a map cfg automatically when the map loads.
