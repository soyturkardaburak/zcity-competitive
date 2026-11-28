-- ZCity Competitive CT vs T
-- Modified work, 2026-11-28. Licensed under the GNU AGPL-3.0.
-- Based on Z-City by uzelezz123 and contributors.

ZCComp = ZCComp or {}

local function Muted(speaker, isChat)
	if not IsValid(speaker) then return false end
	if isChat and speaker.ZCCompMuteText then return true end
	if not isChat and speaker.ZCCompMuteVoice then return true end
	return false
end

hook.Add("CanListenOthers", "ZCComp_Comms", function(speaker, listener, isChat)
	if not ZCComp.On() then return end
	if not IsValid(speaker) or not IsValid(listener) then return end
	if speaker == listener then return true, false end
	if Muted(speaker, isChat) then return false, false end

	local phase = ZCComp.GetPhase()
	local relaxed = phase == "warmup" or phase == "waiting" or phase == "vote" or phase == "matchend" or phase == "ending"
	if relaxed and ZCComp.Get("warmup_global") then
		if ZCComp.Get("admin_hear_all") and ZCComp.IsAdmin(listener) then return true, false end
		return true, false
	end
	if ZCComp.Get("admin_hear_all") and ZCComp.IsAdmin(listener) then
		return true, false
	end

	local speakerDead = (not speaker:Alive()) or speaker:Team() == TEAM_SPECTATOR
	local listenerDead = (not listener:Alive()) or listener:Team() == TEAM_SPECTATOR
	if speakerDead and not listenerDead and not ZCComp.Get("dead_voice_to_living") then
		return false, false
	end
	if ZCComp.Get("spec_separate") and (speaker:Team() == TEAM_SPECTATOR or listener:Team() == TEAM_SPECTATOR) then
		if speaker:Team() == TEAM_SPECTATOR and listener:Team() == TEAM_SPECTATOR then
			return true, false
		end
		if speaker:Team() == TEAM_SPECTATOR or listener:Team() == TEAM_SPECTATOR then
			return false, false
		end
	end
	if speakerDead and listenerDead then
		return true, false
	end
	if ZCComp.Get("global_voice") then return end
	if ZCComp.Get("team_voice") and speaker:Alive() and listener:Alive() then
		if speaker:Team() == listener:Team() and (speaker:Team() == 0 or speaker:Team() == 1) then
			return true, false
		end
		return false, false
	end
end, -100)

hook.Add("PlayerSay", "ZCComp_TextMute", function(ply, text)
	if not ZCComp.On() then return end
	if ply.ZCCompMuteText then return "" end
	if isstring(text) and string.sub(text, 1, 1) == "!" then return end
	local lower = string.lower(text or "")
	if string.sub(lower, 1, 7) == "!report" then return end
end)

hook.Add("HG_PlayerSay", "ZCComp_TextMute", function(ply, txtTbl)
	if not ZCComp.On() or not ply.ZCCompMuteText then return end
	if istable(txtTbl) then txtTbl[1] = "" end
end)
