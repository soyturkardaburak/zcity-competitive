# Changelog

## 1.0.0 — 2026-11-28

Modified Z-City release 1.4.2, upstream commit `a160845`, into a competitive Counter-Terrorists versus Terrorists server.

- Forced the `cstrike` mode, stopped mode rotation, and kept the other mode files on disk.
- Added team assignment, spectator handling, reconnect restore, and autobalance that does not reshuffle a live round.
- Added configurable movement on top of Z-City's predicted controller without removing injury slowdown.
- Blocked teammate damage, wounds, blast stun, and ragdoll force before the organism applies them.
- Added the round state machine, halftime, overtime, map vote, and bomb or hostage rules only when map points support them.
- Added a server-authoritative buy menu and the competitive money rules.
- Added the HUD, scoreboard, line-of-sight markers, team voice rules, and admin, report, and ban tools.
- Added server-side movement, weapon, and economy checks. Aim snaps are logs only.
- Added Windows and Linux dedicated-server scripts and the configuration reference.

No in-game multiplayer run was completed for this version. See `TESTING.md`.
