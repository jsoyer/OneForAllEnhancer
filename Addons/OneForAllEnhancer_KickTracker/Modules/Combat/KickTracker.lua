local _, enhancer = ...
local FLT = enhancer.OneForAll
local DM = C_DamageMeter
local TYPE, SESSION = Enum and Enum.DamageMeterType, Enum and Enum.DamageMeterSessionType
if not (FLT and FLT.QoL and FLT.L and DM and DM.GetCombatSessionFromType and DM.GetCombatSessionSourceFromType
  and TYPE and TYPE.Interrupts and TYPE.Dispels and SESSION and SESSION.Overall) then return end
local Q, L = FLT.QoL, FLT.L

-- KickTracker: counts per group member how often they interrupted a cast (kick), dispelled (dispel) and removed a debuff
-- from a friend (cleanse). This client has no combat log for addons, so the numbers come from Blizzard's damage meter
-- (C_DamageMeter, as in Details and our DamageMeter): its overall Interrupts and Dispels per player and spell, pets
-- included. It does not say whom a dispel hit, so spells that only work on friends count as cleanse, all others as dispel.
local KT = {}
enhancer.KickTracker = KT
KT.KINDS = { "kick", "dispel", "cleanse" }
local CLEANSE = { -- Remove Lesser Curse, Remove Curse, Cleanse, Purify, Cure Poison (shaman, druid), Abolish Poison,
  [475] = true, [2782] = true, [4987] = true, [1152] = true, [526] = true, [8946] = true, [2893] = true,
  [528] = true, [2870] = true, [552] = true, -- Cure Disease (priest, shaman), Abolish Disease
}

function KT.Enabled() return Q.Get("kickTracker") and true or false end
local function info(text) DEFAULT_CHAT_FRAME:AddMessage("KickTracker: " .. text, 1, 1, 1) end
local function changed() if KT.Refresh then KT.Refresh() end end
local function secret(value) return issecretvalue and issecretvalue(value) or false end

-- Saved in the settings store, so a /reload keeps them:
--   counts[name]["kind\tspellID"] = our count since the last reset
--   seen[name]["kind\tspellID"] = the meter's overall amount at the last look, so only growth is added
local function data()
  local saved = Q.Get("kickTrackerData")
  if type(saved) ~= "table" or type(saved.counts) ~= "table" or type(saved.seen) ~= "table" then
    saved = { counts = {}, seen = {} } -- Q.Get gives the shared default for an unset key: store our own table
    Q.Set("kickTrackerData", saved)
  end
  return saved
end
-- Compare confirmed casts with meter gains within each fight. Only the gap is saved.
local observed, reported, pending = {}, {}, {}
local function reconcile(name)
  local counts = data().counts[name]
  local gap = (observed[name] or 0) - (reported[name] or 0)
  counts["kick\t0"] = (counts["kick\t0"] or 0) + math.max(0, gap) - (pending[name] or 0)
  if counts["kick\t0"] == 0 then counts["kick\t0"] = nil end
  pending[name] = gap > 0 and gap or nil
end
local function startFight()
  observed, reported = {}, {}
  pending = {}
end
function KT.Reset()
  startFight()
  data().counts = {}
  changed()
end

-- The group: every raid slot, or you and the party; GUIDs of members and their pets lead to the member.
local roster, members, guids, ownGUID = {}, {}, {}, {}
function KT.UpdateRoster()
  roster, members, guids, ownGUID = {}, {}, {}, {}
  local units = {}
  if IsInRaid() then
    for slot = 1, tonumber(MAX_RAID_MEMBERS) or 40 do units[#units + 1] = { "raid" .. slot, "raidpet" .. slot } end
  else
    units[1] = { "player", "pet" }
    for slot = 1, tonumber(MAX_PARTY_MEMBERS) or 4 do units[#units + 1] = { "party" .. slot, "partypet" .. slot } end
  end
  for _, pair in ipairs(units) do
    local name = UnitName(pair[1])
    if name then
      local _, class = UnitClass(pair[1])
      roster[#roster + 1] = { name = name, class = class }
      members[name] = true
      for _, unit in ipairs(pair) do
        local guid = UnitGUID and UnitGUID(unit)
        if guid and not secret(guid) then guids[guid] = name; ownGUID[name] = ownGUID[name] or guid end
      end
    end
  end
  changed()
end

-- The units one meter spell hit (combatSpellDetails: a list, or a single entry), as { [unitName] = amount }.
-- Secret names are left out.
local function hitUnits(spell)
  local details, hit = spell.combatSpellDetails, {}
  if type(details) ~= "table" then return hit end
  for _, unit in ipairs(details.unitName ~= nil and { details } or details) do
    local name, amount = unit.unitName, unit.amount
    if type(name) == "string" and not secret(name) and not secret(amount) then
      hit[name] = (hit[name] or 0) + (tonumber(amount) or 1)
    end
  end
  return hit
end

-- Reads the meter's amounts, or nil while a value is secret (in combat):
-- { [name] = { ["kind\tspellID"] = amount, ["to\tkind\tspellID\tunit"] = amount } }
local function amounts()
  local result = {}
  for _, meterType in ipairs({ TYPE.Interrupts, TYPE.Dispels }) do
    local session = DM.GetCombatSessionFromType(SESSION.Overall, meterType)
    local sources = session and session.combatSources
    if type(sources) == "table" then
      for i = 1, #sources do
        local source = sources[i]
        if secret(source.name) or secret(source.sourceGUID) then return nil end
        -- by GUID first: the meter may show the realm after a space ("Name Realm"), and a pet has its own name
        local name = guids[source.sourceGUID] or type(source.name) == "string" and source.name:match("^([^%-]+)")
        if name and members[name] then
          local spells = DM.GetCombatSessionSourceFromType(SESSION.Overall, meterType, source.sourceGUID, source.sourceCreatureID)
          spells = spells and spells.combatSpells
          for j = 1, type(spells) == "table" and #spells or 0 do
            local spell = spells[j]
            if secret(spell.spellID) or secret(spell.totalAmount) then return nil end
            local kind = meterType == TYPE.Interrupts and "kick" or CLEANSE[spell.spellID] and "cleanse" or "dispel"
            local key = kind .. "\t" .. tostring(spell.spellID)
            result[name] = result[name] or {}
            result[name][key] = (result[name][key] or 0) + (tonumber(spell.totalAmount) or 0)
            for unit, amount in pairs(hitUnits(spell)) do
              local to = "to\t" .. key .. "\t" .. unit
              result[name][to] = (result[name][to] or 0) + amount
            end
          end
        end
      end
    end
  end
  return result
end

-- In combat the meter's names, GUIDs and amounts are secret: they can be shown, not matched or added. A member's own
-- GUID (from UnitGUID) still asks the meter for that member's running fight, so the window shows it next to the saved
-- count: { kick = { amount }, dispel = { amount }, cleanse = { amount } }, missing when unknown. Boxed, so a
-- secret amount is never tested.
-- shortcut: pets are left out (their amounts can't be added to the owner's), they count after the fight.
local secretNow = false
local function liveOf(name)
  local guid = ownGUID[name]
  if not (secretNow and guid and SESSION.Current) then return nil end
  local live = {}
  local kicks = DM.GetCombatSessionSourceFromType(SESSION.Current, TYPE.Interrupts, guid)
  if not pending[name] and kicks and type(kicks.combatSpells) == "table" and #kicks.combatSpells > 0 then live.kick = { kicks.totalAmount } end
  local dispels = DM.GetCombatSessionSourceFromType(SESSION.Current, TYPE.Dispels, guid)
  local spells, uses = dispels and dispels.combatSpells, {}
  for i = 1, type(spells) == "table" and #spells or 0 do
    local spell = spells[i]
    if secret(spell.spellID) then return live end
    local kind = CLEANSE[spell.spellID] and "cleanse" or "dispel"
    uses[kind] = (uses[kind] or 0) + 1
    live[kind] = { spell.totalAmount }
  end
  -- two spells of one kind would need adding: then that kind waits for the fight's end
  for kind, count in pairs(uses) do if count > 1 then live[kind] = nil end end
  return live
end

-- Adds what the meter gained since the last look. A smaller amount means the meter was reset (by Details, our
-- DamageMeter or a new session): then all of it is new.
function KT.Poll()
  local now = amounts()
  local wasSecret = secretNow
  secretNow = not now
  if not now then changed(); return end -- in combat: redraw so the running fight's amounts show
  local saved, grew = data(), wasSecret
  for name, list in pairs(now) do
    local seen = saved.seen[name] or {}
    saved.seen[name] = seen
    for key, amount in pairs(list) do
      local last = seen[key] or 0
      local gained = amount >= last and amount - last or amount
      if gained > 0 then
        saved.counts[name] = saved.counts[name] or {}
        saved.counts[name][key] = (saved.counts[name][key] or 0) + gained
        if key:match("^kick\t") then
          reported[name] = (reported[name] or 0) + gained
          reconcile(name)
        end
        grew = true
      end
      seen[key] = amount
    end
  end
  for name, seen in pairs(saved.seen) do -- a member's spell gone from the meter: it was reset
    if members[name] then
      for key in pairs(seen) do if not (now[name] and now[name][key]) then seen[key] = nil end end
    end
  end
  if grew then changed() end
end

-- The window's rows: every member, also those without counts; most actions first, then by name.
function KT.Rows()
  local counts, rows = data().counts, {}
  for _, member in ipairs(roster) do
    local row = { name = member.name, class = member.class, kick = 0, dispel = 0, cleanse = 0, live = liveOf(member.name) }
    for key, count in pairs(counts[member.name] or {}) do
      local kind = key:match("^(%a+)\t")
      if row[kind] then row[kind] = row[kind] + count end
    end
    row.total = row.kick + row.dispel + row.cleanse
    rows[#rows + 1] = row
  end
  table.sort(rows, function(a, b) return a.total > b.total or (a.total == b.total and a.name < b.name) end)
  return rows
end

local function spellName(id)
  if id == 0 then return L["Interrupts"] end
  if C_Spell and C_Spell.GetSpellInfo then
    local spell = C_Spell.GetSpellInfo(id)
    if type(spell) == "table" and spell.name then return spell.name end
  end
  return GetSpellInfo and GetSpellInfo(id) or tostring(id)
end

local function byCount(a, b)
  if a.count ~= b.count then return a.count > b.count end
  return a.name < b.name
end

-- The tooltip: list of { kind, spell, count } in the order of KT.KINDS, then by count. With detailed, each entry also
-- has targets = { { name, count } } (whom the spell hit), and the second result lists the interrupted casts:
-- { { mob, spell, count } }.
function KT.Details(name, detailed)
  local list, casts, order, byKey = {}, {}, {}, {}
  for index, kind in ipairs(KT.KINDS) do order[kind] = index end
  local counts = data().counts[name] or {}
  for key, count in pairs(counts) do
    local kind, id = key:match("^(%a+)\t(%d+)$")
    if order[kind] then
      local entry = { kind = kind, spell = spellName(tonumber(id)), count = count, targets = {} }
      list[#list + 1], byKey[key] = entry, entry
    end
  end
  table.sort(list, function(a, b)
    if a.kind ~= b.kind then return order[a.kind] < order[b.kind] end
    if a.count ~= b.count then return a.count > b.count end
    return a.spell < b.spell
  end)
  if not detailed then return list, casts end
  for key, count in pairs(counts) do
    local spellKey, unit = key:match("^to\t(%a+\t%d+)\t(.+)$")
    if spellKey and byKey[spellKey] then table.insert(byKey[spellKey].targets, { name = unit, count = count }) end
    local id, mob = key:match("^cast\t(%d+)\t(.+)$")
    if id then casts[#casts + 1] = { mob = mob, spell = spellName(tonumber(id)), count = count } end
  end
  for _, entry in ipairs(list) do table.sort(entry.targets, byCount) end
  table.sort(casts, function(a, b)
    if a.count ~= b.count then return a.count > b.count end
    return a.mob .. a.spell < b.mob .. b.spell
  end)
  return list, casts
end

-- An interrupted cast of a visible unit (target, focus, nameplate …): interruptedBy is the interrupter's GUID. Every unit
-- token that shows the caster reports the same cast, so a cast counts once.
local castsSeen, castsCount = {}, 0
function KT.OnInterrupted(unit, castGUID, spellID, interruptedBy)
  if not KT.Enabled() or secret(interruptedBy) or not interruptedBy or secret(castGUID) then return end
  local name = guids[interruptedBy]
  if not name then return end
  if castGUID then
    if castsSeen[castGUID] then return end
    if castsCount > 200 then castsSeen, castsCount = {}, 0 end
    castsSeen[castGUID], castsCount = true, castsCount + 1
    observed[name] = (observed[name] or 0) + 1
    data().counts[name] = data().counts[name] or {}
    reconcile(name)
  end
  local mob = UnitName(unit)
  if secret(spellID) or not spellID or secret(mob) or type(mob) ~= "string" then
    if castGUID then changed() end
    return
  end
  local counts = data().counts
  counts[name] = counts[name] or {}
  local key = "cast\t" .. tostring(spellID) .. "\t" .. mob
  counts[name][key] = (counts[name][key] or 0) + 1
  changed()
end

-- Resets: at login (which also covers a logout) and on entering a dungeon or raid with another instance ID than the
-- last one. A /reload or running back into the same dungeon keeps the counts.
local function enterWorld(isLogin)
  KT.UpdateRoster()
  KT.Poll() -- what the meter holds from before belongs to the old counts
  local reset = isLogin and true or false
  local inside, kind = IsInInstance()
  if inside and (kind == "party" or kind == "raid") then
    local id = select(8, GetInstanceInfo())
    if id and id ~= Q.Get("kickTrackerLastInstanceID") then
      Q.Set("kickTrackerLastInstanceID", id)
      reset = true
    end
  end
  if reset then KT.Reset() end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, isLogin, ...)
  if event == "UNIT_SPELLCAST_INTERRUPTED" then KT.OnInterrupted(isLogin, ...)
  elseif event == "PLAYER_ENTERING_WORLD" then enterWorld(isLogin)
  elseif event == "PLAYER_REGEN_DISABLED" then startFight()
  elseif event == "PLAYER_REGEN_ENABLED" then KT.Poll()
  else KT.UpdateRoster() end
end)
-- Resets and the roster run while the tracker is off too, so turning it on shows fresh numbers.
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "UNIT_PET", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
  "UNIT_SPELLCAST_INTERRUPTED" }) do events:RegisterEvent(event) end

-- The window is always shown while the tracker is on; /kt hides it until the next /kt or reload.
local hidden, ticker = false, nil
function KT.Apply()
  if KT.Enabled() then
    if not ticker and C_Timer and C_Timer.NewTicker then ticker = C_Timer.NewTicker(0.5, KT.Poll) end
    KT.Poll()
  elseif ticker then
    ticker:Cancel()
    ticker = nil
  end
  if KT.SetShown then KT.SetShown(KT.Enabled() and not hidden) end
end
function KT.Toggle()
  hidden = not hidden
  KT.Apply()
end
Q.On("kickTracker", KT.Apply)

-- Slash command -------------------------------------------------------------------------------------------------------------
function KT.OpenSettings()
  FLT:OpenPanel("qol")
  if enhancer.settingsAttached then FLT.UI.QoLSelect("kicks") end
end
local commands = {
  reset = function() KT.Reset(); info(L["All counts have been cleared."]) end,
  config = KT.OpenSettings,
  detail = function()
    Q.Set("kickTrackerDetailed", not Q.Get("kickTrackerDetailed"))
    info(Q.Get("kickTrackerDetailed") and L["Detailed tooltip on"] or L["Detailed tooltip off"])
  end,
}
commands.options = commands.config
function KT.Slash(message)
  local command = ((message or ""):match("^%s*(%S*)") or ""):lower()
  if not KT.Enabled() and command ~= "config" and command ~= "options" then
    info(L["KickTracker is turned off. Turn it on in the settings (/kt config)."])
    return
  end
  if command == "" then KT.Toggle()
  elseif commands[command] then commands[command]()
  else
    info("/kt - " .. L["Show or hide the window"])
    info("/kt reset - " .. L["Clear all counts"])
    info("/kt detail - " .. L["Detailed tooltip"])
    info("/kt config - " .. L["Open the settings"])
  end
end
SLASH_ONEFORALL_ENHANCER_KICKTRACKER1 = "/kt"
SLASH_ONEFORALL_ENHANCER_KICKTRACKER2 = "/kicktracker"
SlashCmdList.ONEFORALL_ENHANCER_KICKTRACKER = KT.Slash
