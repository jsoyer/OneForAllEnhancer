-- Will to Survive: the shared table, saved profile and which emergency steps the character can use.
local _, enhancer = ...
local FLT = enhancer.OneForAll
local catalog = enhancer.SurvivalSteps
if not (FLT and FLT.QoL and FLT.L and catalog) then return end

local Q, L = FLT.QoL, FLT.L
local W = {}
enhancer.WillToSurvive = W
local requested = {}

function W.Read(fn, ...)
  if type(fn) ~= "function" then return end
  local ok, a, b, c = pcall(fn, ...)
  local secret = issecretvalue
  if ok and not (secret and (secret(a) or secret(b) or secret(c))) then return a, b, c end
end
local read = W.Read

function W.Character()
  local name, realm = read(UnitFullName, "player")
  realm = realm and realm ~= "" and realm or read(GetRealmName)
  if type(name) ~= "string" or name == "" or type(realm) ~= "string" then return {} end
  local key = realm .. "/" .. name
  local all = Q.Get("willToSurviveCharacters")
  return type(all) == "table" and type(all[key]) == "table" and all[key] or {}, key
end

function W.Save(field, value)
  local profile, key = W.Character()
  if not key then return end
  local all, nextProfile = {}, {}
  local saved = Q.Get("willToSurviveCharacters")
  for k, v in pairs(type(saved) == "table" and saved or {}) do all[k] = v end
  for k, v in pairs(profile) do nextProfile[k] = v end
  nextProfile[field], all[key] = value, nextProfile
  Q.Set("willToSurviveCharacters", all)
end

local function safeName(name)
  if type(name) == "string" and name ~= "" and not name:find("[\r\n;%[%]]") then return name end
end

local function spellName(id)
  return safeName(read(C_Spell and C_Spell.GetSpellName or GetSpellInfo, id))
end

local function known(id, name, learned)
  if name and learned[name] then return true end
  if read(IsPlayerSpell, id) or read(IsSpellKnown, id) or read(IsSpellKnown, id, true) then return true end
end

local function learnedSpells()
  local learned = {}
  if GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
    for tab = 1, read(GetNumSpellTabs) or 0 do
      local ok, _, _, offset, count = pcall(GetSpellTabInfo, tab)
      if ok and type(offset) == "number" and type(count) == "number" then
        for i = offset + 1, offset + count do
          local name = read(GetSpellBookItemName, i, BOOKTYPE_SPELL or "spell")
          if name then learned[name] = true end
        end
      end
    end
  elseif C_SpellBook and Enum and Enum.SpellBookSpellBank then
    for line = 1, read(C_SpellBook.GetNumSpellBookSkillLines) or 0 do
      local info = read(C_SpellBook.GetSpellBookSkillLineInfo, line)
      if info and info.itemIndexOffset and info.numSpellBookItems then
        for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
          local item = read(C_SpellBook.GetSpellBookItemInfo, i, Enum.SpellBookSpellBank.Player)
          if type(item) == "table" and not item.isFutureSpell and not item.isOffSpec and item.spellID then
            local name = safeName(item.name) or spellName(item.spellID)
            if name then learned[name] = true end
          end
        end
      end
    end
  end
  return learned
end

function W.Count(row)
  local total = 0
  for _, id in ipairs(row.items or {}) do
    local count = read(C_Item and C_Item.GetItemCount or GetItemCount, id)
    if type(count) == "number" then total = total + count end
  end
  return total
end

function W.Cooldown(row)
  if not row.lines then return end
  local start, duration
  if row.items then
    local api = C_Item and C_Item.GetItemCooldown or GetItemCooldown
    local item = row.items[1]
    for _, id in ipairs(row.items) do
      local count = read(C_Item and C_Item.GetItemCount or GetItemCount, id)
      if type(count) == "number" and count > 0 then item = id; break end
    end
    start, duration = read(api, item)
  elseif C_Spell and C_Spell.GetSpellCooldown then
    local info = read(C_Spell.GetSpellCooldown, row.spells[1])
    if type(info) == "table" then start, duration = info.startTime, info.duration end
  else
    start, duration = read(GetSpellCooldown, row.spells[1])
  end
  if issecretvalue and (issecretvalue(start) or issecretvalue(duration)) then return end
  if type(start) == "number" and type(duration) == "number" then
    return math.max(0, math.ceil(start + duration - GetTime()))
  end
end

local function condition(spec)
  local bits = spec.self and "@player" or nil
  if spec.condition then bits = bits and (bits .. "," .. spec.condition) or spec.condition end
  return bits and ("[" .. bits .. "] ") or ""
end

local function spellRow(spec, learned)
  local id = spec[1]
  local name = spellName(id)
  local row = { key = "spell:" .. id, name = name or ("#" .. id), spells = {}, names = {},
    auto = not spec.manual, heal = spec.heal, weight = spec.heal and 400 or 500 }
  local lines = {}
  local lead = spec.lead and spellName(spec.lead)
  local paired = lead and known(spec.lead, lead, learned)
  local alternate = spec.alternate
  if paired and spec.pairedHeal then
    local bigger = spellName(spec.pairedHeal)
    if bigger and known(spec.pairedHeal, bigger, learned) then id, name = spec.pairedHeal, bigger end
  end
  row.learned = name and known(id, name, learned)
  if spec.fallbackFor and known(spec.fallbackFor, spellName(spec.fallbackFor), learned) then return row end
  if row.learned and (paired or not spec.needsLead) then
    row.spells[1], row.names[1], row.name = id, name, name
    lines[1] = condition(spec) .. name
  end
  if alternate then
    local other = spellName(alternate[1])
    if other and known(alternate[1], other, learned) then
      row.learned = true
      table.insert(lines, 1, "[" .. alternate[2] .. "] " .. other)
      row.spells[#row.spells + 1], row.names[#row.names + 1] = alternate[1], other
      row.name = #lines > 1 and (row.name .. " / " .. other) or other
    end
  end
  if #lines > 0 then
    row.lines = { "/cast " .. table.concat(lines, "; ") }
    if paired then
      table.insert(row.lines, 1, "/cast " .. condition({ condition = spec.condition }) .. lead)
      table.insert(row.spells, 1, spec.lead)
      table.insert(row.names, 1, lead)
      row.name = lead .. " + " .. row.name
    end
  end
  return row
end

local function addItems(rows, items, kind, level, auto)
  for rank, entry in ipairs(items) do
    local id = entry[1]
    local variants = { id }
    for i = 3, #entry do variants[#variants + 1] = entry[i] end
    local name = safeName(read(C_Item and C_Item.GetItemNameByID or GetItemInfo, id))
    local row = { key = "item:" .. id, name = name or ("#" .. id), items = variants, kind = kind, auto = auto }
    row.weight = 300 - #rows
    if level >= entry[2] and (kind ~= "stone" or name) then
      row.lines = { "/use " .. (kind == "stone" and name or ("item:" .. id)) }
    end
    if not name and not requested[id] and C_Item and C_Item.RequestLoadItemDataByID then
      requested[id] = true
      read(C_Item.RequestLoadItemDataByID, id)
    end
    rows[#rows + 1] = row
  end
end

local function ordered(rows, order)
  local result, indices = {}, {}
  for _, row in ipairs(rows) do indices[row.key] = row end
  for _, key in ipairs(type(order) == "table" and order or {}) do
    if indices[key] then result[#result + 1], indices[key] = indices[key], nil end
  end
  for _, row in ipairs(rows) do if indices[row.key] then result[#result + 1] = row end end
  return result
end

local function body(rows, shift)
  local lines = { "#showtooltip" }
  for _, row in ipairs(rows) do
    if row.included then
      for _, line in ipairs(row.lines) do
        if shift ~= "off" and not row.shift then
          line = line:gsub("^(/%a+ )", "%1[nomod:shift] ")
          -- Conditions in separate brackets are alternatives in a WoW macro.
          line = line:gsub("%[nomod:shift%] %[(.-)%]", "[nomod:shift,%1]")
          line = line:gsub("; %[(.-)%]", "; [nomod:shift,%1]")
        end
        lines[#lines + 1] = line
      end
    end
  end
  return table.concat(lines, "\n")
end

function W.Build(profile)
  local _, class = read(UnitClass, "player")
  local _, race = read(UnitRace, "player")
  local level = read(UnitLevel, "player") or 0
  local learned = learnedSpells()
  local rows, heals = {}, {}
  for _, spec in ipairs(catalog[class] or {}) do
    local target = spec.heal and heals or rows
    target[#target + 1] = spellRow(spec, learned)
  end
  local racial = catalog.racials[race]
  if type(racial) == "string" then
    local info = read(C_Spell and C_Spell.GetSpellInfo, racial)
    racial = type(info) == "table" and info.spellID or nil
  end
  if racial then rows[#rows + 1] = spellRow({racial, manual = true}, learned) end
  local discolored = Q.Get("willToSurviveDiscolored")
  addItems(rows, catalog.stones, "stone", level, true)
  if discolored == "before" then addItems(rows, catalog.discolored, "potion", level, true) end
  addItems(rows, catalog.potions, "potion", level, true)
  if discolored == "after" then addItems(rows, catalog.discolored, "potion", level, true) end
  addItems(rows, catalog.extras, "extra", level, false)
  for _, row in ipairs(heals) do rows[#rows + 1] = row end
  local manual = profile.mode == "manual"
  if manual then rows = ordered(rows, profile.order) end
  local shift = Q.Get("willToSurviveShift") or "off"
  for _, row in ipairs(rows) do
    local choice
    if manual and type(profile.steps) == "table" then choice = profile.steps[row.key] end
    row.enabled = row.auto
    if type(choice) == "boolean" and manual then row.enabled = choice end
    row.included = row.enabled and row.lines ~= nil and (not row.items or W.Count(row) > 0)
    row.shift = (row.kind == "stone" and (shift == "stone" or shift == "both"))
      or (row.kind == "potion" and (shift == "potion" or shift == "both"))
  end
  local macro = body(rows, shift)
  while #macro > 255 do
    local drop
    for i = #rows, 1, -1 do
      local row = rows[i]
      if row.included and (not drop or row.weight < drop.weight) then drop = row end
    end
    drop.included, drop.omitted = false, true
    macro = body(rows, shift)
  end
  return rows, macro
end
