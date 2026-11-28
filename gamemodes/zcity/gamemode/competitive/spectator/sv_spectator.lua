-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- Dead players follow teammates during a live round. Free roam is disabled unless configured.

ZCComp = ZCComp or {}

local function RestrictSpectate()
	local phase = ZCComp.GetPhase()
	return phase == "active" or phase == "freeze"
end

function ZCComp.SpectatorPool(ply)
	local pool = {}
	local restrict = RestrictSpectate()
	for _, other in player.Iterator() do
		if other == ply or not other:Alive() then continue end
		if other:Team() == TEAM_SPECTATOR then continue end
		if restrict and other:Team() ~= ply:Team() then continue end
		pool[#pool + 1] = other
	end
	return pool
end

function ZCComp.AssignSpectatorTarget(ply)
	if not IsValid(ply) or ply:Alive() then return end
	local pool = ZCComp.SpectatorPool(ply)
	local current = ply.chosenSpectEntity
	local allowed = false
	for _, other in ipairs(pool) do
		if other == current then allowed = true break end
	end
	if not allowed then
		ply.chosenspect = 1
		ply.chosenSpectEntity = pool[1] or ply
	end
	if RestrictSpectate() and not ZCComp.Get("spec_roam") then
		ply.viewmode = 1
	end
end

hook.Remove("PlayerDeathThink", "spectNetwork")

hook.Add("PlayerDeathThink", "ZCComp_Spectate", function(ply)
	if not ZCComp.On() or not IsValid(ply) or ply:Alive() then return end
	ZCComp.AssignSpectatorTarget(ply)
	local target = ply.chosenSpectEntity
	if not IsValid(target) then target = ply end
	ply:SetNWEntity("spect", target)
	ply:SetNWInt("viewmode", ply.viewmode or 1)
	if target ~= ply and ply.viewmode ~= 3 then
		if ply:GetPos():DistToSqr(target:GetPos()) > 100 * 100 then
			ply:SetPos(target:GetPos())
		end
	end
	local roam = ply.viewmode == 3 and (not RestrictSpectate() or ZCComp.Get("spec_roam"))
	if roam then
		if ply:GetMoveType() ~= MOVETYPE_NOCLIP then ply:SetMoveType(MOVETYPE_NOCLIP) end
		if ply:GetObserverMode() ~= OBS_MODE_ROAMING then ply:Spectate(OBS_MODE_ROAMING) end
	else
		if ply:GetMoveType() == MOVETYPE_NOCLIP then ply:SetMoveType(MOVETYPE_WALK) end
		ply.viewmode = 1
	end
end)

net.Receive("ZB_ChooseSpecPly", function(_, ply)
	if not IsValid(ply) or ply:Alive() then return end
	if not ZCComp.RateLimit(ply, "speccycle", 0.05) then return end
	local key = net.ReadInt(32)
	local pool = ZCComp.SpectatorPool(ply)
	if #pool == 0 then
		ply.chosenSpectEntity = ply
		return
	end
	ply.chosenspect = math.Clamp(ply.chosenspect or 1, 1, #pool)
	if key == IN_ATTACK then
		ply.chosenspect = ply.chosenspect + 1
		if ply.chosenspect > #pool then ply.chosenspect = 1 end
	elseif key == IN_ATTACK2 then
		ply.chosenspect = ply.chosenspect - 1
		if ply.chosenspect < 1 then ply.chosenspect = #pool end
	elseif key == IN_RELOAD and (not RestrictSpectate() or ZCComp.Get("spec_roam")) then
		ply.viewmode = (ply.viewmode % 3) + 1
	end
	ply.chosenSpectEntity = pool[ply.chosenspect] or pool[1]
	net.Start("ZB_SpectatePlayer")
		net.WriteEntity(ply.chosenSpectEntity or NULL)
		net.WriteEntity(pool[ply.chosenspect == 1 and #pool or ply.chosenspect - 1] or NULL)
		net.WriteInt(ply.viewmode or 1, 4)
	net.Send(ply)
end)

hook.Add("PlayerDeath", "ZCComp_SpectateDeath", function(ply)
	timer.Simple(0, function()
		if IsValid(ply) then ZCComp.AssignSpectatorTarget(ply) end
	end)
end)

hook.Add("SetupPlayerVisibility", "ZCComp_SpecPVS", function(ply)
	if not ZCComp.On() or ply:Alive() then return end
	ZCComp.AssignSpectatorTarget(ply)
	local target = ply.chosenSpectEntity
	if IsValid(target) and target ~= ply and not target:TestPVS(ply) then
		AddOriginToPVS(target:GetPos())
	end
end)

if GM and GM.PlayerDeathThink then
	local oldDeathThink = GM.PlayerDeathThink
	function GM:PlayerDeathThink(ply)
		if ZCComp.On() and IsValid(ply) and not ply:Alive() then
			ZCComp.AssignSpectatorTarget(ply)
			local target = ply.chosenSpectEntity
			if IsValid(target) and target ~= ply and ply:GetPos():DistToSqr(target:GetPos()) > 100 * 100 then
				ply:SetPos(target:GetPos())
			end
		end
		return oldDeathThink(self, ply)
	end
end
