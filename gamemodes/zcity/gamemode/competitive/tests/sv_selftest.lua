-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- These checks run inside Garry's Mod. They are not a multiplayer playtest.

local function Report(ply, text)
	print("[ZCComp test] " .. text)
	if IsValid(ply) then ply:ChatPrint(text) end
end

concommand.Add("zccomp_selftest", function(ply)
	if IsValid(ply) and not ZCComp.IsAdmin(ply) then return end
	local failed = {}
	local function check(name, ok)
		Report(ply, (ok and "PASS " or "FAIL ") .. name)
		if not ok then failed[#failed + 1] = name end
	end

	local base = ZCComp.Get("loss_base")
	local bonus = ZCComp.Get("loss_bonus")
	local cap = ZCComp.Get("loss_max")
	check("first loss reward", ZCComp.CalcLossReward(0) == math.min(base, cap))
	check("second loss reward", ZCComp.CalcLossReward(1) == math.min(base + bonus, cap))
	check("loss reward cap", ZCComp.CalcLossReward(40) == cap)
	check("negative money clamps to zero", ZCComp.ClampMoney(-20) == 0)
	check("money clamps to the cap", ZCComp.ClampMoney(10 ^ 9) == ZCComp.Get("max_money"))
	check("cstrike mode is installed", zb and zb.modes and zb.modes.cstrike and zb.modes.cstrike.name == "cstrike")
	check("competitive round hooks installed", zb and zb.modes and zb.modes.cstrike and zb.modes.cstrike.ZCCompInstalled == true)
	check("friendly fire hook exists", hook.GetTable().EntityTakeDamage and hook.GetTable().EntityTakeDamage.ZCComp_FriendlyFire ~= nil)
	check("phase is set", ZCComp.GetPhase() ~= "")
	check("registry builder exists", isfunction(ZCComp.BuildRegistry))
	ZCComp.BuildRegistry()
	check("registry is a list", istable(ZCComp.Registry))

	if #failed == 0 then
		Report(ply, "Self-test passed (" .. #ZCComp.Registry .. " purchasable items). This does not replace an in-game playtest.")
	else
		Report(ply, "Self-test failed: " .. table.concat(failed, ", "))
	end
end)
