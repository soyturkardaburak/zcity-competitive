-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.
-- Prices come from the existing TDM / Counter-Strike buy list. The client never supplies a price.

ZCComp = ZCComp or {}
ZCComp.Registry = ZCComp.Registry or {}
ZCComp.RegistryByClass = ZCComp.RegistryByClass or {}

ZCComp.CategoryOrder = {
	"Pistols",
	"Submachine guns",
	"Assault rifles",
	"Shotguns",
	"Sniper rifles",
	"Machine guns",
	"Grenades",
	"Armour",
	"Ammunition",
	"Medical equipment",
	"Tactical equipment",
}

local CATEGORY_MAP = {
	Pistols = "Pistols",
	Submachine = "Submachine guns",
	Assault = "Assault rifles",
	Carbines = "Assault rifles",
	Shotguns = "Shotguns",
	["Marksman/Sniper"] = "Sniper rifles",
	Heavy = "Machine guns",
	Explosive = "Grenades",
	Medical = "Medical equipment",
	Ammo = "Ammunition",
	Melee = "Tactical equipment",
	Special = "Tactical equipment",
}

local SLOT_BY_CATEGORY = {
	Pistols = "secondary",
	["Submachine guns"] = "primary",
	["Assault rifles"] = "primary",
	Shotguns = "primary",
	["Sniper rifles"] = "primary",
	["Machine guns"] = "primary",
	Grenades = "grenade",
	Armour = "armour",
	Ammunition = "ammo",
	["Medical equipment"] = "medical",
	["Tactical equipment"] = "tactical",
}

local BLOCKED = {
	weapon_hg_machete = true,
	weapon_hatchet = true,
	weapon_hg_bow = true,
	weapon_bigbandage_sh = true,
	weapon_fentanyl = true,
	weapon_adrenaline = true,
	weapon_naloxone = true,
}

local function CleanText(text)
	text = string.gsub(tostring(text or ""), "[\r\n]+", " ")
	text = string.Trim(string.gsub(text, "%s+", " "))
	if #text <= 280 then return text end
	local cut = string.sub(text, 1, 280)
	local sentence = string.match(cut, "^.*%.")
	if sentence and #sentence > 50 then return sentence end
	return cut .. "..."
end

local function ProtectionWords(value)
	if not value then return "protective gear" end
	if value >= 22 then return "level IV plates, made to stop rifle rounds" end
	if value >= 16 then return "level III+ plates" end
	if value >= 12 then return "level III plates, made to stop most rifle rounds" end
	if value >= 8 then return "level IIIA soft armour, made to stop pistol rounds" end
	return "light protection"
end

local function ArmorDescription(class, name)
	local key = string.Replace(class, "ent_armor_", "")
	local protection
	if hg and hg.armor then
		for _, group in pairs(hg.armor) do
			if istable(group) and istable(group[key]) and group[key].protection then
				protection = group[key].protection
				break
			end
		end
	end
	if string.find(key, "nightvision", 1, true) then
		return "Night-vision goggles for dark rooms. They do not stop bullets."
	end
	if class == "hg_flashlight" or string.find(key, "flashlight", 1, true) then
		return "A light for dark corners. It does not stop bullets."
	end
	if string.find(key, "helmet", 1, true) then
		return name .. ". Head protection with " .. ProtectionWords(protection) .. "."
	end
	if string.find(key, "mask", 1, true) then
		return name .. ". Covers the face. " .. ProtectionWords(protection) .. "."
	end
	return name .. ". Torso armour with " .. ProtectionWords(protection) .. "."
end

local function SupportedKind(class, itemType)
	if itemType == "Armor" then return "armour" end
	if itemType == "Ammo" then return "ammo" end
	if weapons.GetStored(class) then return "weapon" end
	if scripted_ents and scripted_ents.GetStored(class) then return "entity" end
	return nil
end

local function CategoryFor(item)
	if item.Type == "Armor" then
		local class = item.ItemClass or ""
		if string.find(class, "vest", 1, true) or string.find(class, "helmet", 1, true) or string.find(class, "mask", 1, true) then
			return "Armour"
		end
		return "Tactical equipment"
	end
	return CATEGORY_MAP[item.Category] or "Tactical equipment"
end

local function WeaponStats(class)
	local stored = weapons.GetStored(class)
	if not stored then return {}, nil end
	local primary = stored.Primary or {}
	return {
		ammo = primary.Ammo,
		damage = tonumber(primary.Damage) or 0,
		rpm = tonumber(primary.RPM) or 0,
		weight = tonumber(stored.weight) or 0,
	}, stored.WorldModel
end

local function ItemModel(class, weaponModel)
	if isstring(weaponModel) and weaponModel ~= "" then return weaponModel end
	local stored = scripted_ents and scripted_ents.GetStored(class)
	local entModel = stored and stored.t and (stored.t.Model or stored.t.WorldModel)
	if isstring(entModel) and entModel ~= "" then return entModel end
	local key = string.Replace(class or "", "ent_armor_", "")
	if hg and hg.armor then
		for _, group in pairs(hg.armor) do
			if istable(group) and istable(group[key]) then
				local armorModel = group[key].model
				if not isstring(armorModel) or armorModel == "" then armorModel = group[key][2] end
				if isstring(armorModel) and armorModel ~= "" then return armorModel end
			end
		end
	end
	return ""
end

local function AddRecord(record)
	if ZCComp.RegistryByClass[record.class] then return end
	ZCComp.Registry[#ZCComp.Registry + 1] = record
	ZCComp.RegistryByClass[record.class] = record
end

function ZCComp.BuildRegistry()
	ZCComp.Registry = {}
	ZCComp.RegistryByClass = {}
	local mode = zb and zb.modes and (zb.modes.cstrike or zb.modes.tdm)
	local groups = mode and mode.BuyItems or nil
	if not istable(groups) then return ZCComp.Registry end

	for _, group in pairs(groups) do
		if istable(group) then
			for name, item in pairs(group) do
				if name ~= "Priority" and istable(item) and isstring(item.ItemClass) and not BLOCKED[item.ItemClass] then
					local kind = SupportedKind(item.ItemClass, item.Type)
					if kind then
						local category = CategoryFor(item)
						local stats, model = WeaponStats(item.ItemClass)
	model = ItemModel(item.ItemClass, model)
						local teamId = tonumber(item.TeamBased)
						local slot = SLOT_BY_CATEGORY[category] or "tactical"
						local stored = weapons.GetStored(item.ItemClass)
						local clip = stored and stored.Primary and tonumber(stored.Primary.ClipSize) or 0
						if clip < 0 then clip = 0 end
						local spare = (slot == "primary" or slot == "secondary") and 3 or 0
						local description
						if item.Type == "Armor" or category == "Armour" then
							description = ArmorDescription(item.ItemClass, tostring(name))
						elseif kind == "ammo" then
							description = tostring(name) .. ". Extra ammunition. A firearm purchase already includes three spare magazines of its standard load."
						else
							description = CleanText(stored and stored.Instructions)
							if description == "" then
								description = tostring(name) .. ". " .. category .. "."
							end
							if spare > 0 and clip > 0 then
								description = description .. " Comes with the loaded magazine plus " .. (clip * spare) .. " rounds in three spare magazines."
							end
						end
						AddRecord({
							name = tostring(name),
							class = item.ItemClass,
							price = math.max(math.floor(tonumber(item.Price) or 0), 0),
							category = category,
							slot = slot,
							team = teamId,
							kind = kind,
							ammo = stats.ammo or "",
							damage = stats.damage or 0,
							rpm = stats.rpm or 0,
							weight = stats.weight or 0,
							amount = tonumber(item.Amount),
							clip = clip,
							spareMags = spare,
							description = description,
							model = model or "",
						})
					end
				end
			end
		end
	end

	local smoke = "weapon_hg_smokenade_tpik"
	if weapons.GetStored(smoke) then
		local stats, model = WeaponStats(smoke)
		local stored = weapons.GetStored(smoke)
		local text = CleanText(stored and stored.Instructions)
		if text == "" then text = "A smoke grenade. It hides movement and does not damage players." end
		AddRecord({
			name = "Smoke grenade",
			class = smoke,
			price = 300,
			category = "Grenades",
			slot = "grenade",
			kind = "weapon",
			ammo = stats.ammo or "",
			damage = 0,
			rpm = 0,
			weight = stats.weight or 0,
			description = text,
			model = ItemModel(smoke, model),
		})
	end

	table.sort(ZCComp.Registry, function(a, b)
		if a.category == b.category then return a.price < b.price end
		return a.category < b.category
	end)
	return ZCComp.Registry
end

function ZCComp.CategoriesInUse()
	local present = {}
	for _, item in ipairs(ZCComp.Registry or {}) do
		present[item.category] = true
	end
	local ordered = {}
	for _, name in ipairs(ZCComp.CategoryOrder) do
		if present[name] then ordered[#ordered + 1] = name end
	end
	return ordered
end

function ZCComp.ItemsInCategory(category, teamId, query)
	local list = {}
	query = string.lower(query or "")
	for _, item in ipairs(ZCComp.Registry or {}) do
		local teamOk = item.team == nil or teamId == nil or item.team == teamId
		local textOk = query == "" or string.find(string.lower(item.name), query, 1, true) or string.find(string.lower(item.class), query, 1, true)
		if item.category == category and teamOk and textOk then
			list[#list + 1] = item
		end
	end
	return list
end

hook.Add("InitPostEntity", "ZCComp_Registry", function()
	timer.Simple(0, function()
		if ZCComp.BuildRegistry then ZCComp.BuildRegistry() end
	end)
end)

timer.Simple(0, function()
	if ZCComp.BuildRegistry then ZCComp.BuildRegistry() end
end)
