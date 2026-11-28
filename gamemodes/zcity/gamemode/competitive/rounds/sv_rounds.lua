-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}
ZCComp.Score = ZCComp.Score or { [0] = 0, [1] = 0 }
ZCComp.Objective = ZCComp.Objective or "elimination"
ZCComp.ObjectiveStatus = "Waiting"

util.AddNetworkString("zccomp_roundend")

local function PointCount(group)
	if not zb or not zb.GetMapPoints then return 0 end
	local points = zb.GetMapPoints(group)
	if not istable(points) then return 0 end
	return #points
end

function ZCComp.DetectObjective()
	if PointCount("BOMB_ZONE_A") >= 2 or PointCount("BOMB_ZONE_B") >= 2 then
		return "bomb"
	end
	if PointCount("HOSTAGE_DELIVERY_ZONE") >= 2 then
		return "hostage"
	end
	return "elimination"
end

function ZCComp.AliveCounts()
	local terrorists, counters = 0, 0
	if zb and zb.CheckAliveTeams then
		local teamsAlive = zb:CheckAliveTeams(true)
		terrorists = #(teamsAlive[0] or {})
		counters = #(teamsAlive[1] or {})
	end
	return terrorists, counters
end

function ZCComp.DecideWinner(timedOut)
	local terrorists, counters = ZCComp.AliveCounts()
	local objective = ZCComp.Objective or "elimination"

	if objective == "bomb" then
		if ZCComp.Defused then return 1, "The bomb was defused.", true end
		if zb.bombexploded then return 0, "The bomb exploded.", true end
		local planted = IsValid(zb.bomb) and zb.bomb:GetNWBool("active")
		if terrorists == 0 and not planted then return 1, "The Terrorists were eliminated.", true end
		if counters == 0 then return 0, "The Counter-Terrorists were eliminated.", true end
		if planted then return nil, nil, false end
		if timedOut then return 1, "Time expired.", true end
		return nil, nil, false
	end

	if objective == "hostage" then
		local hostage = zb.hostage
		if not IsValid(hostage) then
			if IsValid(zb.hostageLastTouched) then
				local winner = zb.hostageLastTouched:Team() == 0 and 1 or 0
				return winner, "The hostage is gone.", true
			end
			return nil, "The hostage is gone.", true
		end
		if hostage.organism and hostage.organism.alive == false then
			return 1, "The hostage was killed.", true
		end
		if HostageInZone and HostageInZone(hostage:GetPos()) then
			return 1, "The hostage was rescued.", true
		end
		if terrorists == 0 then return 1, "The Terrorists were eliminated.", true end
		if counters == 0 then return 0, "The Counter-Terrorists were eliminated.", true end
		if timedOut then return 0, "Time expired.", true end
		return nil, nil, false
	end

	if terrorists == 0 and counters == 0 then return nil, "Both teams were eliminated.", true end
	if terrorists == 0 and counters > 0 then return 1, "The Terrorists were eliminated.", true end
	if counters == 0 and terrorists > 0 then return 0, "The Counter-Terrorists were eliminated.", true end
	if timedOut then
		if counters > terrorists then return 1, "Time expired.", true end
		if terrorists > counters then return 0, "Time expired.", true end
		return nil, "Time expired.", true
	end
	return nil, nil, false
end

function ZCComp.MatchStatus()
	local scoreT = ZCComp.Score[0] or 0
	local scoreCT = ZCComp.Score[1] or 0
	local lead = math.max(scoreT, scoreCT)
	local trail = math.min(scoreT, scoreCT)
	local played = ZCComp.RoundIndex or 0
	if not ZCComp.Overtime then
		if lead >= ZCComp.Get("rounds_to_win") then return true, false, false end
		if played >= ZCComp.Get("regulation_rounds") then
			if lead ~= trail then return true, false, false end
			if ZCComp.Get("overtime") then return false, true, false end
			return true, false, false
		end
		if played == ZCComp.Get("halftime_round") and not ZCComp.HalftimeDone then
			return false, false, true
		end
		return false, false, false
	end
	if lead - trail >= ZCComp.Get("ot_win_by") and played > ZCComp.Get("regulation_rounds") then
		return true, false, false
	end
	return false, false, false
end

function ZCComp.PublishScores()
	SetGlobalInt("zccomp_score_t", ZCComp.Score[0] or 0)
	SetGlobalInt("zccomp_score_ct", ZCComp.Score[1] or 0)
	SetGlobalInt("zccomp_round", ZCComp.RoundIndex or 0)
	SetGlobalBool("zccomp_overtime", ZCComp.Overtime and true or false)
	SetGlobalString("zccomp_objective", ZCComp.Objective or "elimination")
	SetGlobalString("zccomp_status", ZCComp.ObjectiveStatus or "")
	local terrorists, counters = ZCComp.AliveCounts()
	SetGlobalInt("zccomp_alive_t", terrorists)
	SetGlobalInt("zccomp_alive_ct", counters)
end

function ZCComp.SpawnBomb()
	local terrorists = team.GetPlayers(0)
	if #terrorists < 1 then return end
	local ply = terrorists[math.random(#terrorists)]
	if not IsValid(ply) then return end
	local ent = ents.Create("bomb")
	if not IsValid(ent) then return end
	ent:SetPos(ply:EyePos())
	ent:Spawn()
	zb.bomb = ent
	ent.tbl = zb.modes.cstrike
	ZCComp.ObjectiveStatus = "Bomb carried"
	ZCComp.PublishScores()
end

function ZCComp.SpawnHostage()
	local terrorists = team.GetPlayers(0)
	if #terrorists < 1 then return end
	local ply = terrorists[math.random(#terrorists)]
	if not IsValid(ply) then return end
	local ok = pcall(function()
		local ent = ents.Create("prop_ragdoll")
		if not IsValid(ent) then return end
		ent:SetModel("models/player/hostage/hostage_0" .. math.random(4) .. ".mdl")
		ent:SetPos(ply:GetPos())
		ent:Spawn()
		ent:SetCollisionGroup(COLLISION_GROUP_WEAPON)
		if hg and hg.organism then
			hg.organism.Add(ent)
			hg.organism.Clear(ent.organism)
			ent.organism.fakePlayer = true
		end
		zb.hostage = ent
		if hg.handcuff then
			timer.Simple(1, function()
				if IsValid(ent) then hg.handcuff(ent) end
			end)
		end
	end)
	if not ok then
		ZCComp.Objective = "elimination"
		ZCComp.ObjectiveStatus = "Elimination"
		PrintMessage(HUD_PRINTTALK, "Hostage models are not mounted. This round is elimination.")
	else
		ZCComp.ObjectiveStatus = "Hostage held"
	end
	ZCComp.PublishScores()
end

function ZCComp.PrepareRound(isWarmup)
	game.CleanUpMap()
	zb.bomb = nil
	zb.hostage = nil
	zb.bombexploded = nil
	ZCComp.Defused = false
	ZCComp.Objective = isWarmup and "elimination" or ZCComp.DetectObjective()
	zb.rtype = ZCComp.Objective
	ZCComp.ObjectiveStatus = isWarmup and "Warm-up" or (ZCComp.Objective == "elimination" and "Elimination" or ZCComp.Objective)
	if not isWarmup and ZCComp.Objective == "elimination" and #ents.FindByClass("func_bomb_target") > 0 then
		PrintMessage(HUD_PRINTTALK, "Bomb targets exist, but ZCity bomb zones are missing. Use the map tool to place BOMB_ZONE_A and BOMB_ZONE_B. This round is elimination.")
	end

	for _, ply in player.Iterator() do
		if ply:Team() == TEAM_SPECTATOR or ply.ZCCompLockTeam == TEAM_SPECTATOR then continue end
		ply.ZCCompRoundSpawn = true
		if not ply:Alive() then ply:Spawn() end
		if ply.SetupTeam then ply:SetupTeam(ply:Team()) end
		ply.ZCCompSpawnProtect = CurTime() + ZCComp.Get("spawn_protect")
		ply.ZCCompTeleportGrace = CurTime() + 2
	end

	if not isWarmup and ZCComp.Objective == "bomb" then
		timer.Simple(2, function()
			if ZCComp.BlockRounds then return end
			ZCComp.SpawnBomb()
		end)
	elseif not isWarmup and ZCComp.Objective == "hostage" then
		timer.Simple(2, function()
			if ZCComp.BlockRounds then return end
			ZCComp.SpawnHostage()
		end)
	end

	net.Start("tdm_start")
		net.WriteString(ZCComp.Objective or "elimination")
	net.Broadcast()
	ZCComp.PublishScores()
end

function ZCComp.ResetMatchState()
	ZCComp.MatchId = (ZCComp.MatchId or 1) + 1
	ZCComp.Score = { [0] = 0, [1] = 0 }
	ZCComp.LossStreak = { [0] = 0, [1] = 0 }
	ZCComp.RoundIndex = 0
	ZCComp.RoundSerial = 0
	ZCComp.RoundPaid = {}
	ZCComp.HalftimeDone = false
	ZCComp.Overtime = false
	ZCComp.WarmupCompleted = false
	ZCComp.WarmupPrepared = false
	ZCComp.BlockRounds = false
	ZCComp.PendingWinner = nil
	ZCComp.Defused = false
	SetGlobalBool("zccomp_overtime", false)
	ZCComp.PublishScores()
end

local function WrapBomb()
	local stored = scripted_ents.GetStored("bomb")
	if not stored or not stored.t or stored.t.ZCCompWrapped then return end
	local ent = stored.t
	ent.ZCCompWrapped = true
	local activate = ent.ActivateBomb
	local disable = ent.DisableBomb
	function ent:ActivateBomb(...)
		local result = activate and activate(self, ...) or nil
		if ZCComp.On() and not self.ZCCompPlantPaid then
			self.ZCCompPlantPaid = true
			local ply = self.user
			if IsValid(ply) and ply:IsPlayer() then
				ZCComp.Reward(ply, ZCComp.Get("plant_reward"), "bomb plant")
			end
			local seconds = 40
			if self.GetNetVar and self:GetNetVar("timer") then
				seconds = math.max(self:GetNetVar("timer") - CurTime(), 1)
			elseif self.ExplodeTime then
				seconds = self.ExplodeTime
			end
			ZCComp.RoundDeadline = CurTime() + seconds + 1
			SetGlobalFloat("zccomp_deadline", ZCComp.RoundDeadline)
			ZCComp.ObjectiveStatus = "Bomb planted"
			ZCComp.PublishScores()
		end
		return result
	end
	function ent:DisableBomb(...)
		local result = disable and disable(self, ...) or nil
		if ZCComp.On() then
			ZCComp.Defused = true
			local ply = self.user
			if IsValid(ply) and ply:IsPlayer() and ply:Team() == 1 then
				ZCComp.Reward(ply, ZCComp.Get("defuse_reward"), "bomb defuse")
			end
			ZCComp.ObjectiveStatus = "Bomb defused"
			ZCComp.PublishScores()
		end
		return result
	end
end

function ZCComp.InstallRoundMode()
	local mode = zb and zb.modes and zb.modes.cstrike
	if not mode or mode.ZCCompInstalled then return end
	mode.ZCCompInstalled = true
	local giveGear = mode.GiveEquipment
	if zb.EndRound and not zb.ZCCompEndGuard then
		zb.ZCCompEndGuard = true
		local oldEnd = zb.EndRound
		function zb:EndRound()
			if ZCComp.On() and zb.ROUND_STATE == 3 then return end
			return oldEnd(self)
		end
	end

	ZCComp.ReplaceModeHook("cstrike", "ShouldRoundEnd", function(self)
		if not ZCComp.On() then return false end
		local phase = ZCComp.GetPhase()
		if phase == "warmup" then
			return ZCComp.WarmupEnd ~= nil and CurTime() >= ZCComp.WarmupEnd and ZCComp.PlayingCount() >= ZCComp.Get("min_players")
		end
		if phase ~= "active" then return false end
		if CurTime() < (ZCComp.RoundLive or 0) + 8 then return false end
		local timedOut = CurTime() >= (ZCComp.RoundDeadline or math.huge)
		local winner, reason, finished = ZCComp.DecideWinner(timedOut)
		if finished then
			ZCComp.PendingWinner = winner
			ZCComp.PendingReason = reason
			return true
		end
		return false
	end)

	ZCComp.ReplaceModeHook("cstrike", "EndRound", function(self)
		if not ZCComp.On() then return end
		if ZCComp.RoundAwarded == ZCComp.RoundSerial then return end
		ZCComp.RoundAwarded = ZCComp.RoundSerial
		if ZCComp.GetPhase() == "warmup" then
			ZCComp.WarmupCompleted = true
			ZCComp.SetPhase("ending")
			PrintMessage(HUD_PRINTTALK, "Warm-up complete. The match is starting.")
			return
		end
		if ZCComp.AdminSkipScore then
			ZCComp.AdminSkipScore = false
			ZCComp.SetPhase("ending")
			PrintMessage(HUD_PRINTTALK, "The round was restarted.")
			return
		end
		local winner = ZCComp.PendingWinner
		local reason = ZCComp.PendingReason or "Round over."
		ZCComp.PendingWinner = nil
		ZCComp.PendingReason = nil
		if winner == 0 or winner == 1 then
			ZCComp.Score[winner] = (ZCComp.Score[winner] or 0) + 1
		end
		if ZCComp.PayRound then ZCComp.PayRound(winner, reason) end
		local matchOver, startOvertime, halftime = ZCComp.MatchStatus()
		ZCComp.PendingHalftime = halftime
		ZCComp.PendingOvertime = startOvertime
		ZCComp.PendingMatchEnd = matchOver
		if matchOver then ZCComp.BlockRounds = true end
		ZCComp.SetPhase("ending")
		ZCComp.ObjectiveStatus = reason
		ZCComp.PublishScores()
		net.Start("zccomp_roundend")
			net.WriteInt(winner == nil and -1 or winner, 4)
			net.WriteString(reason)
		net.Broadcast()
		local name = winner == 1 and "Counter-Terrorists" or winner == 0 and "Terrorists" or "Nobody"
		PrintMessage(HUD_PRINTTALK, name .. " — " .. reason)
	end)

	ZCComp.ReplaceModeHook("cstrike", "Intermission", function(self)
		if not ZCComp.On() then return end
		ZCComp.ApplyModeNumbers()
		if ZCComp.PendingMatchEnd or ZCComp.BlockRounds then
			ZCComp.PendingMatchEnd = nil
			ZCComp.SetPhase("matchend")
			if ZCComp.BeginVote then ZCComp.BeginVote() end
			return
		end
		if ZCComp.PendingOvertime then
			ZCComp.PendingOvertime = nil
			ZCComp.Overtime = true
			PrintMessage(HUD_PRINTTALK, "Regulation is tied. Overtime.")
			if ZCComp.SwapSides then ZCComp.SwapSides() end
		elseif ZCComp.PendingHalftime then
			ZCComp.PendingHalftime = nil
			ZCComp.HalftimeDone = true
			if ZCComp.SwapSides then ZCComp.SwapSides() end
		end
		if ZCComp.ReplayRound then
			ZCComp.ReplayRound = nil
		else
			ZCComp.RoundIndex = (ZCComp.RoundIndex or 0) + 1
		end
		ZCComp.RoundSerial = (ZCComp.RoundSerial or 0) + 1
		ZCComp.PrepareRound(false)
		ZCComp.SetPhase("freeze")
		zb.START_TIME = CurTime() + ZCComp.Get("freeze")
		SetGlobalFloat("zccomp_deadline", zb.START_TIME)
		SetGlobalFloat("zccomp_buy_until", CurTime() + ZCComp.Get("buy_time"))
		ZCComp.PublishScores()
	end)

	ZCComp.ReplaceModeHook("cstrike", "RoundStart", function(self)
		if not ZCComp.On() then return end
		for _, ply in player.Iterator() do
			if ply:Alive() then ply:Freeze(false) end
		end
		if not ZCComp.WarmupCompleted then
			ZCComp.SetPhase("warmup")
			ZCComp.WarmupEnd = CurTime() + ZCComp.Get("warmup")
			SetGlobalFloat("zccomp_deadline", ZCComp.WarmupEnd)
			SetGlobalFloat("zccomp_buy_until", ZCComp.WarmupEnd)
			if not ZCComp.WarmupPrepared then
				ZCComp.WarmupPrepared = true
				ZCComp.PrepareRound(true)
				if self.GiveEquipment then self:GiveEquipment() end
			end
			PrintMessage(HUD_PRINTTALK, "Warm-up. Buy is open and players respawn.")
			return
		end
		ZCComp.SetPhase("active")
		ZCComp.RoundLive = CurTime()
		ZCComp.RoundDeadline = CurTime() + ZCComp.Get("round_time")
		SetGlobalFloat("zccomp_deadline", ZCComp.RoundDeadline)
		for _, ply in player.Iterator() do
			ply.ZCCompRoundSpawn = nil
			if ply:Team() == 0 or ply:Team() == 1 then
				ply.ZCCompPresent = ZCComp.RoundSerial
				ply.ZCCompSpawnProtect = CurTime() + ZCComp.Get("spawn_protect")
				ply.ZCCompDamageBy = {}
			end
		end
		ZCComp.PublishScores()
	end)

	ZCComp.ReplaceModeHook("cstrike", "RoundStartPost", function()
		if ZCComp.On() and NextRound then NextRound("cstrike") end
	end)

	ZCComp.ReplaceModeHook("cstrike", "CanSpawn", function(_, ply)
		local phase = ZCComp.GetPhase()
		return phase == "warmup" or phase == "waiting"
	end)

	ZCComp.ReplaceModeHook("cstrike", "DontKillPlayer", function()
		return false
	end)

	ZCComp.ReplaceModeHook("cstrike", "OverrideBalance", function()
		return true
	end)

	ZCComp.ReplaceModeHook("cstrike", "HG_MovementCalc_2", function() end)

	ZCComp.ReplaceModeHook("cstrike", "ShowSpare1", function(_, ply)
		if ZCComp.RequestBuyOpen then ZCComp.RequestBuyOpen(ply) end
	end)

	ZCComp.ReplaceModeHook("cstrike", "GuiltCheck", function()
		return 0, false
	end)

	ZCComp.ReplaceModeHook("cstrike", "GiveEquipment", function(self)
		if giveGear then giveGear(self) end
		timer.Simple(0.35, function()
			if not ZCComp.On() or not ZCComp.GiveStarter then return end
			for _, ply in player.Iterator() do
				if IsValid(ply) and ply:Alive() then ZCComp.GiveStarter(ply) end
			end
		end)
	end)

	ZCComp.ApplyModeNumbers()
end

function ZCComp.RestartRound()
	if ZCComp.GetPhase() == "warmup" then
		ZCComp.WarmupEnd = CurTime() + ZCComp.Get("warmup")
		SetGlobalFloat("zccomp_deadline", ZCComp.WarmupEnd)
		PrintMessage(HUD_PRINTTALK, "Warm-up timer restarted.")
		return
	end
	ZCComp.AdminSkipScore = true
	ZCComp.ReplayRound = true
	if zb and zb.ROUND_STATE == 1 and zb.EndRound then
		zb:EndRound()
	end
end

hook.Add("InitPostEntity", "ZCComp_Rounds", function()
	ZCComp.InstallRoundMode()
	WrapBomb()
	ZCComp.SetPhase("waiting")
	ZCComp.PublishScores()
end)

ZCComp.InstallRoundMode()
timer.Simple(0, WrapBomb)

timer.Create("ZCComp_State", 1, 0, function()
	if ZCComp.On() and ZCComp.PublishScores then ZCComp.PublishScores() end
end)

cvars.AddChangeCallback("zccomp_round_time", function()
	if not ZCComp.On or not ZCComp.On() then return end
	if ZCComp.GetPhase() ~= "active" then return end
	ZCComp.RoundDeadline = CurTime() + ZCComp.Get("round_time")
	SetGlobalFloat("zccomp_deadline", ZCComp.RoundDeadline)
end, "ZCComp_RoundTime")

hook.Add("Think", "ZCComp_BombWatch", function()
	if not ZCComp.On() or ZCComp.GetPhase() ~= "active" then return end
	if (ZCComp._bombWatch or 0) > CurTime() then return end
	ZCComp._bombWatch = CurTime() + 0.25
	if zb.ROUND_STATE ~= 1 then return end
	if zb.bombexploded or ZCComp.Defused then
		if zb.EndRound then zb:EndRound() end
	end
end)

hook.Add("PlayerInitialSpawn", "ZCComp_SourceNotice", function(ply)
	timer.Simple(8, function()
		if not IsValid(ply) then return end
		local url = ZCComp.Get("source_url")
		if url ~= "" then
			ply:ChatPrint("Modified ZCity source: " .. url)
		end
		ply:ChatPrint("Upstream Z-City: " .. ZCComp.Upstream)
	end)
end)
