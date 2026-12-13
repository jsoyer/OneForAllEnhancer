-- Layer hosting: answers swap requests and invites players to your layer.
local _, enhancer = ...
local FLT, S = enhancer.OneForAll, enhancer.LayerSwap
if not (FLT and S) then return end
local L, Q = FLT.L, FLT.QoL

local recent = {}
local function reply(p, mark)
  local text = ("heard %s|%s|%s|%s"):format(p.name, S.current or "-", S.zone or "-", mark)
  if p.guild then S.Send(text, "GUILD")
  elseif p.channel then S.Send(text, "CHANNEL", p.channel)
  else S.Send(text, "WHISPER", p.sender) end
end

function S.Invite()
  local p = S.pendingHost
  if not p or not p.ready then return end
  if not S.Enabled() or not Q.Get("layerHost") or S.run or IsInGroup() or S.Zone() ~= p.zone
    or S.Key(S.current) ~= p.key or GetTime() - p.at > 10 then
    S.pendingHost = nil
    return
  end
  S.pendingHost = nil
  if p.guild then S.Send("claim " .. p.name, "GUILD") end
  if p.channel then S.Send("claim " .. p.name, "CHANNEL", p.channel) end
  if p.pref and C_AccountServices and C_AccountServices.GetPreferredPlaySettings then
    local loaded, lang, loc = C_AccountServices.GetPreferredPlaySettings()
    if not S.secret(loaded) and loaded and not S.secret(lang) and not S.secret(loc)
      and type(lang) == "number" and type(loc) == "number" then
      S.Send(("pref %d.%d"):format(lang, loc), "WHISPER", p.sender)
    end
  end
  reply(p, "h")
  local invite = C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit
  local ok, result = pcall(invite, p.sender)
  if not ok or result == false then return S.Status(L["Invitation failed"]) end
  S.outgoing = p
  S.Status(L["Invited %s"]:format(p.name))
  C_Timer.After(60, function()
    if S.outgoing == p then S.outgoing = nil S.Status() end
  end)
end

-- Every valid ask gets one answer per 10 s (o = hosting off, p = busy), so LayerSwap users move on quickly.
function S.Host(name, sender, ask, guild)
  if not S.Enabled() then return end
  S.UpdateZone()
  if not S.zone or ask.zone ~= S.zone then return end
  local now = GetTime()
  for who, at in pairs(recent) do if now - at >= 10 then recent[who] = nil end end
  if recent[name] then return end
  recent[name] = now
  if not S.current then S.Scan() end
  local key = S.Key(S.current)
  local p = { name = name, sender = sender, zone = S.zone, guild = guild, at = now,
    key = key, pref = ask.pref, channel = ask.channel }
  if not Q.Get("layerHost") then return reply(p, "o") end
  if S.run or S.pendingHost or S.outgoing or IsInGroup() then return reply(p, "p") end
  if not key or ask.avoid[key] or (ask.want and ask.want ~= key) then
    if key and ask.avoid[key] and not guild then S.Send("same", "WHISPER", sender) end
    return reply(p, "s")
  end
  S.pendingHost = p
  C_Timer.After((guild or ask.channel) and math.random() * 1.5 or 0, function()
    if S.pendingHost == p then p.ready = true S.Invite() end
  end)
  C_Timer.After(10, function()
    if S.pendingHost == p then S.pendingHost = nil S.Status() end
  end)
end
