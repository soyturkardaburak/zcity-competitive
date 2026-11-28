# Architecture

This is a modified Z-City tree. The competitive match is a layer inside the existing `zcity` gamemode, not a second gamemode id.

## Load path

`gamemodes/zcity/gamemode/init.lua` and `cl_init.lua` include `competitive/sh_bootstrap.lua` after Z-City has built its mode tables. The bootstrap loads shared files on both realms, server files only on the server, and client files only on the client.

Z-City's addon code still loads from `lua/autorun/loader.lua` through `IncludeDir("homigrad")`. Weapon, organism, bullet, and movement code stays there. Competitive code calls those functions. It does not duplicate the weapon base.

## Mode hook rule

`zb.modes.cstrike` methods and `zb.modesHooks.cstrike` are both updated by `ZCComp.ReplaceModeHook`. Replacing only the mode table does not change hooks that Z-City already registered. `zb:EndRound` is wrapped so a second call in the same ending state does not score the round again.

`CurrentRound()` is replaced while `zccomp_exclusive` is on and returns `cstrike`. The upstream changelevel-to-coop redirect is not used in that mode.

## Round ownership

Z-City still owns the outer loop in `libraries/sv_roundsystem.lua`: state 0 waiting, state 1 active, state 3 ending. Competitive code decides when `ShouldRoundEnd` is true and what `EndRound` and `Intermission` do.

The first active state is warm-up. Warm-up does not change the score. The following intermission starts round 1, freezes players, and opens the buy period. Live time starts when `RoundStart` runs after freeze. The bomb entity can extend `zccomp_deadline`. Z-City's own `ROUND_TIME` is set very high so it does not end the round early.

## Teams and money

Team and money are stored on the player and copied to `TDM_Money` for the HUD. A reconnect record in server memory lasts 15 minutes and only matches the current `MatchId`. A new match changes that id. Bans and reports are stored under `garrysmod/data/zccomp/`.

## Damage

`EntityTakeDamage` at priority `-2000` runs before `homigrad-damage`. When a teammate is the attacker and friendly fire is off, the hook zeroes the damage and returns true. `hg.organism.AddWound` and the blast disorientation, stun, and ragdoll-force helpers are wrapped for the same decision. Explosion code records the blast attacker for a short window because the shrapnel loop continues after `util.BlastDamage` returns.

## Movement

Speed, acceleration, inertia, weight, and sprint drain are written into the existing `hg_*` ConVars on the server. Those ConVars replicate. Predicted `SetupMove` adds air control and scales jump power after Z-City's inertia controller. The organism injury product in `sh_inertia.lua` is unchanged. Inertia stays off unless `zccomp_inertia_enabled` is turned on, because Z-City disables it to avoid prediction drift.

## Buy path

The client sends an action and item class. The server looks up the class in the registry built from Z-City's `BuyItems`, checks team, zone, money, and slot limits, then subtracts money and gives the item. If the give fails, the previous balance is restored. The old `tdm_buyitem` message is consumed and rejected.

## Client interface

The HUD, scoreboard, markers, buy menu, admin panel, and map tool are native VGUI. Markers are drawn only after a visible trace to the teammate. The scoreboard does not take keyboard focus, so Tab can close it.

## What is intentionally left in place

Mode folders other than `cstrike` remain on disk. Their `CanLaunch` is false and their chance is 0 while exclusive mode is on. Deleting them would risk breaking shared TDM and round code that `cstrike` inherits.
