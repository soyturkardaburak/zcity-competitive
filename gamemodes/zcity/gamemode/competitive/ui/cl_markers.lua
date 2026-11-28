-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- Markers are drawn only after a line-of-sight trace. They do not show teammates through walls.

ZCComp.MarkerCache = ZCComp.MarkerCache or {}

timer.Create("ZCComp_Markers", 0.15, 0, function()
	if not ZCComp.On() or not ZCComp.Get("markers") then
		ZCComp.MarkerCache = {}
		return
	end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then
		ZCComp.MarkerCache = {}
		return
	end
	local cache = {}
	local origin = ply:EyePos()
	for _, other in player.Iterator() do
		if other ~= ply and other:Alive() and other:Team() == ply:Team() and (other:Team() == 0 or other:Team() == 1) then
			local target = other:EyePos()
			local tr = util.TraceLine({
				start = origin,
				endpos = target,
				filter = { ply, other },
				mask = MASK_VISIBLE,
			})
			if not tr.Hit or tr.Entity == other then
				cache[#cache + 1] = other
			end
		end
	end
	ZCComp.MarkerCache = cache
end)

hook.Add("HUDPaint", "ZCComp_Markers", function()
	if not ZCComp.On() or not ZCComp.Get("markers") then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	for _, other in ipairs(ZCComp.MarkerCache or {}) do
		if IsValid(other) then
			local screen = other:EyePos():ToScreen()
			if screen.visible then
				draw.SimpleText(other:Nick(), "ZCComp.Small", screen.x, screen.y - 18, ZCComp.TeamColor(other:Team()), TEXT_ALIGN_CENTER)
			end
		end
	end
end)
