-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

local function PhaseText()
	local phase = ZCComp.GetPhase()
	if phase == "waiting" then return "WAITING" end
	if phase == "warmup" then return "WARM-UP" end
	if phase == "freeze" then return "FREEZE" end
	if phase == "active" then return ZCComp.BuyOpen() and "BUY" or "LIVE" end
	if phase == "ending" or phase == "resolving" then return "ROUND END" end
	if phase == "vote" then return "MAP VOTE" end
	if phase == "matchend" then return "MATCH END" end
	return string.upper(phase or "")
end

local function TimeLeft()
	return math.max(GetGlobalFloat("zccomp_deadline", 0) - CurTime(), 0)
end

hook.Add("HUDPaint", "ZCComp_HUD", function()
	if not ZCComp.On() or not ZCComp.Get("hud") then return end
	local scale = ZCComp.Scale or function(v) return v end
	local w = scale(460)
	local h = scale(54)
	local x = (ScrW() - w) / 2
	local y = scale(12)
	draw.RoundedBox(4, x, y, w, h, ZCComp.UI.bg)
	local scoreT = GetGlobalInt("zccomp_score_t", 0)
	local scoreCT = GetGlobalInt("zccomp_score_ct", 0)
	draw.SimpleText(tostring(scoreT), "ZCComp.Title", x + scale(36), y + h / 2, ZCComp.UI.t, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(tostring(scoreCT), "ZCComp.Title", x + w - scale(36), y + h / 2, ZCComp.UI.ct, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	local round = GetGlobalInt("zccomp_round", 0)
	local overtime = GetGlobalBool("zccomp_overtime", false) and " OT" or ""
	draw.SimpleText("R" .. round .. overtime .. "  " .. ZCComp.FormatClock(TimeLeft()), "ZCComp.Body", x + w / 2, y + scale(16), ZCComp.UI.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(PhaseText(), "ZCComp.Small", x + w / 2, y + scale(36), ZCComp.UI.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	local aliveY = y + h + scale(4)
	draw.SimpleText(GetGlobalInt("zccomp_alive_t", 0) .. " alive", "ZCComp.Small", x + scale(8), aliveY, ZCComp.UI.t, TEXT_ALIGN_LEFT)
	draw.SimpleText(GetGlobalInt("zccomp_alive_ct", 0) .. " alive", "ZCComp.Small", x + w - scale(8), aliveY, ZCComp.UI.ct, TEXT_ALIGN_RIGHT)
	local status = GetGlobalString("zccomp_status", "")
	if status ~= "" then
		draw.SimpleText(status, "ZCComp.Small", x + w / 2, aliveY, ZCComp.UI.muted, TEXT_ALIGN_CENTER)
	end

	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	local boxW, boxH = scale(220), scale(92)
	local bx, by = scale(16), ScrH() - boxH - scale(16)
	draw.RoundedBox(4, bx, by, boxW, boxH, ZCComp.UI.bg)
	draw.SimpleText(ZCComp.FormatMoney(ply:GetNWInt("TDM_Money", 0)), "ZCComp.Title", bx + scale(12), by + scale(8), ZCComp.UI.good)
	local health = math.max(ply:Health(), 0)
	draw.SimpleText("HP " .. health, "ZCComp.Body", bx + scale(12), by + scale(36), health < 40 and ZCComp.UI.bad or ZCComp.UI.text)
	local org = ply.organism
	local stamina = 0
	if org and org.stamina and org.stamina.max and org.stamina.max > 0 then
		stamina = math.Clamp((org.stamina[1] or 0) / org.stamina.max, 0, 1)
	end
	draw.RoundedBox(2, bx + scale(80), by + scale(42), scale(120), scale(8), Color(40, 44, 48))
	draw.RoundedBox(2, bx + scale(80), by + scale(42), scale(120) * stamina, scale(8), ZCComp.UI.ct)
	local wep = ply:GetActiveWeapon()
	local ammo = "--"
	if IsValid(wep) and wep:Clip1() >= 0 then
		ammo = wep:Clip1() .. " / " .. ply:GetAmmoCount(wep:GetPrimaryAmmoType())
	end
	draw.SimpleText(ammo, "ZCComp.Body", bx + scale(12), by + scale(60), ZCComp.UI.text)
	local armour = ply.GetNetVar and ply:GetNetVar("Armor") or nil
	local armourText = istable(armour) and next(armour) and "Armour" or "No armour"
	if org and ((org.bleed or 0) > 0.2 or (org.pain or 0) > 25) then
		armourText = (org.bleed or 0) > 0.2 and "Bleeding" or "Injured"
	end
	draw.SimpleText(armourText, "ZCComp.Small", bx + scale(110), by + scale(64), ZCComp.UI.muted)
	if ZCComp.BuyOpen() then
		draw.SimpleText("BUY OPEN  [B]", "ZCComp.Body", bx, by - scale(24), ZCComp.UI.good)
	end
end)

hook.Add("Think", "ZCComp_BuyNotice", function()
	if not ZCComp.On() then return end
	local open = ZCComp.BuyOpen()
	if open and not ZCComp.BuyWasOpen then
		chat.AddText(ZCComp.UI.good, "Buy period is open. Press B.")
	end
	ZCComp.BuyWasOpen = open
end)
