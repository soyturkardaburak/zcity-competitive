-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

hook.Add("OnEntityCreated", "ZCComp_Stamp", function(ent)
	timer.Simple(0, function()
		if IsValid(ent) then ent.ZCCompBorn = CurTime() end
	end)
end)

timer.Create("ZCComp_Cleanup", 15, 0, function()
	if not ZCComp.On() then return end
	local weaponAge = ZCComp.Get("cleanup_weapons") or 0
	local ragAge = ZCComp.Get("cleanup_ragdolls") or 0
	local now = CurTime()
	for _, ent in ipairs(ents.GetAll()) do
		if not IsValid(ent) or not ent.ZCCompBorn then continue end
		local age = now - ent.ZCCompBorn
		if weaponAge > 0 and ent:IsWeapon() and not IsValid(ent:GetOwner()) and age > weaponAge then
			if ent:GetClass() ~= "weapon_hands_sh" then ent:Remove() end
			continue
		end
		if ragAge > 0 and ent:GetClass() == "prop_ragdoll" and age > ragAge then
			if zb and (ent == zb.hostage or ent == zb.bomb) then continue end
			local owner = hg and hg.RagdollOwner and hg.RagdollOwner(ent)
			if IsValid(owner) then continue end
			ent:Remove()
		end
	end
end)

concommand.Add("zccomp_perf", function(ply)
	if IsValid(ply) and not ZCComp.IsAdmin(ply) then return end
	local weapons, ragdolls = 0, 0
	for _, ent in ipairs(ents.GetAll()) do
		if ent:IsWeapon() then weapons = weapons + 1 end
		if ent:GetClass() == "prop_ragdoll" then ragdolls = ragdolls + 1 end
	end
	local thinks = 0
	local hooks = hook.GetTable()["Think"] or {}
	for _ in pairs(hooks) do thinks = thinks + 1 end
	local line = string.format("players=%d entities=%d weapons=%d ragdolls=%d think_hooks=%d phase=%s", player.GetCount(), #ents.GetAll(), weapons, ragdolls, thinks, ZCComp.GetPhase())
	if IsValid(ply) then ply:ChatPrint(line) else print(line) end
	print("[ZCComp] " .. line .. " — this is a snapshot, not a 24-player load test.")
end)
