-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}
ZCComp.Bans = ZCComp.Bans or {}
ZCComp.Reports = ZCComp.Reports or {}

local function EnsureDir()
	if not file.Exists("zccomp", "DATA") then file.CreateDir("zccomp") end
end

function ZCComp.LoadBans()
	EnsureDir()
	ZCComp.Bans = util.JSONToTable(file.Read("zccomp/bans.json", "DATA") or "") or {}
end

function ZCComp.SaveBans()
	EnsureDir()
	file.Write("zccomp/bans.json", util.TableToJSON(ZCComp.Bans, true))
end

function ZCComp.LoadReports()
	EnsureDir()
	ZCComp.Reports = util.JSONToTable(file.Read("zccomp/reports.json", "DATA") or "") or {}
end

function ZCComp.SaveReports()
	EnsureDir()
	file.Write("zccomp/reports.json", util.TableToJSON(ZCComp.Reports, true))
end

function ZCComp.FindPlayer(query)
	if not isstring(query) or query == "" then return nil end
	local lowered = string.lower(query)
	for _, ply in player.Iterator() do
		if ply:SteamID64() == query or string.find(string.lower(ply:Nick()), lowered, 1, true) then
			return ply
		end
	end
end

local function Reply(ply, message)
	if IsValid(ply) then ply:ChatPrint(message) else print("[ZCComp] " .. message) end
end

function ZCComp.Ban(steamid64, minutes, reason, admin)
	if not isstring(steamid64) or not string.find(steamid64, "^7656119%d+$") then
		return false, "A SteamID64 is required."
	end
	minutes = math.max(math.floor(tonumber(minutes) or 0), 0)
	ZCComp.Bans[steamid64] = {
		reason = string.sub(reason or "rules", 1, 180),
		permanent = minutes == 0,
		expires = minutes == 0 and 0 or (os.time() + minutes * 60),
		admin = IsValid(admin) and admin:SteamID64() or "console",
		when = os.time(),
	}
	ZCComp.SaveBans()
	ZCComp.Log("security", {
		steamid64 = steamid64,
		name = "",
		category = "ban",
		severity = "sanction",
		action = minutes == 0 and "permanent ban" or ("ban " .. minutes .. "m"),
		admin = IsValid(admin) and admin:SteamID64() or "console",
		reason = reason or "",
	})
	for _, ply in player.Iterator() do
		if ply:SteamID64() == steamid64 then
			ply:Kick("Banned: " .. (reason or "rules"))
		end
	end
	return true
end

function ZCComp.Unban(steamid64)
	if not ZCComp.Bans[steamid64] then return false end
	ZCComp.Bans[steamid64] = nil
	ZCComp.SaveBans()
	return true
end

local ACTIONS = {}

function ACTIONS.restart_round(admin)
	ZCComp.RestartRound()
	return "Round restart requested."
end

function ACTIONS.restart_match()
	PrintMessage(HUD_PRINTTALK, "Match restart: changing to the same map.")
	timer.Simple(1, function()
		RunConsoleCommand("changelevel", game.GetMap())
	end)
	return "Match restart started."
end

function ACTIONS.map(admin, mapName)
	local ok, message = ZCComp.ChangeMap(mapName or "")
	return message
end

function ACTIONS.team(admin, who, which)
	local ply = ZCComp.FindPlayer(who or "")
	if not IsValid(ply) then return "Player not found." end
	local teamId = string.lower(which or "")
	local mapTo = { t = 0, terror = 0, terrorists = 0, ct = 1, counter = 1, spec = TEAM_SPECTATOR, spectator = TEAM_SPECTATOR }
	if mapTo[teamId] == nil then return "Team must be t, ct, or spec." end
	ZCComp.SetPlayerTeam(ply, mapTo[teamId])
	ZCComp.Log("security", {
		steamid64 = ply:SteamID64(),
		name = ply:Nick(),
		category = "team",
		severity = "info",
		action = "admin team",
		admin = IsValid(admin) and admin:SteamID64() or "console",
	})
	return ply:Nick() .. " moved to " .. ZCComp.TeamName(mapTo[teamId]) .. "."
end

function ACTIONS.kick(admin, who, reason)
	local ply = ZCComp.FindPlayer(who or "")
	if not IsValid(ply) then return "Player not found." end
	ZCComp.Log("security", {
		steamid64 = ply:SteamID64(),
		name = ply:Nick(),
		category = "kick",
		severity = "sanction",
		action = "kicked",
		admin = IsValid(admin) and admin:SteamID64() or "console",
		reason = reason or "",
	})
	ply:Kick(reason ~= "" and reason or "Kicked")
	return "Kicked " .. ply:Nick() .. "."
end

function ACTIONS.ban(admin, steamid, rest)
	local minutes, reason = string.match(rest or "", "^(%d+)%s*(.*)$")
	if not minutes then return "Usage: ban <steamid64> <minutes> <reason>. 0 minutes is permanent." end
	local ok, err = ZCComp.Ban(steamid, tonumber(minutes), reason, admin)
	if not ok then return err end
	return "Ban saved."
end

function ACTIONS.unban(admin, steamid)
	if ZCComp.Unban(steamid or "") then return "Ban removed." end
	return "No ban for that SteamID64."
end

function ACTIONS.mutevoice(admin, who)
	local ply = ZCComp.FindPlayer(who or "")
	if not IsValid(ply) then return "Player not found." end
	ply.ZCCompMuteVoice = not ply.ZCCompMuteVoice
	return ply:Nick() .. (ply.ZCCompMuteVoice and " voice muted." or " voice unmuted.")
end

function ACTIONS.mutetext(admin, who)
	local ply = ZCComp.FindPlayer(who or "")
	if not IsValid(ply) then return "Player not found." end
	ply.ZCCompMuteText = not ply.ZCCompMuteText
	return ply:Nick() .. (ply.ZCCompMuteText and " text muted." or " text unmuted.")
end

function ACTIONS.ff(admin, value)
	ZCComp.SetValue("friendly_fire", value)
	return "Friendly fire is now " .. (ZCComp.Get("friendly_fire") and "on" or "off") .. "."
end

function ACTIONS.ac(admin, moduleName, value)
	local key = "ac_" .. (moduleName or "")
	if ZCComp.Defaults[key] == nil then return "Unknown anti-cheat module." end
	ZCComp.SetValue(key, value)
	return key .. " = " .. tostring(ZCComp.Get(key))
end

function ACTIONS.logs(admin, kind)
	kind = kind or "security"
	if kind ~= "security" and kind ~= "damage" and kind ~= "purchase" then return "Log must be security, damage, or purchase." end
	local rows = ZCComp.ReadLog(kind, 12)
	if #rows == 0 then return "No " .. kind .. " log rows." end
	for _, row in ipairs(rows) do
		Reply(admin, string.format("%s %s %s %s", os.date("%H:%M", row.time or 0), row.category or "", row.name or row.steamid64 or "", row.action or row.severity or ""))
	end
	return "Listed " .. #rows .. " " .. kind .. " rows."
end

function ACTIONS.set(admin, key, value)
	key = string.gsub(key or "", "^zccomp_", "")
	if ZCComp.Defaults[key] == nil then return "Unknown setting." end
	ZCComp.SetValue(key, value)
	if ZCComp.ApplyMovement then ZCComp.ApplyMovement() end
	if ZCComp.ApplyModeNumbers then ZCComp.ApplyModeNumbers() end
	return "zccomp_" .. key .. " updated."
end

function ACTIONS.balance()
	ZCComp.BalanceCounts()
	return "Teams balanced."
end

function ACTIONS.validate()
	local report = ZCComp.ValidateMap()
	return table.concat(report, " | ")
end

function ACTIONS.point(admin, group)
	local ok, message = ZCComp.PlacePoint(admin, group or "")
	return message
end

function ZCComp.AdminDispatch(admin, action, arg1, arg2)
	if IsValid(admin) and not ZCComp.IsAdmin(admin) then
		if ZCComp.Violate then ZCComp.Violate(admin, "admin_command", "high", { action = action }) end
		return "You do not have permission."
	end
	local fn = ACTIONS[action]
	if not fn then return "Unknown admin action." end
	local message = fn(admin, arg1, arg2) or "Done."
	ZCComp.Log("security", {
		steamid64 = IsValid(admin) and admin:SteamID64() or "console",
		name = IsValid(admin) and admin:Nick() or "console",
		category = "admin",
		severity = "info",
		action = action,
		arg1 = arg1 or "",
		arg2 = arg2 or "",
	})
	return message
end

local function AddCommand(name, handler)
	concommand.Add("zccomp_" .. name, function(ply, _, args)
		if IsValid(ply) and not ZCComp.IsAdmin(ply) then
			ply:ChatPrint("You do not have permission.")
			return
		end
		local message = handler(ply, args)
		Reply(ply, message or "Done.")
	end)
end

AddCommand("restart_round", function(ply) return ZCComp.AdminDispatch(ply, "restart_round") end)
AddCommand("restart_match", function(ply) return ZCComp.AdminDispatch(ply, "restart_match") end)
AddCommand("map", function(ply, args) return ZCComp.AdminDispatch(ply, "map", args[1]) end)
AddCommand("team", function(ply, args) return ZCComp.AdminDispatch(ply, "team", args[1], args[2]) end)
AddCommand("kick", function(ply, args) return ZCComp.AdminDispatch(ply, "kick", args[1], table.concat(args, " ", 2)) end)
AddCommand("ban", function(ply, args) return ZCComp.AdminDispatch(ply, "ban", args[1], table.concat(args, " ", 2)) end)
AddCommand("unban", function(ply, args) return ZCComp.AdminDispatch(ply, "unban", args[1]) end)
AddCommand("mutevoice", function(ply, args) return ZCComp.AdminDispatch(ply, "mutevoice", args[1]) end)
AddCommand("mutetext", function(ply, args) return ZCComp.AdminDispatch(ply, "mutetext", args[1]) end)
AddCommand("ff", function(ply, args) return ZCComp.AdminDispatch(ply, "ff", args[1]) end)
AddCommand("ac", function(ply, args) return ZCComp.AdminDispatch(ply, "ac", args[1], args[2]) end)
AddCommand("logs", function(ply, args) return ZCComp.AdminDispatch(ply, "logs", args[1]) end)
AddCommand("set", function(ply, args) return ZCComp.AdminDispatch(ply, "set", args[1], args[2]) end)
AddCommand("balance", function(ply) return ZCComp.AdminDispatch(ply, "balance") end)
AddCommand("validate_map", function(ply) return ZCComp.AdminDispatch(ply, "validate") end)
AddCommand("point", function(ply, args) return ZCComp.AdminDispatch(ply, "point", args[1]) end)

hook.Add("HG_PlayerSay", "ZCComp_AdminChat", function(ply, txtTbl, text)
	if not isstring(text) or string.sub(text, 1, 1) ~= "!" then return end
	local args = string.Explode(" ", string.sub(text, 2))
	local cmd = string.lower(args[1] or "")
	if cmd == "source" then
		local url = ZCComp.Get("source_url")
		ply:ChatPrint(url ~= "" and ("Modified source: " .. url) or "Set zccomp_source_url to the public modified source.")
		ply:ChatPrint("Upstream: " .. ZCComp.Upstream .. " (AGPL-3.0)")
		return
	end
	if cmd == "report" then
		if not ZCComp.RateLimit(ply, "report", ZCComp.Get("report_cooldown")) then
			ply:ChatPrint("Wait before sending another report.")
			return
		end
		local category = string.lower(args[2] or "other")
		local allowed = { rdm = true, cheat = true, abuse = true, bug = true, other = true }
		if not allowed[category] then
			ply:ChatPrint("Usage: !report <rdm|cheat|abuse|bug|other> <text>")
			return
		end
		local body = string.sub(table.concat(args, " ", 3), 1, 240)
		if body == "" then
			ply:ChatPrint("Add a short description.")
			return
		end
		ZCComp.Reports[#ZCComp.Reports + 1] = {
			time = os.time(),
			steamid64 = ply:SteamID64(),
			name = ply:Nick(),
			category = category,
			text = body,
		}
		if #ZCComp.Reports > 200 then table.remove(ZCComp.Reports, 1) end
		ZCComp.SaveReports()
		ply:ChatPrint("Report sent.")
		return
	end
	local adminCmd = {
		restart = "restart_round",
		match = "restart_match",
		map = "map",
		team = "team",
		kick = "kick",
		ban = "ban",
		unban = "unban",
		mute = "mutevoice",
		gag = "mutetext",
		ff = "ff",
		balance = "balance",
		logs = "logs",
	}
	if adminCmd[cmd] then
		local message = ZCComp.AdminDispatch(ply, adminCmd[cmd], args[2], table.concat(args, " ", 3))
		ply:ChatPrint(message)
	end
end)

net.Receive("zccomp_admin", function(_, ply)
	if not IsValid(ply) then return end
	if not ZCComp.RateLimit(ply, "adminnet", 0.2) then return end
	local action = string.sub(net.ReadString() or "", 1, 32)
	local arg1 = string.sub(net.ReadString() or "", 1, 80)
	local arg2 = string.sub(net.ReadString() or "", 1, 180)
	local message = ZCComp.AdminDispatch(ply, action, arg1, arg2)
	ply:ChatPrint(message)
end)

hook.Add("CheckPassword", "ZCComp_Bans", function(steamid64)
	local ban = ZCComp.Bans[steamid64]
	if not ban then return end
	if not ban.permanent and (ban.expires or 0) > 0 and ban.expires < os.time() then
		ZCComp.Bans[steamid64] = nil
		ZCComp.SaveBans()
		return
	end
	return false, "Banned from this server: " .. (ban.reason or "rules")
end)

ZCComp.LoadBans()
ZCComp.LoadReports()
