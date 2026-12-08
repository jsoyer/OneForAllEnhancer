local _, enhancer = ...
local FLT = enhancer.OneForAll
local steps = enhancer.SurvivalSteps
if not (FLT and FLT.QoL and FLT.L and steps and GetNumMacros
    and MAX_ACCOUNT_MACROS and GetMacroInfo and EditMacro and CreateMacro
    and PickupMacro and GetCursorInfo and InCombatLockdown) then return end

local name, spellID = "Will to Survive", 59752
local L = FLT.L
local lines = { "#showtooltip" }
for _, stone in ipairs(steps.stones) do lines[#lines + 1] = "/use item:" .. stone[1] end
for _, potion in ipairs(steps.potions) do lines[#lines + 1] = "/use item:" .. potion[1] end
local body = table.concat(lines, "\n")

local function isLegacy(bodyText)
  local getSpellName = (C_Spell and C_Spell.GetSpellName) or GetSpellInfo
  local spell = getSpellName and getSpellName(spellID)
  return bodyText == "#showtooltip\n/cast " .. name
    or (spell and bodyText == "#showtooltip\n/cast " .. spell)
end

local function findMacro(first, count)
  for index = first, first + count - 1 do
    local macroName, _, body = GetMacroInfo(index)
    if macroName == name then return index, body end
  end
end

function enhancer.WillToSurvive(pickup)
  if not FLT.QoL.Get("willToSurviveMacro") then
    print(L["Enable the Will to Survive macro in Enhancer settings."])
    return
  end
  if InCombatLockdown() then
    print(L["Macros cannot be changed in combat."])
    return
  end
  if pickup and GetCursorInfo() then
    print(L["Clear your cursor before picking up the macro."])
    return
  end
  local account, character = GetNumMacros()
  local index, oldBody = findMacro(MAX_ACCOUNT_MACROS + 1, character)
  if not index then index, oldBody = findMacro(1, account) end
  if index and not isLegacy(oldBody) then
    if pickup then PickupMacro(index) end
    return index
  end

  local ok, saved
  if index then
    ok, saved = pcall(EditMacro, index, nil, nil, body)
  else
    ok, saved = pcall(CreateMacro, name, 134400, body, true)
  end
  if not ok or not saved or saved == 0 then
    print(L["Could not save the Will to Survive macro. Check your character macro slots."])
    return
  end
  if pickup then PickupMacro(saved) end
  print(L["Will to Survive macro saved."])
  return saved
end
