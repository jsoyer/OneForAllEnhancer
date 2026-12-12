local _, enhancer = ...
local FLT = enhancer.OneForAll
local V, LT = enhancer.RollTrackerUI, enhancer.RollTrackerLoot
if not (V and LT) then return end
enhancer.RollTrackerUI = nil
local L, Q = FLT.L, FLT.QoL
local function N(s) return s end

-- Roll Tracker window, tabs 2 to 4: Loot, Loot Rolls (Need / Greed of every group) and CSV.
local ROW_H = 24

local function itemLinkTooltip(owner, link)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetHyperlink(link)
  GameTooltip:Show()
end
local function footer(pane, label, click)
  local status = FLT.NewFS(pane, nil, "OVERLAY", "GameFontNormalSmall")
  status:SetPoint("BOTTOMLEFT", 2, 2)
  status:SetPoint("BOTTOMRIGHT", -2, 2)
  status:SetJustifyH("LEFT")
  local button = V.Button(pane, label, click)
  button:SetPoint("BOTTOMLEFT", 0, 16)
  button:SetPoint("BOTTOMRIGHT", 0, 16)
  return status, button
end

-- Loot ----------------------------------------------------------------------------------------------------------------------
local loot = {}
local function lootLine(entry)
  local color = Q.Get("rollClassColors") and V.ClassColor(entry.class) or ""
  local name = "|Hplayer:" .. entry.name .. "|h" .. (Q.Get("rollClassIcons") and V.ClassIcon(entry.class) or "") .. color .. entry.name
    .. (color ~= "" and "|r" or "") .. "|h"
  local icon = Q.Get("rollLootIcons") and entry.icon and "|T" .. entry.icon .. ":0:0:0:0:64:64:4:60:4:60|t" or ""
  local item = icon .. entry.link .. (entry.count and entry.count > 1 and "x" .. entry.count or "")
  if Q.Get("rollLootShort") then return name .. " " .. item end
  return L["%s: %s receives loot: %s"]:format(date("%y-%m-%d %H:%M", entry.time), name, item)
end
local function refreshLoot()
  local messages = loot.messages
  messages:SetFontObject(Q.Get("rollLootSmallFont") and GameFontNormalSmall or GameFontNormal)
  messages:SetMaxLines(math.max(10, Q.Get("rollLootMax") or 1000))
  messages:Clear()
  for _, entry in ipairs(LT.List()) do messages:AddMessage(lootLine(entry), 0.8, 0.8, 0.8) end
  loot.status:SetText(L["%d stored loot(s)."]:format(#LT.List()))
  loot.clear:SetLabel(LT.CanUndo() and L["Undo"] or L["Clear"])
end
local function buildLoot(pane)
  loot.status, loot.clear = footer(pane, L["Clear"], function() if LT.CanUndo() then LT.Undo() else LT.Clear() end end)
  local messages = CreateFrame("ScrollingMessageFrame", nil, pane)
  messages:SetPoint("TOPLEFT", 0, 0)
  messages:SetPoint("BOTTOMRIGHT", loot.clear, "TOPRIGHT", 0, 4)
  messages:SetFading(false)
  messages:SetJustifyH("LEFT")
  messages:SetHyperlinksEnabled(true)
  messages:EnableMouseWheel(true)
  messages:SetScript("OnMouseWheel", function(self, delta) if delta > 0 then self:ScrollUp() else self:ScrollDown() end end)
  messages:SetScript("OnHyperlinkEnter", function(self, link)
    local name = link:match("^player:(.+)")
    if name then V.PlayerTooltip(self, name) else itemLinkTooltip(self, link) end
  end)
  messages:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
  messages:SetScript("OnHyperlinkClick", function(_, link, text, button)
    local name = link:match("^player:(.+)")
    if name then V.EditNote(name) else SetItemRef(link, text, button) end
  end)
  loot.messages = messages
end

-- Loot Rolls ----------------------------------------------------------------------------------------------------------------
local rollsTab = { rows = {} }
local function rollRow(index)
  local row = rollsTab.rows[index]
  if row then return row end
  row = CreateFrame("Button", nil, rollsTab.child)
  row:SetHeight(ROW_H)
  row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_H)
  row:SetPoint("TOPRIGHT", 0, -(index - 1) * ROW_H)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(20, 20)
  row.icon:SetPoint("LEFT", 2, 0)
  row.winner = FLT.NewFS(row, nil, "OVERLAY", "GameFontHighlightSmall")
  row.winner:SetPoint("RIGHT", -2, 0)
  row.item = FLT.NewFS(row, nil, "OVERLAY", "GameFontHighlightSmall")
  row.item:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
  row.item:SetPoint("RIGHT", row.winner, "LEFT", -4, 0)
  row.item:SetJustifyH("LEFT")
  local highlight = row:CreateTexture(nil, "HIGHLIGHT")
  highlight:SetAllPoints()
  highlight:SetColorTexture(1, 1, 1, 0.08)
  row:SetScript("OnEnter", function(self)
    local entry, LR = self.entry, FLT.LootRolls
    if not entry then return end
    if entry.link then itemLinkTooltip(self, entry.link) else GameTooltip:SetOwner(self, "ANCHOR_RIGHT") end
    GameTooltip:AddLine(" ")
    for _, player in ipairs(entry.p or {}) do
      local choice = player.k and LR.ChoiceText(player.k) or "…"
      GameTooltip:AddDoubleLine((V.ClassColor(player.c) or "") .. player.n, choice .. (player.r and " " .. player.r or ""), 1, 1, 1, 1, 1, 1)
    end
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnClick", function(self)
    if self.entry and self.entry.link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.entry.link) end
  end)
  rollsTab.rows[index] = row
  return row
end
local function refreshRolls()
  local LR, entries = FLT.LootRolls, LT.RollContainer().rolls or {}
  for index, entry in ipairs(entries) do
    local row = rollRow(index)
    local name, quality = LR.ItemName(entry)
    local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    row.entry = entry
    row.icon:SetTexture(GetItemIcon and GetItemIcon(entry.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.item:SetText((color and color.hex or "") .. name .. (color and "|r" or ""))
    row.winner:SetText(LR.WinnerText(entry))
    row:Show()
  end
  for index = #entries + 1, #rollsTab.rows do rollsTab.rows[index]:Hide() end
  rollsTab.child:SetHeight(math.max(1, #entries * ROW_H))
  rollsTab.status:SetText(L["%d item(s)"]:format(#entries))
end
local function buildRolls(pane)
  rollsTab.status, rollsTab.clear = footer(pane, L["Clear"], function()
    LT.RollContainer().rolls = {}
    V.Refresh()
  end)
  local scroll
  scroll, rollsTab.child = V.Scroll(pane)
  scroll:SetPoint("TOPLEFT", 0, 0)
  scroll:SetPoint("BOTTOMRIGHT", rollsTab.clear, "TOPRIGHT", -22, 4)
end

-- CSV -----------------------------------------------------------------------------------------------------------------------
local csv = {}
local function refreshCSV()
  csv.box:SetText(LT.CSV())
  csv.box:SetCursorPosition(0)
end
local function buildCSV(pane)
  local hint
  hint, csv.select = footer(pane, L["Select all"], function()
    csv.box:SetFocus()
    csv.box:HighlightText()
  end)
  hint:SetText(L["Select all, then press Ctrl+C to copy."])
  local scroll = FLT.SkinBlizz(CreateFrame("ScrollFrame", nil, pane, "UIPanelScrollFrameTemplate"))
  scroll:SetPoint("TOPLEFT", 0, 0)
  scroll:SetPoint("BOTTOMRIGHT", csv.select, "TOPRIGHT", -22, 4)
  local box = CreateFrame("EditBox", nil, scroll) -- the box itself scrolls; a multi-line box grows with its text
  box:SetMultiLine(true)
  box:SetAutoFocus(false)
  box:SetFontObject(GameFontHighlightSmall)
  box:SetWidth(1)
  scroll:SetScrollChild(box)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  box:SetScript("OnTextChanged", function(self, user) if user then refreshCSV() end end) -- read only
  scroll:SetScript("OnSizeChanged", function(_, width) box:SetWidth(math.max(1, width)) end)
  csv.box = box
end

V.specs[2] = { label = N"Loot", build = buildLoot, refresh = refreshLoot, shown = LT.Enabled }
V.specs[3] = { label = N"Loot Rolls", build = buildRolls, refresh = refreshRolls,
  shown = function() return LT.RollsEnabled() and FLT.LootRolls ~= nil end }
V.specs[4] = { label = N"CSV", build = buildCSV, refresh = refreshCSV,
  shown = function() return LT.Enabled() and Q.Get("rollCsvTab") and true or false end }
