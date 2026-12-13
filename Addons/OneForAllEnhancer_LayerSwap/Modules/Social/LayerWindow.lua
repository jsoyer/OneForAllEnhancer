-- The layer swap window opened by /layer.
local _, enhancer = ...
local FLT, S = enhancer.OneForAll, enhancer.LayerSwap
if not (FLT and S) then return end
local L, Q = FLT.L, FLT.QoL

local UI = FLT.UI
if not (S.BuildList and UI and UI.FramedPanel and UI.CloseButton and FLT.NewFS) then return end
local frame, current, area, selectLayer, swap, guild, host, status, list
local WIDTH, INNER = 260, 228

local function position()
  local pos = Q.Get("layerPosition") or { 0, 0 }
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", UIParent, "CENTER", pos[1], pos[2])
end

-- The status line wraps, so the window grows with long or translated messages.
local function layout()
  local top = list:IsShown() and 339 or 214
  status:SetPoint("TOPLEFT", 16, -top)
  local h = status.GetStringHeight and status:GetStringHeight() or 14
  frame:SetHeight(top + math.max(14, h or 14) + 14)
end

function S.Refresh()
  if not frame or not frame:IsShown() then return end
  local enabled, busy = S.Enabled(), S.run ~= nil
  if not enabled or busy then list:Hide() end
  current:SetText(S.Label())
  area:SetText(S.zoneName or "—")
  selectLayer:SetLabel((S.target and S.target.label or L["Any other layer"]) .. "  |TInterface\\Buttons\\Arrow-Down-Up:14|t")
  selectLayer:SetEnabled(enabled and not busy)
  if list:IsShown() then list:Update() end
  swap:SetLabel(busy and L["Cancel search"] or L["Swap layer"])
  guild:SetLabel(L["Ask guild"])
  host:SetLabel(Q.Get("layerHost") and "|cff78ed99" .. L["Hosting on"] .. "|r" or L["Hosting off"])
  for _, b in ipairs({ swap, guild, host }) do
    b:SetShown(not list:IsShown())
    b:SetEnabled(enabled and (not busy or b == swap))
  end
  status:SetText(S.message or (enabled and L["Ready"] or L["Layer Swap is disabled."]))
  layout()
end

local function build()
  frame = CreateFrame("Frame", "OFAEnhancerLayerSwap", UIParent)
  frame:Hide()
  frame:SetSize(WIDTH, 242)
  frame:SetFrameStrata("FULLSCREEN_DIALOG")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) if not Q.Get("layerLocked") then self:StartMoving() end end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    local cx, cy = UIParent:GetCenter()
    Q.Set("layerPosition", { x - cx, y - cy })
  end)
  position()
  if enhancer.WindowBackground then enhancer.WindowBackground(frame, "layerBgAlpha") else UI.FramedPanel(frame) end
  UI.CloseButton(frame, function() frame:Hide() end):SetPoint("TOPRIGHT", -8, -8)
  local function label(y, font)
    local fs = FLT.NewFS(frame, nil, "OVERLAY", font or "GameFontNormal")
    fs:SetPoint("TOPLEFT", 16, -y)
    fs:SetWidth(INNER)
    fs:SetJustifyH("LEFT")
    return fs
  end
  label(12):SetText(L["Layer Swap"])
  label(40, "GameFontDisableSmall"):SetText(L["Your layer"])
  current, area = label(54, "GameFontNormalLarge"), label(78, "GameFontHighlightSmall")
  label(100, "GameFontDisableSmall"):SetText(L["Target layer"])
  status = label(214, "GameFontHighlightSmall")
  status:SetJustifyH("CENTER")
  local function button(x, y, width, click)
    local b = UI.GoldButton(frame, "", width, 25)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetScript("OnClick", click)
    return b
  end
  local settings = UI.GoldButton(frame, "|TInterface\\Buttons\\UI-OptionsButton:14|t", 26, 22)
  settings:SetPoint("TOPRIGHT", -40, -8)
  settings:SetScript("OnClick", function()
    FLT:OpenPanel("qol")
    if UI.QoLSelect then UI.QoLSelect("layers") end
  end)
  list = S.BuildList(frame)
  selectLayer = button(16, 114, INNER, function() list:SetShown(not list:IsShown()) S.Refresh() end)
  swap = button(16, 148, 112, function()
    if S.run then S.Stop() else S.Search(false) end
  end)
  host = button(132, 148, 112, function() Q.Set("layerHost", not Q.Get("layerHost")) end)
  guild = button(16, 180, INNER, function() S.Search(true) end)
  list:SetScript("OnHide", layout)
  list:HookScript("OnShow", layout)
  frame:SetScript("OnHide", function() list:Hide() end)
  frame:SetScript("OnShow", S.Refresh)
  Q.On("layerPosition", position)
end

function S.Toggle()
  if not frame then build() end
  if frame:IsShown() then frame:Hide() return end
  if S.Enabled() then S.UpdateZone() S.Scan() end
  frame:Show()
  frame:Raise()
end

SLASH_ONEFORALL_ENHANCER_LAYER1 = "/layer"
SLASH_ONEFORALL_ENHANCER_LAYER2 = "/ofalayer"
SlashCmdList.ONEFORALL_ENHANCER_LAYER = S.Toggle
