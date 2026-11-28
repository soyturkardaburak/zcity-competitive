# Testing

`python tests/economy_check.py` and the in-game `zccomp_selftest` command do not play a match. They check formulas, file layout, and that the expected hooks exist after the gamemode has loaded. A result of PASS there is not evidence that friendly fire, prediction, or a 24-player server works.

## Automated checks that were added

- Loss reward at streak 0, 1, 2, 3, 4, and 10 against the defaults 1400, 1900, 2400, 2900, 3400, and 3400.
- Money clamps below 0 to 0 and above 16000 to 16000.
- Every Lua file listed in `sh_bootstrap.lua` exists.
- Those files have balanced `function` / `if` / `for` / `while` / `do` / `repeat` blocks.

Run the script from the repository root:

```text
python tests/economy_check.py
```

On a running server, as an admin or from the server console:

```text
zccomp_selftest
```

That command repeats the money checks with the live ConVars, confirms `cstrike` is the installed competitive mode, and confirms the friendly-fire damage hook is registered. It then prints how many registry items it built. It does not shoot a weapon or damage a player.

## Manual tests still required in Garry's Mod

Run these on a local dedicated server with two clients where a test needs two people. One listen-server client is not enough for voice, reconnect, or enemy-damage checks.

- The server starts with `+gamemode zcity` and the console prints the competitive load line.
- Workshop content `3657294321` and `3257937532` mounts, and workshop `3657285193` is absent.
- The mode is CT versus T on `gm_construct` and on one Z-City or Counter-Strike map. No other mode appears in the mode list.
- Two players are placed on opposite teams. A third player fills the smaller team.
- An admin can move a player between T, CT, and spectator.
- A player cannot swap teams during freeze or a live round.
- A player who joins during a live round is held until the next round.
- A player who disconnects and reconnects during the same match gets the same team and money.
- Warm-up lasts about the configured time, players can respawn, and the score does not change.
- Freeze blocks movement and firing. Buy works during freeze and the rest of the buy window, then closes.
- The buy menu opens with B, shows only installed items, and rejects a purchase when the balance is too low.
- A forged buy message with a fake price does not change the server price.
- The old buy message does not give an item.
- A kill pays the killer. A round win and a loss streak pay the amounts in `CONFIGURATION.md` once.
- Halftime swaps players, resets money, and does not swap the side scores.
- A 13th win ends the match. A tied regulation starts overtime only when overtime is enabled.
- The map vote changes to an installed map, or stays on the current map on a tie.
- Bullets, melee, a grenade, an explosion, and a shove do not injure a teammate while friendly fire is off.
- The same attacks do injure an enemy.
- A player can still damage themselves and can still be hurt by the world.
- Turning `zccomp_friendly_fire 1` allows teammate damage without a restart.
- Ragdoll and unconscious teammates are protected while friendly fire is off.
- Movement matches between client and server while running, crouching, jumping, and landing. Set `zccomp_landing_dampen 0` if the landing check disagrees.
- A broken leg or heavy blood loss still slows the player.
- Dead players spectate teammates during a live round and do not receive a free-roam camera.
- Dead voice and text do not reach living players. Spectators hear spectators. Warm-up chat is global.
- `zccomp_perf` prints counts. It does not certify a player capacity.
- Abandoned weapons and unowned ragdolls disappear after their cleanup times. A live player's ragdoll does not.
- A non-admin cannot run the admin net command. A ban by SteamID64 blocks the next connection.
- `!report cheat <text>` is stored once, and a second report inside the cooldown is refused.

## Not tested here

This workspace did not launch `srcds` or a Garry's Mod client. No result in this file should be read as a completed playtest. Player-capacity claims for 16 or 24 players need a separate load test with that many connections.
