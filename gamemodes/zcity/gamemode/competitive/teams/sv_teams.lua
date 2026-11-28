-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}
ZCComp.Saved = ZCComp.Saved or {}

function ZCComp.Remember(ply)
	if not IsValid(ply) or ply:IsBot() then return end
	local sid = ply:SteamID64()
	if not sid or sid == "" then return end
	ZCComp.Saved[sid] = {
		team = ply.ZCCompLockTeam,
		money = ply.ZCCompMoney or 0,
		match = ZCComp.MatchId or 1,
		when = CurTime(),
		name = ply:Nick(),
	}
end

function ZCComp.Restore(ply)
	if not IsValid(ply) or ply:IsBot() then return false end
	local saved = ZCComp.Saved[ply:SteamID64() or ""]
	if not saved then return false end
	if saved.match ~= (ZCComp.MatchId or 1) then return false end
	if CurTime() - (saved.when or 0) > 900 then return false end
	ply.ZCCompLockTeam = saved.team
	ply.ZCCompMoney = ZCComp.ClampMoney(saved.money or 0)
	ply:SetNWInt("TDM_Money", ply.ZCCompMoney)
	ply.ZCCompRestored = true
	return true
end

function ZCComp.SetPlayerTeam(ply, teamId)
	if not IsValid(ply) then return false end
	if teamId ~= 0 and teamId ~= 1 and teamId ~= TEAM_SPECTATOR then return false end
	ply.ZCCompLockTeam = teamId
	ply:SetTeam(teamId)
	ply.ZCCompTeleportGrace = CurTime() + 2
	if teamId == TEAM_SPECTATOR then
		if ply:Alive() then ply:KillSilent() end
	elseif ZCComp.GetPhase() ~= "active" then
		if not ply:Alive() then ply:Spawn() end
		if ply.SetupTeam then ply:SetupTeam(teamId) end
	end
	ZCComp.Remember(ply)
	return true
end

function ZCComp.AssignUnassigned(ply)
	if not IsValid(ply) or ply.ZCCompLockTeam ~= nil then
		if IsValid(ply) and ply.ZCCompLockTeam ~= nil and ply:Team() ~= TEAM_SPECTATOR then
			ply:SetTeam(ply.ZCCompLockTeam)
		end
		return
	end
	if ply:Team() == TEAM_SPECTATOR then return end
	local teamId = zb:BalancedChoice(0, 1)
	ply.ZCCompLockTeam = teamId
	ply:SetTeam(teamId)
	if not ply.ZCCompRestored and (ply.ZCCompMoney or 0) <= 0 and ZCComp.SetMoney then
		ZCComp.SetMoney(ply, ZCComp.Get("start_money"), "join")
	end
	ZCComp.Remember(ply)
end

function ZCComp.BalanceCounts()
	if not ZCComp.Get("autobalance") then return end
	if ZCComp.GetPhase() == "active" then return end
	local terrorists, counters = {}, {}
	for _, ply in player.Iterator() do
		if ply:Team() == TEAM_SPECTATOR or ply.ZCCompLockTeam == TEAM_SPECTATOR then continue end
		if ply:IsBot() and (ZCComp.Get("bot_count") or 0) > 0 then continue end
		ZCComp.AssignUnassigned(ply)
		if ply.ZCCompLockTeam == 1 then
			counters[#counters + 1] = ply
		else
			terrorists[#terrorists + 1] = ply
		end
	end
	while #terrorists > #counters + 1 do
		local ply = table.remove(terrorists)
		ply.ZCCompLockTeam = 1
		ply:SetTeam(1)
		counters[#counters + 1] = ply
		ply:ChatPrint("You were moved to Counter-Terrorists to balance the teams.")
	end
	while #counters > #terrorists + 1 do
		local ply = table.remove(counters)
		ply.ZCCompLockTeam = 0
		ply:SetTeam(0)
		terrorists[#terrorists + 1] = ply
		ply:ChatPrint("You were moved to Terrorists to balance the teams.")
	end
end

if zb and zb.AutoBalance then
	ZCComp._oldAutoBalance = ZCComp._oldAutoBalance or zb.AutoBalance
	function zb:AutoBalance()
		if not ZCComp.On() then return ZCComp._oldAutoBalance(self) end
		for _, ply in player.Iterator() do
			if ply:Team() ~= TEAM_SPECTATOR then
				ZCComp.AssignUnassigned(ply)
			end
		end
		if ZCComp.GetPhase() ~= "active" then
			ZCComp.BalanceCounts()
		end
	end
end

hook.Add("PlayerInitialSpawn", "ZCComp_Restore", function(ply)
	ZCComp.Restore(ply)
end)

hook.Add("PlayerDisconnected", "ZCComp_Remember", function(ply)
	if ZCComp.On() then ZCComp.Remember(ply) end
	if ZCComp.Log then
		ZCComp.Log("security", {
			steamid64 = IsValid(ply) and ply:SteamID64() or "",
			name = IsValid(ply) and ply:Nick() or "",
			category = "disconnect",
			severity = "info",
			action = "logged",
		})
	end
end)

hook.Add("PlayerSpawn", "ZCComp_TeamLock", function(ply)
	timer.Simple(0, function()
		if not IsValid(ply) or not ZCComp.On() then return end
		if ply.ZCCompLockTeam == TEAM_SPECTATOR or ply:Team() == TEAM_SPECTATOR and ply.ZCCompLockTeam == TEAM_SPECTATOR then
			if ply:Alive() then ply:KillSilent() end
			ply:SetTeam(TEAM_SPECTATOR)
			return
		end
		ZCComp.AssignUnassigned(ply)
		if ply:IsBot() and (ZCComp.Get("bot_count") or 0) > 0 then
			local enemy = ZCComp.EnemyTeam and ZCComp.EnemyTeam() or 1
			ply.ZCCompLockTeam = enemy
			ply:SetTeam(enemy)
			ply.ZCCompSpawnProtect = nil
		elseif ply.ZCCompLockTeam and ply.ZCCompLockTeam ~= TEAM_SPECTATOR then
			ply:SetTeam(ply.ZCCompLockTeam)
		end
		ply.ZCCompTeleportGrace = CurTime() + 2
		if not (ply:IsBot() and (ZCComp.Get("bot_count") or 0) > 0) then
			ply.ZCCompSpawnProtect = CurTime() + ZCComp.Get("spawn_protect")
		end
		if ZCComp.GetPhase() == "active" and not ply.ZCCompRoundSpawn and not (ply:IsBot() and (ZCComp.Get("bot_count") or 0) > 0) then
			if ply:Alive() then ply:KillSilent() end
			ply:ChatPrint("You will spawn on the next round.")
		end
		ply.ZCCompRoundSpawn = nil
	end)
end)

timer.Create("ZCComp_WarmupRespawn", 1, 0, function()
	if not ZCComp.On() then return end
	local phase = ZCComp.GetPhase()
	if phase ~= "warmup" and phase ~= "waiting" then return end
	for _, ply in player.Iterator() do
		if ply:Team() ~= TEAM_SPECTATOR and ply.ZCCompLockTeam ~= TEAM_SPECTATOR and not ply:Alive() and not ply.initialspawn then
			ply.ZCCompRoundSpawn = true
			ply:Spawn()
		end
	end
end)

net.Receive("ZB_SpecMode", function(_, ply)
	if not IsValid(ply) then return end
	if not ZCComp.RateLimit(ply, "specmode", 1) then return end
	local wantSpec = net.ReadBool()
	if not ZCComp.On() then return end
	local phase = ZCComp.GetPhase()
	if wantSpec then
		if phase == "active" or phase == "freeze" then
			ply:ChatPrint("Spectator is locked during a live round. You can spectate after you die.")
			return
		end
		ZCComp.SetPlayerTeam(ply, TEAM_SPECTATOR)
		PrintMessage(HUD_PRINTTALK, ply:Name() .. " joined the spectators.")
		return
	end
	if phase == "active" or phase == "freeze" then
		ply:ChatPrint("Teams are locked until this round ends.")
		return
	end
	ply.ZCCompLockTeam = nil
	ZCComp.AssignUnassigned(ply)
	if not ply:Alive() then
		ply.ZCCompRoundSpawn = true
		ply:Spawn()
	end
	PrintMessage(HUD_PRINTTALK, ply:Name() .. " joined the " .. ZCComp.TeamName(ply:Team()) .. ".")
end)

function ZCComp.SwapSides()
	local loss = ZCComp.LossStreak or { [0] = 0, [1] = 0 }
	ZCComp.LossStreak = { [0] = loss[1] or 0, [1] = loss[0] or 0 }
	for _, ply in player.Iterator() do
		if ply.ZCCompLockTeam == 0 then
			ply.ZCCompLockTeam = 1
			ply:SetTeam(1)
		elseif ply.ZCCompLockTeam == 1 then
			ply.ZCCompLockTeam = 0
			ply:SetTeam(0)
		end
		if (ply.ZCCompLockTeam == 0 or ply.ZCCompLockTeam == 1) and ZCComp.SetMoney then
			ZCComp.SetMoney(ply, ZCComp.Get("start_money"), "halftime")
		end
		ZCComp.Remember(ply)
	end
	PrintMessage(HUD_PRINTTALK, "Halftime: the teams have switched sides. Money has been reset.")
end
