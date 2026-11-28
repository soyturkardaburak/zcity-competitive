# Upstream sync

The original project is https://github.com/uzelezz123/Z-City. This modification started from commit `a160845` on `main`. Keep that repository as the `upstream` remote. Do not push to it.

## Remotes

```text
git remote -v
```

`upstream` should be `https://github.com/uzelezz123/Z-City`. An `origin` remote, if you add one, should be your own fork.

## Bring in a later Z-City commit

Work on a branch, not on a rewritten `main`.

```text
git fetch upstream
git checkout competitive
git merge upstream/main
```

Expect conflicts in files this modification already edits:

- `gamemodes/zcity/gamemode/init.lua`
- `gamemodes/zcity/gamemode/cl_init.lua`
- `gamemodes/zcity/gamemode/libraries/sv_antiafk.lua`
- `gamemodes/zcity/gamemode/modes/tdm_cstrike/cl_cstrike.lua`
- `lua/autorun/loader.lua`
- `lua/homigrad/movement/sh_inertia.lua`
- `.gitignore`

The `gamemodes/zcity/gamemode/competitive/` directory is new. Keep it, and keep the `include("competitive/sh_bootstrap.lua")` lines at the end of both init files so it still loads after Z-City's mode tables.

After a merge:

1. Read any upstream change to `sv_roundsystem.lua`, `sv_cstrike.lua`, `sv_input.lua`, `sh_inertia.lua`, and `sv_stamina.lua`. The competitive hooks assume those functions still exist and still use the same damage and movement entry points.
2. Run `python tests/economy_check.py`.
3. Start a local server and run `zccomp_selftest`.
4. Play the manual checks in `TESTING.md` that touch the files upstream changed.
5. Record the new upstream commit in `CHANGELOG.md` and in `ZCComp.UpstreamCommit` inside `sh_bootstrap.lua`.

If `CanLaunch`, `EndRound`, or the buy net message moves, update `sv_exclusive.lua`, `sv_rounds.lua`, or `sv_buy.lua`. Do not delete upstream mode files to make the merge smaller.

## Publishing

This work is AGPL-3.0. A public copy must include `LICENSE`, the modification notice, and a way for players to obtain the source. Set `zccomp_source_url` to that public URL. Do not publish server passwords, Steam tokens, `data/zccomp`, or the dedicated-server install.
