-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

local vote

net.Receive("zccomp_mapvote", function()
	local endsAt = net.ReadFloat()
	local count = net.ReadUInt(4)
	local maps = {}
	for i = 1, count do
		maps[i] = net.ReadString()
	end
	if IsValid(vote) then vote:Remove() end
	local scale = ZCComp.Scale or function(v) return v end
	vote = vgui.Create("DFrame")
	vote:SetSize(scale(360), scale(80 + #maps * 36))
	vote:SetPos(ScrW() - scale(380), scale(120))
	vote:SetTitle("Map vote")
	vote:MakePopup()
	vote.Paint = function(self, w, h)
		draw.RoundedBox(4, 0, 0, w, h, ZCComp.UI.bg)
		draw.SimpleText(ZCComp.FormatClock(math.max(endsAt - CurTime(), 0)), "ZCComp.Small", w - 12, 8, ZCComp.UI.muted, TEXT_ALIGN_RIGHT)
	end
	for _, mapName in ipairs(maps) do
		local button = vgui.Create("DButton", vote)
		button:Dock(TOP)
		button:DockMargin(8, 4, 8, 0)
		button:SetTall(scale(30))
		button:SetText(mapName)
		button.DoClick = function()
			net.Start("zccomp_vote")
				net.WriteString(mapName)
			net.SendToServer()
		end
	end
end)

local function OpenMapTool()
	if not ZCComp.IsAdmin(LocalPlayer()) then
		chat.AddText(ZCComp.UI.bad, "Admin only.")
		return
	end
	local groups = {
		{ "HMCD_TDM_CT", "CT spawn" },
		{ "HMCD_TDM_T", "T spawn" },
		{ "ZCCOMP_BUY_CT", "CT buy zone" },
		{ "ZCCOMP_BUY_T", "T buy zone" },
		{ "ZCCOMP_BUY_BOTH", "Shared buy zone" },
		{ "BOMB_ZONE_A", "Bomb site A" },
		{ "BOMB_ZONE_B", "Bomb site B" },
		{ "HOSTAGE_DELIVERY_ZONE", "Hostage zone" },
	}
	local scale = ZCComp.Scale or function(v) return v end
	local frame = vgui.Create("DFrame")
	frame:SetSize(scale(320), scale(80 + #groups * 36))
	frame:Center()
	frame:SetTitle("Place map points")
	frame:MakePopup()
	local help = vgui.Create("DLabel", frame)
	help:Dock(TOP)
	help:SetTall(scale(36))
	help:SetText("Stand where the point should be, then click. Bomb and hostage zones need two corners.")
	help:SetWrap(true)
	for _, group in ipairs(groups) do
		local button = vgui.Create("DButton", frame)
		button:Dock(TOP)
		button:DockMargin(8, 4, 8, 0)
		button:SetTall(scale(28))
		button:SetText(group[2])
		button.DoClick = function()
			net.Start("zccomp_admin")
				net.WriteString("point")
				net.WriteString(group[1])
				net.WriteString("")
			net.SendToServer()
		end
	end
end

concommand.Add("zccomp_maptool", OpenMapTool)
