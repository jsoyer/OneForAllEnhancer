local _, enhancer = ...
local FLT = enhancer.OneForAll
if not (FLT and FLT.QoL.Get("enhancedMinimapCollector")) then return end
local L = FLT.L or setmetatable({}, { __index = function(_, k) return k end }) -- (tests without Locales)
local UI = FLT.UI

-- The collector's bar and its free floating "1" button: art, colours, layout, drag to reorder and the size grip.
-- MinimapCollector.lua decides which buttons sit in it. The two files share enhancer.CollectorCore while they load;
-- MinimapCollector.lua removes it again.
local C = {}
enhancer.CollectorCore = C

local collector, bar, viewport, canvas, grip, marker
local visible, columns, vertical, maxScroll = {}, 1, false, 0
local sizing
local PER_ROW = 8
local SLOT = 34
local PAD = 6      -- left / right
local PADY = 4     -- top / bottom: one row is exactly as high as the 42 px button
local SCALE = 0.9  -- button and bar 10 % smaller than designed (user 16.10.)

local function qol() return FLT.QoL end
local function db()
  if type(OneForAllDB) ~= "table" then return nil end
  OneForAllDB.qol = OneForAllDB.qol or {}
  return OneForAllDB.qol
end
C.qol, C.db = qol, db

local function clamp(value, lo, hi)
  return math.max(lo, math.min(hi, value))
end

function enhancer.CollectorButtonSize(value)
  return clamp(math.floor((tonumber(value) or 100) + 0.5), 25, 300)
end

-- Colour of the bar's rim (QoL "mmCollectBorderColor", {r, g, b}); the gold it always had when nothing usable is saved.
local rim
local function borderColor()
  local c = qol().Get("mmCollectBorderColor")
  if type(c) ~= "table" or type(c[1]) ~= "number" or type(c[2]) ~= "number" or type(c[3]) ~= "number" then
    return 0.95, 0.76, 0.32, 1
  end
  return c[1], c[2], c[3], type(c[4]) == "number" and c[4] or 1 -- {r, g, b, opacity}
end
-- Colour of the bar's inside (QoL "mmCollectBackColor", {r, g, b}); the dark brown it always had otherwise.
local inside
local function backColor()
  local c = qol().Get("mmCollectBackColor")
  if type(c) ~= "table" or type(c[1]) ~= "number" or type(c[2]) ~= "number" or type(c[3]) ~= "number" then
    return 0.06, 0.05, 0.04, 0.97
  end
  return c[1], c[2], c[3], type(c[4]) == "number" and c[4] or 0.97 -- {r, g, b, opacity}
end
function C.applyBorderColor() if rim then rim:SetColor(borderColor()) end end
function C.applyBackColor() if inside then inside:SetColor(backColor()) end end
-- The rim is a line only, with nothing behind the inside. It was a whole gold box with the dark inside drawn over
-- it, so a see-through inside showed solid gold and never the game behind the bar.
-- Without the Native UI skin both are OneForAll's rounded art (the skin squares that art; roundedArt tells it to
-- leave these pieces alone, should the two ever be used together).
-- The outline art's line is 4 of the 16 px of a corner piece (Assets/rr_ring_w, measured): 2.5 px at a 10 px
-- corner. The inside starts where that line ends, so neither shows through the other.
local RIM_CORNER, RIM_LINE = 10, 2.5
local function roundedArt(...)
  FLT._nativeSkinKeepArt = true
  local ok, piece = pcall(UI.RoundRect, ...)
  FLT._nativeSkinKeepArt = nil
  if not ok then error(piece, 0) end
  return piece
end
-- Native UI skin: the bar is Blizzard's tooltip frame - its rounded
-- border and a flat fill inside it - on one backdrop frame under the buttons. The border and the fill are tinted
-- and hidden through that backdrop's two colours, so each still has its own colour, opacity and on/off.
local nativeBox
local function nativePart(method)
  if not nativeBox then
    nativeBox = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    nativeBox:SetAllPoints()
    nativeBox:SetFrameLevel(bar:GetFrameLevel())
    nativeBox:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
  end
  local part = { 1, 1, 1, 1, shown = true }
  local function apply() nativeBox[method](nativeBox, part[1], part[2], part[3], part.shown and part[4] or 0) end
  function part:SetColor(r, g, b, a) self[1], self[2], self[3], self[4] = r, g, b, a or 1; apply() end
  function part:SetShown(shown) self.shown = shown and true or false; apply() end
  return part
end
local function nativeLook() return enhancer.Skins and enhancer.Skins.IsNative() and BackdropTemplateMixin and true or false end
local function makeRim()
  if nativeLook() then return nativePart("SetBackdropBorderColor") end
  return roundedArt(bar, bar, "BACKGROUND", 0, RIM_CORNER, 0, 1, 1, 1, 1, UI.ASSET_ROOT .. "rr_ring_w")
end
local function makeInside()
  if nativeLook() then return nativePart("SetBackdropColor") end
  return roundedArt(bar, bar, "BACKGROUND", 1, RIM_CORNER - RIM_LINE, RIM_LINE, 1, 1, 1, 1)
end

-- QoL "mmCollectBorder" / "mmCollectBack": the rim and the inside can each be switched off (shown unless false)
local function applyBarParts()
  if rim then rim:SetShown(qol().Get("mmCollectBorder") ~= false) end
  if inside then inside:SetShown(qol().Get("mmCollectBack") ~= false) end
end
C.applyBarParts = applyBarParts

local function applyButtonSize()
  if not collector then return end
  local scale = enhancer.CollectorButtonSize(qol().Get("mmCollectButtonSize")) / 100
  local width, height = 34 * scale, 42 * scale
  local currentWidth, currentHeight = collector:GetSize()
  if math.abs(currentWidth - width) > 0.01 or math.abs(currentHeight - height) > 0.01 then
    collector:SetSize(width, height)
  end
end
C.applyButtonSize = applyButtonSize

local function slot(index)
  local perLine = vertical and PER_ROW or columns
  local col, row = (index - 1) % perLine, math.floor((index - 1) / perLine)
  if vertical then col, row = row, col end
  return PAD + (col + 0.5) * SLOT, PADY + (row + 0.5) * SLOT
end

local function scrollTo(offset)
  viewport:SetVerticalScroll(clamp(offset, 0, maxScroll))
end

local function layout()
  if not bar then return end
  local realSetPoint, realClearAllPoints = C.realSetPoint, C.realClearAllPoints
  visible = {}
  for _, f in ipairs(C.sortedFrames()) do if f:IsShown() then visible[#visible + 1] = f end end
  local n = #visible
  local dir = qol().Get("mmDir") or "auto"
  local cx, cy = collector:GetCenter()
  local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
  local d = db()
  local custom = sizing or (d and d.mmCollectSize)
  local maxWidth = math.max(2 * PAD + SLOT, sw / SCALE - 20)
  local maxHeight = math.max(2 * PADY + SLOT, sh / SCALE - 20)
  local fitColumns = math.max(1, math.floor((maxWidth - 2 * PAD) / SLOT))
  local fitRows = math.max(1, math.floor((maxHeight - 2 * PADY) / SLOT))
  local minColumns = clamp(math.ceil(n / fitRows), 1, fitColumns)
  vertical = not custom and (dir == "top" or dir == "bottom")
    and math.min(n, PER_ROW) <= fitRows and n <= fitColumns * PER_ROW
  local perLine = vertical and PER_ROW or clamp(PER_ROW, minColumns, fitColumns)
  local cols, rows = math.max(1, math.min(perLine, n)), math.max(1, math.ceil(n / perLine))
  if vertical then cols, rows = rows, cols end
  local width = n == 0 and math.min(220, maxWidth) or cols * SLOT + PAD * 2
  -- A bar sized by its grip: the width picks how many buttons go in a row, and the bar then fits its buttons
  -- exactly. It kept the dragged size, so a bar pulled wide or tall stood far larger than its buttons.
  -- While the grip is pulled more up or down than sideways, the height picks the rows instead.
  if custom and n > 0 then
    local fit = math.floor((clamp(custom[1], 2 * PAD + minColumns * SLOT, maxWidth) - 2 * PAD) / SLOT)
    if sizing and math.abs(sizing[2] - sizing[4]) > math.abs(sizing[1] - sizing[3]) then
      fit = math.ceil(n / clamp(math.floor((sizing[2] - 2 * PADY) / SLOT + 0.5), 1, fitRows))
    end
    cols = math.min(n, clamp(fit, minColumns, fitColumns))
    rows = math.max(1, math.ceil(n / cols))
    width = cols * SLOT + PAD * 2
  end
  columns = cols
  local contentHeight = rows * SLOT + PADY * 2
  local height = math.min(contentHeight, maxHeight)
  if sizing then sizing.width, sizing.height = width, height end
  bar:SetSize(width, height)
  canvas:SetSize(width, math.max(height, contentHeight))
  maxScroll = math.max(0, contentHeight - height)
  if viewport.UpdateScrollChildRect then viewport:UpdateScrollChildRect() end
  scrollTo(viewport:GetVerticalScroll())
  bar.empty:SetShown(n == 0)

  local left = dir == "left" or (dir ~= "right" and cx and cx > sw / 2)
  local down = cy and cy > sh / 2
  local side, edge = "RIGHT", "BOTTOM"
  realClearAllPoints(bar)
  if dir == "top" then
    realSetPoint(bar, "BOTTOM", collector, "TOP", 0, 4)
    edge = "TOP"
  elseif dir == "bottom" then
    realSetPoint(bar, "TOP", collector, "BOTTOM", 0, -4)
  else
    local prefix = down and "TOP" or "BOTTOM"
    side, edge = left and "LEFT" or "RIGHT", down and "BOTTOM" or "TOP"
    local anchor = left and "RIGHT" or "LEFT"
    realSetPoint(bar, prefix .. anchor, collector, prefix .. side, left and -4 or 4, 0)
  end
  grip.side, grip.edge = side, edge
  grip:ClearAllPoints()
  grip:SetPoint(edge .. side)
  for _, texture in ipairs({ grip:GetNormalTexture(), grip:GetHighlightTexture() }) do
    texture:SetTexCoord(side == "LEFT" and 1 or 0, side == "LEFT" and 0 or 1,
      edge == "TOP" and 1 or 0, edge == "TOP" and 0 or 1)
  end

  for i, f in ipairs(visible) do
    local x, y = slot(i)
    local sc = f:GetScale() or 1
    realClearAllPoints(f)
    realSetPoint(f, "CENTER", canvas, "TOPLEFT", x / sc, -y / sc)
  end
end
C.layout = layout

local function dropSlot()
  local left, top = viewport:GetLeft(), viewport:GetTop()
  if not left or not top then return end
  local x, y = GetCursorPosition()
  local scale = viewport:GetEffectiveScale()
  x, y = x / scale - left, top - y / scale
  if x < 0 or y < 0 or x >= viewport:GetWidth() or y >= viewport:GetHeight() then return end
  local col = clamp(math.floor((x - PAD) / SLOT), 0, columns - 1)
  local row = math.max(0, math.floor((y + viewport:GetVerticalScroll() - PADY) / SLOT))
  local index = vertical and (col * PER_ROW + math.min(row, PER_ROW - 1)) or (row * columns + col)
  return math.min(#visible, index + 1), y
end

local function moveButton(button, target)
  local from
  for i, f in ipairs(visible) do if f == button then from = i; break end end
  local d = db()
  if not d or not from or from == target or target < 1 then return end
  C.rememberOrder()
  local shown = {}
  for _, f in ipairs(visible) do shown[f:GetName()] = true end
  table.remove(visible, from)
  table.insert(visible, target, button)
  local i = 1
  for index, name in ipairs(d.mmCollectOrder) do
    if shown[name] then d.mmCollectOrder[index] = visible[i]:GetName(); i = i + 1 end
  end
  layout()
end

-- C.drag: the button being dragged inside the bar (MinimapCollector.lua reads it in its click handlers)
local function updateDragDistance()
  local x, y = GetCursorPosition()
  if math.abs(x - C.drag.x) > 5 or math.abs(y - C.drag.y) > 5 then C.drag.moved = true end
end

local function finishDrag(drop)
  if not C.drag then return end
  updateDragDistance()
  local active = C.drag
  C.drag = nil
  bar:SetScript("OnUpdate", nil)
  marker:Hide()
  local saved = C.collected[active.button]
  if saved then saved.suppress = active.moved end
  if active.moved then
    local index = drop and dropSlot()
    if index then moveButton(active.button, index) end
  elseif drop and active.clickDown and active.button:IsMouseOver() then
    active.clickDown(active.button, "LeftButton", true)
  end
end
C.finishDrag = finishDrag

function C.startDrag(button)
  if sizing or not bar:IsShown() then return end
  local x, y = GetCursorPosition()
  C.drag = { button = button, x = x, y = y }
  bar:SetScript("OnUpdate", function(_, elapsed)
    if not button:IsShown() then finishDrag(false); return end
    if not IsMouseButtonDown("LeftButton") then finishDrag(true); return end
    updateDragDistance()
    if not C.drag.moved then return end
    local index, yInView = dropSlot()
    marker:SetShown(index ~= nil and index > 0)
    if not index or index == 0 then return end
    local height = viewport:GetHeight()
    if yInView < 12 then scrollTo(viewport:GetVerticalScroll() - 150 * elapsed)
    elseif yInView > height - 12 then scrollTo(viewport:GetVerticalScroll() + 150 * elapsed) end
    index = dropSlot()
    local x, y = slot(index)
    marker:ClearAllPoints()
    marker:SetPoint("CENTER", canvas, "TOPLEFT", x, -y)
  end)
end

local function savePos()
  local d = db(); if not d or not collector then return end
  local p, _, rp, x, y = collector:GetPoint(1)
  d.mmCollectPos = { p, rp, x, y, SCALE } -- offsets are in the button's scale
end

local function placeCollector()
  local d = db()
  local pos = d and d.mmCollectPos
  collector:ClearAllPoints()
  -- positions saved before 5.6.2 were taken at scale 1: same place on screen at the new scale
  local k = (pos and pos[5]) and 1 or (1 / SCALE)
  if pos and pos[1] then collector:SetPoint(pos[1], UIParent, pos[2] or pos[1], (pos[3] or 0) * k, (pos[4] or 0) * k)
  else collector:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -232, -36) end
end
C.placeCollector = placeCollector

-- OneForAll's "Bar closes after" (mmAutoClose seconds, 0 = never): counts while the mouse is on neither the bar nor
-- the button, checked once a second while the bar is open
local idleTicker
local function watchIdle()
  if idleTicker then idleTicker:Cancel(); idleTicker = nil end
  local seconds = tonumber(qol() and qol().Get("mmAutoClose")) or 0
  if seconds <= 0 or not (C_Timer and C_Timer.NewTicker) then return end
  local idle = 0
  idleTicker = C_Timer.NewTicker(1, function()
    if not bar:IsShown() then idleTicker:Cancel(); idleTicker = nil; return end
    if bar:IsMouseOver() or collector:IsMouseOver() then idle = 0 else idle = idle + 1 end
    if idle >= seconds then bar:Hide() end
  end)
end

local function toggleBar()
  if bar:IsShown() then bar:Hide(); return end
  C.scan(); layout(); scrollTo(0); bar:Show(); watchIdle()
end

local function stopSizing()
  if not sizing then return end
  local d = sizing.changed and db()
  -- The frame may still report its previous size when the mouse is released.
  if d then d.mmCollectSize = { sizing.width, sizing.height } end
  sizing = nil
  bar:SetScript("OnUpdate", nil)
  if not grip:IsMouseOver() then grip:GetNormalTexture():SetAlpha(0) end
  if not d then layout() end
end

local function startSizing(_, button)
  if button ~= "LeftButton" then return end
  finishDrag(false)
  local x, y = GetCursorPosition()
  local width, height = bar:GetSize()
  local scale = bar:GetEffectiveScale()
  local dir = qol().Get("mmDir")
  local dx = (grip.side == "LEFT" and -1 or 1) / scale
  local dy = (grip.edge == "TOP" and 1 or -1) / scale
  if dir == "top" or dir == "bottom" then dx = dx * 2 end
  sizing = { width, height, width, height } -- dragged size, then the size at the start
  bar:SetScript("OnUpdate", function()
    if not IsMouseButtonDown("LeftButton") then stopSizing(); return end
    local mx, my = GetCursorPosition()
    local w, h = width + (mx - x) * dx, height + (my - y) * dy
    if math.abs(w - sizing[1]) < 1 and math.abs(h - sizing[2]) < 1 then return end
    sizing[1], sizing[2], sizing.changed = w, h, true
    layout()
  end)
end

function C.create()
  if collector then return end
  collector = CreateFrame("Button", "OneForAllMinimapCollector", UIParent)
  C.collector = collector
  collector:SetScale(SCALE)
  applyButtonSize()
  -- The shared logo setting still sizes the regular minimap logo.
  hooksecurefunc(collector, "SetSize", applyButtonSize)
  collector:SetFrameStrata("MEDIUM"); collector:SetFrameLevel(20)
  collector:SetMovable(true); collector:SetClampedToScreen(true)
  collector:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  collector:RegisterForDrag("LeftButton")
  -- soft round shadow around the gold ring
  -- the card logo in the chosen color (QoL "logoColor"); the picture sits in the middle 46 of 64 pixels
  local icon = collector:CreateTexture(nil, "ARTWORK"); icon:SetAllPoints()
  icon:SetTexture(FLT.LogoTexture and FLT.LogoTexture("card") or (UI.ASSET_ROOT .. "logo_card_teal")); icon:SetTexCoord(9 / 64, 55 / 64, 0, 1)
  if FLT.TintLogo then FLT.TintLogo(icon) end
  FLT.collectorIcon = icon
  local hi = collector:CreateTexture(nil, "HIGHLIGHT"); hi:SetAllPoints()
  hi:SetTexture(icon:GetTexture() or (UI.ASSET_ROOT .. "logo_card_teal")); hi:SetTexCoord(9 / 64, 55 / 64, 0, 1); hi:SetBlendMode("ADD"); hi:SetAlpha(0.3)
  if FLT.TintLogo then FLT.TintLogo(hi) end
  FLT.collectorHi = hi

  bar = CreateFrame("Frame", "OneForAllMinimapCollectorBar", UIParent)
  C.bar = bar
  -- MEDIUM like LibDBIcon buttons (their strata/level may be fixed), low level so they draw on top
  bar:SetFrameStrata("MEDIUM"); bar:SetFrameLevel(2); bar:SetClampedToScreen(true); bar:EnableMouse(true); bar:Hide()
  bar:SetScale(SCALE)
  -- smooth gold rim like the ring of the OneForAll button, dark inside
  if UI.RoundRect then
    rim = makeRim() -- thin rim, gold unless QoL "mmCollectBorderColor" says otherwise
    inside = makeInside(); inside:SetColor(backColor()) -- inside, dark unless QoL "mmCollectBackColor" says otherwise
    rim:SetColor(borderColor())
    applyBarParts()
  else
    UI.FramedPanel(bar)
  end
  bar.empty = FLT.NewFS(bar, nil, "OVERLAY", "GameFontDisableSmall"); bar.empty:SetPoint("CENTER")
  bar.empty:SetText(L["No minimap buttons of other addons found."])
  bar.empty:SetPoint("LEFT", PAD, 0)
  bar.empty:SetPoint("RIGHT", -PAD, 0)

  viewport = CreateFrame("ScrollFrame", nil, bar)
  viewport:SetAllPoints()
  viewport:EnableMouseWheel(true)
  viewport:SetScript("OnMouseWheel", function(self, delta) scrollTo(self:GetVerticalScroll() - delta * SLOT) end)
  canvas = CreateFrame("Frame", nil, viewport)
  C.canvas = canvas
  canvas:SetSize(1, 1)
  viewport:SetScrollChild(canvas)

  marker = canvas:CreateTexture(nil, "BACKGROUND")
  marker:SetSize(SLOT, SLOT)
  marker:SetColorTexture(0.95, 0.76, 0.32, 0.45)
  marker:Hide()

  grip = CreateFrame("Button", nil, bar)
  grip:SetSize(12, 12)
  grip:SetFrameLevel(bar:GetFrameLevel() + 30)
  local native = enhancer.NativeSkin -- Blizzard's chat window grip under the Native UI skin
  local texture = native and native.GRAB .. "Up" or UI.ASSET_ROOT .. "grip_resize"
  grip:SetNormalTexture(texture)
  grip:SetHighlightTexture(native and native.GRAB .. "Highlight" or texture, "ADD")
  -- the grip's lines show only under the mouse and while the bar is being sized
  grip:GetNormalTexture():SetAlpha(0)
  grip:SetScript("OnMouseDown", startSizing)
  grip:SetScript("OnMouseUp", function(_, mouse) if mouse == "LeftButton" then stopSizing() end end)
  grip:SetScript("OnEnter", function(self)
    self:GetNormalTexture():SetAlpha(1)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L["Resize window"], 1, 0.82, 0)
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", function(self)
    if not sizing then self:GetNormalTexture():SetAlpha(0) end
    GameTooltip:Hide()
  end)
  bar:SetScript("OnHide", function() finishDrag(false); stopSizing() end)

  collector:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then
      if IsShiftKeyDown and IsShiftKeyDown() then if FLT.CraftList then FLT.CraftList.Toggle() end -- user 24.10.
      elseif IsAltKeyDown and IsAltKeyDown() then if FLT.SkillUp and FLT.SkillUp.ToggleLastGuide then FLT.SkillUp.ToggleLastGuide() end
      elseif FLT.ToggleUI then FLT:ToggleUI() end
      return
    end
    toggleBar()
  end)
  collector:SetScript("OnDragStart", function(self) if bar:IsShown() then bar:Hide() end; self:StartMoving() end)
  collector:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); savePos() end)
  collector:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(FLT.DISPLAY_NAME or "OneForAll", 1, 0.82, 0)
    GameTooltip:AddLine(L["Left-click: Minimap buttons"], 1, 1, 1)
    GameTooltip:AddLine(L["Right-click: Open / close OneForAll"], 1, 1, 1)
    GameTooltip:AddLine(L["Shift-right-click: Crafting List"], 1, 1, 1)
    GameTooltip:AddLine(L["Alt-right-click: last Skill-Up guide"], 1, 1, 1)
    GameTooltip:AddLine(L["Drag: Move"], 0.75, 0.75, 0.75)
    GameTooltip:AddLine(L["Drag icons in the collector to reorder them."], 0.75, 0.75, 0.75)
    GameTooltip:Show()
  end)
  collector:SetScript("OnLeave", function() GameTooltip:Hide() end)
  placeCollector()
end
