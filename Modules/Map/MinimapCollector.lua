local _, enhancer = ...
local FLT = enhancer.OneForAll
if not (FLT and FLT.QoL.Get("enhancedMinimapCollector")) then return end
local L = FLT.L or setmetatable({}, { __index = function(_, k) return k end }) -- (tests without Locales)
local unpack = unpack or table.unpack
local C = enhancer.CollectorCore
if not C then return end
-- The core is shared only while the collector files load.
enhancer.CollectorCore = nil

-- Quality of Life "Collect minimap buttons": the minimap buttons of other addons
-- move into one bar that opens from a free floating "1" button. The button is
-- not tied to the minimap and can be dragged anywhere. Switching it off puts
-- every button back where it was. Blizzard's own minimap elements (tracking,
-- mail, calendar, zoom ...) and map pins are left alone.
-- Setting: QoL "mmCollect"; position: OneForAllDB.qol.mmCollectPos.
-- This file decides which buttons sit in the bar; MinimapCollectorBar.lua draws the bar and its "1" button.

local collected = {}   -- frame -> saved state while it sits in the bar
local hooked = {}      -- frames that already have our OnShow/OnHide hooks
C.collected = collected

-- the real methods, taken from a plain frame (collected buttons get no-op
-- SetPoint/ClearAllPoints so their own addon cannot pull them back)
local probe = CreateFrame("Frame")
local realSetPoint, realClearAllPoints = probe.SetPoint, probe.ClearAllPoints
C.realSetPoint, C.realClearAllPoints = realSetPoint, realClearAllPoints
-- also parent, strata and level (6.2.11-beta23, Discord chezzo 17.11.: WIM's own button calls SetParent(Minimap),
-- SetFrameStrata and SetFrameLevel in its UpdatePosition - on start and on every drag - and left the bar)
local realSetParent, realSetStrata, realSetLevel = probe.SetParent, probe.SetFrameStrata, probe.SetFrameLevel
local function noop() end

-- names of Blizzard minimap parts and of map pins, never collected
local SKIP_PREFIX = {
  "MiniMap", "Minimap", "GameTimeFrame", "TimeManager", "QueueStatus", "GarrisonLandingPage",
  "ExpansionLandingPage", "LFGMinimap", "BattlefieldMinimap", "AddonCompartment", "HelpOpenWeb",
  "FeedbackUIButton", "OneForAll",
}
-- "^TTMinimapButton": TomTom's waypoint pins on the minimap (6.2.5, Discord franknol 10.11.: a waypoint landed in our bar)
local SKIP_WORD = { "Pin", "Questie", "HandyNotes", "GatherMate", "TomTom", "^TTMinimapButton", "Arrow", "Ping", "Blip", "Node",
  "Icon%d+$" }

local qol, db = C.qol, C.db
local layout, startDrag, finishDrag = C.layout, C.startDrag, C.finishDrag
local function enabled() return qol() and qol().Get("mmCollect") and true or false end

-- OneForAll's Quality of Life list "Kept on the minimap" (OneForAllDB.qol.mmKeep[name])
local function kept(name)
  local d = db()
  return d and type(d.mmKeep) == "table" and d.mmKeep[name] and true or false
end

-- a "Minimap..." name is the game's own part only when the game made that global; an addon's button with such a
-- name is collected like any other (the same rule as OneForAll 6.14)
local function blizzardName(name)
  if name:sub(1, 7) ~= "Minimap" and name:sub(1, 7) ~= "MiniMap" then return true end
  return not issecurevariable or issecurevariable(name)
end

local function isCandidate(f)
  if not f or collected[f] or f == C.collector or f == C.bar then return false end
  if f.IsForbidden and f:IsForbidden() then return false end
  local name = f.GetName and f:GetName()
  if type(name) ~= "string" or name == "" then return false end
  if kept(name) then return false end
  if name == "LibDBIcon10_OneForAll" then return false end -- our own (Minimap.lua, with Leatrix Plus)
  if name:find("^LibDBIcon10_") then return true end
  -- D4Lib buttons (MapUtils, ImproveAny ... by D4KiR): "MinimapButton_D4Lib_LibDBIcon_<name>"; they start with
  -- "Minimap" and fell through SKIP_PREFIX (user 25.10.)
  if name:find("^MinimapButton_") and name:find("LibDBIcon", 1, true) then return true end
  local game = blizzardName(name)
  for _, p in ipairs(SKIP_PREFIX) do
    if name:sub(1, #p) == p and (game or (p ~= "Minimap" and p ~= "MiniMap")) then return false end
  end
  for _, w in ipairs(SKIP_WORD) do if name:find(w) then return false end end
  local clickable = (f.IsObjectType and f:IsObjectType("Button"))
    or (f.HasScript and f:HasScript("OnMouseUp") and f:GetScript("OnMouseUp"))
  if not clickable then return false end
  local w, h = f:GetWidth() or 0, f:GetHeight() or 0
  if w < 18 or w > 48 or h < 18 or h > 48 or math.abs(w - h) > 10 then return false end
  return true
end

local function sortedFrames()
  local list = {}
  local d = db()
  local ranks = {}
  for i, name in ipairs(d and d.mmCollectOrder or {}) do ranks[name] = i end
  for f in pairs(collected) do list[#list + 1] = f end
  table.sort(list, function(a, b)
    local an, bn = a:GetName(), b:GetName()
    local ai, bi = ranks[an] or math.huge, ranks[bn] or math.huge
    if ai ~= bi then return ai < bi end
    return an < bn
  end)
  return list
end
C.sortedFrames = sortedFrames

local function rememberOrder()
  local d = db()
  if not d then return end
  local order, known = d.mmCollectOrder or {}, {}
  for _, name in ipairs(order) do known[name] = true end
  for _, button in ipairs(sortedFrames()) do
    local name = button:GetName()
    if not known[name] then order[#order + 1] = name; known[name] = true end
  end
  d.mmCollectOrder = order
end
C.rememberOrder = rememberOrder

local function hookFrame(f)
  if hooked[f] or not f.HookScript then return end
  hooked[f] = true
  f:HookScript("OnShow", function() if collected[f] then layout() end end)
  f:HookScript("OnHide", function() if collected[f] then layout() end end)
end

local function interceptDrag(f, saved)
  saved.scripts = {}
  local function intercept(script, handler)
    if not f:HasScript(script) then return end
    local original = f:GetScript(script)
    local wrapper = function(self, ...) handler(original, self, ...) end
    saved.scripts[script] = { original = original, wrapper = wrapper }
    f:SetScript(script, wrapper)
  end
  intercept("OnMouseDown", function(original, self, button, ...)
    if button == "LeftButton" then saved.suppress = false; startDrag(self) end
    if original then original(self, button, ...) end
  end)
  intercept("OnMouseUp", function(original, self, button, ...)
    if button == "LeftButton" then
      if C.drag and C.drag.button == self then finishDrag(true) end
      if saved.suppress then return end
    end
    if original then original(self, button, ...) end
  end)
  intercept("OnClick", function(original, self, button, down, ...)
    if not original then return end
    if button == "LeftButton" then
      if saved.suppress then return end
      if down and C.drag and C.drag.button == self then C.drag.clickDown = original; return end
      if not down and C.drag and C.drag.button == self then finishDrag(true) end
      if saved.suppress then return end
    end
    original(self, button, down, ...)
  end)
  for _, script in ipairs({ "OnDragStart", "OnDragStop" }) do
    if f:GetScript(script) then
      intercept(script, function(original, self, button, ...)
        if button == "LeftButton" or (not button and (C.drag or saved.suppress)) then return end
        original(self, button, ...)
        layout()
      end)
    end
  end
end

local function collect(f)
  local s = { parent = f:GetParent(), scale = f:GetScale(), strata = f:GetFrameStrata(), level = f:GetFrameLevel(), points = {} }
  -- many buttons (LibDBIcon) fix strata and level; unfix them while they sit in the bar
  if f.IsFrameStrataFixed and f.SetFixedFrameStrata then s.fixedStrata = f:IsFrameStrataFixed(); f:SetFixedFrameStrata(false) end
  if f.IsFrameLevelFixed and f.SetFixedFrameLevel then s.fixedLevel = f:IsFrameLevelFixed(); f:SetFixedFrameLevel(false) end
  for i = 1, (f:GetNumPoints() or 0) do s.points[i] = { f:GetPoint(i) } end
  collected[f] = s
  f.SetPoint, f.ClearAllPoints = noop, noop
  f.SetParent, f.SetFrameStrata, f.SetFrameLevel = noop, noop, noop
  realSetParent(f, C.canvas)
  realSetStrata(f, "MEDIUM"); realSetLevel(f, math.max(C.bar:GetFrameLevel() + 5, f:GetFrameLevel() or 0))
  if f.SetAlpha then f:SetAlpha(1) end
  local size = math.max(f:GetWidth() or 31, f:GetHeight() or 31)
  f:SetScale(size > 0 and math.min(1, 31 / size) or 1)
  hookFrame(f)
  interceptDrag(f, s)
end

local function release(f)
  local s = collected[f]; if not s then return end
  if C.drag and C.drag.button == f then finishDrag(false) end
  collected[f] = nil
  for script, handler in pairs(s.scripts) do
    if f:GetScript(script) == handler.wrapper then f:SetScript(script, handler.original) end
  end
  f.SetPoint, f.ClearAllPoints = nil, nil
  f.SetParent, f.SetFrameStrata, f.SetFrameLevel = nil, nil, nil
  f:SetParent(s.parent or Minimap)
  f:SetScale(s.scale or 1)
  if s.strata then f:SetFrameStrata(s.strata) end
  if s.level then f:SetFrameLevel(s.level) end
  if s.fixedStrata then f:SetFixedFrameStrata(true) end
  if s.fixedLevel then f:SetFixedFrameLevel(true) end
  f:ClearAllPoints()
  for _, p in ipairs(s.points) do pcall(f.SetPoint, f, unpack(p)) end
end

-- nil when a frame has too many children to hand back: map pin addons put thousands of pins on the minimap
local function childrenOf(parent)
  local ok, list = pcall(function() return { parent:GetChildren() } end)
  return ok and list or nil
end

local function eachCandidate(visit)
  for _, parent in pairs({ Minimap, MinimapBackdrop, MinimapCluster }) do
    if type(parent) == "table" and parent.GetChildren then
      for _, f in ipairs(childrenOf(parent) or {}) do
        if isCandidate(f) then visit(f) end
      end
    end
  end
  -- LibDBIcon's own list also finds its buttons that no longer sit on the minimap
  local ldb = LibStub and LibStub("LibDBIcon-1.0", true)
  if ldb and type(ldb.objects) == "table" then
    for _, f in pairs(ldb.objects) do
      if type(f) == "table" and isCandidate(f) then visit(f) end
    end
  end
end

local function exclusions()
  local list = qol() and qol().Get("mmExcludedButtons")
  return type(list) == "table" and list or {}
end

-- The picture of a minimap button for the exclusions list, as |T...|t text.
-- Its icon is the button's .icon / .Icon, else its normal texture, else the first picture it draws on its ARTWORK
-- layer: buttons built by hand (background, icon, ring as three unnamed textures) name none of them and showed a
-- question mark. A picture that is one cell of a sheet keeps that cell (its texture coordinates).
local function usable(texture)
  return type(texture) == "number" or (type(texture) == "string" and texture ~= "" and not texture:find("[|:]"))
end
local function iconMarkup(f)
  local icon
  if f ~= true then
    icon = f.icon or f.Icon
    if type(icon) ~= "table" and type(icon) ~= "userdata" then icon = nil end
    icon = icon or (f.GetNormalTexture and f:GetNormalTexture())
    if not (icon and icon.GetTexture and usable(icon:GetTexture())) then
      icon = nil
      for _, region in ipairs({ f:GetRegions() }) do
        if region.GetObjectType and region:GetObjectType() == "Texture" and region:GetDrawLayer() == "ARTWORK"
          and usable(region:GetTexture()) then icon = region; break end
      end
    end
  end
  if not icon then return "|TInterface\\Icons\\INV_Misc_QuestionMark:16:16|t" end
  local texture = icon:GetTexture()
  local l, t, _, b, r = 0, 0, 0, 1, 1
  if icon.GetTexCoord then l, t, _, b, r = icon:GetTexCoord() end -- UL x, UL y, LL x, LL y, UR x
  if type(l) ~= "number" or type(r) ~= "number" or type(t) ~= "number" or type(b) ~= "number"
    or (l == 0 and r == 1 and t == 0 and b == 1) or l >= r or t >= b then
    return ("|T%s:16:16|t"):format(texture)
  end
  -- the cell as pixels of a 1024 x 1024 sheet: only the proportions count
  return ("|T%s:16:16:0:0:1024:1024:%d:%d:%d:%d|t"):format(texture, l * 1024 + 0.5, r * 1024 + 0.5, t * 1024 + 0.5, b * 1024 + 0.5)
end

function FLT.MinimapCollectorOptions()
  local excluded, names = exclusions(), {}
  for name, checked in pairs(excluded) do
    if type(name) == "string" and checked == true then names[name] = true end
  end
  for f in pairs(collected) do names[f:GetName()] = f end
  eachCandidate(function(f) names[f:GetName()] = f end)

  local options = {}
  for name, f in pairs(names) do
    local label = name:match("^LibDBIcon10_(.+)") or name:match("^MinimapButton_.*LibDBIcon_(.+)") or name
    options[#options + 1] = {
      key = name, label = ("%s %s"):format(iconMarkup(f), (label:gsub("|", "||"))),
      checked = excluded[name] == true, sortName = label:lower(),
    }
  end
  table.sort(options, function(a, b)
    if a.sortName == b.sortName then return a.key < b.key end
    return a.sortName < b.sortName
  end)
  return options
end

local function scan()
  if not enabled() or not C.bar then return end
  local excluded, changed = exclusions(), false
  for f in pairs(collected) do
    if excluded[f:GetName()] or kept(f:GetName()) then release(f); changed = true end
  end
  eachCandidate(function(f)
    if not excluded[f:GetName()] then collect(f); changed = true end
  end)
  if changed then rememberOrder(); layout() end
end
C.scan = scan

-- switch on / off (also called after login and when our own minimap button is made)
function FLT.MinimapCollectorRefresh()
  local own = FLT.minimapButton
  local ldbi = FLT.ldbIcon -- the LibDBIcon button for Leatrix Plus (Minimap.lua): replaces ours
  if enabled() then
    C.create()
    C.collector:Show()
    if own then own:Hide() end
    if ldbi then pcall(ldbi.Hide, ldbi, "OneForAll") end
    scan()
  else
    if C.bar then C.bar:Hide() end
    if C.collector then C.collector:Hide() end
    for _, f in ipairs(sortedFrames()) do release(f) end
    -- QoL "mmHide" (5.7.3, user 23.10., off by default): no button of ours at the minimap; OneForAll stays
    -- reachable from the game's AddOns list at the minimap and /ofa. With the collector on, its button stays.
    local show = not (qol() and qol().Get("mmHide"))
    if ldbi then
      if own then own:Hide() end
      pcall(show and ldbi.Show or ldbi.Hide, ldbi, "OneForAll")
    elseif own then own:SetShown(show) end
  end
end

-- /ofa buttons: what the collector found (for bug reports)
function FLT.PrintMinimapCollector()
  local say = FLT.Msg or print
  local bar = C.bar
  if not bar then say(L["Minimap button collector is off."]); return end
  say(("Collector bar: strata %s, level %d, shown %s"):format(bar:GetFrameStrata(), bar:GetFrameLevel(), tostring(bar:IsShown())))
  for _, f in ipairs(sortedFrames()) do
    local p, _, _, x, y = f:GetPoint(1)
    say(("  %s: shown %s, alpha %.2f, strata %s, level %d, scale %.2f, point %s %.0f %.0f, parent ok %s"):format(
      f:GetName() or "?", tostring(f:IsShown()), f:GetAlpha() or 0, f:GetFrameStrata() or "?", f:GetFrameLevel() or 0,
      f:GetScale() or 0, tostring(p), x or 0, y or 0, tostring(f:GetParent() == C.canvas)))
  end
end

function FLT.ResetMinimapCollector()
  local d = db(); if d then d.mmCollectPos = nil end
  if C.collector then C.placeCollector(); if C.bar:IsShown() then layout() end end
end

-- buttons of other addons appear at different times after login: look again a few times
local function safeScan() FLT.SafeCall("OneForAllEnhancer.Collector", scan) end
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("DISPLAY_SIZE_CHANGED")
local pending = false
local function onEventSafe(_, event)
  if event == "PLAYER_LOGIN" then
    if C_Timer and C_Timer.After then
      C_Timer.After(1, FLT.MinimapCollectorRefresh)
      C_Timer.After(5, safeScan)
      C_Timer.After(15, safeScan)
    else
      FLT.MinimapCollectorRefresh()
    end
  elseif event == "DISPLAY_SIZE_CHANGED" then
    if C.bar and C.bar:IsShown() then layout() end
  elseif event == "ADDON_LOADED" and enabled() and C.collector and not pending and C_Timer and C_Timer.After then
    pending = true
    C_Timer.After(2, function() pending = false; safeScan() end)
  end
end
ev:SetScript("OnEvent", function(...) FLT.SafeCall("OneForAllEnhancer.Collector", onEventSafe, ...) end)

if FLT.QoL and FLT.QoL.On then
  FLT.QoL.On("mmCollect", FLT.MinimapCollectorRefresh); FLT.QoL.On("mmHide", FLT.MinimapCollectorRefresh)
  FLT.QoL.On("mmExcludedButtons", safeScan)
  FLT.QoL.On("mmCollectButtonSize", function()
    C.applyButtonSize()
    if C.bar and C.bar:IsShown() then layout() end
  end)
  FLT.QoL.On("mmDir", function() if C.bar and C.bar:IsShown() then layout() end end)
  FLT.QoL.On("mmCollectBorderColor", C.applyBorderColor)
  FLT.QoL.On("mmCollectBackColor", C.applyBackColor)
  FLT.QoL.On("mmCollectBorder", C.applyBarParts); FLT.QoL.On("mmCollectBack", C.applyBarParts)
end
-- OneForAll's "Kept on the minimap" list puts a button back into the bar: its own collector is idle, so rescan ours
if FLT.MinimapCollectorUnkeep then hooksecurefunc(FLT, "MinimapCollectorUnkeep", safeScan) end
