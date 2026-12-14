local _, enhancer = ...
local S = enhancer.NativeSkin
if not S then return end
local OFA, UI, unpack, TOOLTIP_BORDER, BUTTON_UP, BUTTON_DOWN, BUTTON_HIGHLIGHT, PW, PH, SHEET_DROP, iconOwner, raw = S.OFA, S.UI, S.unpack, S.TOOLTIP_BORDER, S.BUTTON_UP, S.BUTTON_DOWN, S.BUTTON_HIGHLIGHT, S.PW, S.PH, S.SHEET_DROP, S.iconOwner, S.raw

-- Native UI skin: OneForAll's own art swapped for Blizzard's, one texture at a time.
-- Every piece of OneForAll's own art goes through OneForAll.SetTex(texture, path), looked up at draw time, also from
-- the toolkit's file-local helpers (RoundRect, Card, Nine, Plate). So the look is swapped here, one texture at a time.
-- Its rounded boxes and plates are 3x3 slices of one file (SetTexCoord in quarters); the slice a piece asks for tells
-- which part of Blizzard's art it gets.

local KIND = {
  rr_fill = "fill", pill_fill = "fill",
  rr_ring_w = "ring", rr_ring = "ring", window_ring = "ring", modern_frame = "ring", window_frame = "ring",
  btn_m_normal = "plate", btn_m_active = "plateOn",
  talent_frame = "iconring",
  divider_ornate = "divider", divider_plain = "divider",
  btn_glow = "none", glow_line = "none", corner_glow = "none", edge_fade = "none", header_banner = "none",
  header_banner_winter = "none", -- OneForAll 6.11.0: the seasonal banner, 1 December to 6 January
  grip_height = "grey", -- the height grip on the bottom edge of the main window, the craft list and the tracker
}

local function assetName(path)
  if type(path) ~= "string" then return nil end
  local name = path:lower():match("assets\\([^\\]+)$")
  return name and (name:gsub("%.%a+$", ""))
end

-- 1..9, row by row, from the top-left corner of the quarter slice asked for
local function slot(l, t)
  local col = (l < 0.2 and 1) or (l < 0.7 and 2) or 3
  local row = (t < 0.2 and 1) or (t < 0.7 and 2) or 3
  return (row - 1) * 3 + col
end

-- Blizzard's backdrop edge file: eight columns (left, right, top, bottom, four corners), top and bottom stored turned.
-- Values from Blizzard_SharedXML/Backdrop.lua (textureUVs), as UL, LL, UR, LR.
local V0, V1 = 0.0625, 0.9375
local function upright(u0, u1) return { u0, V0, u0, V1, u1, V0, u1, V1 } end
local function turned(u0, u1) return { u0, V1, u1, V1, u0, V0, u1, V0 } end
local RING = {
  [1] = upright(0.5078125, 0.6171875), [3] = upright(0.6328125, 0.7421875),
  [7] = upright(0.7578125, 0.8671875), [9] = upright(0.8828125, 0.9921875),
  [2] = turned(0.2578125, 0.3671875), [8] = turned(0.3828125, 0.4921875),
  [4] = upright(0.0078125, 0.1171875), [6] = upright(0.1328125, 0.2421875),
}

local function ringCoord(self, l, r, t, b, ...)
  local set = raw(self, "SetTexCoord")
  if select("#", ...) > 0 or type(l) ~= "number" or type(t) ~= "number" then return set(self, l, r, t, b, ...) end
  local c = RING[slot(l, t)]
  if c then return set(self, unpack(c)) end
  -- a ring has no middle. No texture at all: an alpha of 0 does not last, SetVertexColor's alpha replaces it
  -- (seen in game 2026-12-01: the whole border file stretched across every framed box)
  raw(self, "SetTexture")(self, nil)
end
-- OneForAll tints its lines gold or grey; the tooltip border keeps its own grey, gold only for a chosen row
local function ringColor(self, r, g, b, a)
  local set = raw(self, "SetVertexColor")
  if type(r) == "number" and r >= 0.8 and (g or 0) >= 0.6 and (b or 1) < 0.6 then return set(self, 1, 0.82, 0, a or 1) end
  return set(self, 0.55, 0.55, 0.55, a or 1)
end
local function plateCoord(self, l, r, t, b, ...)
  local set = raw(self, "SetTexCoord")
  if select("#", ...) > 0 or type(l) ~= "number" or type(t) ~= "number" then return set(self, l, r, t, b, ...) end
  local s = slot(l, t)
  local col, row = (s - 1) % 3 + 1, math.floor((s - 1) / 3) + 1
  -- OneForAll's plate corners are c px (Plate in UI/Widgets.lua: min(9, floor(h * 0.40))) on buttons 14 - 30 high.
  -- Each corner takes as much of Blizzard's 22 px art as it covers at the button's own scale, so the art is scaled
  -- as a whole. Fixed 6 px rows squeezed the middle and thickened the rim: the buttons read short (seen 2026-12-01).
  local parent = self:GetParent()
  local h = parent and parent.GetHeight and parent:GetHeight() or PH
  if type(h) ~= "number" or h < 1 then h = PH end
  local cut = PH * math.min(9, math.floor(h * 0.40)) / h
  local U = { 0, cut / 128, (PW - cut) / 128, PW / 128 }
  local V = { 0, cut / 32, (PH - cut) / 32, PH / 32 }
  return set(self, U[col], U[col + 1], V[row], V[row + 1])
end
local function fullAlpha(self) raw(self, "SetAlpha")(self, 1) end
-- OneForAll tints its icon rings gold; Blizzard's border keeps its own colour
local function iconRingColor(self, _, _, _, a) raw(self, "SetVertexColor")(self, 1, 1, 1, a or 1) end

-- icon_heart: OneForAll 6.11.0 turned the Discord button (icon_chat) into "Community and support" with a heart. It
-- is the same button in the same place, so it is filed under the old name and the rest of the skin need not know.
local TRACK_ICON = { icon_close = "icon_close", icon_bug = "icon_bug", icon_chat = "icon_chat", icon_heart = "icon_chat" }

local origSetTex = OFA.SetTex
function OFA.SetTex(tex, path, ...)
  -- a caller that wants OneForAll's own rounded art sets this around its calls (the minimap
  -- button bar's rounded frame, Modules/Map/MinimapCollector.lua)
  if OFA._nativeSkinKeepArt then return origSetTex(tex, path, ...) end
  local name = assetName(path)
  -- OneForAll marks a dropdown with its small chevron. On one of its plate buttons (Gear Planner: BiS list and BiS
  -- slot) or on the Gear Planner's spec picker (a bare button with .text and .arrow) the button becomes Blizzard's
  -- dropdown, which brings its own arrow. Chevrons elsewhere (collapsible group heads) stay.
  if name and TRACK_ICON[name] and tex.GetParent then
    iconOwner[tex:GetParent()] = TRACK_ICON[name]
  end
  -- The portraits of the Gear Planner's character fly-out (OneForAll after 6.10.0: buttons with .icon and this ring
  -- as .ring, on a FULLSCREEN_DIALOG frame that hangs under the character face). A portrait is round and a class
  -- emblem has see-through corners, so the model showed through around them (seen 2026-12-06): black behind each.
  if name == "talent_frame" and tex.GetParent then
    local owner = tex:GetParent()
    local list = type(owner) == "table" and owner.ring == tex and owner.icon and not owner._nativeBlack and owner:GetParent()
    if list and list.GetFrameStrata and list:GetFrameStrata() == "FULLSCREEN_DIALOG" then
      owner._nativeBlack = owner:CreateTexture(nil, "BACKGROUND")
      owner._nativeBlack:SetAllPoints(); owner._nativeBlack:SetColorTexture(0, 0, 0, 1)
    end
  end
  if name == "chevron" and S.dropdownLook and tex.GetParent then
    local owner = tex:GetParent()
    -- The Gear Planner's character face (OneForAll after 6.10.0: a 38 px button on the panel with .icon and this
    -- arrow as .chev, hung on the left end of OneForAll's head, which is unseen here). It hangs on the spec picker
    -- instead, so it does not move with the width of that unseen head: 8 px before the picker, its middle 10 px
    -- above the picker's, which is the middle of the level line and the picker together. That is where Larry put
    -- it by eye on 2026-12-06 (then hung on the head: 10 right, 8 down), worked out from the head's and the
    -- picker's places at that time. The picker is made before it.
    if type(owner) == "table" and owner.chev == tex and owner.icon and owner.GetParent then
      local parent = owner:GetParent()
      local picker = parent and parent._nativeSpecPicker
      -- (not in OneForAll 6.11.0's head, which keeps OneForAll's own layout: see _ofaHead below)
      if picker and not picker._ofaHead then owner:ClearAllPoints(); owner:SetPoint("RIGHT", picker, "LEFT", -8, 10) end
    end
    local specPicker = type(owner) == "table" and not owner._goldButton and owner.arrow == tex and owner.text
    if type(owner) == "table" and (owner._goldButton or specPicker) then
      S.dropdownLook(owner) -- hides this chevron with the button's other art
      if specPicker then
        owner._menuBelow = true -- its menu hangs under it the usual way (see UI.OpenDropDown)
        -- The Gear Planner's head was one line, "Name Level N · [spec]" (GearPlanner.lua:874-876, 1096). It becomes
        -- the head of Blizzard's character window (Larry 2026-12-02): the level strip, and the spec dropdown centred
        -- under it. OneForAll's own line stays in place, unseen, because it still sizes the head from it; the
        -- strip's text is filled whenever it is.
        local _, who = owner:GetPoint(1)
        local head = owner:GetParent()
        local panel = head and head:GetParent()
        if panel and type(who) == "table" and who.SetText then
          panel._nativeSpecPicker = owner
          -- The strip across the top of Blizzard's character window (Camelot/PaperDollFrame.xml
          -- TopBackgroundStripHost and PaperDollLevelInfo): 36 high, the rock background tiled, the inner frame
          -- line along its bottom edge, "Level N Class" in GameFontNormalMed2Outline 2 px below its middle. On its
          -- own frame, a child of the panel, which OneForAll lifts above the backdrop picture and its top fade with
          -- the panel's other parts. The name is not repeated here: in Blizzard's window it is the window title.
          local strip = CreateFrame("Frame", nil, panel)
          strip:SetPoint("TOPLEFT", panel, "TOPLEFT", 5, -5); strip:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -5, -5)
          -- 64 high, not Blizzard's 36: the head holds the spec dropdown too (Larry 2026-12-02). The dropdown's box
          -- art reaches 9 px below its button (to 63 px down); at 54 high the strip ended above it. 64 leaves 6 px
          -- under the box and ends 1 px above the frame art of the first side slots (see SHEET_DROP).
          strip:SetHeight(64)
          local rock = strip:CreateTexture(nil, "ARTWORK")
          rock:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
          rock:SetHorizTile(true); rock:SetVertTile(true); rock:SetAllPoints()
          local line = strip:CreateTexture(nil, "ARTWORK", nil, 1)
          line:SetAtlas("_UI-Frame-InnerTopTile", true); line:SetHorizTile(true)
          line:SetPoint("BOTTOMLEFT", rock, "BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT", rock, "BOTTOMRIGHT")
          -- OneForAll 6.11.0's head is the face and, right of it, three rows starting at one left edge: the name,
          -- "Level N Class", the spec picker; the block is centred in the panel. Here it keeps that layout on the
          -- strip (Larry 2026-12-07: "mirror the formatting of OFA") instead of the centred level line with the
          -- dropdown under it. It is told from the older one-line head by its second text, the name.
          local named
          for _, region in ipairs({ head:GetRegions() }) do
            if region ~= who and region.GetObjectType and region:GetObjectType() == "FontString" then
              local _, relative = region:GetPoint(1)
              if relative == who then
                named = true
                break
              end
            end
          end
          if named then
            owner._ofaHead = true
            -- The rows go 6 px up: the dropdown is 22 high where OneForAll's picker is 18, and its box art reaches
            -- 9 px below it, so the block would end under the strip. The face stays in the strip's middle.
            local point, rel, relPoint, x, y = who:GetPoint(1)
            if point then who:ClearAllPoints(); who:SetPoint(point, rel, relPoint, x or 0, (y or 0) + 6) end
          else
            local levelLine = strip:CreateFontString(nil, "OVERLAY", "GameFontNormalMed2Outline")
            levelLine:SetPoint("TOP", strip, "TOP", 0, -6)
            local setText = who.SetText
            function who:SetText(...)
              setText(self, ...)
              local className, token = UnitClass("player")
              local colour = RAID_CLASS_COLORS and token and RAID_CLASS_COLORS[token]
              local hex = colour and colour.colorStr or "ffffffff"
              levelLine:SetText(string.format("%s %d |c%s%s|r", LEVEL or "Level", UnitLevel("player") or 0, hex, className or ""))
            end
            who:SetAlpha(0)
            owner:ClearAllPoints(); owner:SetPoint("TOP", panel, "TOP", 0, -32)
          end
        end
        owner:SetHeight(22)
        -- its text started at the button's left edge, against the box's edge (seen 2026-12-01); Blizzard's
        -- dropdown starts its text 8 px in (WowStyle1DropdownTemplate Text: TOPLEFT x = 8), and the button grows
        -- by the same
        owner.text:ClearAllPoints(); owner.text:SetPoint("LEFT", owner, "LEFT", 8, 0)
        local setWidth = owner.SetWidth
        function owner:SetWidth(w) setWidth(self, (w or 0) + 30) end
      end
      return
    end
  end
  local kind = name and KIND[name]
  if not kind then return origSetTex(tex, path, ...) end
  if kind == "grey" then
    -- OneForAll's own drawing, without its gold
    origSetTex(tex, path, ...)
    if tex.SetDesaturated then tex:SetDesaturated(true) end
  elseif kind == "none" then
    tex:SetTexture(nil)
  elseif kind == "fill" then
    tex:SetColorTexture(1, 1, 1, 1) -- square and flat; OneForAll's own colour tints it
  elseif kind == "divider" then
    tex:SetAtlas("Options_HorizontalDivider") -- the line under a title in Blizzard's options window (SettingsList)
    -- OneForAll gives its divider art a height of 12 or 14 px (the ornament's room); stretched to that, Blizzard's
    -- thin line became a thick bar (seen 2026-12-02). It keeps the height the art itself has.
    local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("Options_HorizontalDivider")
    local own = (info and info.height and info.height > 0) and info.height or 2
    raw(tex, "SetHeight")(tex, own)
    -- OneForAll's own line runs through the middle of that 12 or 14 px. Where the divider hangs from its top
    -- (TOPLEFT / TOPRIGHT, the Settings sections), the thin line sat at the top of the room, right under the title
    -- (seen 2026-12-02); it is moved down to the middle, where OneForAll's line is. Dividers hung by LEFT / RIGHT
    -- are centred by their anchors already.
    local asked = 12
    tex.SetHeight = function(self, height)
      asked = height or asked
      raw(self, "SetHeight")(self, own)
    end
    -- Three dividers are sized in one call, 16 high (UI/HunterPets.lua: the family and the ability head;
    -- UI/ProfessionRecipes.lua): that went past SetHeight and gave a thick bar (seen 2026-12-06).
    tex.SetSize = function(self, width, height)
      raw(self, "SetWidth")(self, width)
      self:SetHeight(height)
    end
    local setPoint = raw(tex, "SetPoint")
    tex.SetPoint = function(self, point, a, b, c, d)
      if type(point) == "string" and point:find("^TOP") then
        local drop = (asked - own) / 2
        if type(a) == "number" then return setPoint(self, point, a, (b or 0) - drop) end
        return setPoint(self, point, a, b, c, (d or 0) - drop)
      end
      return setPoint(self, point, a, b, c, d)
    end
  elseif kind == "iconring" then
    -- OneForAll's rounded line around an icon (19 uses in 7 files, all through SetTex, stretched over the icon).
    -- Blizzard's item and action buttons frame their icon with UI-Quickslot2: a 64 px file whose square border sits
    -- around a 36 px icon in its middle, so only that middle part is used. Hover: the square button highlight.
    if tex.GetDrawLayer and tex:GetDrawLayer() == "HIGHLIGHT" then
      tex:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    else
      tex:SetTexture("Interface\\Buttons\\UI-Quickslot2")
      tex:SetTexCoord(0.1875, 0.8125, 0.1875, 0.8125)
      tex.SetVertexColor = iconRingColor
    end
  elseif kind == "ring" then
    tex:SetTexture(TOOLTIP_BORDER)
    tex.SetTexCoord, tex.SetVertexColor = ringCoord, ringColor
  else
    local hover = tex.GetDrawLayer and tex:GetDrawLayer() == "HIGHLIGHT"
    tex:SetTexture(hover and BUTTON_HIGHLIGHT or (kind == "plateOn" and BUTTON_DOWN or BUTTON_UP))
    tex.SetTexCoord = plateCoord
    if hover then
      tex:SetBlendMode("ADD")
      tex.SetAlpha = fullAlpha -- OneForAll dims its hover plate to 28 %
    end
  end
end
