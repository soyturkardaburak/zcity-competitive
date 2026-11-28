-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}
ZCComp.LossStreak = ZCComp.LossStreak or { [0] = 0, [1] = 0 }
ZCComp.RoundPaid = ZCComp.RoundPaid or {}

function ZCComp.GetMoney(ply)
	if not IsValid(ply) then return 0 end
	return ZCComp.ClampMoney(ply.ZCCompMoney or 0)
end

function ZCComp.SetMoney(ply, amount, reason)
	if not IsValid(ply) then return 0 end
	if ZCComp.Get("infinite_money") and not ply:IsBot() then
		amount = ZCComp.Get("max_money")
	end
	local before = ZCComp.GetMoney(ply)
	local value = ZCComp.ClampMoney(amount)
	ply.ZCCompMoney = value
	ply:SetNWInt("TDM_Money", value)
	if reason and reason ~= "sync" and value ~= before and ZCComp.Log then
		ZCComp.Log("purchase", {
			steamid64 = ply:SteamID64(),
			name = ply:Nick(),
			category = reason,
			severity = "info",
			action = "balance",
			before = before,
			after = value,
		})
	end
	ZCComp.Remember(ply)
	return value
end

function ZCComp.AddMoney(ply, delta, reason)
	if not IsValid(ply) or ply:Team() == TEAM_SPECTATOR then return 0 end
	return ZCComp.SetMoney(ply, ZCComp.GetMoney(ply) + (tonumber(delta) or 0), reason)
end

function ZCComp.Reward(ply, amount, reason)
	amount = math.floor(tonumber(amount) or 0)
	if amount == 0 or not IsValid(ply) then return end
	ZCComp.AddMoney(ply, amount, reason)
	ply:ChatPrint((amount >= 0 and "+" or "") .. ZCComp.FormatMoney(amount) .. " (" .. tostring(reason) .. ").")
end

function ZCComp.PayRound(winner, reason)
	local serial = ZCComp.RoundSerial or 0
	if ZCComp.RoundPaid[serial] then return end
	ZCComp.RoundPaid[serial] = true
	local loss = ZCComp.LossStreak or { [0] = 0, [1] = 0 }
	for teamId = 0, 1 do
		local won = winner == teamId
		if won then
			loss[teamId] = 0
		elseif winner == 0 or winner == 1 then
			loss[teamId] = (loss[teamId] or 0) + 1
		end
	end
	ZCComp.LossStreak = loss
	for _, ply in player.Iterator() do
		if ply.ZCCompPresent ~= serial then continue end
		if ply:Team() ~= 0 and ply:Team() ~= 1 then continue end
		if winner == ply:Team() then
			ZCComp.Reward(ply, ZCComp.CalcWinReward(), "round win")
		elseif winner == 0 or winner == 1 then
			local streak = math.max((loss[ply:Team()] or 1) - 1, 0)
			ZCComp.Reward(ply, ZCComp.CalcLossReward(streak), "round loss")
		else
			ZCComp.Reward(ply, ZCComp.CalcLossReward(0), "round draw")
		end
	end
	ZCComp.DebugPrint("Paid round " .. serial .. " winner " .. tostring(winner) .. " (" .. tostring(reason) .. ")")
end

hook.Add("PlayerDeath", "ZCComp_KillReward", function(victim, inflictor, attacker)
	if not ZCComp.On() or ZCComp.GetPhase() ~= "active" then return end
	if not IsValid(victim) then return end
	victim:SetNWInt("zccomp_deaths", victim:GetNWInt("zccomp_deaths", 0) + 1)
	if ZCComp.Log then
		ZCComp.Log("damage", {
			steamid64 = IsValid(attacker) and attacker:IsPlayer() and attacker:SteamID64() or "",
			name = IsValid(attacker) and attacker:IsPlayer() and attacker:Nick() or "world",
			victim = victim:SteamID64(),
			victim_name = victim:Nick(),
			category = "kill",
			severity = "info",
			action = "applied",
			weapon = IsValid(inflictor) and inflictor:GetClass() or "",
		})
	end
	if not IsValid(attacker) or not attacker:IsPlayer() or attacker == victim then return end
	if attacker:Team() == victim:Team() then return end
	if attacker:Team() ~= 0 and attacker:Team() ~= 1 then return end
	attacker:SetNWInt("zccomp_kills", attacker:GetNWInt("zccomp_kills", 0) + 1)
	ZCComp.Reward(attacker, ZCComp.CalcKillReward(), "kill")
	local book = victim.ZCCompDamageBy or {}
	for sid, amount in pairs(book) do
		if amount >= 15 then
			for _, ply in player.Iterator() do
				if ply ~= attacker and ply:SteamID64() == sid and ply:Team() == attacker:Team() then
					ply:SetNWInt("zccomp_assists", ply:GetNWInt("zccomp_assists", 0) + 1)
					ZCComp.Reward(ply, ZCComp.Get("assist_reward"), "assist")
				end
			end
		end
	end
	victim.ZCCompDamageBy = {}
end)

hook.Add("HomigradDamage", "ZCComp_AssistTrack", function(ply, dmgInfo)
	if not ZCComp.On() or not dmgInfo then return end
	local victim = ZCComp.ResolveVictim(ply)
	local attacker = ZCComp.ResolveAttacker(dmgInfo:GetAttacker())
	if not IsValid(victim) or not IsValid(attacker) or not attacker:IsPlayer() then return end
	if attacker == victim or attacker:Team() == victim:Team() then return end
	victim.ZCCompDamageBy = victim.ZCCompDamageBy or {}
	local sid = attacker:SteamID64()
	victim.ZCCompDamageBy[sid] = (victim.ZCCompDamageBy[sid] or 0) + math.max(dmgInfo:GetDamage(), 0)
end)

timer.Create("ZCComp_MoneyAuthority", 2, 0, function()
	if not ZCComp.On() then return end
	for _, ply in player.Iterator() do
		if ZCComp.Get("infinite_money") and not ply:IsBot() and ZCComp.GetMoney(ply) < ZCComp.Get("max_money") then
			ZCComp.SetMoney(ply, ZCComp.Get("max_money"), "testing")
		end
		local money = ZCComp.GetMoney(ply)
		if ply:GetNWInt("TDM_Money", 0) ~= money then
			ply:SetNWInt("TDM_Money", money)
		end
	end
end)
