-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

local panel

local function PaintRow(line, ply, wide)
	local teamId = ply:Team()
	local color = ZCComp.TeamColor(teamId)
	if not ply:Alive() and teamId ~= TEAM_SPECTATOR then color = Color(color.r, color.g, color.b, 140) end
	draw.RoundedBox(0, 0, 0, wide, line:GetTall(), Color(22, 24, 26, 220))
	draw.RoundedBox(0, 0, 0, 4, line:GetTall(), color)
	local name = ply:Nick()
	if not ply:Alive() and teamId ~= TEAM_SPECTATOR then name = name .. "  dead" end
	if ply.IsTimingOut and ply:IsTimingOut() then name = name .. "  timing out" end
	draw.SimpleText(name, "ZCComp.Body", 12, 4, ZCComp.UI.text)
end

function ZCComp.ShowScoreboard()
	if IsValid(panel) then panel:Remove() end
	local scale = ZCComp.Scale or function(v) return v end
	panel = vgui.Create("DFrame")
	panel:SetSize(math.min(ScrW() - scale(40), scale(980)), math.min(ScrH() - scale(40), scale(680)))
	panel:Center()
	panel:SetTitle("")
	panel:ShowCloseButton(false)
	panel:SetDraggable(false)
	panel.Paint = function(self, w, h)
		draw.RoundedBox(4, 0, 0, w, h, ZCComp.UI.bg)
		draw.SimpleText("T " .. GetGlobalInt("zccomp_score_t", 0), "ZCComp.Title", scale(24), scale(10), ZCComp.UI.t)
		draw.SimpleText(GetGlobalInt("zccomp_score_ct", 0) .. " CT", "ZCComp.Title", w - scale(24), scale(10), ZCComp.UI.ct, TEXT_ALIGN_RIGHT)
		draw.SimpleText("Round " .. GetGlobalInt("zccomp_round", 0), "ZCComp.Body", w / 2, scale(16), ZCComp.UI.text, TEXT_ALIGN_CENTER)
	end

	local header = vgui.Create("DPanel", panel)
	header:Dock(TOP)
	header:DockMargin(scale(8), scale(48), scale(8), 0)
	header:SetTall(scale(22))
	header.Paint = function(self, w, h)
		local cols = { { "Player", 12 }, { "K", w * 0.46 }, { "D", w * 0.54 }, { "A", w * 0.62 }, { "Score", w * 0.70 }, { "Ping", w * 0.82 } }
		for _, col in ipairs(cols) do
			draw.SimpleText(col[1], "ZCComp.Small", col[2], 0, ZCComp.UI.muted)
		end
	end

	local scroll = vgui.Create("DScrollPanel", panel)
	scroll:Dock(FILL)
	scroll:DockMargin(scale(8), scale(4), scale(8), scale(8))

	local players = player.GetAll()
	table.sort(players, function(a, b)
		if a:Team() == b:Team() then return a:Nick() < b:Nick() end
		return a:Team() < b:Team()
	end)
	for _, ply in ipairs(players) do
		local row = scroll:Add("DPanel")
		row:Dock(TOP)
		row:SetTall(scale(28))
		row:DockMargin(0, 0, 0, 2)
		row.Paint = function(self, w, h)
			if not IsValid(ply) then return end
			PaintRow(self, ply, w)
			local kills = ply:GetNWInt("zccomp_kills", 0)
			local deaths = ply:GetNWInt("zccomp_deaths", 0)
			local assists = ply:GetNWInt("zccomp_assists", 0)
			draw.SimpleText(tostring(kills), "ZCComp.Body", w * 0.46, 4, ZCComp.UI.text)
			draw.SimpleText(tostring(deaths), "ZCComp.Body", w * 0.54, 4, ZCComp.UI.text)
			draw.SimpleText(tostring(assists), "ZCComp.Body", w * 0.62, 4, ZCComp.UI.text)
			draw.SimpleText(tostring(kills * 100 + assists * 50), "ZCComp.Body", w * 0.70, 4, ZCComp.UI.text)
			draw.SimpleText(tostring(ply:Ping()), "ZCComp.Body", w * 0.82, 4, ZCComp.UI.muted)
		end
	end
	panel:SetKeyboardInputEnabled(false)
	panel:SetMouseInputEnabled(true)
end

function ZCComp.HideScoreboard()
	if IsValid(panel) then panel:Remove() end
end

hook.Add("Initialize", "ZCComp_ScoreboardHooks", function()
	if not GAMEMODE or GAMEMODE.ZCCompScoreboard then return end
	GAMEMODE.ZCCompScoreboard = true
	local oldShow = GAMEMODE.ScoreboardShow
	local oldHide = GAMEMODE.ScoreboardHide

	function GAMEMODE:ScoreboardShow()
		if ZCComp.On() and ZCComp.Get("scoreboard") then
			ZCComp.ShowScoreboard()
			return
		end
		if oldShow then oldShow(self) end
	end

	function GAMEMODE:ScoreboardHide()
		if ZCComp.On() and ZCComp.Get("scoreboard") then
			ZCComp.HideScoreboard()
			return
		end
		if oldHide then oldHide(self) end
	end
end)
