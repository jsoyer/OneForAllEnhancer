-- Tooltip at mouse: keeps unit frame tooltips at their usual position when OneForAll anchors to the mouse.
local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end

local Q = FLT.QoL
local defaultAnchor = GameTooltip_SetDefaultAnchor
if not (defaultAnchor and Q.SetupTipMouse) then return end

local unitFrames = {
  player = true, pet = true, target = true, targettarget = true, focus = true, focustarget = true,
  party = true, partypet = true, raid = true, raidpet = true, boss = true, arena = true, arenapet = true,
}
local function isUnitFrame(frame)
  if not frame or (frame.IsForbidden and frame:IsForbidden()) then return false end
  local unit = FLT.Str(frame.unit) or FLT.Str(frame.displayedUnit)
  if not unit and frame.GetAttribute then unit = FLT.Str(frame:GetAttribute("unit")) end
  local base = unit and unit:match("^([a-z]+)%d*$")
  return unitFrames[base]
end

local installed
-- Install after OneForAll registers its anchor hook, using the earlier anchor to restore the usual position.
hooksecurefunc(Q, "SetupTipMouse", function()
  if installed or not GameTooltip then return end
  installed = true
  hooksecurefunc(GameTooltip, "SetOwner", function(tooltip) tooltip._ofaMouse = nil end)
  hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tooltip, parent)
    if tooltip ~= GameTooltip or not tooltip._ofaMouse then return end
    if Q.Get("tipMouseNoUnitFrames") and isUnitFrame(parent) then
      tooltip._ofaMouse = nil
      defaultAnchor(tooltip, parent)
    end
  end)
end)
