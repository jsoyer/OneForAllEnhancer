-- Secure click areas on the PvP alert rows that target the player shown there.
local _, enhancer = ...
local FLT = enhancer.OneForAll
local PvP = enhancer.PvPFlagAlerts
if not (FLT and PvP and FLT.QoL and FLT.QoL.Get and FLT.QoL.On and UIParent
  and InCombatLockdown and RegisterStateDriver) then return end

local Q = FLT.QoL
local L = FLT.L
local buttons = {}
local pings = { warning = true, attack = true, assist = true, onmyway = true }
local events

local function refresh()
  local view = enhancer.PvPFlagAlertsView
  if view then view.RefreshClicks() end
end

local function action(unit, guid)
  if InCombatLockdown() or not PvP.CanAct(unit, guid) then return end
  local condition = "[nocombat,@" .. unit .. ",exists,harm]"
  local pick = Q.Get("pvpFlagClickTarget") and ("/target " .. condition) or nil
  local ping = Q.Get("pvpFlagPing")
  local mark = pings[ping] and ("/ping " .. condition .. " " .. ping) or nil
  if pick and mark then return pick .. "\n" .. mark end
  return pick or mark
end

local function setMacro(button, macro)
  button:SetAttribute("type1", macro and "macro" or nil)
  button:SetAttribute("macrotext1", macro)
end

local function build(index)
  local button = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate, SecureHandlerStateTemplate")
  button:SetFrameStrata("HIGH")
  button:SetFrameLevel(20)
  button:Hide()
  button:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
  button:SetAttribute("_onstate-ofapvpcombat", [[
    if newstate == "combat" then
      self:SetAttribute("type1", nil)
      self:SetAttribute("macrotext1", nil)
      self:Hide()
    end
  ]])
  RegisterStateDriver(button, "ofapvpcombat", "[combat] combat; peace")
  button:SetScript("PreClick", function(self)
    if not InCombatLockdown() then setMacro(self, action(self.unit, self.guid)) end
  end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    if Q.Get("pvpFlagClickTarget") then GameTooltip:AddLine(L["Click an enemy notice to target"]) end
    if pings[Q.Get("pvpFlagPing")] then GameTooltip:AddLine(L["Enemy notice ping"]) end
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  buttons[index] = button
  return button
end

function PvP.SetClick(index, unit, guid, x, y, width, height)
  if unit and not events then
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", refresh)
  end
  if unit then events:RegisterEvent("PLAYER_REGEN_ENABLED") end
  if InCombatLockdown() then return end
  local macro = action(unit, guid)
  local button = buttons[index]
  if not (button or macro) then return end
  button = button or build(index)
  setMacro(button, macro)
  button.unit, button.guid = unit, guid
  if macro then
    button:SetSize(width, height)
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", UIParent, "TOP", x - (width + 46) / 2, y)
    button:Show()
  else
    button:Hide()
  end
end

function PvP.ClearClicks()
  if events then events:UnregisterEvent("PLAYER_REGEN_ENABLED") end
end

Q.On("pvpFlagClickTarget", refresh)
Q.On("pvpFlagPing", refresh)
