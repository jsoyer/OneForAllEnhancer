local _, enhancer = ...
local S = enhancer.NativeSkin
if not S then return end
local OFA, UI, LINE, GRAB = S.OFA, S.UI, S.LINE, S.GRAB

-- Native UI skin: OneForAll's gold and brown accents in Blizzard's neutral colours, its grips, its search field and
-- the brown lines of its lists.

-- 7a. Colours ------------------------------------------------------------------
-- OneForAll passes nearly every colour of its art through OneForAll.SkinC (UI/Widgets.lua, an identity hook looked up
-- at draw time, also by its file-local helpers): hover tints, selection fills, card edges, list lines, most of the
-- Dungeons tab, and the Enhancer's own row hovers. Gold and brown (red highest, green 55 - 95 % of it, blue below
-- green) change: a faint gold hover becomes Blizzard's white one, dark brown becomes grey of the same brightness.
-- Bright gold stays, as Blizzard's yellow text and selection do; other hues (class, quality, quest colours) too.
local function warm(r, g, b) return g >= r * 0.55 and g <= r * 0.95 and b < g end
local origSkinC = OFA.SkinC
if type(origSkinC) == "function" then
  function OFA.SkinC(...)
    local r, g, b, a = origSkinC(...)
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" or r < 0.05 or not warm(r, g, b) then
      return origSkinC(...)
    end
    if type(a) == "number" and a <= 0.25 and r >= 0.75 then return 1, 1, 1, a, select(5, ...) end
    if r >= 0.75 then return origSkinC(...) end
    local grey = 0.3 * r + 0.59 * g + 0.11 * b
    return grey, grey, grey, a, select(5, ...)
  end
end

-- 7b. Resize grips -------------------------------------------------------------
-- The corner grips of the main window and the craft list are OneForAll's own drawing; each of their three textures
-- passes OneForAll.SkinArtTex (an empty hook in OneForAll). They get the grip of Blizzard's chat windows.
if type(OFA.SkinArtTex) == "function" then
  function OFA.SkinArtTex(tex)
    local b = type(tex) == "table" and tex.GetParent and tex:GetParent()
    if not (b and b.GetNormalTexture) then return end
    local part = (tex == b:GetNormalTexture() and "Up") or (tex == b:GetPushedTexture() and "Down")
      or (tex == b:GetHighlightTexture() and "Highlight")
    if part then tex:SetTexture(GRAB .. part); tex:SetTexCoord(0, 1, 0, 1) end
  end
end

-- 7c. List lines ---------------------------------------------------------------
-- The upright line beside a side list (UI.Column), the line under column names (UI.ColumnHeader) and under a quiet
-- row (UI.QuietRow) are plain brown colours that do not pass SkinC.
local function grey(tex) if type(tex) == "table" and tex.SetColorTexture then tex:SetColorTexture(S.unpack(LINE)) end end
local origColumn = UI.Column
if type(origColumn) == "function" then
  function UI.Column(...)
    local line = origColumn(...)
    grey(line)
    return line
  end
end
local origQuietRow = UI.QuietRow
if type(origQuietRow) == "function" then
  function UI.QuietRow(...)
    local row = origQuietRow(...)
    if type(row) == "table" then grey(row.line) end
    return row
  end
end
local origColumnHeader = UI.ColumnHeader
if type(origColumnHeader) == "function" then
  function UI.ColumnHeader(...)
    local h = origColumnHeader(...)
    if type(h) == "table" and h.GetRegions then
      for _, region in ipairs({ h:GetRegions() }) do
        local tall = region.GetHeight and region:GetHeight()
        if region.GetObjectType and region:GetObjectType() == "Texture" and type(tall) == "number" and math.abs(tall - 1) < 0.5 then
          grey(region) -- the line under the names; the separators between them pass SkinC
        end
      end
    end
    return h
  end
end

-- 7d. Search field -------------------------------------------------------------
-- The search in the main window's head (UI.AttachSearch, UI/Search.lua) frames its field with the plate of the
-- buttons beside it (UI.Plate), which this skin draws as a red panel button. It gets the border of Blizzard's input
-- boxes (InputBoxTemplate: Common-Input-Border, left cap, middle, right cap) instead; OneForAll's black fill stays,
-- the field lies on the banner picture.
local INPUT = "Interface\\Common\\Common-Input-Border"
local function inputBorder(box)
  local function piece(l, r)
    local t = box:CreateTexture(nil, "BACKGROUND")
    t:SetTexture(INPUT); t:SetTexCoord(l, r, 0, 0.625)
    return t
  end
  local left, right, middle = piece(0, 0.0625), piece(0.9375, 1), piece(0.0625, 0.9375)
  left:SetWidth(8); left:SetPoint("TOPLEFT"); left:SetPoint("BOTTOMLEFT")
  right:SetWidth(8); right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT")
  middle:SetPoint("TOPLEFT", left, "TOPRIGHT"); middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
  return { pieces = { left, middle, right } }
end
local origAttachSearch = UI.AttachSearch
if type(origAttachSearch) == "function" and type(UI.Plate) == "function" then
  function UI.AttachSearch(...)
    local plate = UI.Plate
    UI.Plate = inputBorder
    local res = { pcall(origAttachSearch, ...) }
    UI.Plate = plate
    if not res[1] then error(res[2], 0) end
    return S.unpack(res, 2)
  end
end

-- 7e. Info bar -----------------------------------------------------------------
-- The info bar at the screen's edge (UI/InfoBar.lua) draws its thin gold line from its own art, without SetTex. The
-- line turns grey; the fill under it keeps the colour the player chose. The band is named; its folded handle is a
-- nameless child of UIParent, told by the height of its art (10). Both are made on the bar's first InfoBar.Apply.
local function greyLine(f)
  local line = type(f) == "table" and not f._nativeLine and type(f.parts) == "table" and f.parts[2]
  if type(line) ~= "table" then return false end
  f._nativeLine = true
  for _, t in ipairs(line) do if t.SetDesaturated then t:SetDesaturated(true) end end
  return true
end
local IB = OFA.InfoBar
if type(IB) == "table" and type(IB.Apply) == "function" and hooksecurefunc then
  local handleDone
  hooksecurefunc(IB, "Apply", function()
    local band = _G.OneForAllInfoBar
    if not band then return end
    greyLine(band)
    if handleDone or not UIParent then return end
    for _, c in ipairs({ UIParent:GetChildren() }) do
      if c ~= band and c.capH == 10 and greyLine(c) then handleDone = true; break end
    end
  end)
end
