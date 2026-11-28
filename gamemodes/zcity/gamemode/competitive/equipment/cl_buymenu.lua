-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp.Favourites = ZCComp.Favourites or {}
ZCComp.Loadouts = ZCComp.Loadouts or {}

local function DataDir()
	if not file.Exists("zccomp", "DATA") then file.CreateDir("zccomp") end
end

local function LoadLocal()
	DataDir()
	ZCComp.Favourites = util.JSONToTable(file.Read("zccomp/favourites.json", "DATA") or "") or {}
	ZCComp.Loadouts = util.JSONToTable(file.Read("zccomp/loadouts.json", "DATA") or "") or {}
end

local function SaveFavourites()
	DataDir()
	file.Write("zccomp/favourites.json", util.TableToJSON(ZCComp.Favourites))
end

local function SaveLoadouts()
	DataDir()
	file.Write("zccomp/loadouts.json", util.TableToJSON(ZCComp.Loadouts))
end

local frame
local selected
local query = ""
local category = nil
local status = ""

local function SendBuy(class)
	net.Start("zccomp_buy_request")
		net.WriteUInt(1, 3)
		net.WriteString(class)
	net.SendToServer()
end

local function SendRebuy()
	net.Start("zccomp_buy_request")
		net.WriteUInt(2, 3)
	net.SendToServer()
end

local function SendLoadout(classes)
	net.Start("zccomp_buy_request")
		net.WriteUInt(3, 3)
		net.WriteUInt(#classes, 4)
		for _, class in ipairs(classes) do
			net.WriteString(class)
		end
	net.SendToServer()
end

local function VisibleItems()
	local ply = LocalPlayer()
	local teamId = IsValid(ply) and ply:Team() or nil
	if not category then return {} end
	return ZCComp.ItemsInCategory(category, teamId, query)
end

function ZCComp.CloseBuyMenu()
	if IsValid(frame) then frame:Remove() end
	frame = nil
end

function ZCComp.OpenBuyMenu()
	ZCComp.CloseBuyMenu()
	LoadLocal()
	if ZCComp.BuildRegistry then ZCComp.BuildRegistry() end
	local categories = ZCComp.CategoriesInUse()
	category = categories[1]
	selected = nil
	local scale = ZCComp.Scale or function(v) return v end
	local wide = math.min(ScrW() * 0.78, scale(1240))
	local tall = math.min(ScrH() * 0.78, scale(760))
	frame = vgui.Create("DFrame")
	frame:SetSize(wide, tall)
	frame:Center()
	frame:SetTitle("")
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(true)
	frame.Paint = function(self, w, h)
		draw.RoundedBox(4, 0, 0, w, h, ZCComp.UI.bg)
		local ply = LocalPlayer()
		local money = IsValid(ply) and ply:GetNWInt("TDM_Money", 0) or 0
		draw.SimpleText("BUY", "ZCComp.Title", scale(16), scale(8), ZCComp.UI.text)
		draw.SimpleText(ZCComp.FormatMoney(money), "ZCComp.Title", w - scale(16), scale(8), ZCComp.UI.good, TEXT_ALIGN_RIGHT)
		local left = math.max(GetGlobalFloat("zccomp_buy_until", 0) - CurTime(), 0)
		local buyText = "Buy closed"
		if ZCComp.BuyOpen() then
			buyText = ZCComp.Get("buy_infinite") and "Buy open" or ("Buy " .. ZCComp.FormatClock(left))
		end
		draw.SimpleText(buyText, "ZCComp.Small", w / 2, scale(16), ZCComp.UI.muted, TEXT_ALIGN_CENTER)
		draw.SimpleText(status, "ZCComp.Small", scale(16), h - scale(22), ZCComp.UI.muted)
	end

	local search = vgui.Create("DTextEntry", frame)
	search:SetPos(scale(16), scale(44))
	search:SetSize(scale(280), scale(28))
	search:SetPlaceholderText("Search")
	search.OnChange = function(self)
		query = self:GetValue() or ""
		if frame.RebuildItems then frame.RebuildItems() end
	end

	local cats = vgui.Create("DScrollPanel", frame)
	cats:SetPos(scale(16), scale(80))
	cats:SetSize(scale(200), tall - scale(140))

	local items = vgui.Create("DScrollPanel", frame)
	items:SetPos(scale(228), scale(80))
	items:SetSize(wide - scale(500), tall - scale(140))

	local grid = vgui.Create("DIconLayout", items)
	grid:Dock(TOP)
	grid:SetSpaceX(scale(8))
	grid:SetSpaceY(scale(8))

	local detail = vgui.Create("DPanel", frame)
	detail:SetPos(wide - scale(260), scale(80))
	detail:SetSize(scale(244), tall - scale(140))
	detail.Paint = function(self, w, h)
		draw.RoundedBox(4, 0, 0, w, h, ZCComp.UI.panel)
	end

	local buttons = vgui.Create("DPanel", detail)
	buttons:Dock(BOTTOM)
	buttons:SetTall(scale(72))
	buttons:DockMargin(scale(8), 0, scale(8), scale(8))
	buttons.Paint = function() end

	local buy = vgui.Create("DButton", buttons)
	buy:Dock(TOP)
	buy:SetTall(scale(32))
	buy:SetText("Purchase")
	buy.DoClick = function()
		if selected then SendBuy(selected.class) end
	end

	local fav = vgui.Create("DButton", buttons)
	fav:Dock(TOP)
	fav:DockMargin(0, scale(6), 0, 0)
	fav:SetTall(scale(28))
	fav:SetText("Favourite")
	fav.DoClick = function()
		if not selected then return end
		ZCComp.Favourites[selected.class] = not ZCComp.Favourites[selected.class] or nil
		if ZCComp.Favourites[selected.class] == false then ZCComp.Favourites[selected.class] = nil end
		SaveFavourites()
		frame:RebuildItems()
	end

	local info = vgui.Create("DScrollPanel", detail)
	info:Dock(FILL)
	info:DockMargin(scale(8), scale(8), scale(8), scale(8))

	local header = vgui.Create("DPanel", info)
	header:Dock(TOP)
	header:SetTall(scale(28))
	header.Paint = function(self, w, h)
		if not selected then
			draw.SimpleText("Select an item", "ZCComp.Body", 0, 0, ZCComp.UI.muted)
			return
		end
		draw.SimpleText(selected.name, "ZCComp.Body", 0, 0, ZCComp.UI.text)
	end

	local price = vgui.Create("DPanel", info)
	price:Dock(TOP)
	price:SetTall(scale(28))
	price.Paint = function(self, w, h)
		if not selected then return end
		draw.SimpleText(ZCComp.FormatMoney(selected.price), "ZCComp.Title", 0, 0, ZCComp.UI.good)
	end

	local desc = vgui.Create("DLabel", info)
	desc:Dock(TOP)
	desc:DockMargin(0, scale(8), 0, 0)
	desc:SetFont("ZCComp.Small")
	desc:SetTextColor(ZCComp.UI.text)
	desc:SetWrap(true)
	desc:SetAutoStretchVertical(true)
	desc:SetWide(scale(220))
	desc:SetText("")

	local stats = vgui.Create("DLabel", info)
	stats:Dock(TOP)
	stats:DockMargin(0, scale(12), 0, 0)
	stats:SetFont("ZCComp.Small")
	stats:SetTextColor(ZCComp.UI.muted)
	stats:SetWrap(true)
	stats:SetAutoStretchVertical(true)
	stats:SetWide(scale(220))
	stats:SetText("")

	local function ShowDetail(item)
		selected = item
		desc:SetText(item and item.description or "")
		local lines = {}
		if item then
			lines[#lines + 1] = item.category
			if item.spareMags and item.spareMags > 0 then
				lines[#lines + 1] = item.spareMags .. " spare magazines"
			end
			if item.ammo and item.ammo ~= "" then lines[#lines + 1] = "Ammo: " .. item.ammo end
			if item.damage and item.damage > 0 then lines[#lines + 1] = "Damage: " .. math.floor(item.damage) end
			if item.rpm and item.rpm > 0 then lines[#lines + 1] = "RPM: " .. math.floor(item.rpm) end
			if item.weight and item.weight > 0 then lines[#lines + 1] = "Weight: " .. string.format("%.1f", item.weight) end
			lines[#lines + 1] = item.team == 0 and "Terrorists" or item.team == 1 and "Counter-Terrorists" or "Both teams"
		end
		stats:SetText(table.concat(lines, "\n"))
		desc:SetWide(scale(220))
		stats:SetWide(scale(220))
		desc:SizeToContentsY()
		stats:SizeToContentsY()
	end

	local function RebuildCategories()
		cats:Clear()
		for _, name in ipairs(ZCComp.CategoriesInUse()) do
			local button = cats:Add("DButton")
			button:Dock(TOP)
			button:SetTall(scale(32))
			button:SetText("")
			button.Paint = function(self, w, h)
				local on = category == name
				draw.RoundedBox(3, 0, 0, w, h - 2, on and ZCComp.UI.panel or Color(0, 0, 0, 0))
				draw.SimpleText(name, "ZCComp.Small", 8, h / 2, on and ZCComp.UI.text or ZCComp.UI.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
			button.DoClick = function()
				category = name
				frame.RebuildItems()
			end
		end
	end

	function frame:RebuildItems()
		grid:Clear()
		grid:SetWide(items:GetWide() - scale(12))
		local list = VisibleItems()
		local cardW, cardH = scale(150), scale(176)
		for index, item in ipairs(list) do
			local card = grid:Add("DButton")
			card:SetSize(cardW, cardH)
			card:SetText("")
			card.Paint = function(self, w, h)
				local on = selected and selected.class == item.class
				draw.RoundedBox(4, 0, 0, w, h, on and Color(40, 48, 56) or ZCComp.UI.panel)
				local star = ZCComp.Favourites[item.class] and "* " or ""
				draw.SimpleText(star .. item.name, "ZCComp.Small", scale(8), h - scale(42), ZCComp.UI.text)
				draw.SimpleText(ZCComp.FormatMoney(item.price), "ZCComp.Body", scale(8), h - scale(24), ZCComp.UI.good)
			end
			if item.model and item.model ~= "" then
				local icon = vgui.Create("SpawnIcon", card)
				icon:SetPos(scale(8), scale(8))
				icon:SetSize(cardW - scale(16), scale(104))
				icon:SetModel(item.model)
				icon:SetTooltip(item.name)
				icon:SetMouseInputEnabled(false)
			end
			card.DoClick = function()
				ShowDetail(item)
			end
			card.DoRightClick = function()
				ZCComp.Favourites[item.class] = not ZCComp.Favourites[item.class]
				if not ZCComp.Favourites[item.class] then ZCComp.Favourites[item.class] = nil end
				SaveFavourites()
				frame:RebuildItems()
			end
			if index == 1 then ShowDetail(item) end
		end
		grid:Layout()
		local columns = math.max(math.floor((grid:GetWide() + scale(8)) / (cardW + scale(8))), 1)
		local rows = math.ceil(#list / columns)
		grid:SetTall(math.max(rows, 1) * (cardH + scale(8)))
		frame.ItemList = list
	end

	function frame:MoveSelection(delta)
		local list = frame.ItemList or {}
		if #list == 0 then return end
		local index = 1
		for i, item in ipairs(list) do
			if selected and item.class == selected.class then index = i end
		end
		index = math.Clamp(index + delta, 1, #list)
		ShowDetail(list[index])
	end

	frame.OnKeyCodePressed = function(self, key)
		if IsValid(search) and search:HasFocus() and key ~= KEY_ESCAPE then return end
		if key == KEY_ESCAPE or key == KEY_B then
			ZCComp.CloseBuyMenu()
		elseif key == KEY_UP then
			self:MoveSelection(-1)
		elseif key == KEY_DOWN then
			self:MoveSelection(1)
		elseif key == KEY_ENTER and selected then
			SendBuy(selected.class)
		end
	end

	local rebuy = vgui.Create("DButton", frame)
	rebuy:SetPos(scale(310), scale(44))
	rebuy:SetSize(scale(120), scale(28))
	rebuy:SetText("Rebuy")
	rebuy.DoClick = SendRebuy

	local loadButton = vgui.Create("DButton", frame)
	loadButton:SetPos(scale(438), scale(44))
	loadButton:SetSize(scale(140), scale(28))
	loadButton:SetText("Buy loadout")
	loadButton.DoClick = function()
		local menu = DermaMenu()
		if table.IsEmpty(ZCComp.Loadouts) then
			menu:AddOption("No saved loadouts"):SetEnabled(false)
		end
		for name, classes in pairs(ZCComp.Loadouts) do
			menu:AddOption(name, function()
				SendLoadout(classes)
			end)
		end
		menu:Open()
	end

	local addDraft = vgui.Create("DButton", frame)
	addDraft:SetPos(scale(586), scale(44))
	addDraft:SetSize(scale(140), scale(28))
	addDraft:SetText("Add to loadout")
	addDraft.DoClick = function()
		if not selected then
			status = "Select an item first."
			return
		end
		frame.Draft = frame.Draft or {}
		for _, class in ipairs(frame.Draft) do
			if class == selected.class then
				status = selected.name .. " is already in the loadout."
				return
			end
		end
		if #frame.Draft >= 8 then
			status = "A loadout can hold 8 items."
			return
		end
		frame.Draft[#frame.Draft + 1] = selected.class
		status = "Loadout (" .. #frame.Draft .. "): " .. table.concat(frame.Draft, ", ")
	end

	local saveButton = vgui.Create("DButton", frame)
	saveButton:SetPos(scale(734), scale(44))
	saveButton:SetSize(scale(120), scale(28))
	saveButton:SetText("Save loadout")
	saveButton.DoClick = function()
		frame.Draft = frame.Draft or {}
		if #frame.Draft == 0 then
			status = "Add items to the loadout before saving."
			return
		end
		Derma_StringRequest("Loadout", "Name this loadout. Prices are checked by the server when it is bought.", "Rifle", function(name)
			name = string.Trim(string.sub(name or "", 1, 32))
			if name == "" then return end
			local draft = table.Copy(frame.Draft)
			ZCComp.Loadouts[name] = draft
			SaveLoadouts()
			status = "Saved " .. name .. " (" .. #draft .. " items)."
			frame.Draft = {}
		end)
	end

	RebuildCategories()
	frame:RebuildItems()
end

net.Receive("zccomp_buy_open", function()
	local ok = net.ReadBool()
	local reason = net.ReadString()
	net.ReadFloat()
	if ok then
		if IsValid(frame) then ZCComp.CloseBuyMenu() else ZCComp.OpenBuyMenu() end
	else
		ZCComp.CloseBuyMenu()
		if reason ~= "" then chat.AddText(ZCComp.UI.bad, reason) end
	end
end)

net.Receive("zccomp_buy_result", function()
	local ok = net.ReadBool()
	local message = net.ReadString()
	net.ReadInt(20)
	status = message
	if not ok then surface.PlaySound("buttons/button10.wav") end
end)

hook.Add("PlayerButtonDown", "ZCComp_BuyKey", function(ply, button)
	if ply ~= LocalPlayer() or button ~= KEY_B then return end
	if not IsFirstTimePredicted() then return end
	if gui.IsGameUIVisible() or IsValid(vgui.GetKeyboardFocus()) then return end
	if not ZCComp.On() then return end
	net.Start("zccomp_buy_open")
	net.SendToServer()
end)

hook.Add("Think", "ZCComp_BuyClose", function()
	if IsValid(frame) and not ZCComp.BuyOpen() and not frame.ZCCompClosing then
		frame.ZCCompClosing = true
		status = "The buy period has closed."
		timer.Simple(0.8, ZCComp.CloseBuyMenu)
	end
end)

LoadLocal()
