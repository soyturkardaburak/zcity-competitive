-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- This does not claim to stop ESP, wallhacks, or aimbots. Aim statistics are logs only.

ZCComp = ZCComp or {}
ZCComp.Strikes = ZCComp.Strikes or {}

local function Conditions()
	return {
		tick = 1 / (engine.TickInterval and engine.TickInterval() or 0.015),
		players = player.GetCount(),
		map = game.GetMap(),
	}
end

function ZCComp.Violate(ply, category, severity, measured)
	if not ZCComp.On() or not ZCComp.Get("ac_enabled") then return end
	if not IsValid(ply) or ply:IsBot() then return end
	if category == "aim" then severity = "low" end
	local sid = ply:SteamID64() or ""
	local action = "logged"
	if severity == "medium" then action = "flagged" end
	if severity == "high" then action = "rejected" end
	if severity ~= "low" and category ~= "aim" then
		ZCComp.Strikes[sid] = (ZCComp.Strikes[sid] or 0) + (severity == "high" and 2 or 1)
		if ZCComp.Get("ac_kick") and ZCComp.Strikes[sid] >= ZCComp.Get("ac_kick_strikes") then
			action = "kicked"
		end
	end
	ZCComp.Log("security", {
		steamid64 = sid,
		name = ply:Nick(),
		category = category,
		severity = severity,
		action = action,
		measured = measured or {},
		server = Conditions(),
		strikes = ZCComp.Strikes[sid] or 0,
	})
	if action == "kicked" then
		ply:Kick("Repeated invalid competitive actions (" .. category .. ").")
	elseif severity == "medium" or severity == "high" then
		ply.ZCCompFlagged = true
	end
end

local function ExemptMove(ply)
	if not ply:Alive() then return true end
	if ZCComp.IsAdmin(ply) and ply:GetMoveType() == MOVETYPE_NOCLIP then return true end
	if ply:InVehicle() then return true end
	if ply:GetMoveType() == MOVETYPE_LADDER or ply:GetMoveType() == MOVETYPE_NOCLIP then return true end
	if IsValid(ply.FakeRagdoll) then return true end
	if ply.ZCCompKnockUntil and ply.ZCCompKnockUntil > CurTime() then return true end
	if ply.ZCCompTeleportGrace and ply.ZCCompTeleportGrace > CurTime() then return true end
	if ply.ZCCompSpawnProtect and ply.ZCCompSpawnProtect > CurTime() then return true end
	return false
end

timer.Create("ZCComp_MovementGuard", 0.5, 0, function()
	if not ZCComp.On() or not ZCComp.Get("ac_enabled") then return end
	for _, ply in player.Iterator() do
		if ply:IsBot() then continue end
		if ZCComp.Get("ac_speed") and ply:Alive() and not ExemptMove(ply) and ply:GetMoveType() == MOVETYPE_WALK and ply:OnGround() then
			local limit = math.max(ply:GetRunSpeed(), 200) * ZCComp.Get("ac_speed_mul")
			local speed = ply:GetVelocity():Length2D()
			if speed > limit then
				ZCComp.Violate(ply, "speed", "medium", { speed = math.floor(speed), limit = math.floor(limit) })
			end
		end
		if ZCComp.Get("ac_teleport") and ply.ZCCompLastPos and not ExemptMove(ply) then
			local delta = ply:GetPos():Distance(ply.ZCCompLastPos)
			if delta > ZCComp.Get("ac_teleport_dist") and ply:GetMoveType() == MOVETYPE_WALK then
				ZCComp.Violate(ply, "teleport", "high", { distance = math.floor(delta) })
			end
		end
		if ply:GetMoveType() == MOVETYPE_NOCLIP and ply:Alive() and not ZCComp.IsAdmin(ply) then
			ply:SetMoveType(MOVETYPE_WALK)
			ZCComp.Violate(ply, "noclip", "high", {})
		end
		ply.ZCCompLastPos = ply:GetPos()
	end
end)

timer.Create("ZCComp_FireGuard", 0.1, 0, function()
	if not ZCComp.On() or not ZCComp.Get("ac_enabled") or not ZCComp.Get("ac_firerate") then return end
	for _, ply in player.Iterator() do
		if not ply:Alive() then continue end
		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) or not wep.Primary then continue end
		local clip = wep:Clip1() or -1
		local previous = ply.ZCCompClip
		local previousTime = ply.ZCCompClipTime or CurTime()
		if previous and clip >= 0 and clip < previous then
			local shots = previous - clip
			local dt = math.max(CurTime() - previousTime, 0.001)
			local rpm = tonumber(wep.Primary.RPM) or 0
			if rpm <= 0 and tonumber(wep.Primary.Delay) and wep.Primary.Delay > 0 then
				rpm = 60 / wep.Primary.Delay
			end
			if rpm > 30 and shots >= 2 then
				local minimum = (60 / rpm) * shots * 0.45
				if dt < minimum then
					ZCComp.Violate(ply, "firerate", "medium", {
						class = wep:GetClass(),
						rpm = math.floor(rpm),
						dt = dt,
						shots = shots,
					})
				end
			end
			local maxClip = wep.GetMaxClip1 and wep:GetMaxClip1() or 0
			if maxClip > 0 and clip > maxClip + 5 then
				ZCComp.Violate(ply, "ammo", "high", { class = wep:GetClass(), clip = clip, max = maxClip })
			end
		end
		if clip ~= previous then
			ply.ZCCompClip = clip
			ply.ZCCompClipTime = CurTime()
		end
	end
end)

hook.Add("StartCommand", "ZCComp_AimLog", function(ply, cmd)
	if not ZCComp.On() or not ZCComp.Get("ac_enabled") or not ZCComp.Get("ac_aim") then return end
	if not ply:Alive() or not cmd:KeyDown(IN_ATTACK) then
		ply.ZCCompLastAng = cmd:GetViewAngles()
		return
	end
	local ang = cmd:GetViewAngles()
	local last = ply.ZCCompLastAng or ang
	local delta = math.abs(math.AngleDifference(ang.y, last.y)) + math.abs(math.AngleDifference(ang.p, last.p))
	if delta >= ZCComp.Get("ac_aim_snap") and ZCComp.RateLimit(ply, "aimlog", 2) then
		ZCComp.Violate(ply, "aim", "low", { degrees = math.floor(delta) })
	end
	ply.ZCCompLastAng = ang
end)

hook.Add("WeaponEquip", "ZCComp_WeaponGrant", function(wep, ply)
	if not ZCComp.On() or not IsValid(ply) or not IsValid(wep) then return end
	if ply.ZCCompGranting or wep.ZCCompPickedUp then return end
	if ZCComp.GetPhase() ~= "active" and ZCComp.GetPhase() ~= "freeze" then return end
	local class = wep:GetClass()
	if class == "weapon_hands_sh" or class == "weapon_walkie_talkie" or class == "weapon_melee" then return end
	ZCComp.Violate(ply, "weapon_grant", "medium", { class = class })
end)

hook.Add("PlayerCanPickupWeapon", "ZCComp_Pickup", function(ply, wep)
	if IsValid(wep) then wep.ZCCompPickedUp = true end
end)
