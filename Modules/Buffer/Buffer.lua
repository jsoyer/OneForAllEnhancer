local _, enhancer = ...
local FLT = enhancer.OneForAll
local D = enhancer.BufferData
if not (FLT and FLT.QoL and D) then return end
local Q = FLT.QoL
local function N(s) return s end -- marks a text that is translated where it is shown

-- Buffer: picks the next missing buff for the mouse wheel (BufferCast.lua casts it). Rebuilt from SmartBuff's scan:
-- units outer (target, you and your pet, then party or raid), buffs inner, first missing buff wins.
local B = {}
enhancer.Buffer = B
-- party and raid are the damage templates, so their saved buffs survive; a role template starts as a copy of its base
B.TEMPLATES = { { key = "solo", label = N"Solo" },
  { key = "partyTank", label = N"Party (Tank)", base = "party" }, { key = "party", label = N"Party (DD)" },
  { key = "partyHeal", label = N"Party (Heal)", base = "party" },
  { key = "raidTank", label = N"Raid (Tank)", base = "raid" }, { key = "raid", label = N"Raid (DD)" },
  { key = "raidHeal", label = N"Raid (Heal)", base = "raid" } }
B.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local FAMILY_LABELS = { [2862] = N"Sharpening Stones", [3239] = N"Weightstones", [20745] = N"Mana Oils",
  [20744] = N"Wizard Oils" }
local LEVEL_ALLOWANCE = 10 -- a rank may be up to 10 levels above the target, as in SmartBuff
local MAIN, OFF = 16, 17

local function spellName(id)
  if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
  local info = GetSpellInfo and GetSpellInfo(id)
  if type(info) == "table" then return info.name end
  return info
end
B.SpellName = spellName

local function itemCount(id)
  local count = C_Item and C_Item.GetItemCount or GetItemCount
  return count and count(id) or 0
end

local function playerClass() return select(2, UnitClass("player")) end

-- Saved per character, like OneForAll's own buff list: templates[name][key] = { on, selfOnly, mh, oh, classes }
function B.Settings()
  local db = OneForAllCharDB
  if type(db) ~= "table" then
    B.scratch = B.scratch or { templates = {}, paladin = { blessings = {} } }
    return B.scratch
  end
  db.enhancerBuffer = db.enhancerBuffer or {}
  local settings = db.enhancerBuffer
  settings.templates = settings.templates or {}
  settings.paladin = settings.paladin or {}
  settings.paladin.blessings = settings.paladin.blessings or {}
  return settings
end

function B.Key(entry) return entry.items and ("item:" .. entry.items[1]) or ("spell:" .. entry[1]) end
function B.Kind(entry) return entry.kind or entry[2] end

function B.CanSetRebuffTime(entry)
  local kind = B.Kind(entry)
  return (kind == "group" or kind == "self") and not (entry.aura or entry.pet or entry.conjure)
end

local function validRebuffTime(seconds)
  return type(seconds) == "number" and seconds >= 0 and seconds <= 600 and seconds == math.floor(seconds)
end

function B.GetRebuffTime(entry)
  local timers = Q.Get("bufferRebuffTimes")
  local character = type(timers) == "table" and timers[UnitGUID("player")]
  local seconds = type(character) == "table" and character[B.Key(entry)]
  if validRebuffTime(seconds) then return seconds end
end

function B.SetRebuffTime(entry, seconds)
  if seconds ~= nil and not validRebuffTime(seconds) then return false end
  local guid = UnitGUID("player")
  if not guid or not B.CanSetRebuffTime(entry) then return false end
  if B.GetRebuffTime(entry) == seconds then return true end
  local saved = Q.Get("bufferRebuffTimes")
  local timers = type(saved) == "table" and CopyTable(saved) or {}
  local character = type(timers[guid]) == "table" and timers[guid] or {}
  character[B.Key(entry)] = seconds
  timers[guid] = next(character) and character or nil
  Q.Set("bufferRebuffTimes", timers)
  return true
end

function B.Options(entry, template)
  local templates = B.Settings().templates
  template = template or Q.Get("bufferTemplate")
  if not templates[template] then
    local base
    for _, t in ipairs(B.TEMPLATES) do if t.key == template then base = t.base and templates[t.base] end end
    templates[template] = base and CopyTable(base) or {}
  end
  local key = B.Key(entry)
  local options = templates[template][key]
  if not options then
    local skip = entry.skip or ""
    options = { on = false, mh = true, oh = false, classes = { PET = not skip:find("PET", 1, true) } }
    for _, class in ipairs(B.CLASSES) do options.classes[class] = not skip:find(class, 1, true) end
    templates[template][key] = options
  end
  return options
end

function B.Label(entry)
  if entry.items then
    local first = entry.items[1]
    -- in the client's language, like the spell names around it
    local label = FAMILY_LABELS[first]
    if label then return enhancer.ClientText and enhancer.ClientText(label) or FLT.L[label] end
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(first)
    return name or ("item:" .. first)
  end
  return spellName(entry[1]) or ("spell:" .. entry[1])
end

-- The spell's or the first item's icon (texture id or path), nil while unknown.
function B.Icon(entry)
  if entry.items then return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(entry.items[1]) end
  return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(entry[1])
end

-- Spellbook ranks: Forever gives every rank its own spell ID, so ranks are found by name.
local ranks
local function rebuildRanks()
  ranks = {}
  local book = C_SpellBook
  local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
  if not (book and book.GetSpellBookItemName and book.GetSpellBookItemType and bank) then return end
  local types = Enum.SpellBookItemType or {}
  for index = 1, 1000 do
    local name, sub = book.GetSpellBookItemName(index, bank)
    if not name then break end
    local kind, id = book.GetSpellBookItemType(index, bank)
    local future = kind == "FUTURESPELL" or kind == "FLYOUT" or (kind ~= nil and (kind == types.FutureSpell or kind == types.Flyout))
    if id and type(name) == "string" and not future then
      local key = name:lower()
      local list = ranks[key] or {}
      ranks[key] = list
      if type(sub) ~= "string" or sub == "" then sub = C_Spell and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id) end
      list[#list + 1] = { id = id, rank = type(sub) == "string" and tonumber(sub:match("(%d+)")), order = index }
    end
  end
  for _, list in pairs(ranks) do
    table.sort(list, function(a, b)
      if (a.rank or 0) ~= (b.rank or 0) then return (a.rank or 0) < (b.rank or 0) end
      return a.order < b.order
    end)
    for index, rank in ipairs(list) do rank.rank = rank.rank or index end
  end
end

local list
function B.Invalidate() ranks, list = nil, nil end

local function knownRanks(entry)
  if not ranks then rebuildRanks() end
  local name = spellName(entry[1])
  return name and ranks[name:lower()]
end

function B.Known(entry)
  if entry.items then return true end
  local found = knownRanks(entry)
  return found ~= nil and #found > 0
end

-- Highest rank number the player knows (nil when unknown).
function B.TopRank(entry)
  local found = knownRanks(entry)
  return found and found[#found] and found[#found].rank
end

-- Highest known rank the unit can receive: rank N needs a target level of levels[N] - 10.
function B.Rank(entry, unit)
  local found = knownRanks(entry)
  if not (found and #found > 0) then return nil end
  local levels = entry.levels
  local level = UnitLevel(unit)
  if not levels or not level or level <= 0 then return found[#found].id end
  local best
  for _, rank in ipairs(found) do
    local need = levels[rank.rank]
    if need and level + LEVEL_ALLOWANCE >= need then best = rank.id end
  end
  return best
end

-- The player's class spells, the racials and tracking they know, and the weapon items they can use.
function B.List()
  if list then return list end
  list = {}
  local class = playerClass()
  for _, entry in ipairs(D.classes[class] or {}) do list[#list + 1] = entry end
  for _, group in ipairs({ D.racial, D.tracking }) do
    for _, entry in ipairs(group) do if B.Known(entry) then list[#list + 1] = entry end end
  end
  for _, family in ipairs(D.weapon) do
    if not family.class or family.class == class then
      list[#list + 1] = family
      -- names of items not in the cache arrive later; the settings page shows them on its next refresh
      if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(family.items[1]) end
    end
  end
  -- the order the player arranged in the buff window; the scan casts in this order too
  local order = B.Settings().order
  if type(order) == "table" then
    local rank, position = {}, {}
    for index, key in ipairs(order) do rank[key] = index end
    for index, entry in ipairs(list) do position[entry] = index end
    -- buffs not arranged yet (learned later) keep their place after the arranged ones
    table.sort(list, function(a, b)
      local ra, rb = rank[B.Key(a)] or (1000 + position[a]), rank[B.Key(b)] or (1000 + position[b])
      return ra < rb
    end)
  end
  return list
end

-- Moves a buff to a new place in the list and saves the whole order.
function B.Move(entry, index)
  local current = B.List()
  for i, other in ipairs(current) do
    if other == entry then table.remove(current, i); break end
  end
  index = math.max(1, math.min(index, #current + 1))
  table.insert(current, index, entry)
  local order = {}
  for i, other in ipairs(current) do order[i] = B.Key(other) end
  B.Settings().order = order
end

local function aura(unit, name)
  if not (name and C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return nil end
  local ok, data = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL")
  if ok and type(data) == "table" then return data end
end
B.Aura = aura

local function trackingSlot(name)
  local api = C_Minimap or {}
  local count, info = api.GetNumTrackingTypes or GetNumTrackingTypes, api.GetTrackingInfo or GetTrackingInfo
  if not (count and info) then return nil end
  for index = 1, count() do
    local trackName, _, active = info(index)
    if type(trackName) == "table" then trackName, active = trackName.name, trackName.active end
    if trackName == name then return index, active == true or active == 1 end
  end
end

local function stanceActive(name)
  for index = 1, (GetNumShapeshiftForms and GetNumShapeshiftForms() or 0) do
    local _, active, _, id = GetShapeshiftFormInfo(index)
    if active and id and spellName(id) == name then return true end
  end
end

-- Temporary enchant on a hand (0 main, 1 off). Forever reports poisons per slot; the old API can miss them.
local function weaponEnchanted(hand)
  if C_Item and C_Item.GetWeaponEnchantInfo then
    local ok, enchants = pcall(C_Item.GetWeaponEnchantInfo, hand)
    if ok and type(enchants) == "table" then
      local types = Enum and Enum.ItemEnchantType or {}
      for _, info in ipairs(enchants) do
        if type(info) == "table" and info.hasEnchant == true
          and (info.enchantType == (types.Temporary or 2) or info.enchantType == (types.Imbue or 3)) then
          return true
        end
      end
      return false
    end
  end
  if GetWeaponEnchantInfo then
    local hasMain, _, _, _, hasOff = GetWeaponEnchantInfo()
    if hand == 0 then return hasMain and true or false end
    return hasOff and true or false
  end
  return true
end

local function isWeapon(slot)
  local id = GetInventoryItemID("player", slot)
  if not id then return false end
  if slot == MAIN then return true end
  local info = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
  return info and select(6, info(id)) == 2 -- 2: weapon, not a shield or off-hand item
end

-- Who may get a buff in the active template. Paladin blessings and auras follow the assignment instead.
local function enabled(entry, unit)
  local PA = enhancer.PaladinAssign
  if PA and (entry.bless or entry.aura) then
    local class = UnitIsPlayer(unit) and select(2, UnitClass(unit)) or nil
    return PA.Allows(entry, class)
  end
  local options = B.Options(entry)
  if not options.on then return false end
  if unit == "player" then return true end
  if options.selfOnly then return false end
  if UnitIsPlayer(unit) then return options.classes[select(2, UnitClass(unit))] and true or false end
  return options.classes.PET and true or false
end

local function present(unit, entry)
  local kind, name = B.Kind(entry), spellName(entry[1])
  if kind == "track" then return select(2, trackingSlot(name)) end
  if kind == "stance" then return stanceActive(name) end
  local found = aura(unit, name)
  if found or not entry.link then return found end
  for _, id in ipairs(D.groups[entry.link]) do
    found = aura(unit, spellName(id))
    if found then return found end
  end
end

-- Another enabled member of the same group is already up (one aspect, one armor, one seal, one tracking...).
local function chainCovered(unit, entry)
  if not entry.chain then return false end
  for _, other in ipairs(B.List()) do
    if other ~= entry and other.chain == entry.chain and enabled(other, unit) and present(unit, other) then
      return true
    end
  end
  return false
end

local function due(unit, entry)
  local found = present(unit, entry)
  if not found then return true end
  if type(found) ~= "table" then return false end
  local expires, duration = tonumber(found.expirationTime) or 0, tonumber(found.duration) or 0
  if expires <= 0 then return false end -- no timer: permanent or unknown, still up
  -- half the duration at most, so a 30 second seal is not recast all the time
  local left = expires - GetTime()
  local threshold = B.GetRebuffTime(entry) or Q.Get("bufferRebuffTime") or 0
  return left <= math.min(threshold, duration / 2), left
end

local function ready(id)
  if C_Spell and C_Spell.IsSpellUsable then
    local ok, usable = pcall(C_Spell.IsSpellUsable, id)
    if ok and not usable then return false end
  end
  if C_Spell and C_Spell.GetSpellCooldown then
    local ok, cooldown = pcall(C_Spell.GetSpellCooldown, id)
    if ok and type(cooldown) == "table" and (cooldown.duration or 0) > 1.5 then return false end
  end
  return true
end

local function inRange(id, unit)
  if unit == "player" then return true end
  if C_Spell and C_Spell.IsSpellInRange then
    local ok, result = pcall(C_Spell.IsSpellInRange, id, unit)
    if ok and result ~= nil then return result == true or result == 1 end
  end
  if unit ~= "target" and UnitInRange then
    local result = UnitInRange(unit)
    if result ~= nil then return result and true or false end
  end
  return true
end

local blocked = {}
function B.Block(guid, seconds) if guid then blocked[guid] = GetTime() + seconds end end

local function unitOk(unit)
  if not UnitExists(unit) or UnitIsDeadOrGhost(unit) or not UnitIsConnected(unit) or not UnitIsVisible(unit) then
    return false
  end
  if unit == "player" then return true end
  if not UnitCanAssist("player", unit) then return false end
  -- buffing a PvP flagged player would flag you too
  if UnitIsPVP(unit) and not UnitIsPVP("player") then return false end
  local guid = UnitGUID(unit)
  return not (guid and blocked[guid] and blocked[guid] > GetTime())
end

-- Best weapon item in the bags for the first enabled hand without an enchant.
local function weaponItem(entry)
  local options = B.Options(entry)
  for _, hand in ipairs({ { options.mh, MAIN, 0 }, { options.oh, OFF, 1 } }) do
    if hand[1] and isWeapon(hand[2]) and not weaponEnchanted(hand[3]) then
      for index = #entry.items, 1, -1 do
        local id = entry.items[index]
        if itemCount(id) > 0 then return { kind = "item", unit = "player", item = id, slot = hand[2] } end
      end
    end
  end
end

local function check(entry, unit, checkRange)
  local kind = B.Kind(entry)
  if kind ~= "group" and unit ~= "player" then return end
  if not enabled(entry, unit) then return end
  if kind == "item" then return weaponItem(entry) end
  local name = spellName(entry[1])
  local id = name and B.Rank(entry, unit)
  if not id then return end
  if entry.needs and not aura("player", spellName(entry.needs)) then return end
  if entry.pet == "summon" and UnitExists("pet") then return end
  if entry.pet == "revive" and not (UnitExists("pet") and UnitIsDead("pet")) then return end
  if entry.conjure then
    if entry.shard and itemCount(D.SHARD) == 0 then return end
    for _, item in ipairs(entry.conjure) do if itemCount(item) > 0 then return end end
  end
  local track, isDue, left
  if kind == "imbue" then
    if not isWeapon(MAIN) or weaponEnchanted(0) then return end
  elseif not (entry.pet or entry.conjure) then
    isDue, left = due(unit, entry)
    if not isDue or chainCovered(unit, entry) then return end
    if kind == "track" then track = trackingSlot(name) end
  end
  if not ready(id) or (checkRange and not inRange(id, unit)) then return end
  -- left: seconds still on the buff when it is renewed early, nil when it is missing
  return { kind = kind, unit = unit, spell = id, name = name, track = track, left = left }
end

-- Why the Buffer waits, or nil when it may buff.
function B.Paused()
  if not Q.Get("buffer") then return "off" end
  if InCombatLockdown() or UnitAffectingCombat("player") then return "combat" end
  if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") or IsMounted() or IsFlying() then return "busy" end
  if Q.Get("bufferSkipCities") and IsResting() then return "resting" end
  if aura("player", spellName(D.FOOD)) or aura("player", spellName(D.DRINK)) then return "eating" end
  if UnitCastingInfo("player") or UnitChannelInfo("player") then return "casting" end
end

local function units()
  local found = {}
  if Q.Get("bufferTarget") and UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player")
    and (not Q.Get("bufferGroupOnly") or UnitInParty("target") or UnitInRaid("target")) then
    found[1] = "target"
  end
  found[#found + 1] = "player"
  if UnitExists("pet") then found[#found + 1] = "pet" end
  if IsInRaid() then
    for index = 1, GetNumGroupMembers() do
      local unit = "raid" .. index
      if not UnitIsUnit(unit, "player") then found[#found + 1] = unit end
    end
  elseif IsInGroup() then
    for index = 1, 4 do found[#found + 1] = "party" .. index end
  end
  return found
end

-- The next buff to cast: { kind, unit, spell, name } or { kind = "item", item, slot }. checkRange skips units out of range.
function B.Next(checkRange)
  if B.Paused() then return nil end
  local entries = B.List()
  for _, unit in ipairs(units()) do
    local ok, usable = pcall(unitOk, unit)
    if ok and usable then
      for _, entry in ipairs(entries) do
        local fine, cast = pcall(check, entry, unit, checkRange)
        if fine and cast then return cast end
      end
    end
  end
end

-- The role Blizzard shows on the group frames, as PlateCanvas reads it; without one you count as damage.
B.ROLE_SUFFIX = { TANK = "Tank", HEALER = "Heal" }
function B.PlayerRole()
  local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")
  if role and role ~= "NONE" then return role end
  if GetPartyAssignment and GetPartyAssignment("MAINTANK", "player") then return "TANK" end
  if GetTalentGroupRole and GetActiveTalentGroup then return GetTalentGroupRole(GetActiveTalentGroup()) or "DAMAGER" end
  return "DAMAGER"
end

-- Solo, party or raid, as SmartBuff switches its templates. Battlegrounds and raid instances use the raid template.
function B.AutoTemplate()
  local _, kind = IsInInstance()
  if IsInRaid() or kind == "raid" or kind == "pvp" then return "raid" .. (B.ROLE_SUFFIX[B.PlayerRole()] or "") end
  if IsInGroup() then return "party" .. (B.ROLE_SUFFIX[B.PlayerRole()] or "") end
  return "solo"
end

function B.UpdateTemplate()
  if not Q.Get("bufferAutoTemplate") then return end
  local template = B.AutoTemplate()
  if Q.Get("bufferTemplate") ~= template then Q.Set("bufferTemplate", template) end
end
