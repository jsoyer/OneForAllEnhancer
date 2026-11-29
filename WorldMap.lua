local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end
local UI, L, Q, LM = FLT.UI, FLT.L, FLT.QoL, FLT.MapLandmarks
local transport = { zeppelin = true, shipA = true, shipH = true, tram = true }

local function routes(entry)
  local result = {}
  for _, name in ipairs(entry.dest or {}) do
    local stop, zone = name:match("^(.-), (.+)$")
    local id = stop == "Valanaar" and 2665 or (FLT.MAP_IDS and FLT.MAP_IDS[zone or name])
    if id then
      result[#result + 1] = { key = id, label = FLT.PlaceText and FLT.PlaceText(name) or name }
    end
  end
  return result
end

local function canSwitchMap()
  if FLT.PadCursor and FLT.PadCursor() then
    if FLT.Msg then FLT.Msg(L["With controller map not switched from OneForAll (it would block controller) - pick zone on the map yourself."]) end
    return false
  end
  return WorldMapFrame and WorldMapFrame.SetMapID
end

local function openDestination(entry, route)
  if not canSwitchMap() then return end
  if route.key == WorldMapFrame:GetMapID() and FLT.ShowOnMap then
    for _, dock in ipairs((FLT.MAP_LANDMARKS or {}).ship or {}) do
      if dock[1] == route.key and (dock[2] ~= entry.x or dock[3] ~= entry.y) then
        FLT:ShowOnMap({mapID = route.key, x = dock[2], y = dock[3], label = route.label})
        return
      end
    end
  end
  WorldMapFrame:SetMapID(route.key)
end

local function status(entry)
  local learned = FLT.FlightMasterStatus(entry.mapID, entry.x, entry.y)
  if learned == true then return Q.Get("lmFlightKnownColor"), L["Collected: Yes"] end
  if learned == false then return Q.Get("lmFlightLockedColor"), L["Collected: No"] end
  return Q.Get("lmFlightUnknownColor"), L["Collected: Unknown"]
end

local function pinTooltip(pin)
  local entry = pin.entry
  if not entry then return end
  if entry.kind == "flight" and Q.Get("lmFlightStatus") then
    local color, label = status(entry)
    if not Q.Get("lmFlightTooltipColor") then color = { 1, 1, 1 } end
    GameTooltip:AddLine(label, unpack(color))
  elseif transport[entry.kind] then
    local options = routes(entry)
    if #options == 0 then return end
    GameTooltip:AddLine(L[#options == 1 and "Click a pin to open its destination map." or "Click: choose a destination"], 0.4, 0.8, 1)
  else
    return
  end
  GameTooltip:Show()
end

local function pinClick(pin)
  local entry = pin.entry
  if not (entry and transport[entry.kind]) then return end
  local options = routes(entry)
  if #options == 1 then
    openDestination(entry, options[1])
  elseif #options > 1 and canSwitchMap() then
    UI.OpenDropDown(pin, options, nil, function(id)
      for _, route in ipairs(options) do
        if route.key == id then openDestination(entry, route); return end
      end
    end, 230)
  end
end

if LM and LM._pool then
  local decorated = {}
  hooksecurefunc(LM, "Refresh", function()
    if not (WorldMapFrame and WorldMapFrame:IsShown() and Q.Get("mapLandmarks")) then return end
    for _, pin in ipairs(LM._pool) do
      local entry = pin.entry
      if entry and pin.tex and pin:IsShown() and (decorated[pin] or transport[entry.kind] or entry.kind == "flight") then
        if not decorated[pin] then
          decorated[pin] = true
          pin:HookScript("OnEnter", pinTooltip)
          pin:HookScript("OnClick", pinClick)
        end
        local color = entry.kind == "flight" and Q.Get("lmFlightStatus") and status(entry)
        if color then pin.tex:SetVertexColor(unpack(color)) else pin.tex:SetVertexColor(1, 1, 1) end
      end
    end
  end)
  for _, key in ipairs({"lmFlightStatus", "lmFlightKnownColor", "lmFlightLockedColor", "lmFlightUnknownColor"}) do
    Q.On(key, LM.Refresh)
  end
end

local tinted = {}
local function tintFog(pin)
  for texture in pairs(tinted) do texture:SetVertexColor(1, 1, 1) end
  wipe(tinted)
  if not (Q.Get("mapFog") and Q.Get("mapFogTint")) then return end
  local mapID = WorldMapFrame:GetMapID()
  local artID = mapID and C_Map and C_Map.GetMapArtID and C_Map.GetMapArtID(mapID)
  local overlays = artID and (FLT.MAP_OVERLAYS or {})[artID]
  if not overlays then return end
  local explored, unexploredFiles = {}, {}
  local info = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures
  for _, entry in ipairs(info and info(mapID) or {}) do
    explored[entry.offsetX .. "," .. entry.offsetY] = true
  end
  for x, y, files in overlays:gmatch("%d+,%d+,(%-?%d+),(%-?%d+),([%d:]+)") do
    if not explored[x .. "," .. y] then
      for id in files:gmatch("%d+") do unexploredFiles[tonumber(id)] = true end
    end
  end
  for _, region in ipairs({pin:GetRegions()}) do
    if region.GetTexture and region:IsShown() and unexploredFiles[region:GetTexture()] then
      region:SetVertexColor(0.6, 0.6, 1)
      tinted[region] = true
    end
  end
end

local fogPin
hooksecurefunc(FLT, "RefreshMapFog", function()
  if not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
  if not fogPin then
    for provider in pairs(WorldMapFrame.dataProviders or {}) do
      local pin = type(provider) == "table" and provider.pin
      if type(pin) == "table" and pin.RefreshOverlays and pin.CreateTexture then
        fogPin = pin
        hooksecurefunc(pin, "RefreshOverlays", tintFog)
        break
      end
    end
  end
  if fogPin then tintFog(fogPin) end
end)
Q.On("mapFogTint", FLT.RefreshMapFog)
Q.On("mapFogAlpha", FLT.RefreshMapFog)
Q.On("mapFog", FLT.RefreshMapFog)

local function addFogOption()
  local menu = OneForAllWorldMapMenu
  if not (menu and menu:IsShown()) then return end
  if not menu.enhancerTint then
    local row = CreateFrame("CheckButton", nil, menu, "UICheckButtonTemplate")
    row:SetSize(24, 24)
    row:SetPoint("TOPLEFT", menu.fog, "BOTTOMLEFT", -3, -4)
    local belowFog
    for _, existing in ipairs(menu.rows) do
      if belowFog then
        local _, _, _, _, y = existing:GetPoint()
        existing:ClearAllPoints()
        existing:SetPoint("TOPLEFT", 4, y - 26)
        existing:SetPoint("TOPRIGHT", -4, y - 26)
      elseif existing.r.key == "mapFog" then
        belowFog = true
      end
    end
    local text = FLT.NewFS(row, nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("LEFT", row, "RIGHT", 4, 0)
    text:SetText(L["Tint unexplored areas"])
    row:SetHitRectInsets(0, -text:GetStringWidth() - 4, 0, 0)
    row:SetScript("OnClick", function(self) Q.Set("mapFogTint", self:GetChecked()) end)
    menu.enhancerTint = row
    menu:SetSize(math.max(menu:GetWidth(), text:GetStringWidth() + 48), menu:GetHeight() + 26)
  end
  menu.enhancerTint:SetChecked(Q.Get("mapFogTint"))
end

local mapButton
local function hookMapButton()
  local button = OneForAllWorldMapButton
  if button and not mapButton then
    mapButton = button
    button:HookScript("OnClick", addFogOption)
  end
end
hooksecurefunc(FLT, "RefreshMapButton", hookMapButton)

local function setMapFade(enabled)
  if C_CVar.GetCVarBool("mapFade") ~= enabled then
    C_CVar.SetCVar("mapFade", enabled and "1" or "0")
  end
end
Q.On("mapFadeWhileMoving", setMapFade)

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function()
  login:UnregisterAllEvents()
  if WorldMapFrame then WorldMapFrame:HookScript("OnShow", hookMapButton) end
  hookMapButton()
  -- Leatrix also sets mapFade during PLAYER_LOGIN.
  C_Timer.After(0, function() setMapFade(Q.Get("mapFadeWhileMoving")) end)
end)
