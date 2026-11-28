-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}
ZCComp.Phase = ZCComp.Phase or "waiting"
ZCComp.Score = ZCComp.Score or { [0] = 0, [1] = 0 }
ZCComp.MatchId = ZCComp.MatchId or 1

function ZCComp.On()
	local cv = GetConVar("zccomp_exclusive")
	if not cv then return true end
	return cv:GetBool()
end

function ZCComp.DebugPrint(message)
	if SERVER and ZCComp.Get("debug") then
		print("[ZCComp] " .. tostring(message))
	end
end

function ZCComp.GetPhase()
	local globalPhase = GetGlobalString("zccomp_phase", "")
	if globalPhase ~= "" then return globalPhase end
	return ZCComp.Phase or "waiting"
end

function ZCComp.SetPhase(phase)
	ZCComp.Phase = phase
	if SERVER then
		SetGlobalString("zccomp_phase", phase)
	end
end

function ZCComp.TeamName(teamId)
	if teamId == 1 then return "Counter-Terrorists" end
	if teamId == 0 then return "Terrorists" end
	if teamId == TEAM_SPECTATOR then return "Spectators" end
	return "Unassigned"
end

function ZCComp.TeamColor(teamId)
	if teamId == 1 then return Color(86, 148, 186) end
	if teamId == 0 then return Color(186, 138, 64) end
	return Color(160, 164, 168)
end

function ZCComp.IsAdmin(ply)
	if not IsValid(ply) then return true end
	if ply.IsListenServerHost and ply:IsListenServerHost() then return true end
	if ply:IsSuperAdmin() or ply:IsAdmin() then return true end
	local group = string.lower((ply.GetUserGroup and ply:GetUserGroup()) or "")
	return group == "admin" or group == "superadmin" or group == "owner"
end

function ZCComp.RateLimit(ply, key, interval)
	if not IsValid(ply) then return true end
	ply.ZCCompRates = ply.ZCCompRates or {}
	local now = CurTime()
	if (ply.ZCCompRates[key] or 0) > now then return false end
	ply.ZCCompRates[key] = now + interval
	return true
end

function ZCComp.ReplaceModeHook(modeName, key, fn)
	if not zb or not zb.modes or not zb.modes[modeName] then return end
	zb.modes[modeName][key] = fn
	if zb.modesHooks and zb.modesHooks[modeName] then
		zb.modesHooks[modeName][key] = fn
	end
end

function ZCComp.ResolveVictim(ent)
	if not IsValid(ent) then return nil end
	if ent:IsPlayer() then return ent end
	if ent.organism and IsValid(ent.organism.owner) and ent.organism.owner:IsPlayer() then
		return ent.organism.owner
	end
	if hg and hg.RagdollOwner then
		local owner = hg.RagdollOwner(ent)
		if IsValid(owner) and owner:IsPlayer() then return owner end
	end
	return nil
end

function ZCComp.ResolveAttacker(ent)
	if not IsValid(ent) then return nil end
	if ent:IsPlayer() then return ent end
	if IsValid(ent.owner) and ent.owner:IsPlayer() then return ent.owner end
	if IsValid(ent.Owner) and ent.Owner:IsPlayer() then return ent.Owner end
	if ent.GetOwner then
		local owner = ent:GetOwner()
		if IsValid(owner) and owner:IsPlayer() then return owner end
	end
	if hg and hg.RagdollOwner then
		local owner = hg.RagdollOwner(ent)
		if IsValid(owner) and owner:IsPlayer() then return owner end
	end
	if ent.GetPhysicsAttacker then
		local attacker = ent:GetPhysicsAttacker(3)
		if IsValid(attacker) and attacker:IsPlayer() then return attacker end
	end
	return nil
end

function ZCComp.PlayingCount()
	local count = 0
	for _, ply in player.Iterator() do
		if ply:Team() ~= TEAM_SPECTATOR then
			count = count + 1
		end
	end
	return count
end

function ZCComp.FormatMoney(amount)
	local n = math.floor(tonumber(amount) or 0)
	local text = tostring(math.abs(n))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	if n < 0 then return "-$" .. formatted end
	return "$" .. formatted
end

function ZCComp.BuyOpen()
	if not ZCComp.On() then return false end
	local phase = ZCComp.GetPhase()
	if phase == "warmup" or phase == "freeze" then return true end
	if phase == "active" and ZCComp.Get("buy_infinite") then return true end
	if phase == "active" and CurTime() <= GetGlobalFloat("zccomp_buy_until", 0) then return true end
	return false
end

function ZCComp.FormatClock(seconds)
	seconds = math.max(math.ceil(tonumber(seconds) or 0), 0)
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

team.SetUp(0, "Terrorists", Color(186, 138, 64), false)
team.SetUp(1, "Counter-Terrorists", Color(86, 148, 186), false)

hook.Add("ShouldCollide", "ZCComp_TeamCollide", function(a, b)
	if not ZCComp.On() or not ZCComp.Get("team_nocollide") then return end
	local pa, pb = ZCComp.ResolveVictim(a), ZCComp.ResolveVictim(b)
	if not IsValid(pa) or not IsValid(pb) or pa == pb then return end
	if not pa:IsPlayer() or not pb:IsPlayer() then return end
	if (ZCComp.Get("bot_count") or 0) > 0 and pa:IsBot() ~= pb:IsBot() then
		return true
	end
	if pa:Team() == TEAM_SPECTATOR or pb:Team() == TEAM_SPECTATOR then
		return false
	end
	if pa:Team() == pb:Team() and (pa:Team() == 0 or pa:Team() == 1) then
		return false
	end
end)

if CurrentRound then
	ZCComp._oldCurrentRound = ZCComp._oldCurrentRound or CurrentRound
	function CurrentRound()
		if ZCComp.On() and zb and zb.modes and zb.modes.cstrike then
			zb.CROUND = "cstrike"
			zb.CROUND_MAIN = "cstrike"
			zb.LASTCROUND = "cstrike"
			return zb.modes.cstrike, "cstrike"
		end
		return ZCComp._oldCurrentRound()
	end
end
