-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}
ZCComp.VoteMaps = ZCComp.VoteMaps or {}
ZCComp.VoteTally = ZCComp.VoteTally or {}

util.AddNetworkString("zccomp_mapvote")
util.AddNetworkString("zccomp_vote")
util.AddNetworkString("zccomp_admin")

local function InstalledMaps()
	local names = {}
	local files = file.Find("maps/*.bsp", "GAME") or {}
	for _, fileName in ipairs(files) do
		names[string.StripExtension(fileName)] = true
	end
	return names
end

function ZCComp.MapInstalled(mapName)
	if not isstring(mapName) or mapName == "" then return false end
	if string.find(mapName, "[^%w_%-]", 1) then return false end
	return file.Exists("maps/" .. mapName .. ".bsp", "GAME")
end

function ZCComp.ChooseVoteMaps()
	local installed = InstalledMaps()
	local prefixes = { "zc_", "zb_", "cs_", "de_", "gm_" }
	local list = {}
	for name in pairs(installed) do
		for _, prefix in ipairs(prefixes) do
			if string.sub(name, 1, #prefix) == prefix then
				list[#list + 1] = name
				break
			end
		end
	end
	table.sort(list)
	local current = game.GetMap()
	local output = { current }
	for _, name in ipairs(list) do
		if name ~= current and #output < 7 then
			output[#output + 1] = name
		end
	end
	return output
end

function ZCComp.BeginVote()
	if ZCComp.VoteOpen then return end
	ZCComp.VoteOpen = true
	ZCComp.BlockRounds = true
	ZCComp.VoteTally = {}
	ZCComp.VoteMaps = ZCComp.ChooseVoteMaps()
	ZCComp.VoteEnds = CurTime() + ZCComp.Get("mapvote_time")
	ZCComp.SetPhase("vote")
	SetGlobalFloat("zccomp_deadline", ZCComp.VoteEnds)
	net.Start("zccomp_mapvote")
		net.WriteFloat(ZCComp.VoteEnds)
		net.WriteUInt(#ZCComp.VoteMaps, 4)
		for _, mapName in ipairs(ZCComp.VoteMaps) do
			net.WriteString(mapName)
		end
	net.Broadcast()
	PrintMessage(HUD_PRINTTALK, "Map vote started.")
	timer.Create("ZCComp_MapVote", 1, 0, function()
		if not ZCComp.VoteOpen then timer.Remove("ZCComp_MapVote") return end
		if CurTime() < (ZCComp.VoteEnds or 0) then return end
		ZCComp.FinishVote()
	end)
end

function ZCComp.FinishVote()
	if not ZCComp.VoteOpen then return end
	ZCComp.VoteOpen = false
	timer.Remove("ZCComp_MapVote")
	local bestMap = game.GetMap()
	local bestCount = -1
	for _, mapName in ipairs(ZCComp.VoteMaps or {}) do
		local count = ZCComp.VoteTally[mapName] or 0
		if count > bestCount then
			bestCount = count
			bestMap = mapName
		end
	end
	PrintMessage(HUD_PRINTTALK, "Next map: " .. bestMap)
	timer.Simple(3, function()
		if ZCComp.MapInstalled(bestMap) then
			RunConsoleCommand("changelevel", bestMap)
		end
	end)
end

net.Receive("zccomp_vote", function(_, ply)
	if not ZCComp.VoteOpen or not IsValid(ply) then return end
	if not ZCComp.RateLimit(ply, "mapvote", 0.4) then return end
	local mapName = string.sub(net.ReadString() or "", 1, 64)
	local allowed = false
	for _, name in ipairs(ZCComp.VoteMaps or {}) do
		if name == mapName then allowed = true break end
	end
	if not allowed then return end
	ZCComp.VoteTally[mapName] = ZCComp.VoteTally[mapName] or 0
	if ply.ZCCompVote and ZCComp.VoteTally[ply.ZCCompVote] then
		ZCComp.VoteTally[ply.ZCCompVote] = math.max(ZCComp.VoteTally[ply.ZCCompVote] - 1, 0)
	end
	ply.ZCCompVote = mapName
	ZCComp.VoteTally[mapName] = ZCComp.VoteTally[mapName] + 1
	ply:ChatPrint("Vote counted for " .. mapName .. ".")
end)

local function PointDistanceOK(group, pos)
	local enemy = group == "HMCD_TDM_T" and "HMCD_TDM_CT" or group == "HMCD_TDM_CT" and "HMCD_TDM_T" or nil
	if not enemy or not zb.GetMapPoints then return true end
	local points = zb.GetMapPoints(enemy) or {}
	if not istable(points) then return true end
	for _, point in pairs(points) do
		if istable(point) and isvector(point.pos) and pos:DistToSqr(point.pos) < 72 * 72 then
			return false
		end
	end
	return true
end

function ZCComp.PlacePoint(ply, group)
	if not ZCComp.IsAdmin(ply) then return false, "Admin only." end
	if not zb or not zb.CreateMapPoint or not zb.Points or not zb.Points[group] then
		return false, "Unknown point group."
	end
	local pos = ply:GetPos()
	if not PointDistanceOK(group, pos) then
		return false, "That spot overlaps the other team's spawn."
	end
	local ang = ply:EyeAngles()
	ang.p = 0
	ang.r = 0
	zb.CreateMapPoint(group, { pos = pos, ang = ang }, true)
	if ply.ConCommand then ply:ConCommand("zb_pointsupdate") end
	return true, "Placed " .. group .. "."
end

function ZCComp.ValidateMap()
	local report = {}
	local ct = PointCountSafe("HMCD_TDM_CT")
	local tr = PointCountSafe("HMCD_TDM_T")
	report[#report + 1] = "CT spawns: " .. ct
	report[#report + 1] = "T spawns: " .. tr
	report[#report + 1] = "Bomb A points: " .. PointCountSafe("BOMB_ZONE_A")
	report[#report + 1] = "Bomb B points: " .. PointCountSafe("BOMB_ZONE_B")
	report[#report + 1] = "Hostage points: " .. PointCountSafe("HOSTAGE_DELIVERY_ZONE")
	report[#report + 1] = "Objective this round would use: " .. ZCComp.DetectObjective()
	if ct < 1 or tr < 1 then
		report[#report + 1] = "No ZCity team points. info_player spawns and random spawns are the fallback."
	end
	if ct > 0 and tr > 0 then
		local close = false
		local a = zb.GetMapPoints("HMCD_TDM_CT") or {}
		local b = zb.GetMapPoints("HMCD_TDM_T") or {}
		for _, pa in pairs(a) do
			for _, pb in pairs(b) do
				if istable(pa) and istable(pb) and isvector(pa.pos) and isvector(pb.pos) and pa.pos:DistToSqr(pb.pos) < 72 * 72 then
					close = true
				end
			end
		end
		if close then report[#report + 1] = "Warning: a CT spawn is within 72 units of a T spawn." end
	end
	return report
end

function PointCountSafe(group)
	if not zb or not zb.GetMapPoints or not zb.Points or not zb.Points[group] then return 0 end
	local points = zb.GetMapPoints(group)
	if not istable(points) then return 0 end
	return #points
end

function ZCComp.ChangeMap(mapName)
	if not ZCComp.MapInstalled(mapName) then return false, "Map is not installed on this server." end
	timer.Simple(1, function()
		RunConsoleCommand("changelevel", mapName)
	end)
	return true, "Changing map to " .. mapName .. "."
end
