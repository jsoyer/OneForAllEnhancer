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
local function fresh() return { overheal = {}, cc = {}, start = nil, stop = nil } end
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

function core.FightStart(now)
  data.current = fresh()
  data.current.start = now
end

function core.FightEnd(now)
  local current = data.current
  if current.start and not current.stop then
    current.stop = now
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

if not CombatLogGetCurrentEventInfo then return end
local events = CreateFrame("Frame")
events:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_REGEN_DISABLED" then core.FightStart(GetTime())
  elseif event == "PLAYER_REGEN_ENABLED" then core.FightEnd(GetTime())
  else
    local _, subevent, _, _, sourceName, sourceFlags, _, _, _, _, _, spellID, spellName, _, amount, overhealing =
      CombatLogGetCurrentEventInfo()
    core.LogEvent(subevent, sourceName, sourceFlags, spellID, spellName, amount, overhealing)
  end
end)
