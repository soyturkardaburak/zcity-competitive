-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- Practice bots stay on the opposite team so weapon tests are not blocked by friendly fire.

ZCComp = ZCComp or {}

local function BotCount()
	local count = 0
	for _, ply in player.Iterator() do
		if ply:IsBot() then count = count + 1 end
	end
	return count
end

function ZCComp.EnemyTeam()
	for _, ply in player.Iterator() do
		if not ply:IsBot() and (ply:Team() == 0 or ply:Team() == 1) then
			return ply:Team() == 0 and 1 or 0
		end
	end
	return 1
end

function ZCComp.HoldBot(ply)
	if not IsValid(ply) or not ply:IsBot() then return end
	local teamId = ZCComp.EnemyTeam()
	ply.ZCCompLockTeam = teamId
	ply:SetTeam(teamId)
	ply.ZCCompSpawnProtect = nil
	if ply.organism then ply.organism.godmode = false end
	if hg and hg.organism and hg.organism.Add and not hg.organism.list[ply] then
		hg.organism.Add(ply)
	end
	if not ply:Alive() then
		ply.ZCCompRoundSpawn = true
		ply:Spawn()
	end
	if ply:GetModel() == "" or ply:GetModel() == "models/error.mdl" then
		ply:SetModel("models/player/group01/male_07.mdl")
	end
	ply:SetSolid(SOLID_BBOX)
	ply:SetNotSolid(false)
	ply:SetCollisionGroup(COLLISION_GROUP_PLAYER)
	ply:SetCustomCollisionCheck(true)
	ply:SetMoveType(MOVETYPE_WALK)
	ply:SetLocalVelocity(vector_origin)
	if not ply.ZCCompHoldPos then
		ply.ZCCompHoldPos = ply:GetPos() + Vector(math.Rand(-120, 120), math.Rand(-120, 120), 0)
	end
	if ply:GetPos():DistToSqr(ply.ZCCompHoldPos) > 16 then
		ply:SetPos(ply.ZCCompHoldPos)
	end
end

function ZCComp.PlaceBot(ply)
	ZCComp.HoldBot(ply)
end

hook.Add("StartCommand", "ZCComp_FreezeBots", function(ply, cmd)
	if not ZCComp.On() or (ZCComp.Get("bot_count") or 0) <= 0 or not ply:IsBot() then return end
	cmd:ClearMovement()
	cmd:ClearButtons()
	cmd:SetForwardMove(0)
	cmd:SetSideMove(0)
	cmd:SetUpMove(0)
end)

timer.Create("ZCComp_Bots", 1.5, 0, function()
	if not ZCComp.On() then return end
	local want = math.Clamp(ZCComp.Get("bot_count") or 0, 0, 16)
	local have = BotCount()
	if want > have then
		game.ConsoleCommand("bot\n")
		print("[ZCComp] Adding a practice bot (" .. (have + 1) .. "/" .. want .. ").")
		return
	end
	if want < have then
		for _, ply in player.Iterator() do
			if ply:IsBot() then
				ply:Kick("Bot count lowered.")
				break
			end
		end
		return
	end
	for _, ply in player.Iterator() do
		if not ply:IsBot() then continue end
		ZCComp.HoldBot(ply)
	end
end)

hook.Add("EntityFireBullets", "ZCComp_BotLag", function(ent, data)
	if not ZCComp.On() or (ZCComp.Get("bot_count") or 0) <= 0 then return end
	if IsValid(ent) and ent:IsPlayer() and not ent:IsBot() then
		data.DisableLagComp = true
	end
end)

hook.Add("PlayerInitialSpawn", "ZCComp_BotJoin", function(ply)
	if not ply:IsBot() or not ZCComp.On() or (ZCComp.Get("bot_count") or 0) <= 0 then return end
	timer.Simple(0.4, function()
		if IsValid(ply) then ZCComp.PlaceBot(ply) end
	end)
end)
