-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- Upstream: https://github.com/uzelezz123/Z-City

ZCComp = ZCComp or {}
ZCComp.Version = "1.0.0"
ZCComp.Modified = "2026-11-28"
ZCComp.Upstream = "https://github.com/uzelezz123/Z-City"
ZCComp.UpstreamCommit = "a160845"

local files = {
	{ "config/sh_config.lua", "sh" },
	{ "core/sh_util.lua", "sh" },
	{ "economy/sh_economy.lua", "sh" },
	{ "equipment/sh_registry.lua", "sh" },
	{ "movement/sh_movement.lua", "sh" },
	{ "core/sv_log.lua", "sv" },
	{ "core/sv_exclusive.lua", "sv" },
	{ "teams/sv_teams.lua", "sv" },
	{ "teams/sv_bots.lua", "sv" },
	{ "damage/sv_friendlyfire.lua", "sv" },
	{ "economy/sv_economy.lua", "sv" },
	{ "rounds/sv_rounds.lua", "sv" },
	{ "equipment/sv_buy.lua", "sv" },
	{ "spectator/sv_spectator.lua", "sv" },
	{ "communication/sv_comms.lua", "sv" },
	{ "anticheat/sv_anticheat.lua", "sv" },
	{ "maps/sv_maps.lua", "sv" },
	{ "administration/sv_admin.lua", "sv" },
	{ "performance/sv_cleanup.lua", "sv" },
	{ "tests/sv_selftest.lua", "sv" },
	{ "ui/cl_state.lua", "cl" },
	{ "ui/cl_hud.lua", "cl" },
	{ "ui/cl_scoreboard.lua", "cl" },
	{ "ui/cl_markers.lua", "cl" },
	{ "equipment/cl_buymenu.lua", "cl" },
	{ "administration/cl_admin.lua", "cl" },
	{ "maps/cl_maptool.lua", "cl" },
}

-- include() is relative to this file. "competitive/config/..." would look one folder too deep.
local function LoadFile(path, realm)
	if realm == "sh" then
		if SERVER then AddCSLuaFile(path) end
		include(path)
	elseif realm == "sv" then
		if SERVER then include(path) end
	elseif realm == "cl" then
		if SERVER then
			AddCSLuaFile(path)
		else
			include(path)
		end
	end
end

for _, entry in ipairs(files) do
	LoadFile(entry[1], entry[2])
end

if SERVER then
	print("[ZCComp] Competitive CT vs T " .. ZCComp.Version .. " loaded (modified " .. ZCComp.Modified .. ", AGPL-3.0).")
end
