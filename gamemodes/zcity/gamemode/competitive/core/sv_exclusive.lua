-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}

local function ModeCanLaunch(name)
	return function()
		if not ZCComp.On() then
			local mode = zb.modes[name]
			if mode and mode.ZCCompOldCanLaunch then
				return mode.ZCCompOldCanLaunch(mode)
			end
			return true
		end
		return name == "cstrike"
	end
end

function ZCComp.LockModes()
	if not zb or not zb.modes then return end
	for name, mode in pairs(zb.modes) do
		if not mode.ZCCompOldCanLaunch and isfunction(mode.CanLaunch) then
			mode.ZCCompOldCanLaunch = mode.CanLaunch
		end
		mode.CanLaunch = ModeCanLaunch(name)
		ZCComp.ReplaceModeHook(name, "CanLaunch", mode.CanLaunch)
		if ZCComp.On() then
			if name == "cstrike" then
				mode.Chance = 100
				if zb.ModesChances then zb.ModesChances[name] = 100 end
				mode.ForBigMaps = false
				mode.PrintName = "Competitive CT vs T"
			else
				mode.Chance = 0
				if zb.ModesChances then zb.ModesChances[name] = 0 end
			end
		end
	end
	if ZCComp.On() then
		local force = GetConVar("zb_forcemode")
		if force then force:SetString("cstrike") end
		zb.nextround = "cstrike"
		zb.CROUND = "cstrike"
		zb.CROUND_MAIN = "cstrike"
		zb.RoundList = { "cstrike" }
		zb.QueuedModes = {}
	end
end

function ZCComp.ApplyModeNumbers()
	local mode = zb and zb.modes and zb.modes.cstrike
	if not mode or not ZCComp.On() then return end
	mode.start_time = ZCComp.Get("freeze")
	mode.end_time = ZCComp.Get("post_round")
	mode.ROUND_TIME = 99999
	mode.KillMoney = nil
	mode.buymenu = false
	mode.Rounds = ZCComp.Get("regulation_rounds")
	mode.StartMoney = ZCComp.Get("start_money")
end

if zb and zb.PreRound then
	ZCComp._oldPreRound = ZCComp._oldPreRound or zb.PreRound
	function zb:PreRound()
		if not ZCComp.On() then
			return ZCComp._oldPreRound(self)
		end
		ZCComp.ApplyModeNumbers()
		if ZCComp.BlockRounds then
			ZCComp.SetPhase(ZCComp.GetPhase() == "vote" and "vote" or "matchend")
			return
		end
		if ZCComp.PlayingCount() < ZCComp.Get("min_players") then
			if ZCComp.GetPhase() ~= "warmup" then
				ZCComp.SetPhase("waiting")
			end
			zb.START_TIME = nil
			return
		end
		if zb.ROUND_STATE == 0 then
			zb.END_TIME = nil
			if not zb.START_TIME then
				local delay = ZCComp.WarmupCompleted and ZCComp.Get("freeze") or 1
				zb.START_TIME = CurTime() + delay
				if ZCComp.WarmupCompleted then
					ZCComp.SetPhase("freeze")
					SetGlobalFloat("zccomp_deadline", zb.START_TIME)
				end
			end
			if zb.START_TIME < CurTime() then
				zb:RoundStart()
			end
		end
	end
end

local function RejectForeignMode(ply, modeKey)
	if not ZCComp.On() then return false end
	if modeKey == "cstrike" then return false end
	if IsValid(ply) then
		ply:ChatPrint("This server only runs Competitive CT vs T.")
	end
	return true
end

net.Receive("AdminSetGameMode", function(_, ply)
	local command = net.ReadString()
	local modeKey = net.ReadString()
	net.ReadBool()
	if not ZCComp.IsAdmin(ply) then
		if IsValid(ply) and ZCComp.Violate then
			ZCComp.Violate(ply, "admin_command", "high", { action = command })
		end
		return
	end
	if RejectForeignMode(ply, modeKey) then
		ZCComp.LockModes()
		return
	end
	if command == "setforcemode" or command == "setmode" then
		ZCComp.LockModes()
		if IsValid(ply) then ply:ChatPrint("Competitive CT vs T stays forced.") end
	end
end)

net.Receive("ZB_UpdateRoundList", function(_, ply)
	net.ReadTable()
	net.ReadBool()
	if not ZCComp.IsAdmin(ply) then return end
	if ZCComp.On() then
		ZCComp.LockModes()
		if IsValid(ply) then ply:ChatPrint("Round rotation is locked to Competitive CT vs T.") end
	end
end)

if zb and zb.GetModesInfo then
	ZCComp._oldGetModesInfo = ZCComp._oldGetModesInfo or zb.GetModesInfo
	function zb.GetModesInfo()
		if not ZCComp.On() then return ZCComp._oldGetModesInfo() end
		local mode = zb.modes.cstrike
		return {
			{
				key = "cstrike",
				name = "Competitive CT vs T",
				description = "Counter-Terrorists versus Terrorists",
				forBigMaps = false,
				canlaunch = 1,
			},
		}
	end
end

hook.Add("InitPostEntity", "ZCComp_LockModes", function()
	ZCComp.LockModes()
	ZCComp.ApplyModeNumbers()
	if zb and zb.Points then
		zb.Points.ZCCOMP_BUY_T = zb.Points.ZCCOMP_BUY_T or { Color = Color(186, 138, 64), Name = "ZCCOMP_BUY_T" }
		zb.Points.ZCCOMP_BUY_CT = zb.Points.ZCCOMP_BUY_CT or { Color = Color(86, 148, 186), Name = "ZCCOMP_BUY_CT" }
		zb.Points.ZCCOMP_BUY_BOTH = zb.Points.ZCCOMP_BUY_BOTH or { Color = Color(180, 180, 180), Name = "ZCCOMP_BUY_BOTH" }
	end
end)

ZCComp.LockModes()
ZCComp.ApplyModeNumbers()

hook.Add("PlayerInitialSpawn", "ZCComp_Welcome", function(ply)
	timer.Simple(5, function()
		if not IsValid(ply) or not ZCComp.On() then return end
		ply:ChatPrint("Competitive CT vs T. Press B to buy. Say !source for the AGPL source offer.")
	end)
end)

hook.Remove("HarmDone", "CS_PlayerDeath")
