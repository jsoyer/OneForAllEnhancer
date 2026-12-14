-- World map tweaks: flight master status in pin tooltips, map fade while moving and the fog tint setting.
local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end
local L, Q, LM = FLT.L, FLT.QoL, FLT.MapLandmarks
-- OneForAll 6.9+ (QoLExtras.TaxiKnown) only knows a continent once its flight map was opened: it fills our gaps
local taxiKnown = FLT.QoLExtras and FLT.QoLExtras.TaxiKnown
local function status(entry)
  local learned = FLT.FlightMasterStatus and FLT.FlightMasterStatus(entry.mapID, entry.x, entry.y)
  if learned == nil and taxiKnown then learned = taxiKnown(entry.mapID, entry.name) end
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
    -- OneForAll 6.9+ adds "Learned" / "Not learned yet" in the same OnEnter: take its line instead of adding a second
    for i = 1, GameTooltip:NumLines() do
      local line = _G["GameTooltipTextLeft" .. i]
      local text = line and line:GetText()
      if text == L["Learned"] or text == L["Not learned yet"] then
        line:SetText(label); line:SetTextColor(unpack(color))
        GameTooltip:Show()
        return
      end
    end
    GameTooltip:AddLine(label, unpack(color))
  else
    return
  end
  GameTooltip:Show()
end

if LM and LM._pool then
  local decorated = {}
  hooksecurefunc(LM, "Refresh", function()
    if not (WorldMapFrame and WorldMapFrame:IsShown() and Q.Get("mapLandmarks")) then return end
    for _, pin in ipairs(LM._pool) do
      local entry = pin.entry
      if entry and pin.tex and pin:IsShown() and (decorated[pin] or entry.kind == "flight") then
        if not decorated[pin] then
          decorated[pin] = true
          pin:HookScript("OnEnter", pinTooltip)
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

local function setMapFade(enabled)
  if C_CVar.GetCVarBool("mapFade") ~= enabled then
    C_CVar.SetCVar("mapFade", enabled and "1" or "0")
  end
end
local nativeFade = FLT.QoLExtras and FLT.QoLExtras.FadeSetup
if not nativeFade then Q.On("mapFadeWhileMoving", setMapFade) end

local function preventDoubleFade()
  if Q.Get("mapFade") then setMapFade(false) end
end

if nativeFade then
  -- OneForAll has one listener per setting. Observe changes without replacing its listener.
  hooksecurefunc(Q, "Set", function(key)
    if key == "mapFade" then preventDoubleFade() end
  end)
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
if nativeFade then login:RegisterEvent("CVAR_UPDATE") end
login:SetScript("OnEvent", function(_, event, name)
  if event == "CVAR_UPDATE" then
    if type(name) == "string" and name:lower() == "mapfade" then preventDoubleFade() end
    return
  end
  login:UnregisterEvent("PLAYER_LOGIN")
  local tint = Q.Get("mapFogTint")
  if Q.FOG_TINTS and type(tint) == "boolean" then
    Q.Set("mapFogTint", tint and "blue" or "off")
  end
  -- Leatrix also sets mapFade during PLAYER_LOGIN.
  C_Timer.After(0, function()
    if not nativeFade then
      setMapFade(Q.Get("mapFadeWhileMoving"))
      return
    end
    local settings = OneForAllDB and OneForAllDB.qol
    if settings and not settings.enhancerMapFadeMigrated then
      if settings.mapFade == nil then
        local enabled = settings.mapFadeWhileMoving
        if enabled == nil then enabled = C_CVar.GetCVarBool("mapFade") end
        Q.Set("mapFade", enabled)
      end
      settings.enhancerMapFadeMigrated = true
      setMapFade(false)
    end
    preventDoubleFade()
  end)
end)
