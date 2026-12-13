local _, enhancer = ...
local FLT = enhancer.OneForAll
if not (FLT and FLT.QoL and FLT.UI and FLT.UI.FramedPanel) then return end
local Q, UI = FLT.QoL, FLT.UI

-- Background opacity of Enhancer windows (settings slider, page:opacity): only the dark background gets see-through,
-- in OneForAll's colours, the way its run tracker does it; text, frame line and buttons stay as they are.
local windows = {} -- { background, setting key (0-100) }, in the order they were made

local function apply(background, key)
  if background and background.SetColor then
    background:SetColor(0.045, 0.045, 0.055, 0.96 * (Q.Get(key) or 100) / 100)
  end
end

-- In place of UI.FramedPanel(frame) for a window whose opacity the setting key controls.
function enhancer.WindowBackground(frame, key)
  local background = UI.FramedPanel(frame)
  if background then windows[#windows + 1] = { background, key } end
  apply(background, key)
  return background
end

function enhancer.ApplyWindowOpacity()
  for _, window in ipairs(windows) do apply(window[1], window[2]) end
end
