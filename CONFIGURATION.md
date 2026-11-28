# Configuration

Server ConVars use the prefix `zccomp_`. Replicated settings are created on both the server and the client. Anti-cheat settings and `zccomp_debug` are created only on the server.

An admin can change a key without the prefix:

```text
zccomp_set walk_speed 130
```

`zccomp_*` is the source of truth for movement. Applying it overwrites the matching `hg_*` movement ConVars.

## General

| ConVar | Default | Meaning |
| --- | --- | --- |
| `zccomp_exclusive` | 1 | Force competitive CT versus T |
| `zccomp_min_players` | 2 | Players required before warm-up ends and rounds continue |
| `zccomp_max_players` | 24 | Advertised capacity. This is not a measured limit |
| `zccomp_source_url` | `https://github.com/soyturkardaburak/zcity-competitive` | Public URL of this modified source |
| `zccomp_debug` | 0 | Server debug messages |

## Movement

| ConVar | Default |
| --- | --- |
| `zccomp_walk_speed` | 120 |
| `zccomp_run_speed` | 265 |
| `zccomp_slow_walk_speed` | 80 |
| `zccomp_crouch_speed` | 95 |
| `zccomp_duck_speed` | 0.25 |
| `zccomp_jump_power` | 210 |
| `zccomp_accel_mul` | 1.45 |
| `zccomp_decel_mul` | 1.2 |
| `zccomp_inertia_mul` | 0.85 |
| `zccomp_inertia_enabled` | 0 |
| `zccomp_air_control` | 1.5 |
| `zccomp_landing_dampen` | 0.12 |
| `zccomp_stamina_capacity_mul` | 1.25 |
| `zccomp_stamina_regen_mul` | 1.2 |
| `zccomp_stamina_sprint_mul` | 0.85 |
| `zccomp_weight_mul` | 0.8 |
| `zccomp_aim_move_mul` | 1.2 |
| `zccomp_viewbob_mul` | 0.85 |
| `zccomp_suppression_viewpunch` | 1 |

Lower `zccomp_stamina_sprint_mul` drains less stamina. `zccomp_weight_mul` is passed to Z-City's weight multiplier. Injury slowdown is not scaled by these settings. Set `zccomp_landing_dampen` to 0 if landings feel inconsistent between client and server.

## Rounds

| ConVar | Default |
| --- | --- |
| `zccomp_warmup` | 60 |
| `zccomp_freeze` | 10 |
| `zccomp_buy_time` | 25 |
| `zccomp_buy_infinite` | 1 |
| `zccomp_round_time` | 180 |
| `zccomp_bot_count` | 0 |
| `zccomp_post_round` | 5 |
| `zccomp_regulation_rounds` | 24 |
| `zccomp_halftime_round` | 12 |
| `zccomp_rounds_to_win` | 13 |
| `zccomp_overtime` | 1 |
| `zccomp_ot_win_by` | 2 |
| `zccomp_spawn_protect` | 2 |
| `zccomp_mapvote_time` | 20 |

Buy time includes freeze time. A 25 second buy with 10 seconds of freeze leaves about 15 seconds of buying after the round goes live. The first team to 13 wins during regulation. After 24 rounds, a tie starts overtime when that option is on. Overtime ends when one team leads by `zccomp_ot_win_by`.

## Economy and equipment

| ConVar | Default |
| --- | --- |
| `zccomp_start_money` | 1000 |
| `zccomp_max_money` | 16000 |
| `zccomp_infinite_money` | 0 |
| `zccomp_kill_reward` | 300 |
| `zccomp_assist_reward` | 100 |
| `zccomp_win_reward` | 3250 |
| `zccomp_loss_base` | 1400 |
| `zccomp_loss_bonus` | 500 |
| `zccomp_loss_max` | 3400 |
| `zccomp_plant_reward` | 300 |
| `zccomp_defuse_reward` | 300 |
| `zccomp_starter_pistol` | 1 |
| `zccomp_starter_medical` | 1 |
| `zccomp_pistol_t` | `weapon_glock17` |
| `zccomp_pistol_ct` | `weapon_hk_usp` |
| `zccomp_buy_radius` | 280 |
| `zccomp_buy_zone_required` | 0 |
| `zccomp_max_grenades` | 2 |
| `zccomp_max_medical` | 6 |

The first loss in a streak pays `loss_base`. Each further loss adds `loss_bonus` until `loss_max`. Halftime and overtime reset money to `start_money` and swap the players, not the side scores. Loss streaks follow the players.

Prices come from Z-City's buy table. The registry skips classes that are not installed. There is no separate price file.

## Rules, communication, and interface

| ConVar | Default |
| --- | --- |
| `zccomp_friendly_fire` | 0 |
| `zccomp_autobalance` | 1 |
| `zccomp_afk_seconds` | 180 | Idle time before a living player is moved to spectator. Z-City still kicks a spectator who stays idle for twice that long |
| `zccomp_team_nocollide` | 1 |
| `zccomp_team_voice` | 1 |
| `zccomp_dead_voice_to_living` | 0 |
| `zccomp_spec_separate` | 1 |
| `zccomp_warmup_global` | 1 |
| `zccomp_global_voice` | 0 |
| `zccomp_admin_hear_all` | 1 |
| `zccomp_markers` | 1 |
| `zccomp_spec_roam` | 0 |
| `zccomp_hud` | 1 |
| `zccomp_scoreboard` | 1 |
| `zccomp_cleanup_weapons` | 90 |
| `zccomp_cleanup_ragdolls` | 45 |
| `zccomp_report_cooldown` | 30 |

Voice and text use the same channel rules. During warm-up, the map vote, and match end, communication is global when `zccomp_warmup_global` is on. During a live round, living teammates hear each other and enemies do not. Dead players do not talk to living players. Spectators hear spectators.

## Anti-cheat

| ConVar | Default |
| --- | --- |
| `zccomp_ac_enabled` | 1 |
| `zccomp_ac_speed` | 1 |
| `zccomp_ac_speed_mul` | 1.85 |
| `zccomp_ac_teleport` | 1 |
| `zccomp_ac_teleport_dist` | 900 |
| `zccomp_ac_firerate` | 1 |
| `zccomp_ac_aim` | 1 |
| `zccomp_ac_aim_snap` | 120 |
| `zccomp_ac_kick` | 0 |
| `zccomp_ac_kick_strikes` | 8 |

These are server-only. Kicks are off until an admin sets `zccomp_ac_kick 1`. Aim snaps never add strikes.

## Admin commands

Console commands, also available in chat with a leading `!` where noted:

| Command | Chat | Effect |
| --- | --- | --- |
| `zccomp_restart_round` | `!restart` | Replay the current round without a score |
| `zccomp_restart_match` | `!match` | Change to the same map, which starts a new match |
| `zccomp_map <map>` | `!map <map>` | Change map when the BSP is installed |
| `zccomp_team <player> <t\|ct\|spec>` | `!team` | Assign a team |
| `zccomp_kick <player> [reason]` | `!kick` | Kick |
| `zccomp_ban <steamid64> <minutes> <reason>` | `!ban` | Ban. 0 minutes is permanent |
| `zccomp_unban <steamid64>` | `!unban` | Remove a ban |
| `zccomp_mutevoice <player>` | `!mute` | Toggle voice mute |
| `zccomp_mutetext <player>` | `!gag` | Toggle text mute |
| `zccomp_ff <0\|1>` | `!ff` | Toggle friendly fire |
| `zccomp_ac <module> <0\|1>` |  | Toggle `ac_enabled`, `ac_speed`, `ac_teleport`, `ac_firerate`, `ac_aim`, or `ac_kick` |
| `zccomp_logs <security\|damage\|purchase>` | `!logs` | Print recent rows |
| `zccomp_balance` | `!balance` | Fill empty slots and trim a team that is ahead by two or more |
| `zccomp_validate_map` |  | Print spawn and objective counts |
| `zccomp_point <group>` |  | Place a map point at the admin |
| `zccomp_set <key> <value>` |  | Change one `zccomp_` setting |
| `zccomp_perf` |  | Print entity and Think-hook counts |
| `zccomp_selftest` |  | Run the in-game formula and hook checks |
| `zccomp_menu` |  | Client admin panel |
| `zccomp_maptool` |  | Client point-placement panel |

Player reports are `!report <rdm|cheat|abuse|bug|other> <text>`.

Permission is checked on the server. It accepts the listen-server host, `IsAdmin`, `IsSuperAdmin`, and the usergroups `admin`, `superadmin`, and `owner`.
