-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- Loss streak 0 is the first loss of a streak.

ZCComp = ZCComp or {}

function ZCComp.ClampMoney(amount)
	amount = tonumber(amount) or 0
	if amount ~= amount then amount = 0 end
	if amount < 0 then amount = 0 end
	local cap = ZCComp.Get("max_money") or 16000
	if amount > cap then amount = cap end
	return math.floor(amount + 0.5)
end

function ZCComp.CalcLossReward(streak)
	streak = math.max(math.floor(tonumber(streak) or 0), 0)
	local reward = (ZCComp.Get("loss_base") or 1400) + (ZCComp.Get("loss_bonus") or 500) * streak
	local cap = ZCComp.Get("loss_max") or 3400
	if reward > cap then reward = cap end
	if reward < 0 then reward = 0 end
	return math.floor(reward)
end

function ZCComp.CalcKillReward()
	return math.max(ZCComp.Get("kill_reward") or 0, 0)
end

function ZCComp.CalcWinReward()
	return math.max(ZCComp.Get("win_reward") or 0, 0)
end
