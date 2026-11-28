-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}
ZCComp.Defaults = ZCComp.Defaults or {}
ZCComp.Kinds = ZCComp.Kinds or {}
ZCComp.Help = ZCComp.Help or {}
ZCComp.ServerOnly = ZCComp.ServerOnly or {}

local FLAGS_SHARED = bit.bor(FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED)
local FLAGS_SERVER = bit.bor(FCVAR_ARCHIVE, FCVAR_NOTIFY)

local function Define(key, default, help, kind, minValue, maxValue, serverOnly)
	ZCComp.Defaults[key] = default
	ZCComp.Kinds[key] = kind
	ZCComp.Help[key] = help
	ZCComp.ServerOnly[key] = serverOnly and true or false
	if serverOnly and not SERVER then return end

	local name = "zccomp_" .. key
	local flags = serverOnly and FLAGS_SERVER or FLAGS_SHARED
	if ConVarExists(name) then return end

	if kind == "bool" then
		CreateConVar(name, default and "1" or "0", flags, help, 0, 1)
	elseif kind == "int" or kind == "float" then
		CreateConVar(name, tostring(default), flags, help, minValue, maxValue)
	else
		CreateConVar(name, tostring(default), flags, help)
	end
end

function ZCComp.Get(key)
	local default = ZCComp.Defaults[key]
	local cv = GetConVar("zccomp_" .. key)
	if not cv then return default end
	local kind = ZCComp.Kinds[key]
	if kind == "bool" then return cv:GetBool() end
	if kind == "int" then return cv:GetInt() end
	if kind == "float" then return cv:GetFloat() end
	return cv:GetString()
end

function ZCComp.SetValue(key, raw)
	if ZCComp.ServerOnly[key] and not SERVER then return false end
	local cv = GetConVar("zccomp_" .. key)
	if not cv then return false end
	local kind = ZCComp.Kinds[key]
	if kind == "bool" then
		cv:SetBool(tobool(raw))
	elseif kind == "int" then
		cv:SetInt(math.floor(tonumber(raw) or ZCComp.Defaults[key] or 0))
	elseif kind == "float" then
		cv:SetFloat(tonumber(raw) or ZCComp.Defaults[key] or 0)
	else
		cv:SetString(tostring(raw or ""))
	end
	return true
end

-- General
Define("exclusive", true, "Run this server as dedicated competitive CT vs T", "bool")
Define("min_players", 2, "Players required before a match starts", "int", 1, 64)
Define("max_players", 24, "Recommended player capacity advertised by the mode", "int", 2, 128)
Define("source_url", "https://github.com/soyturkardaburak/zcity-competitive", "Public URL of this modified source tree (AGPL section 13)", "string")
Define("debug", false, "Print competitive debug messages on the server", "bool", nil, nil, true)

-- Movement. These push the existing replicated ZCity movement ConVars.
Define("walk_speed", 120, "Walk speed", "int", 40, 400)
Define("run_speed", 265, "Sprint / run speed", "int", 80, 500)
Define("slow_walk_speed", 80, "Slow walk and aim-walk base speed", "int", 20, 300)
Define("crouch_speed", 95, "Crouch move speed used by the ZCity inertia controller", "int", 20, 300)
Define("duck_speed", 0.25, "Crouch transition time (lower is faster)", "float", 0.05, 1)
Define("jump_power", 210, "Base jump power before injury scaling", "int", 50, 400)
Define("accel_mul", 1.45, "Acceleration multiplier", "float", 0.2, 5)
Define("decel_mul", 1.2, "Deceleration multiplier", "float", 0.2, 5)
Define("inertia_mul", 0.85, "ZCity inertia multiplier", "float", 0.01, 5)
Define("inertia_enabled", false, "Enable ZCity directional inertia. Off avoids prediction drift", "bool")
Define("air_control", 1.5, "Air control multiplier applied after ZCity air penalty", "float", 0.5, 3)
Define("landing_dampen", 0.12, "Horizontal speed kept back on a hard landing. 0 disables", "float", 0, 0.8)
Define("stamina_capacity_mul", 1.25, "Stamina capacity multiplier", "float", 0.25, 4)
Define("stamina_regen_mul", 1.2, "Stamina regeneration multiplier", "float", 0.1, 4)
Define("stamina_sprint_mul", 0.85, "Sprint stamina drain multiplier (lower drains less)", "float", 0.1, 5)
Define("weight_mul", 0.8, "Weapon weight penalty divisor passed to ZCity", "float", 0.2, 3)
Define("aim_move_mul", 1.2, "Speed multiplier while aiming", "float", 0.2, 2)
Define("viewbob_mul", 0.85, "Camera bob strength while moving", "float", 0, 2)
Define("suppression_viewpunch", true, "Keep ZCity suppression camera shake", "bool")

-- Rounds
Define("warmup", 60, "Warm-up length in seconds", "int", 0, 600)
Define("freeze", 10, "Freeze time in seconds", "int", 0, 60)
Define("buy_time", 25, "Buy period in seconds, including freeze time. Ignored while buy_infinite is on", "int", 0, 120)
Define("buy_infinite", true, "Keep buying open for the whole warm-up and live round", "bool")
Define("round_time", 180, "Active round length in seconds", "int", 30, 3600)
Define("post_round", 5, "Post-round pause in seconds", "int", 1, 30)
Define("regulation_rounds", 24, "Regulation round count", "int", 2, 60)
Define("halftime_round", 12, "Halftime after this many completed rounds", "int", 1, 60)
Define("rounds_to_win", 13, "Round wins required in regulation", "int", 1, 60)
Define("overtime", true, "Play overtime when regulation ends tied", "bool")
Define("ot_win_by", 2, "Overtime lead required to win the match", "int", 1, 6)
Define("spawn_protect", 2, "Spawn protection in seconds", "int", 0, 10)
Define("mapvote_time", 20, "Map vote length in seconds", "int", 5, 120)
Define("bot_count", 0, "Enemy bots kept on the server for practice. 0 disables them", "int", 0, 16)

-- Economy
Define("start_money", 1000, "Money given at match start, halftime, and overtime", "int", 0, 16000)
Define("max_money", 16000, "Money cap", "int", 0, 100000)
Define("infinite_money", false, "Keep human players at the money cap. For weapon testing", "bool")
Define("kill_reward", 300, "Money for a kill", "int", 0, 5000)
Define("assist_reward", 100, "Money for an assist", "int", 0, 5000)
Define("win_reward", 3250, "Money for winning a round", "int", 0, 16000)
Define("loss_base", 1400, "Money for the first round loss in a streak", "int", 0, 16000)
Define("loss_bonus", 500, "Extra loss money per consecutive loss", "int", 0, 5000)
Define("loss_max", 3400, "Maximum loss reward", "int", 0, 16000)
Define("plant_reward", 300, "Money for planting the bomb", "int", 0, 5000)
Define("defuse_reward", 300, "Money for defusing the bomb", "int", 0, 5000)
Define("starter_pistol", true, "Give a team pistol at spawn", "bool")
Define("starter_medical", true, "Keep the ZCity bandage and tourniquet kit", "bool")
Define("pistol_t", "weapon_glock17", "Terrorist starter pistol class", "string")
Define("pistol_ct", "weapon_hk_usp", "Counter-Terrorist starter pistol class", "string")

-- Rules
Define("friendly_fire", false, "Allow teammate injury. Off blocks damage before the organism", "bool")
Define("autobalance", true, "Balance team sizes between rounds and during warm-up", "bool")
Define("afk_seconds", 180, "Seconds of idle time before a living player is moved to spectator", "int", 30, 3600)
Define("team_nocollide", true, "Teammates and spectators do not physically block each other", "bool")
Define("team_voice", true, "Living players hear living teammates", "bool")
Define("dead_voice_to_living", false, "Allow dead players and spectators to talk to living players", "bool")
Define("spec_separate", true, "Spectators use a separate voice and text channel", "bool")
Define("warmup_global", true, "Allow global communication during warm-up, halftime vote, and match end", "bool")
Define("global_voice", false, "Allow global voice and text during live rounds", "bool")
Define("admin_hear_all", true, "Administrators hear and read every channel", "bool")
Define("markers", true, "Draw teammate markers when line of sight is clear", "bool")
Define("spec_roam", false, "Allow free-roam spectator cameras during a live round", "bool")

-- Buy and map
Define("buy_radius", 280, "Buy-zone radius around a placed buy point", "int", 32, 2000)
Define("buy_zone_required", false, "Reject purchases when this team has no buy points", "bool")
Define("max_grenades", 2, "Grenades a player may carry", "int", 0, 8)
Define("max_medical", 6, "Medical items a player may carry", "int", 0, 16)
Define("cleanup_weapons", 90, "Seconds before an abandoned dropped weapon is removed", "int", 0, 600)
Define("cleanup_ragdolls", 45, "Seconds before an unowned ragdoll is removed", "int", 0, 600)
Define("report_cooldown", 30, "Seconds between player reports", "int", 5, 300)

-- Interface
Define("hud", true, "Draw the competitive HUD", "bool")
Define("scoreboard", true, "Use the competitive scoreboard", "bool")

-- Anti-cheat. Thresholds stay on the server.
Define("ac_enabled", true, "Master anti-cheat switch", "bool", nil, nil, true)
Define("ac_speed", true, "Detect impossible speeds", "bool", nil, nil, true)
Define("ac_speed_mul", 1.85, "Speed is suspicious above run speed times this value", "float", 1.1, 5, true)
Define("ac_teleport", true, "Detect abnormal position jumps", "bool", nil, nil, true)
Define("ac_teleport_dist", 900, "Units a player may move in half a second before a teleport check", "int", 200, 8000, true)
Define("ac_firerate", true, "Detect impossible weapon fire rates", "bool", nil, nil, true)
Define("ac_aim", true, "Record large aim snaps. This never bans by itself", "bool", nil, nil, true)
Define("ac_aim_snap", 120, "Degrees of aim change in one command considered a snap", "int", 30, 360, true)
Define("ac_kick", false, "Kick after repeated high-severity violations. Aim snaps never count", "bool", nil, nil, true)
Define("ac_kick_strikes", 8, "Weighted strikes required before a kick", "int", 2, 50, true)

function ZCComp.AllSettings()
	local rows = {}
	for key, default in pairs(ZCComp.Defaults) do
		rows[#rows + 1] = {
			key = key,
			cvar = "zccomp_" .. key,
			default = default,
			value = ZCComp.Get(key),
			help = ZCComp.Help[key] or "",
			kind = ZCComp.Kinds[key],
			server_only = ZCComp.ServerOnly[key] and true or false,
		}
	end
	table.sort(rows, function(a, b) return a.key < b.key end)
	return rows
end

if SERVER then
	local function ApplyServerConfig()
		local raw = file.Read("cfg/server_dev.cfg", "GAME")
		if not raw then
			print("[ZCComp] cfg/server_dev.cfg was not found.")
			return
		end
		for line in string.gmatch(raw, "[^\r\n]+") do
			local key, value = string.match(line, "^%s*(zccomp_[%w_]+)%s+(.+)$")
			if key and value then
				value = string.Trim(value)
				value = string.gsub(value, '^"(.*)"$', "%1")
				RunConsoleCommand(key, value)
			end
		end
		print(string.format(
			"[ZCComp] practice buy_infinite=%s infinite_money=%s bots=%s round=%s",
			tostring(ZCComp.Get("buy_infinite")),
			tostring(ZCComp.Get("infinite_money")),
			tostring(ZCComp.Get("bot_count")),
			tostring(ZCComp.Get("round_time"))
		))
	end

	hook.Add("InitPostEntity", "ZCComp_ApplyServerConfig", function()
		timer.Simple(1, ApplyServerConfig)
	end)
end
