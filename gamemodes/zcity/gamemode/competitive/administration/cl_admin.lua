-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

local function Send(action, arg1, arg2)
	net.Start("zccomp_admin")
		net.WriteString(action)
		net.WriteString(arg1 or "")
		net.WriteString(arg2 or "")
	net.SendToServer()
end

local function OpenAdmin()
	if not ZCComp.IsAdmin(LocalPlayer()) then
		chat.AddText(ZCComp.UI.bad, "Admin only.")
		return
	end
	local scale = ZCComp.Scale or function(v) return v end
	local frame = vgui.Create("DFrame")
	frame:SetSize(scale(420), scale(520))
	frame:Center()
	frame:SetTitle("Competitive admin")
	frame:MakePopup()
	local scroll = vgui.Create("DScrollPanel", frame)
	scroll:Dock(FILL)

	local function Add(label, fn)
		local button = scroll:Add("DButton")
		button:Dock(TOP)
		button:SetTall(scale(32))
		button:DockMargin(0, 0, 0, 4)
		button:SetText(label)
		button.DoClick = fn
	end

	Add("Restart round", function() Send("restart_round") end)
	Add("Restart match", function() Send("restart_match") end)
	Add("Balance teams", function() Send("balance") end)
	Add("Toggle friendly fire", function()
		Send("ff", ZCComp.Get("friendly_fire") and "0" or "1")
	end)
	Add("Validate map", function() Send("validate") end)
	Add("Security log", function() Send("logs", "security") end)
	Add("Damage log", function() Send("logs", "damage") end)
	Add("Purchase log", function() Send("logs", "purchase") end)

	local picker = vgui.Create("DComboBox", scroll)
	picker:Dock(TOP)
	picker:SetTall(scale(28))
	picker:SetValue("Select player")
	for _, ply in player.Iterator() do
		picker:AddChoice(ply:Nick(), ply:SteamID64())
	end

	Add("Move to Terrorists", function()
		local _, sid = picker:GetSelected()
		if sid then Send("team", sid, "t") end
	end)
	Add("Move to Counter-Terrorists", function()
		local _, sid = picker:GetSelected()
		if sid then Send("team", sid, "ct") end
	end)
	Add("Move to spectator", function()
		local _, sid = picker:GetSelected()
		if sid then Send("team", sid, "spec") end
	end)
	Add("Mute voice", function()
		local _, sid = picker:GetSelected()
		if sid then Send("mutevoice", sid) end
	end)
	Add("Mute text", function()
		local _, sid = picker:GetSelected()
		if sid then Send("mutetext", sid) end
	end)
	Add("Kick", function()
		local _, sid = picker:GetSelected()
		if sid then Send("kick", sid, "Kicked by an admin") end
	end)
end

concommand.Add("zccomp_menu", OpenAdmin)
