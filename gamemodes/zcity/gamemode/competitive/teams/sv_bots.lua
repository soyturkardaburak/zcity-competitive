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

function ZCComp.PlaceBot(ply)
	if not IsValid(ply) or not ply:IsBot() then return end
	local teamId = ZCComp.EnemyTeam()
	ply.ZCCompLockTeam = teamId
	ply:SetTeam(teamId)
	ply.ZCCompSpawnProtect = nil
	ply.ZCCompRoundSpawn = true
	ply.ZCCompTeleportGrace = CurTime() + 2
	if not ply:Alive() then
		ply:Spawn()
	end
	timer.Simple(0, function()
		if not IsValid(ply) then return end
		local enemy = ZCComp.EnemyTeam()
		ply.ZCCompLockTeam = enemy
		ply:SetTeam(enemy)
		ply.ZCCompSpawnProtect = nil
		if ply.SetupTeam then ply:SetupTeam(enemy) end
	end)
end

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
	local enemy = ZCComp.EnemyTeam()
	for _, ply in player.Iterator() do
		if not ply:IsBot() then continue end
		if ply.ZCCompLockTeam ~= enemy or ply:Team() ~= enemy then
			ZCComp.PlaceBot(ply)
		elseif not ply:Alive() and (ZCComp.GetPhase() == "warmup" or ZCComp.GetPhase() == "waiting" or ZCComp.GetPhase() == "active") then
			ply.ZCCompRoundSpawn = true
			ply.ZCCompSpawnProtect = nil
			ply:Spawn()
		end
	end
end)

hook.Add("PlayerInitialSpawn", "ZCComp_BotJoin", function(ply)
	if not ply:IsBot() or not ZCComp.On() or (ZCComp.Get("bot_count") or 0) <= 0 then return end
	timer.Simple(0.4, function()
		if IsValid(ply) then ZCComp.PlaceBot(ply) end
	end)
end)
