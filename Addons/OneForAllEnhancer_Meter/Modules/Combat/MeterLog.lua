local _, enhancer = ...
local FLT = enhancer.OneForAll
local core = enhancer.MeterCore
if not (FLT and core) then return end

-- Overheal and banishes / crowd control: C_DamageMeter has neither, so they are counted from the combat log.
-- On a client that gives addons no combat log (or only secret values) both modes stay empty.
local GROUP = 0x00000007 -- COMBATLOG_OBJECT_AFFILIATION_MINE | _PARTY | _RAID
local PLAYER = 0x00000400 -- COMBATLOG_OBJECT_TYPE_PLAYER
local band = bit and bit.band

-- Crowd control that Details lists under "CC": counted by name, so every rank of a spell counts.
local CC_SPELLS = { 710, 118, 5782, 6770, 9484, 2637, 3355, 6358, 1776, 2094, 1513, 339, 20066, 853, 8122, 5484,
  5246, 2878, 605, 19386, 1090, 5211, 408 }
local ccNames, ccIDs = {}, {}
for _, id in ipairs(CC_SPELLS) do
  ccIDs[id] = true
  local name = core.SpellInfo(id)
  if name then ccNames[name] = true end
end

local data
local function fresh() return { interrupts = {}, casts = {}, overheal = {}, cc = {}, start = nil, stop = nil } end
function core.ResetLog()
  data = { current = fresh(), overall = fresh(), overallSeconds = 0 }
end
core.ResetLog()

local function add(kind, name, amount)
  for _, segment in ipairs({ data.current, data.overall }) do
    local entry = segment[kind][name]
    if not entry then
      entry = { name = name, total = 0 }
      segment[kind][name] = entry
    end
    entry.total = entry.total + amount
  end
end

-- One combat log event, unpacked: the source must be a player of the own group.
function core.LogEvent(subevent, sourceName, sourceFlags, spellID, spellName, amount, overhealing)
  if core.secret(subevent) or core.secret(sourceName) or core.secret(sourceFlags) then return end
  if not (sourceName and type(sourceFlags) == "number" and band) then return end
  if band(sourceFlags, GROUP) == 0 or band(sourceFlags, PLAYER) == 0 then return end
  if subevent == "SPELL_HEAL" or subevent == "SPELL_PERIODIC_HEAL" then
    if type(overhealing) == "number" and not core.secret(overhealing) and overhealing > 0 then
      add("overheal", sourceName, overhealing)
    end
  elseif subevent == "SPELL_AURA_APPLIED" then
    if core.secret(spellID) or core.secret(spellName) then return end
    if ccIDs[spellID] or (spellName and ccNames[spellName]) then add("cc", sourceName, 1) end
  end
end

-- Only attribute a stop when the event supplies a group member and a unique cast.
local function interrupted(cast, guid)
  if core.secret(cast) or core.secret(guid) or not cast or not guid or data.current.casts[cast] then return end
  if not (UnitGUID and UnitName and UnitClass and C_DamageMeter and C_DamageMeter.GetCombatSessionFromType
    and Enum and Enum.DamageMeterSessionType and Enum.DamageMeterType and Enum.DamageMeterType.Interrupts) then return end
  local raid = IsInRaid and IsInRaid()
  for i = 0, raid and 40 or 4 do
    local unit = i == 0 and "player" or (raid and "raid" or "party") .. i
    local id = UnitGUID(unit)
    if not core.secret(id) and id == guid then
      local name, class = UnitName(unit), select(2, UnitClass(unit))
      if core.secret(name) or core.secret(class) or not name then return end
      data.current.casts[cast] = true
      local entry = data.current.interrupts[id] or { name = name, class = class, total = 0 }
      entry.total = entry.total + 1
      data.current.interrupts[id] = entry
      return
    end
  end
end

-- Overall already includes Blizzard's current fight. Add only the missing part.
local function missing()
  local seen = data.current.interrupts
  if not next(seen) then return {} end
  local session = C_DamageMeter.GetCombatSessionFromType(Enum.DamageMeterSessionType.Current, Enum.DamageMeterType.Interrupts)
  local native, gaps = {}, {}
  for _, row in ipairs(session and session.combatSources or {}) do
    if core.secret(row.sourceGUID) or core.secret(row.totalAmount) then return {} end
    if row.sourceGUID then native[row.sourceGUID] = row.totalAmount end
  end
  for guid, entry in pairs(seen) do
    local gap = entry.total - (native[guid] or 0)
    if gap > 0 then gaps[guid] = { name = entry.name, class = entry.class, total = gap } end
  end
  return gaps
end
local function accumulate(dest, gaps)
  for guid, entry in pairs(gaps) do
    local prior = dest[guid]
    dest[guid] = { name = entry.name, class = entry.class, total = entry.total + (prior and prior.total or 0) }
  end
  return dest
end
function core.InterruptGaps(segment)
  local gaps = missing()
  if data.current.stop then data.current.finalGaps = accumulate({}, gaps) end
  if segment == "overall" then accumulate(gaps, data.overall.interrupts) end
  return gaps
end

function core.FightStart(now)
  -- The server may already have switched Current to the new fight.
  accumulate(data.overall.interrupts, data.current.finalGaps or missing())
  data.current = fresh()
  data.current.start = now
end

function core.FightEnd(now)
  local current = data.current
  if current.start and not current.stop then
    current.stop = now
    current.finalGaps = missing()
    data.overallSeconds = data.overallSeconds + (now - current.start)
  end
end

local function seconds(segment, now)
  local current = data.current
  local running = current.start and not current.stop and (now - current.start) or 0
  if segment == "overall" then return data.overallSeconds + running end
  if not current.start then return 0 end
  return (current.stop or now) - current.start
end

-- Rows of a log mode, biggest first: same shape as Meter.Rows.
function core.LogRows(kind, segment, now)
  now = now or (GetTime and GetTime()) or 0
  local source = (segment == "overall" and data.overall or data.current)[kind]
  local duration = seconds(segment, now)
  local rows, top = {}, 0
  for name, entry in pairs(source) do
    local class
    if UnitClass then class = select(2, UnitClass(name)) end
    rows[#rows + 1] = { name = name, class = class, total = entry.total,
      perSecond = core.Meter.PerSecond(entry.total, nil, duration) or 0 }
    if entry.total > top then top = entry.total end
  end
  table.sort(rows, function(a, b)
    if a.total ~= b.total then return a.total > b.total end
    return a.name < b.name
  end)
  return rows, top, duration
end

local events = CreateFrame("Frame")
if CombatLogGetCurrentEventInfo then events:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED") end
events:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, unit, cast, spellID, guid)
  if event == "UNIT_SPELLCAST_INTERRUPTED" then interrupted(cast, guid)
  elseif event == "PLAYER_REGEN_DISABLED" then core.FightStart(GetTime())
  elseif event == "PLAYER_REGEN_ENABLED" then core.FightEnd(GetTime())
  else
    local _, subevent, _, _, sourceName, sourceFlags, _, _, _, _, _, spellID, spellName, _, amount, overhealing =
      CombatLogGetCurrentEventInfo()
    core.LogEvent(subevent, sourceName, sourceFlags, spellID, spellName, amount, overhealing)
  end
end)
