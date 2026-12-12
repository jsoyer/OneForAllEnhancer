local _, enhancer = ...
local FLT = enhancer.OneForAll
local Meter, core = enhancer.Meter, enhancer.MeterCore
if not (FLT and FLT.QoL and Meter and core and core.NewWindow) then return end
local Q = FLT.QoL

-- How meter windows hang together, like Details' window groups: a window dragged within 12 px of another one snaps to
-- it (both edges glow while dragging), windows side by side share their height, stacked ones their width, and the
-- title strip above a window counts as part of it. Each window's settings: { id, attach, side, x, y, w, h, locked };
-- attach/side say on which side of which window it hangs, x/y place a window that hangs on none.
local SNAP, TITLE_H, MIN_W = 12, core.TITLE_H, 80
local OPPOSITE = { LEFT = "RIGHT", RIGHT = "LEFT", TOP = "BOTTOM", BOTTOM = "TOP" }
local AXIS = { LEFT = "row", RIGHT = "row", TOP = "column", BOTTOM = "column" }
core.windows, core.list = {}, {} -- the windows by id, and the saved settings of each window in order
local windows = core.windows

function core.Copy(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for k, v in pairs(value) do result[k] = core.Copy(v) end
  return result
end

function core.Save() Q.Set("meterWindows", core.Copy(core.list)) end

function core.ById()
  local byId = {}
  for _, cfg in ipairs(core.list) do byId[cfg.id] = cfg end
  return byId
end

-- Pure helpers on a { [id] = settings } table -------------------------------------------------------------------------

function core.RootId(byId, id)
  local seen = {}
  while byId[id].attach and byId[byId[id].attach] and not seen[id] do
    seen[id] = true
    id = byId[id].attach
  end
  return id
end

-- Makes window id the anchor of its group at x/y: every link on the way to the old anchor turns round, so the
-- windows stay where they are on screen.
function core.Reroot(byId, id, x, y)
  local cfg = byId[id]
  local parentId, side, childId = cfg.attach, cfg.side, id
  cfg.attach, cfg.side, cfg.x, cfg.y = nil, nil, x, y
  while parentId and byId[parentId] do
    local parent = byId[parentId]
    local nextId, nextSide = parent.attach, parent.side
    parent.attach, parent.side, parent.x, parent.y = childId, OPPOSITE[side], nil, nil
    childId, parentId, side = parentId, nextId, nextSide
  end
end

local function linked(byId, a, b, axis)
  local ca, cb = byId[a], byId[b]
  return (ca.attach == b and AXIS[ca.side] == axis) or (cb.attach == a and AXIS[cb.side] == axis)
end

-- Windows side by side with window id (through any chain of side-by-side links) take its height; stacked ones its width.
function core.ShareSize(byId, id)
  local function follow(from, axis, key, value, done)
    for otherId, other in pairs(byId) do
      if not done[otherId] and linked(byId, from, otherId, axis) then
        done[otherId] = true
        other[key] = value
        follow(otherId, axis, key, value, done)
      end
    end
  end
  follow(id, "row", "h", byId[id].h, { [id] = true })
  follow(id, "column", "w", byId[id].w, { [id] = true })
end

function core.ClusterLocked(byId, id)
  local root = core.RootId(byId, id)
  for otherId, other in pairs(byId) do
    if other.locked and core.RootId(byId, otherId) == root then return true end
  end
  return false
end

-- On which side of window b window a would snap: "RIGHT" puts a right of b, and so on; nil when too far away.
-- a and b are { left, right, top, bottom } in screen pixels, top including the title strip.
function core.SnapSide(a, b, distance)
  local beside = a.top > b.bottom and a.bottom < b.top
  local above = a.left < b.right and a.right > b.left
  if beside and math.abs(a.left - b.right) <= distance then return "RIGHT" end
  if beside and math.abs(a.right - b.left) <= distance then return "LEFT" end
  if above and math.abs(a.top - b.bottom) <= distance then return "BOTTOM" end
  if above and math.abs(a.bottom - b.top) <= distance then return "TOP" end
end

-- Frames --------------------------------------------------------------------------------------------------------------

local function place(win)
  local f, cfg = win.frame, win.cfg
  f:SetSize(cfg.w or 160, cfg.h or 75)
  local parent = cfg.attach and windows[cfg.attach]
  if parent then
    local p = parent.frame
    if cfg.side == "LEFT" then f:SetPoint("TOPRIGHT", p, "TOPLEFT", 0, 0)
    elseif cfg.side == "TOP" then f:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, TITLE_H)
    elseif cfg.side == "BOTTOM" then f:SetPoint("TOPLEFT", p, "BOTTOMLEFT", 0, -TITLE_H)
    else f:SetPoint("TOPLEFT", p, "TOPRIGHT", 0, 0) end
  elseif cfg.x and cfg.y then
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cfg.x, cfg.y)
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, -150)
  end
end

-- Places every window again: all anchors are cleared first, so links that just turned round never form a loop.
function core.PlaceAll()
  for _, win in pairs(windows) do win.frame:ClearAllPoints() end
  local byId, depth, order = core.ById(), {}, {}
  for _, cfg in ipairs(core.list) do
    local d, id = 0, cfg.id
    while byId[id].attach and byId[byId[id].attach] and d < #core.list do d, id = d + 1, byId[id].attach end
    depth[cfg.id] = d
    order[#order + 1] = cfg.id
  end
  table.sort(order, function(a, b) if depth[a] ~= depth[b] then return depth[a] < depth[b] end return a < b end)
  for _, id in ipairs(order) do
    if windows[id] then place(windows[id]) end
  end
end

local function rect(frame)
  local left, right, top, bottom = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
  if not (left and right and top and bottom) then return nil end
  return { left = left, right = right, top = top + TITLE_H, bottom = bottom }
end

local function glow(win, side)
  if not win.glow then
    win.glow = win.frame:CreateTexture(nil, "OVERLAY")
    win.glow:SetColorTexture(1, 0.82, 0, 0.9)
  end
  local g, f = win.glow, win.frame
  g:ClearAllPoints()
  if not side then g:Hide(); return end
  if side == "LEFT" or side == "RIGHT" then
    g:SetWidth(3)
    g:SetPoint("TOP", f, "TOP" .. side, 0, TITLE_H)
    g:SetPoint("BOTTOM", f, "BOTTOM" .. side, 0, 0)
  else
    g:SetHeight(3)
    g:SetPoint("LEFT", f, side .. "LEFT", 0, side == "TOP" and TITLE_H or 0)
    g:SetPoint("RIGHT", f, side .. "RIGHT", 0, side == "TOP" and TITLE_H or 0)
  end
  g:Show()
end

-- The window the dragged group's first window would snap to, and on which side of it.
-- shortcut: only the group's first window snaps, not its other windows; enough for the usual row of two or three.
local function candidate(root)
  local mine = rect(root.frame)
  if not mine then return nil end
  local byId = core.ById()
  for _, cfg in ipairs(core.list) do
    local other = windows[cfg.id]
    if other and core.RootId(byId, cfg.id) ~= root.cfg.id then
      local theirs = rect(other.frame)
      local side = theirs and core.SnapSide(mine, theirs, SNAP)
      if side then return other, side end
    end
  end
end

local function clearGlow()
  for _, win in pairs(windows) do glow(win, nil) end
end

-- One frame drives the live parts: the snap preview while dragging and the size while resizing.
local driver = CreateFrame("Frame")
local dragging, resizing, elapsed = nil, nil, 0
driver:Hide()
driver:SetScript("OnUpdate", function(_, delta)
  if resizing then return resizing.update() end
  elapsed = elapsed + delta
  if not dragging or elapsed < 0.015 then return end
  elapsed = 0
  clearGlow()
  local target, side = candidate(dragging)
  if target then
    glow(dragging, OPPOSITE[side])
    glow(target, side)
  end
end)

-- Keeping windows on screen, like Details: a window can't leave the game window, its title strip included. While a
-- group is dragged, its first window's clamp area grows to cover the whole group, so no window of it slides off.
-- frame and group are { left, right, top, bottom }; returns SetClampRectInsets' left, right, top, bottom, which is
-- simply how far each edge of the group lies from the same edge of the frame.
function core.ClampInsets(frame, group)
  return group.left - frame.left, group.right - frame.right, group.top - frame.top, group.bottom - frame.bottom
end

function core.ApplyClamp(win)
  local on = Q.Get("meterClampToScreen") and true or false
  win.frame:SetClampedToScreen(on)
  win.frame:SetClampRectInsets(0, 0, TITLE_H, 0)
end

local function clampGroup(root)
  if not Q.Get("meterClampToScreen") then return end
  local f = root.frame
  local frame = { left = f:GetLeft(), right = f:GetRight(), top = f:GetTop(), bottom = f:GetBottom() }
  if not (frame.left and frame.right and frame.top and frame.bottom) then return end
  -- the box around every window of the group (the anchor window is one of them), title strips included
  local box
  local byId = core.ById()
  for id, other in pairs(windows) do
    local r = core.RootId(byId, id) == root.cfg.id and rect(other.frame)
    if r and box then
      box = { left = math.min(box.left, r.left), right = math.max(box.right, r.right),
        top = math.max(box.top, r.top), bottom = math.min(box.bottom, r.bottom) }
    elseif r then
      box = r
    end
  end
  f:SetClampRectInsets(core.ClampInsets(frame, box))
end

function core.DragStart(win)
  local byId = core.ById()
  if core.ClusterLocked(byId, win.cfg.id) then return end
  dragging = windows[core.RootId(byId, win.cfg.id)]
  clampGroup(dragging)
  dragging.frame:StartMoving()
  driver:Show()
end

function core.DragStop()
  local win = dragging
  if not win then return end
  dragging = nil
  driver:Hide()
  clearGlow()
  win.frame:StopMovingOrSizing()
  core.ApplyClamp(win)
  local target, side = candidate(win)
  local cfg = win.cfg
  if target then
    cfg.attach, cfg.side, cfg.x, cfg.y = target.cfg.id, side, nil, nil
    -- the dropped window takes the size of the one it joins, like in Details
    core.ShareSize(core.ById(), target.cfg.id)
  else
    cfg.x, cfg.y = win.frame:GetLeft(), win.frame:GetTop()
  end
  core.PlaceAll()
  core.Save()
end

-- Breaks every link of a window: it and the windows hanging on it stay where they are.
function core.Ungroup(win)
  for _, other in pairs(windows) do
    if other.cfg.attach == win.cfg.id or other == win then
      local cfg = other.cfg
      cfg.x, cfg.y, cfg.attach, cfg.side = other.frame:GetLeft(), other.frame:GetTop(), nil, nil
    end
  end
  core.PlaceAll()
  core.Save()
end

function core.IsGrouped(win)
  if win.cfg.attach and windows[win.cfg.attach] then return true end
  for _, other in pairs(windows) do
    if other.cfg.attach == win.cfg.id then return true end
  end
  return false
end

-- Resizing from a bottom corner ("RIGHT" or "LEFT"): Shift changes only the width, Alt only the height. The window
-- becomes its group's anchor first, so its top edge stays put, and its neighbours take the new height or width.
function core.SizeStart(win, corner)
  if win.cfg.locked or not GetCursorPosition then return end
  local frame, cfg = win.frame, win.cfg
  local x0, y0, w0, h0 = frame:GetLeft(), frame:GetTop(), frame:GetWidth(), frame:GetHeight()
  if not (x0 and y0) then return end
  core.Reroot(core.ById(), cfg.id, x0, y0)
  core.PlaceAll()
  local scale = frame:GetEffectiveScale()
  local cx, cy = GetCursorPosition()
  resizing = { win = win, update = function()
    if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return core.SizeStop() end
    local nx, ny = GetCursorPosition()
    local dx, dy = (nx - cx) / scale, (ny - cy) / scale
    if IsShiftKeyDown and IsShiftKeyDown() then dy = 0 end
    if IsAltKeyDown and IsAltKeyDown() then dx = 0 end
    if corner == "LEFT" then dx = -dx end
    cfg.w, cfg.h = math.max(MIN_W, w0 + dx), math.max(core.ROW_H, h0 - dy)
    if corner == "LEFT" then cfg.x = x0 + w0 - cfg.w end
    core.ShareSize(core.ById(), cfg.id)
    core.PlaceAll()
  end }
  driver:Show()
end

function core.SizeStop()
  if not resizing then return end
  local cfg = resizing.win.cfg
  resizing = nil
  driver:Hide()
  cfg.w, cfg.h = math.floor(cfg.w + 0.5), math.floor(cfg.h + 0.5)
  core.ShareSize(core.ById(), cfg.id)
  core.PlaceAll()
  core.Save()
end

function core.IsResizing(win) return resizing and resizing.win == win end
