-- Group language: shares your client language with the group and shows members' languages in tooltips.
local _, enhancer = ...
local FLT, comms = enhancer.OneForAll, enhancer.PeerComms
if not (FLT and comms) then return end

local Q, L = FLT.QoL, FLT.L
local shareKey, showKey = "shareGroupLanguage", "showGroupLanguage"
local requestTopic, statusTopic = "LangRequest", "LangStatus"
local function N(s) return s end -- marks a text that is translated where it is shown
local languages = {
  enUS = N"English", enGB = N"English", frFR = N"French", deDE = N"German",
  esES = N"Spanish", esMX = N"Spanish", ptBR = N"Portuguese", ptPT = N"Portuguese",
  itIT = N"Italian", ruRU = N"Russian", koKR = N"Korean",
  zhCN = N"Simplified Chinese", zhTW = N"Traditional Chinese",
}
local locale = GetLocale()
local tooltipTypes = Enum and Enum.TooltipDataType
local tooltipSupported = TooltipDataProcessor and tooltipTypes and tooltipTypes.Unit

local channel, advertised
-- members: GUID -> the names its messages may carry; byName: full or first name -> GUID, false if shared
local members, byName, learned = {}, {}, {}
local wantRequest, wantStatus, timerPending, nextSend

local function displayEnabled()
  return tooltipSupported and Q.Get(showKey)
end

local function refreshRoster()
  local current = comms.GroupChannel()
  local changed = current ~= channel
  if changed then
    channel, advertised = current, nil
    learned = {}
  end

  local roster, names = {}, {}
  if current then
    local instance = current == "INSTANCE_CHAT" and LE_PARTY_CATEGORY_INSTANCE or nil
    local raid = IsInRaid(instance)
    local count = raid and GetNumGroupMembers(instance) or GetNumSubgroupMembers(instance)
    for i = 1, count do
      local unit = (raid and "raid" or "party") .. i
      local isSelf = UnitIsUnit(unit, "player")
      local guid = not FLT.IsSecret(isSelf) and not isSelf and FLT.Str(UnitGUID(unit))
      if guid then
        -- WoW Forever: senders are "First Surname", and first names are not unique
        local aliases = {}
        for _, name in ipairs({ enhancer.FullName(unit), FLT.Str(UnitName(unit)) }) do
          if name ~= "" and not aliases[name] then
            aliases[name] = true
            names[name] = names[name] == nil and guid or false
          end
        end
        roster[guid] = aliases
      end
    end
  end

  for guid in pairs(members) do
    if not roster[guid] then
      learned[guid] = nil
      changed = true
    end
  end
  for guid in pairs(roster) do
    if not members[guid] then changed = true end
  end
  members, byName = roster, names
  return changed
end

local function queueExchange(request, status)
  if not channel or not next(members) then return end
  wantRequest, wantStatus = wantRequest or request, wantStatus or status
  if timerPending or not (wantRequest or wantStatus) then return end
  timerPending = true
  C_Timer.After(math.max(0.25, (nextSend or 0) - GetTime()), function()
    timerPending = nil
    local requestQueued, statusQueued = wantRequest, wantStatus
    wantRequest, wantStatus = nil, nil
    refreshRoster()
    if not channel or not next(members) then return end
    nextSend = GetTime() + 2
    if statusQueued and Q.Get(shareKey) and languages[locale] then
      comms.Send(statusTopic, locale .. " " .. (FLT.Str(UnitGUID("player")) or ""), channel)
      advertised = true
    end
    if requestQueued and displayEnabled() then comms.Send(requestTopic, "?", channel) end
  end)
end

local function senderName(sender, distribution)
  if distribution ~= channel or distribution ~= comms.GroupChannel() then return end
  return sender:match("^(.-)%-[^%-]+$") or sender
end

local function receiveStatus(payload, distribution, sender)
  local name = senderName(sender, distribution)
  local code, guid = payload:match("^(%S+) ?(%S*)$")
  if not (name and code) then return end
  -- statuses name their sender's GUID (first names are not unique); older versions send only the code
  if guid == "" then guid = byName[name] elseif not (members[guid] and members[guid][name]) then guid = nil end
  if not guid then return end
  if code == "-" then learned[guid] = nil
  elseif languages[code] then learned[guid] = code end
end

local function answerRequest(payload, distribution, sender)
  local name = senderName(sender, distribution)
  if payload == "?" and Q.Get(shareKey) and name and byName[name] ~= nil then queueExchange(false, true) end
end

local function updateSettings()
  local changed = refreshRoster()
  local sharing, displaying = Q.Get(shareKey), displayEnabled()
  comms.Listen(requestTopic, sharing and answerRequest or nil, true)
  comms.Listen(statusTopic, displaying and receiveStatus or nil, true)
  if not displaying then learned = {} end
  if not sharing and advertised then
    comms.Send(statusTopic, "- " .. (FLT.Str(UnitGUID("player")) or ""), channel)
    advertised = nil
  end
  queueExchange(displaying, sharing and (changed or not advertised))
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then updateSettings()
  elseif refreshRoster() then queueExchange(displayEnabled(), Q.Get(shareKey)) end
end)
Q.On(shareKey, updateSettings)
Q.On(showKey, updateSettings)

if tooltipSupported then
  TooltipDataProcessor.AddTooltipPostCall(tooltipTypes.Unit, function(frame)
    if frame ~= GameTooltip or not displayEnabled() or channel ~= comms.GroupChannel() then return end
    local _, unit
    if TooltipUtil and TooltipUtil.GetDisplayedUnit then _, unit = TooltipUtil.GetDisplayedUnit(frame) end
    unit = FLT.Str(unit)
    if not unit and frame.GetUnit then
      _, unit = frame:GetUnit()
      unit = FLT.Str(unit)
    end
    if issecretvalue and issecretvalue(unit) then return end
    local guid = unit and FLT.Str(UnitGUID(unit))
    local language = guid and members[guid] and learned[guid]
    if language then frame:AddLine(L["Game language: %s"]:format(L[languages[language]])) end
  end)
end
