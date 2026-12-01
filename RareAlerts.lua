local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end

local Q, L = FLT.QoL, FLT.L
local isSecret = FLT.IsSecret
local rareIDs = enhancer.RareNpcIDs
local key = "nearbyRareAlerts"
local events = CreateFrame("Frame")
local seen, popup, nameText, hideTimer = {}

local function hidePopup()
  if hideTimer then hideTimer:Cancel(); hideTimer = nil end
  if popup then popup:Hide() end
end

local function showRare(guid, name)
  if seen[guid] or type(name) ~= "string" or isSecret(name) or name == "" or name == UNKNOWNOBJECT then return end
  seen[guid] = true
  if not popup then
    popup = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    popup:SetSize(300, 58)
    popup:SetPoint("TOP", 0, -160)
    popup:SetFrameStrata("HIGH")
    popup:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    popup:SetBackdropColor(0.06, 0.06, 0.08, 0.96)
    popup:SetBackdropBorderColor(0.85, 0.64, 0.24, 1)
    local title = FLT.NewFS(popup, nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -9)
    title:SetText(L["Rare creature nearby"])
    nameText = FLT.NewFS(popup, nil, "OVERLAY", "GameFontHighlight")
    nameText:SetPoint("TOPLEFT", 12, -24)
    nameText:SetPoint("BOTTOMRIGHT", -12, 6)
  end
  if hideTimer then hideTimer:Cancel() end
  nameText:SetText(name)
  popup:Show()
  hideTimer = C_Timer.NewTimer(8, function()
    hideTimer = nil
    popup:Hide()
  end)
end

local function creatureID(guid)
  if type(guid) ~= "string" or isSecret(guid) then return end
  local kind, id = guid:match("^([^-]+)%-[^-]+%-[^-]+%-[^-]+%-[^-]+%-(%d+)%-")
  if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

local function checkUnit(unit)
  if type(unit) ~= "string" or isSecret(unit) then return end
  local guid = UnitGUID(unit)
  local id = creatureID(guid)
  if not id or seen[guid] then return end
  local dead = UnitIsDeadOrGhost(unit)
  if isSecret(dead) or dead then return end
  if not rareIDs[id] then
    local classification = UnitClassification(unit)
    if isSecret(classification) or (classification ~= "rare" and classification ~= "rareelite") then return end
  end
  showRare(guid, UnitName(unit))
end

local vignetteAPI = C_VignetteInfo
local rareAtlases = { VignetteKill = true, VignetteKillElite = true }
local function checkVignette(guid)
  if type(guid) ~= "string" or isSecret(guid) then return end
  local info = vignetteAPI.GetVignetteInfo(guid)
  if not info or isSecret(info.onMinimap, info.atlasName, info.objectGUID) or not info.onMinimap then return end
  if not rareAtlases[info.atlasName] then return end
  local objectGUID = info.objectGUID
  if objectGUID and objectGUID ~= "" then
    if not creatureID(objectGUID) then return end
    guid = objectGUID
  end
  showRare(guid, info.name)
end

local function scanVisible()
  if vignetteAPI and vignetteAPI.GetVignettes and vignetteAPI.GetVignetteInfo then
    for _, guid in ipairs(vignetteAPI.GetVignettes() or {}) do checkVignette(guid) end
  end
  if C_NamePlate and C_NamePlate.GetNamePlates then
    for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
      if not plate:IsForbidden() then
        local unit = plate.namePlateUnitToken
        if not isSecret(unit) and not unit and plate.UnitFrame then unit = plate.UnitFrame.unit end
        checkUnit(unit)
      end
    end
  end
end

local scanEvents = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "NAME_PLATE_UNIT_ADDED", "UPDATE_MOUSEOVER_UNIT" }
if vignetteAPI and vignetteAPI.GetVignetteInfo then scanEvents[#scanEvents + 1] = "VIGNETTE_MINIMAP_UPDATED" end

local function apply(scan)
  local enabled = Q.Get(key)
  for _, event in ipairs(scanEvents) do
    if enabled then events:RegisterEvent(event) else events:UnregisterEvent(event) end
  end
  if enabled then
    if scan then scanVisible() end
  else
    wipe(seen)
    hidePopup()
  end
end

events:SetScript("OnEvent", function(self, event, unitOrGUID, onMinimap)
  if event == "PLAYER_LOGIN" then
    self:UnregisterEvent(event)
    apply()
  elseif Q.Get(key) then
    if event == "NAME_PLATE_UNIT_ADDED" then
      checkUnit(unitOrGUID)
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
      checkUnit("mouseover")
    elseif event == "VIGNETTE_MINIMAP_UPDATED" then
      if not isSecret(onMinimap) and onMinimap then checkVignette(unitOrGUID) end
    else
      wipe(seen)
      hidePopup()
      scanVisible()
    end
  end
end)
Q.On(key, function() apply(true) end)
events:RegisterEvent("PLAYER_LOGIN")
