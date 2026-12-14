-- PvP flag alerts: watches your PvP flag and nearby flagged players and decides when to warn.
local _, enhancer = ...
local FLT = enhancer.OneForAll
local Q = FLT and FLT.QoL
if not (Q and Q.Get and Q.On and FLT.L and CreateFrame and C_Timer and C_Timer.NewTicker and UnitIsPVP and GetTime) then return end

local L = FLT.L
local PvP = {}
enhancer.PvPFlagAlerts = PvP

local enabled, ticker, state, seconds, quiet, loginPending
local zone, zoneAt, expiryWarned
local plates, seen, aimed, guarded, group = {}, {}, {}, {}, {}
local events, entered
local watched = {
  "PLAYER_ENTERING_WORLD", "PLAYER_FLAGS_CHANGED", "UNIT_FACTION", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA",
  "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_TARGET", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE",
}

local function secret(value)
  return issecretvalue and issecretvalue(value)
end

local function read(api, ...)
  if api then
    local ok, value, detail = pcall(api, ...)
    if ok and not secret(value) and not secret(detail) then return value, detail end
  end
end

local function flag(unit)
  local value = read(UnitIsPVP, unit)
  if value == true or value == 1 then return true end
  if value == false or value == 0 then return false end
end

local function playerState()
  if read(UnitIsPVPFreeForAll, "player") then return "ffa" end
  local flagged = flag("player")
  if flagged ~= nil then return flagged and "on" or "off" end
end

local function timeLeft()
  local running = read(IsPVPTimerRunning)
  if not running then return nil, running == false end
  local ms = read(GetPVPTimer)
  if type(ms) == "number" and ms > 0 and ms < math.huge then return math.ceil(ms / 1000) end
end

local function territory()
  return read(C_PvP and C_PvP.GetZonePVPInfo or GetZonePVPInfo)
end

local function zoneText(value)
  if value == "hostile" then return L["Enemy territory"] end
  if value == "contested" then return L["Contested territory"] end
  if value == "combat" then return L["World PvP territory"] end
end

local function announce(kind, title, detail, unit, guid)
  if enabled and not quiet and PvP.Show then PvP.Show(kind, title, detail, unit, guid) end
end

local function statusChanged()
  if PvP.UpdateStatus then PvP.UpdateStatus(state, seconds, PvP.GroupNames(), quiet) end
end

function PvP.StatusText(current, remaining)
  if current == "ffa" and not remaining then return L["Free-for-all PvP"] end
  if current == "off" then return L["PvP is off"] end
  if remaining then return ("%s %d:%02d"):format(current == "ffa" and L["Free-for-all PvP"] or L["PvP"],
    math.floor(remaining / 60), remaining % 60) end
  if current == "on" then return L["PvP is on"] end
  return L["PvP status unavailable"]
end

function PvP.GroupNames()
  local names = {}
  for _, name in pairs(group) do names[#names + 1] = name end
  table.sort(names)
  return names
end

local function scanGroup(notify)
  local raid = read(IsInRaid)
  local count = raid and read(GetNumGroupMembers) or read(GetNumSubgroupMembers)
  local current = {}
  for i = 1, type(count) == "number" and math.min(count, 40) or 0 do
    local unit = (raid and "raid" or "party") .. i
    if not read(UnitIsUnit, unit, "player") then
      local name = read(UnitName, unit)
      if type(name) == "string" and name ~= "" then
        local key = read(UnitGUID, unit) or name
        local flagged = flag(unit)
        if flagged or (flagged == nil and group[key]) then current[key] = name end
        if flagged and notify and state == "off" and Q.Get("pvpFlagGroup") and not group[key] then
          announce("group", L["%s is flagged for PvP"]:format(name), L["Helping them may flag you for PvP."])
        end
      end
    end
  end
  group = current
end

local function enemyName(unit)
  if read(UnitIsPlayer, unit) and read(UnitIsEnemy, "player", unit) then
    -- WoW Forever: the second value is the surname ("First Surname"), there are no realms
    local name, surname = read(UnitName, unit)
    if type(name) == "string" and name ~= "" then
      return type(surname) == "string" and surname ~= "" and (name .. " " .. surname) or name
    end
  end
end

function PvP.CanAct(unit, guid)
  return enabled and Q.Get("pvpFlagAlerts") and not quiet and type(unit) == "string" and unit:match("^nameplate%d+$")
    and type(guid) == "string" and plates[unit] and read(UnitGUID, unit) == guid and enemyName(unit) ~= nil
end

local function cooled(cache, key, time, interval)
  if cache[key] and time - cache[key] < interval then return false end
  cache[key] = time
  return true
end

local function checkEnemy(unit, nearby)
  if quiet or not state or (state == "off" and Q.Get("pvpFlagEnemyFlagged")) then return end
  local name = enemyName(unit)
  if not name then return end
  local guid = read(UnitGUID, unit)
  local key, now = guid or name, GetTime()
  if nearby and Q.Get("pvpFlagNearby") and cooled(seen, key, now, 120) then
    local level, class, mine = read(UnitLevel, unit), read(UnitClass, unit), read(UnitLevel, "player")
    local detail = L["Level %s · %s"]:format(type(level) == "number" and level > 0 and tostring(level) or "?",
      class or L["Unknown class"])
    if type(level) == "number" and (level < 0 or (type(mine) == "number" and level - mine >= 5)) then
      detail = detail .. " · " .. L["Much higher level"]
    elseif type(level) == "number" and type(mine) == "number" and level - mine >= 2 then
      detail = detail .. " · " .. L["Higher level"]
    end
    announce("nearby", L["Enemy nearby: %s"]:format(name), detail, unit, guid)
  end
  if Q.Get("pvpFlagTargeted") and read(UnitIsUnit, unit .. "target", "player") and cooled(aimed, key, now, 30) then
    announce("targeted", L["%s is targeting you"]:format(name), nil, unit, guid)
  end
end

local function seedPlates()
  for _, plate in ipairs(read(C_NamePlate and C_NamePlate.GetNamePlates) or {}) do
    if not plate:IsForbidden() then
      local unit = plate.namePlateUnitToken
      if not secret(unit) and not unit and plate.UnitFrame then unit = plate.UnitFrame.unit end
      if not secret(unit) and type(unit) == "string" then plates[unit] = true end
    end
  end
end

local function checkGuard()
  if quiet or state ~= "off" or not Q.Get("pvpFlagGuard") or not flag("target")
    or read(UnitIsUnit, "target", "player") then return end
  local name = read(UnitName, "target")
  if type(name) ~= "string" or name == "" then return end
  local key = read(UnitGUID, "target") or name
  if read(UnitCanAttack, "player", "target") then
    if cooled(guarded, key, GetTime(), 30) then announce("guard", L["Attacking %s may flag you"]:format(name)) end
  elseif read(UnitIsPlayer, "target") and read(UnitIsFriend, "player", "target") then
    if cooled(guarded, key, GetTime(), 30) then announce("guard", L["Helping %s may flag you"]:format(name)) end
  end
end

local function sample()
  if not enabled then return end
  local inside, instance = read(IsInInstance)
  local wasQuiet = quiet
  quiet = Q.Get("pvpFlagQuiet") and inside and (instance == "pvp" or instance == "arena")
  if quiet and not wasQuiet and PvP.Clear then PvP.Clear() end
  local previous, current = state, playerState()
  if current then
    state = current
    if loginPending then
      loginPending = nil
      if current ~= "off" and Q.Get("pvpFlagLogin") then
        announce(current, PvP.StatusText(current), L["Already flagged when you entered the game."])
      end
    elseif previous and previous ~= current then
      local reason
      if current ~= "off" then
        reason = zoneText(territory())
        if not reason and read(GetPVPDesired) then reason = L["Your PvP setting is enabled."] end
      end
      announce(current, PvP.StatusText(current), reason)
    end
  end
  local stopped
  seconds = nil
  if current and current ~= "off" then seconds, stopped = timeLeft() end
  if stopped or current == "off" or (seconds and seconds > 10) then expiryWarned = nil end
  if seconds and seconds <= 10 and not expiryWarned and not quiet then
    expiryWarned = true
    announce("expiry", L["PvP flag expires in %d s"]:format(seconds))
  end
  local area = territory()
  if area and area ~= zone then
    zone, zoneAt = area, zoneText(area) and GetTime() + 1.5 or nil
  end
  if zoneAt and area == zone and current and (current ~= "off" or GetTime() >= zoneAt) then
    zoneAt = nil
    if current == "off" and Q.Get("pvpFlagTerritory") then announce("territory", zoneText(zone)) end
  end
  if current and (current ~= previous or (wasQuiet and not quiet)) then
    for unit in pairs(plates) do checkEnemy(unit, true) end
  end
  statusChanged()
end

local function onEvent(_, event, unit, reload)
  if secret(unit) then unit = nil end
  if event == "PLAYER_ENTERING_WORLD" then
    if not entered or unit == true or (not secret(reload) and reload == true) then loginPending = true end
    entered = true
    if PvP.Clear then PvP.Clear() end
    plates, zone, zoneAt = {}, nil, nil
    seedPlates()
    scanGroup(false)
    sample()
  elseif event == "NAME_PLATE_UNIT_ADDED" and type(unit) == "string" then
    plates[unit] = true
    checkEnemy(unit, true)
  elseif event == "NAME_PLATE_UNIT_REMOVED" and type(unit) == "string" then
    plates[unit] = nil
    if PvP.InvalidateUnit then PvP.InvalidateUnit(unit) end
  elseif event == "UNIT_TARGET" and unit and plates[unit] then
    checkEnemy(unit, false)
  elseif event == "PLAYER_TARGET_CHANGED" or (event == "UNIT_FACTION" and unit == "target") then
    checkGuard()
  elseif event == "GROUP_ROSTER_UPDATE" or (event == "UNIT_FACTION" and type(unit) == "string" and
    (unit:match("^party%d+$") or unit:match("^raid%d+$"))) then
    scanGroup(true)
    statusChanged()
  elseif event == "ZONE_CHANGED" or event == "ZONE_CHANGED_NEW_AREA" or unit == "player" then
    sample()
  end
end

local function configure()
  local active = Q.Get("pvpFlagAlerts") == true
  if active == enabled then return end
  enabled = active
  if active then
    if not events then
      events = CreateFrame("Frame")
      events:SetScript("OnEvent", onEvent)
    end
    for _, event in ipairs(watched) do events:RegisterEvent(event) end
    if entered or (IsLoggedIn and IsLoggedIn()) then
      entered = true
      seedPlates()
      scanGroup(false)
      sample()
    end
    ticker = C_Timer.NewTicker(1, function()
      sample()
      local cutoff = GetTime() - 120
      for _, cache in ipairs({ seen, aimed, guarded }) do
        for key, time in pairs(cache) do if time <= cutoff then cache[key] = nil end end
      end
    end)
  else
    if events then for _, event in ipairs(watched) do events:UnregisterEvent(event) end end
    if ticker then ticker:Cancel(); ticker = nil end
    state, seconds, quiet, loginPending, zone, zoneAt, expiryWarned = nil, nil, nil, nil, nil, nil, nil
    plates, seen, aimed, guarded, group = {}, {}, {}, {}, {}
    if PvP.Clear then PvP.Clear() end
    statusChanged()
  end
end

function PvP.Start()
  Q.On("pvpFlagAlerts", configure)
  Q.On("pvpFlagQuiet", sample)
  Q.On("pvpFlagBadge", sample)
  local function scanEnemies()
    if enabled then for unit in pairs(plates) do checkEnemy(unit, true) end end
  end
  Q.On("pvpFlagNearby", scanEnemies)
  Q.On("pvpFlagTargeted", scanEnemies)
  Q.On("pvpFlagEnemyFlagged", scanEnemies)
  configure()
end

function PvP.SetEnabled(value)
  Q.Set("pvpFlagAlerts", value)
  configure() -- The host defers its setting callback during combat.
end

function PvP.InfoText()
  return enabled and PvP.StatusText(state, seconds) or L["PvP alerts disabled"]
end
