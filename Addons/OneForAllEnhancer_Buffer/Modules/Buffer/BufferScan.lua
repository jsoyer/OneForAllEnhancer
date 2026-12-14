local _, enhancer = ...
local FLT = enhancer.OneForAll
local B, D = enhancer.Buffer, enhancer.BufferData
if not (FLT and FLT.QoL and B and D) then return end
local Q = FLT.QoL
local spellName, itemCount = B.SpellName, B.ItemCount
local MAIN, OFF = 16, 17

-- The Buffer scan: which buff is missing or due on which unit, and whether it may be cast now. Buffer.lua holds the
-- buff catalog and its settings; BufferCast.lua casts what B.Next returns.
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
  if options.selfOnly then return unit == "player" end
  -- pets have no role; the Pets box alone decides for them
  if options.roleOnly and UnitIsPlayer(unit) and not options.roles[B.UnitRole(unit)] then return false end
  if unit == "player" then return true end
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

local function ready(id, includeMana)
  local manaOnly
  if C_Spell and C_Spell.IsSpellUsable then
    local ok, usable, insufficientPower = pcall(C_Spell.IsSpellUsable, id)
    if ok and not usable then
      if not (includeMana and insufficientPower and UnitPowerType("player") == 0) then return false end
      manaOnly = true
    end
  end
  if C_Spell and C_Spell.GetSpellCooldown then
    local ok, cooldown = pcall(C_Spell.GetSpellCooldown, id)
    if ok and type(cooldown) == "table" and (cooldown.duration or 0) > 1.5 then return false end
  end
  return true, manaOnly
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

local function check(entry, unit, checkRange, includeMana)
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
  local available, manaOnly = ready(id, includeMana)
  if not available or (checkRange and not inRange(id, unit)) then return end
  -- left: seconds still on the buff when it is renewed early, nil when it is missing
  return { kind = kind, unit = unit, spell = id, name = name, track = track, left = left }, manaOnly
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
-- A second result can remind about low mana without taking over the wheel or key.
function B.Next(checkRange, includeMana)
  local reminder
  if B.Paused() then return nil end
  local entries = B.List()
  for _, unit in ipairs(units()) do
    local ok, usable = pcall(unitOk, unit)
    if ok and usable then
      for _, entry in ipairs(entries) do
        local fine, cast, manaOnly = pcall(check, entry, unit, checkRange, includeMana)
        if fine and cast then
          if not manaOnly then return cast end
          reminder = reminder or cast
        end
      end
    end
  end
  return nil, reminder
end

-- The role Blizzard shows on the group frames, as PlateCanvas reads it; without one you count as damage.
B.ROLE_SUFFIX = { TANK = "Tank", HEALER = "Heal" }
local function assignedRole(unit)
  local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
  if role and role ~= "NONE" then return role end
  if GetPartyAssignment and GetPartyAssignment("MAINTANK", unit) then return "TANK" end
end

function B.PlayerRole()
  local role = assignedRole("player")
  if role then return role end
  if GetTalentGroupRole and GetActiveTalentGroup then return GetTalentGroupRole(GetActiveTalentGroup()) or "DAMAGER" end
  return "DAMAGER"
end

-- A group member's role for the per-buff role filter; without one they count as damage, too.
function B.UnitRole(unit)
  if UnitIsUnit(unit, "player") then return B.PlayerRole() end
  return assignedRole(unit) or "DAMAGER"
end

-- Solo, party or raid template by group size. Battlegrounds and raid instances use the raid template.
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
