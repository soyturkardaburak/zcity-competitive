-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}
ZCComp.LogBuffers = ZCComp.LogBuffers or {}

local MAX_BYTES = 1500000

local function Dir()
	if not file.Exists("zccomp", "DATA") then file.CreateDir("zccomp") end
end

function ZCComp.Log(kind, row)
	if not SERVER then return end
	if not istable(row) then return end
	row.time = os.time()
	row.map = game.GetMap()
	ZCComp.LogBuffers[kind] = ZCComp.LogBuffers[kind] or {}
	ZCComp.LogBuffers[kind][#ZCComp.LogBuffers[kind] + 1] = row
	if #ZCComp.LogBuffers[kind] >= 25 then
		ZCComp.FlushLog(kind)
	end
end

function ZCComp.FlushLog(kind)
	local rows = ZCComp.LogBuffers[kind]
	if not rows or #rows == 0 then return end
	Dir()
	local path = "zccomp/" .. kind .. ".jsonl"
	local size = file.Size(path, "DATA") or 0
	if size > MAX_BYTES then
		file.Write("zccomp/" .. kind .. "_previous.jsonl", file.Read(path, "DATA") or "")
		file.Write(path, "")
	end
	local parts = {}
	for i = 1, #rows do
		parts[i] = util.TableToJSON(rows[i])
	end
	file.Append(path, table.concat(parts, "\n") .. "\n")
	ZCComp.LogBuffers[kind] = {}
end

function ZCComp.ReadLog(kind, limit)
	ZCComp.FlushLog(kind)
	local path = "zccomp/" .. kind .. ".jsonl"
	if not file.Exists(path, "DATA") then return {} end
	local lines = string.Explode("\n", file.Read(path, "DATA") or "")
	local out = {}
	for i = #lines, 1, -1 do
		if lines[i] ~= "" then
			local row = util.JSONToTable(lines[i])
			if row then
				out[#out + 1] = row
				if #out >= (limit or 20) then break end
			end
		end
	end
	return out
end

timer.Create("ZCComp_FlushLogs", 10, 0, function()
	for kind in pairs(ZCComp.LogBuffers or {}) do
		ZCComp.FlushLog(kind)
	end
end)

hook.Add("ShutDown", "ZCComp_FlushLogs", function()
	for kind in pairs(ZCComp.LogBuffers or {}) do
		ZCComp.FlushLog(kind)
	end
end)
