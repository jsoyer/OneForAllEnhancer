-- Mob glow: decides which nameplates glow (quest enemies, lootable corpses); MobGlowView.lua draws it.
local _, enhancer = ...
local FLT = enhancer.OneForAll
local Q = FLT and FLT.QoL
local show = enhancer.SetMobGlow
enhancer.SetMobGlow = nil
if not (Q and Q.Get and Q.On and show and C_NamePlate and C_NamePlate.GetNamePlates
    and C_NamePlate.GetNamePlateForUnit and UnitGUID and UnitIsDead and UnitCanAttack
    and CreateFrame and InCombatLockdown and C_Timer and C_Timer.After) then return end

local soft = "softinteract"
local function read(fn, ...)
  if not fn then return end
  local ok, value = pcall(fn, ...)
  if ok and not (issecretvalue and issecretvalue(value)) then return value end
end

-- A grouped tooltip can also contain another player's unfinished objectives.
local function questTarget(unit, guid)
  local types = Enum and Enum.TooltipDataLineType
  local data = read(C_TooltipInfo and C_TooltipInfo.GetUnit, unit)
  local own, seen = true, false
  if types and types.QuestObjective and data and data.lines then
    for _, line in ipairs(data.lines) do
      if TooltipUtil and TooltipUtil.SurfaceArgs and not line.leftText then pcall(TooltipUtil.SurfaceArgs, line) end
      local text = line.leftText
      if issecretvalue and issecretvalue(text) then text = nil end
      if types.QuestTitle and line.type == types.QuestTitle then own = true
      elseif types.QuestPlayer and line.type == types.QuestPlayer then own = text and text == read(UnitName, "player")
      elseif line.type == types.QuestObjective then
        if not own then seen = true
        elseif type(text) == "string" then
          local have, need = text:match("(%d+)%s*/%s*(%d+)")
          if have then
            if tonumber(have) < tonumber(need) then return true end
            seen = true
          end
        end
      end
    end
  end

  local log = C_QuestLog
  local id = guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)")
  local drops = id and FLT.QUEST_DROPS and FLT.QUEST_DROPS[tonumber(id)]
  if drops and log then
    for qid, item in drops:gmatch("(%d+):(%d+)") do
      qid = tonumber(qid)
      if (read(log.GetLogIndexForQuestID or GetQuestLogIndexByID, qid) or 0) > 0 then
        local name = read(C_Item and C_Item.GetItemNameByID, tonumber(item))
        for _, obj in ipairs(read(log.GetQuestObjectives, qid) or {}) do
          if obj.type == "item" and not obj.finished and (obj.itemID == tonumber(item)
              or (name and obj.text and obj.text:find(name, 1, true))) then return true end
        end
      end
    end
  end
  return not seen and read(log and log.UnitIsRelatedToActiveQuest, unit)
end

local probe, lootCursor
local function lootable(unit, guid)
  if not CanLootUnit then
    if not (SetUnitCursorTexture and UIParent) then return false end
    if not probe then
      probe = UIParent:CreateTexture(nil, "BACKGROUND")
      probe:Hide()
      lootCursor = read(GetFileIDFromPath, "Interface\\Cursor\\Loot")
    end
    probe:SetTexture(nil)
    if not pcall(SetUnitCursorTexture, probe, unit, nil, true) then return false end
    local icon = read(probe.GetTexture, probe)
    return icon and (icon == lootCursor or (type(icon) == "string" and icon:lower():match("\\loot$")))
  end
  local ok, loot, allowed = pcall(CanLootUnit, guid)
  if not ok or (issecretvalue and (issecretvalue(loot) or issecretvalue(allowed))) then return false end
  return loot and allowed ~= false
end

local function match(unit)
  local guid = read(UnitGUID, unit)
  if unit == soft and (read(UnitIsGameObject, unit) or (guid and guid:match("^GameObject%-"))) then
    if Q.Get("questObjectGlow") and questTarget(unit, guid or soft) then return guid or soft end
  elseif type(guid) == "string" and guid:match("^Creature%-") and not read(UnitPlayerControlled, unit) then
    local dead = read(UnitIsDead, unit)
    if dead then
      if Q.Get("corpseGlow") and (unit == soft or Q.Get("corpseGlowAll")) and lootable(unit, guid) then return guid end
    elseif unit ~= soft and dead == false and Q.Get("enemyGlow") and read(UnitCanAttack, "player", unit)
        and (not Q.Get("enemyGlowQuestOnly") or questTarget(unit, guid)) then
      return guid
    end
  end
end

-- Only own the interaction settings while OneForAll's node glow is off.
local cv = C_CVar or {}
local original, written = {}, {}
local gate = "SoftTargetNameplateInteract"
local function set(key, value)
  local current = read(cv.GetCVar or GetCVar, key)
  if current and current ~= value and not InCombatLockdown() then
    original[key] = original[key] or current
    if pcall(cv.SetCVar or SetCVar, key, value) then written[key] = value end
  end
end
local function restore(only)
  if InCombatLockdown() then return end
  for key, value in pairs(original) do
    if not only or only == key then
      if read(cv.GetCVar or GetCVar, key) == written[key] then pcall(cv.SetCVar or SetCVar, key, value) end
      original[key], written[key] = nil, nil
    end
  end
end

local active, interacting, borrowedGate = {}, false, false
local function refresh()
  local nextActive = {}
  local guid = interacting and match(soft)
  local nodes = Q.Get("nodeGlow")
  if interacting and guid then
    if nodes then
      if read(cv.GetCVar or GetCVar, gate) == "0" and not InCombatLockdown() then
        borrowedGate = pcall(cv.SetCVar or SetCVar, gate, "1")
      end
    else
      set(gate, "1")
    end
    local plate = read(C_NamePlate.GetNamePlateForUnit, soft)
    if plate then nextActive[plate] = guid end
  elseif borrowedGate and nodes and not InCombatLockdown() then
    -- NodeGlow caches its gate. Re-evaluate the current object before handing the plate back.
    borrowedGate = false
    if read(UnitIsGameObject, soft) and FLT.NodeGlow and FLT.NodeGlow.Apply then
      FLT.NodeGlow.Apply()
    else
      pcall(cv.SetCVar or SetCVar, gate, "0")
    end
  elseif interacting and not nodes then
    set(gate, "0")
  end
  if Q.Get("enemyGlow") or (Q.Get("corpseGlow") and Q.Get("corpseGlowAll")) then
    for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
      local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
      if unit and unit ~= soft and not nextActive[plate] then nextActive[plate] = match(unit) end
    end
  end
  for plate in pairs(active) do if not nextActive[plate] then show(plate, nil) end end
  for plate, id in pairs(nextActive) do if active[plate] ~= id then show(plate, id) end end
  active = nextActive
end

local frame = CreateFrame("Frame")
local events = { "PLAYER_ENTERING_WORLD", "PLAYER_SOFT_INTERACT_CHANGED", "NAME_PLATE_UNIT_ADDED",
  "NAME_PLATE_UNIT_REMOVED", "LOOT_CLOSED", "LOOT_SLOT_CLEARED", "UNIT_FLAGS", "UNIT_HEALTH",
  "UNIT_FACTION", "QUEST_LOG_UPDATE", "GET_ITEM_INFO_RECEIVED", "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT" }
local enabled, queued
local function schedule()
  if queued or not enabled then return end
  queued = true
  C_Timer.After(0.05, function()
    queued = false
    if enabled then refresh() end
  end)
end
local function apply()
  local wasEnabled = enabled
  enabled = Q.Get("corpseGlow") or Q.Get("enemyGlow") or Q.Get("questObjectGlow")
  if not enabled and not wasEnabled then return end
  if enabled ~= wasEnabled then
    for _, event in ipairs(events) do
      if enabled then frame:RegisterEvent(event) else frame:UnregisterEvent(event) end
    end
  end
  local pads = enabled and read(C_GamePad and C_GamePad.GetAllDeviceIDs)
  interacting = (Q.Get("corpseGlow") or Q.Get("questObjectGlow"))
      and not (read(cv.GetCVar or GetCVar, "GamePadEnable") == "1" and pads and #pads > 0)
  if not Q.Get("nodeGlow") then
    if not interacting then restore() end
    borrowedGate = false
    if interacting then
      set("SoftTargetInteract", "3")
      set("SoftTargetInteractRange", "15")
      set("SoftTargetInteractArc", "2")
      set("SoftTargetInteractOnlyInRange", "0")
      if Q.Get("questObjectGlow") then set("SoftTargetIconGameObject", "1")
      else restore("SoftTargetIconGameObject") end
    end
  end
  refresh()
end
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, unit)
  if event == "PLAYER_LOGIN" then
    frame:UnregisterEvent(event)
    for _, key in ipairs({ "corpseGlow", "corpseGlowAll", "enemyGlow", "enemyGlowQuestOnly", "questObjectGlow" }) do
      Q.On(key, apply)
    end
    -- OnOptionChanged runs before NodeGlow snapshots or restores the player's CVars.
    if FLT.API and FLT.API.OnOptionChanged then
      FLT.API.OnOptionChanged("nodeGlow", function(on)
        if not enabled then return end
        if on then restore() end
        if not InCombatLockdown() then C_Timer.After(0, apply) end
      end)
    end
    apply()
  elseif event == "PLAYER_LOGOUT" then restore()
  elseif event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ENTERING_WORLD" then apply()
  elseif event == "NAME_PLATE_UNIT_REMOVED" then
    local plate = read(C_NamePlate.GetNamePlateForUnit, unit)
    if plate and active[plate] then show(plate, nil); active[plate] = nil end
    schedule()
  elseif event == "UNIT_HEALTH" then
    if unit and unit:match("^nameplate") and read(UnitIsDead, unit) then schedule() end
  elseif event == "QUEST_LOG_UPDATE" or event == "GET_ITEM_INFO_RECEIVED" then
    if Q.Get("questObjectGlow") or (Q.Get("enemyGlow") and Q.Get("enemyGlowQuestOnly")) then schedule() end
  else schedule() end
end)
