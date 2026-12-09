local _, enhancer = ...
local FLT = enhancer.OneForAll
local Q, L = FLT and FLT.QoL, FLT and FLT.L
local map = WorldMapFrame
if not (Q and Q.Get and Q.On and L and map and map.BorderFrame and CreateFrame and hooksecurefunc
    and GameTooltip and C_SuperTrack) then return end
-- Leatrix Plus draws the same box in the same place.
local leatrix = rawget(_G, "LeaPlusDB")
if leatrix and leatrix.ShowWowheadLinks == "On" then return end

local key = "mapWowheadLinks"
local paths = {
  deDE = "/de", esMX = "/mx", esES = "/es", frFR = "/fr", itIT = "/it", ptBR = "/pt",
  ruRU = "/ru", koKR = "/ko", zhCN = "/cn", zhTW = "/tw",
}
local base = "https://wowhead.com/forever" .. (paths[GetLocale and GetLocale()] or "") .. "/quest="
local title = rawget(_G, "WorldMapFrameTitleText")

local box = CreateFrame("EditBox", nil, map.BorderFrame)
box:SetFrameLevel(501)
box:SetPoint("TOPLEFT", 100, -4)
box:SetHeight(16)
box:SetFontObject("GameFontNormal")
box:SetBlinkSpeed(0)
box:SetAutoFocus(false)
box:EnableKeyboard(false)
box:SetHitRectInsets(0, 90, 0, 0)
box:SetScript("OnKeyDown", function() end)
box:SetScript("OnMouseUp", function()
  if box:IsMouseOver() then box:HighlightText() else box:HighlightText(0, 0) end
end)
local measure = box:CreateFontString(nil, "ARTWORK", "GameFontNormal")
measure:Hide()

local function update()
  local enabled = Q.Get(key)
  if title then title:SetShown(not enabled) end
  local details = rawget(_G, "QuestMapFrame")
  local questID
  if details and details.DetailsFrame and details.DetailsFrame:IsShown() and QuestMapFrame_GetDetailQuestID then
    questID = QuestMapFrame_GetDetailQuestID()
  else
    questID = C_SuperTrack.GetSuperTrackedQuestID()
  end
  if not enabled or not questID or questID == 0 then box:Hide() return end
  box:SetText(base .. questID)
  measure:SetText(box:GetText())
  box:SetWidth(measure:GetStringWidth() + 90)
  local link = GetQuestLink and GetQuestLink(questID)
  box.tiptext = link and (link:match("%[(.-)%]") or "") .. "|n" .. L["Press CTRL/C to copy."] or ""
  box:Show()
end

box:RegisterEvent("SUPER_TRACKING_CHANGED")
box:SetScript("OnEvent", update)
box:SetScript("OnEnter", function()
  box:HighlightText()
  box:SetFocus()
  GameTooltip:SetOwner(box, "ANCHOR_BOTTOM", 0, -10)
  GameTooltip:SetText(box.tiptext, nil, nil, nil, nil, true)
  GameTooltip:Show()
end)
box:SetScript("OnLeave", function()
  box:HighlightText(0, 0)
  box:ClearFocus()
  GameTooltip:Hide()
  update()
end)
if QuestMapFrame_ShowQuestDetails then hooksecurefunc("QuestMapFrame_ShowQuestDetails", update) end
if QuestMapFrame_CloseQuestDetails then hooksecurefunc("QuestMapFrame_CloseQuestDetails", update) end
Q.On(key, update)
update()
