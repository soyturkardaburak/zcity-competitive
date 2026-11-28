-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- Movement changes go through ZCity's existing replicated ConVars and predicted SetupMove.

ZCComp = ZCComp or {}

local MOVEMENT_CVARS = {
	walk_speed = "hg_movement_walkspeed",
	run_speed = "hg_movement_runspeed",
	slow_walk_speed = "hg_movement_slowwalkspeed",
	crouch_speed = "hg_movement_crouchwalkspeed",
	accel_mul = "hg_movement_speed_gain_mul",
	decel_mul = "hg_movement_speed_lose_mul",
	inertia_mul = "hg_inertiamul",
	weight_mul = "hg_movement_weightmul_mul",
	stamina_sprint_mul = "hg_organism_stamina_sprint_mul",
}

function ZCComp.ApplyMovement()
	if not ZCComp.On() then return end
	if DEFAULT_JUMP_POWER then
		DEFAULT_JUMP_POWER = ZCComp.Get("jump_power")
	end
	if not SERVER then return end
	for key, cvarName in pairs(MOVEMENT_CVARS) do
		local cv = GetConVar(cvarName)
		if cv then cv:SetFloat(ZCComp.Get(key)) end
	end
	local inertia = GetConVar("hg_inertiaenabled")
	if inertia then inertia:SetBool(ZCComp.Get("inertia_enabled")) end
	local shake = GetConVar("hg_suppression_viewpunch")
	if shake then shake:SetBool(ZCComp.Get("suppression_viewpunch")) end
	if DEFAULT_JUMP_POWER then
		DEFAULT_JUMP_POWER = ZCComp.Get("jump_power")
	end
end

local function FreezeCommand(ply, cmd, mv)
	if cmd then
		cmd:RemoveKey(IN_ATTACK)
		cmd:RemoveKey(IN_ATTACK2)
		cmd:RemoveKey(IN_FORWARD)
		cmd:RemoveKey(IN_BACK)
		cmd:RemoveKey(IN_MOVELEFT)
		cmd:RemoveKey(IN_MOVERIGHT)
		cmd:RemoveKey(IN_JUMP)
		cmd:SetForwardMove(0)
		cmd:SetSideMove(0)
	end
	if mv then
		mv:SetForwardSpeed(0)
		mv:SetSideSpeed(0)
		mv:SetMaxSpeed(1)
		mv:SetMaxClientSpeed(1)
	end
	if SERVER and IsValid(ply) then
		local hands = ply:GetWeapon("weapon_hands_sh")
		if IsValid(hands) then ply:SelectWeapon("weapon_hands_sh") end
	end
end

hook.Add("HG_MovementCalc_2", "ZCComp_Move", function(mul, ply, cmd, mv)
	if not ZCComp.On() or not istable(mul) then return end
	if ZCComp.GetPhase() == "freeze" then
		FreezeCommand(ply, cmd, mv)
		mul[1] = 0.01
		return
	end
	if not IsValid(ply) then return end
	local wep = ply:GetActiveWeapon()
	if IsValid(wep) and ply:KeyDown(IN_ATTACK2) and ishgweapon and ishgweapon(wep) then
		mul[1] = (mul[1] or 1) * ZCComp.Get("aim_move_mul")
	end
end)

hook.Add("SetupMove", "ZCComp_PredictedMove", function(ply, mv, cmd)
	if not ZCComp.On() or not IsValid(ply) or not ply:Alive() then return end
	if ply:GetMoveType() ~= MOVETYPE_WALK then return end
	if ZCComp.GetPhase() == "freeze" then
		FreezeCommand(ply, cmd, mv)
		return
	end
	if not ply:OnGround() and ply:WaterLevel() < 1 then
		local air = ZCComp.Get("air_control")
		if air and air ~= 1 then
			local maxSpeed = mv:GetMaxSpeed() * air
			mv:SetMaxSpeed(maxSpeed)
			mv:SetMaxClientSpeed(maxSpeed)
		end
	end
	if DEFAULT_JUMP_POWER and DEFAULT_JUMP_POWER > 0 then
		local desired = ZCComp.Get("jump_power")
		ply:SetJumpPower(ply:GetJumpPower() * (desired / DEFAULT_JUMP_POWER))
	end
end, 100)

hook.Add("OnPlayerHitGround", "ZCComp_Landing", function(ply, inWater, onFloater, speed)
	if not ZCComp.On() or not IsValid(ply) or inWater then return end
	local damp = ZCComp.Get("landing_dampen") or 0
	if damp <= 0 or speed < 320 then return end
	local vel = ply:GetVelocity()
	local keep = 1 - damp
	ply:SetLocalVelocity(Vector(vel.x * keep, vel.y * keep, vel.z))
end)

hook.Add("player_spawn", "ZCComp_Duck", function(data)
	if not ZCComp.On() then return end
	timer.Simple(0, function()
		local ply = Player(data.userid)
		if not IsValid(ply) then return end
		ply:SetDuckSpeed(ZCComp.Get("duck_speed"))
		ply:SetUnDuckSpeed(ZCComp.Get("duck_speed"))
	end)
end)

hook.Add("Org Think", "ZCComp_Stamina", function(owner, org)
	if not ZCComp.On() or not org or not org.stamina then return end
	local cap = ZCComp.Get("stamina_capacity_mul") or 1
	org.stamina.max = (org.stamina.max or 0) * cap
	if org.stamina[1] and org.stamina[1] > org.stamina.max then
		org.stamina[1] = org.stamina.max
	end
	if not org.stamina.ZCCompRegen then
		org.stamina.regen = (org.stamina.regen or 1) * (ZCComp.Get("stamina_regen_mul") or 1)
		org.stamina.ZCCompRegen = true
	end
end, 100)

local function BindMovement(name)
	cvars.AddChangeCallback(name, function()
		if ZCComp.ApplyMovement then ZCComp.ApplyMovement() end
	end, "ZCComp_" .. name)
end

BindMovement("zccomp_walk_speed")
BindMovement("zccomp_run_speed")
BindMovement("zccomp_slow_walk_speed")
BindMovement("zccomp_crouch_speed")
BindMovement("zccomp_accel_mul")
BindMovement("zccomp_decel_mul")
BindMovement("zccomp_inertia_mul")
BindMovement("zccomp_inertia_enabled")
BindMovement("zccomp_weight_mul")
BindMovement("zccomp_stamina_sprint_mul")
BindMovement("zccomp_suppression_viewpunch")
BindMovement("zccomp_jump_power")
BindMovement("zccomp_exclusive")

hook.Add("InitPostEntity", "ZCComp_ApplyMovement", function()
	timer.Simple(0, function()
		if ZCComp.ApplyMovement then ZCComp.ApplyMovement() end
	end)
end)

if ZCComp.ApplyMovement then
	timer.Simple(0, ZCComp.ApplyMovement)
end
