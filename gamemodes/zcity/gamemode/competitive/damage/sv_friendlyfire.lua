-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- Friendly damage is rejected before ZCity's organism hook applies bleeding, fractures, pain, or ragdoll effects.

ZCComp = ZCComp or {}

function ZCComp.ShouldProtect(attacker, victim)
	if not ZCComp.On() then return false end
	if ZCComp.Get("friendly_fire") then return false end
	victim = ZCComp.ResolveVictim(victim)
	attacker = ZCComp.ResolveAttacker(attacker)
	if not IsValid(victim) or not victim:IsPlayer() then return false end
	if victim.suiciding then return false end
	if not IsValid(attacker) or not attacker:IsPlayer() then return false end
	if attacker == victim or attacker.suiciding then return false end
	if attacker:Team() ~= victim:Team() then return false end
	if attacker:Team() ~= 0 and attacker:Team() ~= 1 then return false end
	return true
end

function ZCComp.SpawnProtected(victim, attacker)
	victim = ZCComp.ResolveVictim(victim)
	attacker = ZCComp.ResolveAttacker(attacker)
	if not IsValid(victim) or not IsValid(attacker) or not attacker:IsPlayer() then return false end
	if attacker == victim or victim.suiciding or attacker.suiciding then return false end
	return victim.ZCCompSpawnProtect and victim.ZCCompSpawnProtect > CurTime()
end

function ZCComp.BlockDamage(ent, dmg)
	if not ZCComp.On() or not dmg then return false end
	local victim = ZCComp.ResolveVictim(ent)
	if not IsValid(victim) then return false end
	if victim.suiciding then return false end
	local attacker = ZCComp.ResolveAttacker(dmg:GetAttacker()) or ZCComp.ResolveAttacker(dmg:GetInflictor())
	if IsValid(attacker) and attacker == victim then return false end
	if ZCComp.SpawnProtected(victim, attacker) or ZCComp.ShouldProtect(attacker, victim) then
		return true
	end
	local inflictor = dmg:GetInflictor()
	if IsValid(inflictor) and inflictor.GetPhysicsAttacker then
		local physicsAttacker = inflictor:GetPhysicsAttacker(3)
		if IsValid(physicsAttacker) and physicsAttacker == victim then return false end
		if ZCComp.ShouldProtect(physicsAttacker, victim) or ZCComp.SpawnProtected(victim, physicsAttacker) then
			return true
		end
	end
	return false
end

local function Reject(ent, dmg, reason)
	local victim = ZCComp.ResolveVictim(ent)
	if IsValid(victim) then
		victim.ZCCompKnockUntil = CurTime() + 1
	end
	dmg:SetDamage(0)
	dmg:ScaleDamage(0)
	dmg:SetDamageForce(vector_origin)
	if ZCComp.Log and IsValid(victim) then
		local attacker = ZCComp.ResolveAttacker(dmg:GetAttacker())
		if ZCComp.RateLimit(attacker or victim, "fflog" .. (IsValid(attacker) and attacker:EntIndex() or 0), 1) then
			ZCComp.Log("damage", {
				steamid64 = IsValid(attacker) and attacker:SteamID64() or "",
				name = IsValid(attacker) and attacker:Nick() or "world",
				victim = victim:SteamID64(),
				victim_name = victim:Nick(),
				category = reason,
				severity = "blocked",
				action = "rejected",
				damage_type = dmg:GetDamageType(),
			})
		end
	end
end

hook.Add("EntityTakeDamage", "ZCComp_FriendlyFire", function(ent, dmg)
	if not ZCComp.On() then return end
	local victim = ZCComp.ResolveVictim(ent)
	if IsValid(victim) and (dmg:IsDamageType(DMG_BLAST) or dmg:IsDamageType(DMG_BLAST_SURFACE) or dmg:IsDamageType(DMG_CLUB)) then
		victim.ZCCompKnockUntil = CurTime() + 2
	end
	if ZCComp.BlockDamage(ent, dmg) then
		Reject(ent, dmg, "friendly_fire")
		return true
	end
end, -2000)

hook.Add("PlayerShouldTakeDamage", "ZCComp_FriendlyFire", function(ply, attacker)
	if not ZCComp.On() then return end
	if ZCComp.ShouldProtect(attacker, ply) or ZCComp.SpawnProtected(ply, attacker) then
		return false
	end
end, -2000)

local function ProtectCall(victim, fn, ...)
	if ZCComp.On() and IsValid(ZCComp.BlastAttacker) and CurTime() <= (ZCComp.BlastUntil or 0) then
		local resolved = ZCComp.ResolveVictim(victim) or victim
		if ZCComp.ShouldProtect(ZCComp.BlastAttacker, resolved) or ZCComp.SpawnProtected(resolved, ZCComp.BlastAttacker) then
			return
		end
	end
	return fn(...)
end

hook.Add("InitPostEntity", "ZCComp_WrapBlast", function()
	if ZCComp.BlastWrapped then return end
	ZCComp.BlastWrapped = true

	local function Note(attacker, inflictor)
		local ply = ZCComp.ResolveAttacker(attacker) or ZCComp.ResolveAttacker(inflictor)
		if IsValid(ply) then
			ZCComp.BlastAttacker = ply
			ZCComp.BlastUntil = CurTime() + 0.3
		end
	end

	if util and util.BlastDamage then
		local old = util.BlastDamage
		function util.BlastDamage(inflictor, attacker, pos, radius, damage)
			Note(attacker, inflictor)
			return old(inflictor, attacker, pos, radius, damage)
		end
	end
	if util and util.BlastDamageInfo then
		local old = util.BlastDamageInfo
		function util.BlastDamageInfo(dmg, pos, radius)
			Note(dmg:GetAttacker(), dmg:GetInflictor())
			return old(dmg, pos, radius)
		end
	end
	if hg and hg.ExplosionDisorientation then
		local old = hg.ExplosionDisorientation
		function hg.ExplosionDisorientation(ent, ...)
			return ProtectCall(ent, old, ent, ...)
		end
	end
	if hg and hg.LightStunPlayer then
		local old = hg.LightStunPlayer
		function hg.LightStunPlayer(ply, ...)
			return ProtectCall(ply, old, ply, ...)
		end
	end
	if hg and hg.AddForceRag then
		local old = hg.AddForceRag
		function hg.AddForceRag(ply, ...)
			return ProtectCall(ply, old, ply, ...)
		end
	end
	if hg and hg.organism and hg.organism.AddWound then
		local old = hg.organism.AddWound
		function hg.organism.AddWound(ent, tr, bone, dmgInfo, ...)
			if dmgInfo and ZCComp.BlockDamage(ent, dmgInfo) then return end
			return old(ent, tr, bone, dmgInfo, ...)
		end
	end
end)
