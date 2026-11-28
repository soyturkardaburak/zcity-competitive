-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}
ZCComp.UI = {
	bg = Color(16, 18, 20, 230),
	panel = Color(28, 31, 34, 245),
	line = Color(70, 76, 82),
	text = Color(232, 234, 236),
	muted = Color(168, 172, 176),
	bad = Color(196, 92, 82),
	good = Color(126, 176, 122),
	ct = Color(86, 148, 186),
	t = Color(186, 138, 64),
}

local function Scale(value)
	return math.floor(value * math.Clamp(ScrH() / 1080, 0.85, 2))
end

ZCComp.Scale = Scale

local function CreateFonts()
	surface.CreateFont("ZCComp.Small", { font = "Tahoma", size = Scale(13), weight = 500, antialias = true })
	surface.CreateFont("ZCComp.Body", { font = "Tahoma", size = Scale(16), weight = 500, antialias = true })
	surface.CreateFont("ZCComp.Title", { font = "Tahoma", size = Scale(22), weight = 700, antialias = true })
end

hook.Add("Initialize", "ZCComp_Fonts", CreateFonts)
hook.Add("OnScreenSizeChanged", "ZCComp_Fonts", CreateFonts)
CreateFonts()

net.Receive("zccomp_roundend", function()
	local winner = net.ReadInt(4)
	local reason = net.ReadString()
	if IsValid(ZCComp.RoundBanner) then ZCComp.RoundBanner:Remove() end
	local panel = vgui.Create("DPanel")
	ZCComp.RoundBanner = panel
	panel:SetSize(Scale(520), Scale(72))
	panel:SetPos((ScrW() - Scale(520)) / 2, Scale(86))
	panel.Paint = function(self, w, h)
		draw.RoundedBox(4, 0, 0, w, h, ZCComp.UI.bg)
		local title = winner == 1 and "Counter-Terrorists" or winner == 0 and "Terrorists" or "Draw"
		draw.SimpleText(title, "ZCComp.Title", w / 2, Scale(16), winner == 1 and ZCComp.UI.ct or winner == 0 and ZCComp.UI.t or color_white, TEXT_ALIGN_CENTER)
		draw.SimpleText(reason, "ZCComp.Body", w / 2, Scale(44), ZCComp.UI.text, TEXT_ALIGN_CENTER)
	end
	timer.Simple(4.5, function()
		if IsValid(panel) then panel:Remove() end
	end)
end)

hook.Add("InitPostEntity", "ZCComp_ClientRegistry", function()
	if ZCComp.BuildRegistry then ZCComp.BuildRegistry() end
end)
