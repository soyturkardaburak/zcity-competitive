-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- Purchase requests are validated here. Client prices and class lists are never trusted.

ZCComp = ZCComp or {}

util.AddNetworkString("zccomp_buy_open")
util.AddNetworkString("zccomp_buy_request")
util.AddNetworkString("zccomp_buy_result")

local function Result(ply, ok, message)
	if not IsValid(ply) then return end
	net.Start("zccomp_buy_result")
		net.WriteBool(ok and true or false)
		net.WriteString(message or "")
		net.WriteInt(ZCComp.GetMoney(ply), 20)
	net.Send(ply)
	if message and message ~= "" then ply:ChatPrint(message) end
end

function ZCComp.BuyPointsFor(teamId)
	local names = teamId == 1 and { "ZCCOMP_BUY_CT", "ZCCOMP_BUY_BOTH" } or { "ZCCOMP_BUY_T", "ZCCOMP_BUY_BOTH" }
	local found = {}
	for _, name in ipairs(names) do
		if zb and zb.Points and zb.Points[name] and zb.GetMapPoints then
			local points = zb.GetMapPoints(name) or {}
			if istable(points) then
				for _, point in pairs(points) do
					if istable(point) and isvector(point.pos) then
						found[#found + 1] = point.pos
					end
				end
			end
		end
	end
	return found
end

function ZCComp.InBuyZone(ply)
	local points = ZCComp.BuyPointsFor(ply:Team())
	if #points == 0 then
		return not ZCComp.Get("buy_zone_required")
	end
	local radius = ZCComp.Get("buy_radius")
	local pos = ply:GetPos()
	for _, point in ipairs(points) do
		if pos:DistToSqr(point) <= radius * radius then return true end
	end
	return false
end

function ZCComp.CountSlot(ply, slot)
	local count = 0
	for _, wep in ipairs(ply:GetWeapons()) do
		local item = ZCComp.RegistryByClass[wep:GetClass()]
		if item and item.slot == slot then count = count + 1 end
	end
	return count
end

function ZCComp.GiveItem(ply, item)
	ply.ZCCompGranting = true
	local class = item.class
	local given
	if item.kind == "armour" and hg and hg.AddArmor then
		given = hg.AddArmor(ply, class) == true
	else
		given = ply:Give(class)
		if IsValid(given) and given.Use then
			given:Use(ply)
		end
		if IsValid(given) and given.GetPrimaryAmmoType and given:GetPrimaryAmmoType() >= 0 then
			local clip = given:GetMaxClip1() or 0
			local spare = (item.slot == "primary" or item.slot == "secondary") and 3 or 0
			if spare > 0 and clip > 0 then
				ply:GiveAmmo(clip * spare, given:GetPrimaryAmmoType(), true)
			elseif item.kind == "ammo" and item.amount then
				ply:GiveAmmo(item.amount, given:GetPrimaryAmmoType(), true)
			end
		elseif item.kind == "ammo" and item.amount and not IsValid(given) then
			local ent = ents.Create(class)
			if IsValid(ent) then
				ent:SetPos(ply:GetPos())
				ent:Spawn()
				if ent.Use then ent:Use(ply) end
				if IsValid(ent) then ent:Remove() end
				given = true
			end
		end
		given = IsValid(given) or given == true
	end
	ply.ZCCompGranting = false
	return given and true or false
end

function ZCComp.CanPurchase(ply, item, replacing)
	if not ZCComp.On() then return false, "Competitive mode is off." end
	if not IsValid(ply) or not ply:Alive() then return false, "You cannot buy while dead." end
	if ply:Team() ~= 0 and ply:Team() ~= 1 then return false, "Spectators cannot buy." end
	if not ZCComp.BuyOpen() then return false, "The buy period is closed." end
	if not item then return false, "That item is not sold here." end
	if item.team ~= nil and item.team ~= ply:Team() then return false, "That item is for the other team." end
	if not ZCComp.InBuyZone(ply) then return false, "You are outside the buy zone." end
	if ZCComp.GetMoney(ply) < item.price then return false, "Not enough money." end
	if not replacing and item.slot == "grenade" and ZCComp.CountSlot(ply, "grenade") >= ZCComp.Get("max_grenades") then
		return false, "Grenade limit reached."
	end
	if not replacing and item.slot == "medical" and ZCComp.CountSlot(ply, "medical") >= ZCComp.Get("max_medical") then
		return false, "Medical limit reached."
	end
	return true
end

function ZCComp.TryBuy(ply, class)
	if not ZCComp.BuildRegistry then return end
	if not ZCComp.RegistryByClass[class] then ZCComp.BuildRegistry() end
	local item = ZCComp.RegistryByClass[class]
	local ok, why = ZCComp.CanPurchase(ply, item, false)
	if not ok then
		Result(ply, false, why)
		return false
	end
	if item.slot == "primary" or item.slot == "secondary" then
		for _, wep in ipairs(ply:GetWeapons()) do
			local owned = ZCComp.RegistryByClass[wep:GetClass()]
			if owned and owned.slot == item.slot then
				ply:StripWeapon(wep:GetClass())
			end
		end
	end
	local paid = ZCComp.GetMoney(ply)
	ZCComp.SetMoney(ply, paid - item.price, "buy")
	local gave = ZCComp.GiveItem(ply, item)
	if not gave then
		ZCComp.SetMoney(ply, paid, "refund")
		Result(ply, false, "The server could not give " .. item.name .. ".")
		return false
	end
	ply.ZCCompLoadout = ply.ZCCompLoadout or {}
	ply.ZCCompLoadout[#ply.ZCCompLoadout + 1] = class
	ply:EmitSound("items/itempickup.wav")
	if ZCComp.Log then
		ZCComp.Log("purchase", {
			steamid64 = ply:SteamID64(),
			name = ply:Nick(),
			category = "buy",
			severity = "info",
			action = "purchased",
			item = class,
			price = item.price,
			balance = ZCComp.GetMoney(ply),
		})
	end
	Result(ply, true, "Purchased " .. item.name .. " for " .. ZCComp.FormatMoney(item.price) .. ".")
	return true
end

function ZCComp.BuyList(ply, classes)
	if not istable(classes) then return end
	local total = 0
	local items = {}
	for i = 1, math.min(#classes, 8) do
		local item = ZCComp.RegistryByClass[classes[i]]
		local ok, why = ZCComp.CanPurchase(ply, item, true)
		if not ok then
			Result(ply, false, why)
			return
		end
		total = total + item.price
		items[#items + 1] = item
	end
	if ZCComp.GetMoney(ply) < total then
		Result(ply, false, "Not enough money for that loadout.")
		return
	end
	ply.ZCCompLoadout = {}
	for _, item in ipairs(items) do
		ZCComp.TryBuy(ply, item.class)
	end
end

function ZCComp.Rebuy(ply)
	local list = ply.ZCCompLoadout or {}
	if #list == 0 then
		Result(ply, false, "No previous purchases this life.")
		return
	end
	local copy = {}
	for i, class in ipairs(list) do copy[i] = class end
	ply.ZCCompLoadout = {}
	ZCComp.BuyList(ply, copy)
end

function ZCComp.GiveStarter(ply)
	if not IsValid(ply) or not ply:Alive() then return end
	if not ZCComp.Get("starter_medical") then
		if ply:HasWeapon("weapon_bandage_sh") then ply:StripWeapon("weapon_bandage_sh") end
		if ply:HasWeapon("weapon_tourniquet") then ply:StripWeapon("weapon_tourniquet") end
	end
	if not ZCComp.Get("starter_pistol") then return end
	local class = ply:Team() == 1 and ZCComp.Get("pistol_ct") or ZCComp.Get("pistol_t")
	if not isstring(class) or class == "" or not weapons.GetStored(class) then return end
	if ply:HasWeapon(class) then return end
	ply.ZCCompGranting = true
	local wep = ply:Give(class)
	ply.ZCCompGranting = false
	if IsValid(wep) and wep.GetPrimaryAmmoType and wep:GetPrimaryAmmoType() >= 0 then
		local clip = wep:GetMaxClip1() or 0
		if clip > 0 then ply:GiveAmmo(clip * 3, wep:GetPrimaryAmmoType(), true) end
	end
end

function ZCComp.RequestBuyOpen(ply)
	if not IsValid(ply) then return end
	local ok = ZCComp.BuyOpen() and ply:Alive() and (ply:Team() == 0 or ply:Team() == 1) and ZCComp.InBuyZone(ply)
	local reason = "Buy menu open."
	if not ply:Alive() then reason = "You cannot buy while dead." end
	if ply:Team() ~= 0 and ply:Team() ~= 1 then reason = "Spectators cannot buy." end
	if not ZCComp.BuyOpen() then reason = "The buy period is closed." end
	if ZCComp.BuyOpen() and not ZCComp.InBuyZone(ply) then reason = "You are outside the buy zone." end
	net.Start("zccomp_buy_open")
		net.WriteBool(ok)
		net.WriteString(ok and "" or reason)
		net.WriteFloat(math.max(GetGlobalFloat("zccomp_buy_until", 0) - CurTime(), 0))
	net.Send(ply)
end

net.Receive("zccomp_buy_open", function(_, ply)
	if not ZCComp.RateLimit(ply, "buyopen", 0.2) then return end
	ZCComp.RequestBuyOpen(ply)
end)

net.Receive("zccomp_buy_request", function(len, ply)
	if not IsValid(ply) then return end
	if len > 4096 then return end
	if not ZCComp.RateLimit(ply, "buy", 0.12) then
		ply.ZCCompBuySpam = (ply.ZCCompBuySpam or 0) + 1
		if ply.ZCCompBuySpam > 12 and ZCComp.Violate then
			ZCComp.Violate(ply, "purchase_spam", "medium", {})
		end
		return
	end
	local action = net.ReadUInt(3)
	if action == 1 then
		local class = string.sub(net.ReadString() or "", 1, 64)
		ZCComp.TryBuy(ply, class)
	elseif action == 2 then
		ZCComp.Rebuy(ply)
	elseif action == 3 then
		local count = net.ReadUInt(4)
		if count > 8 then return end
		local list = {}
		for i = 1, count do
			list[i] = string.sub(net.ReadString() or "", 1, 64)
		end
		ZCComp.BuyList(ply, list)
	end
end)

net.Receive("tdm_buyitem", function(_, ply)
	pcall(net.ReadTable)
	if IsValid(ply) then
		ply:ChatPrint("Use the competitive buy menu (B).")
	end
end)

hook.Add("PlayerSpawn", "ZCComp_ClearLoadout", function(ply)
	timer.Simple(0, function()
		if IsValid(ply) then ply.ZCCompLoadout = {} end
	end)
end)
