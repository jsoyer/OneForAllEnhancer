local _, enhancer = ...
local FLT = enhancer.OneForAll
local Q = FLT and FLT.QoL
if not (Q and Q.Get and Q.On and FLT.L and hooksecurefunc and C_Timer and C_Timer.After) then return end

local L = FLT.L
local enabled, attached
-- UpdateDuration runs every frame. Only inspect the tooltip of the hovered buff,
-- and remember the exact line we edited so a Blizzard refresh always wins.
local hours = { Stunde = true, Stunden = true, Std = true, hour = true, hours = true,
  hr = true, hrs = true, h = true, heure = true, heures = true, hora = true, horas = true,
  ["ч"] = true, ["час"] = true, ["часа"] = true, ["часов"] = true }
-- the word some languages put before the time ("Noch 2 Stunden"); a description line never matches as a whole
local lead = { [""] = true, Noch = true, Quedan = true, Queda = true, Restam = true, Resta = true,
  ["Осталось:"] = true, ["Осталось"] = true }
local owner, line, original, rendered, lastMinutes
local function secret(value)
  return issecretvalue and issecretvalue(value)
end
local function clear()
  if line then
    local text = line:GetText()
    if not secret(text) and text == rendered then line:SetText(original) end
  end
  owner, line, original, rendered, lastMinutes = nil, nil, nil, nil, nil
end
local function updateTooltip(button, minutes)
  if not GameTooltip or not GameTooltip.GetOwner or GameTooltip:GetOwner() ~= button then
    if owner == button then clear() end
    return
  end
  if line then
    local text = line:GetText()
    if owner == button and not secret(text) and text == rendered and minutes == lastMinutes then return end
    clear()
  end
  for i = GameTooltip:NumLines(), 2, -1 do
    local label = _G["GameTooltipTextLeft" .. i]
    local text = label and label:GetText()
    if not secret(text) and type(text) == "string" then
      local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\194\160", " ")
      local before, unit, rest = plain:match("^%s*([^%d]-)%s*%d+%s*([^%s%.]+)%.?%s*(.-)%s*$")
      if hours[unit] and lead[before] and (rest == "" or rest == "remaining" or rest == "verbleibend"
          or rest == "restantes" or rest == "restante" or rest == "restants") then
        owner, line, original, lastMinutes = button, label, text, minutes
        rendered = text .. " " .. L["(%d min)"]:format(minutes)
        line:SetText(rendered)
        return
      end
    end
  end
end

local minutesFor = {} -- buff button -> minutes it shows (the pool is fixed, so nothing piles up)
local function showMinutes(button, seconds)
  if not enabled or button.isExample or button.auraType ~= "Buff" or button.unit ~= "player"
      or secret(seconds) or type(seconds) ~= "number" or seconds < 3600 or seconds >= math.huge then
    minutesFor[button] = nil
    if owner == button then clear() end
    return
  end
  local minutes = math.ceil(seconds / 60)
  minutesFor[button] = minutes
  updateTooltip(button, minutes)
  local label = button.Duration
  if label and label:IsShown() then
    label:SetFormattedText(L["%d min"], minutes)
  end
end

-- Forever creates the full button pool on load. Blizzard refreshes the text
-- every frame, so switching off restores its own formatting on the next draw.
local function apply()
  enabled = Q.Get("buffMinutes")
  if not enabled then clear(); return end
  if attached then return end
  local buttons = BuffFrame and BuffFrame.auraFrames
  if not buttons then return end
  for _, button in ipairs(buttons) do
    if button.UpdateDuration then
      hooksecurefunc(button, "UpdateDuration", showMinutes)
      attached = true
    end
  end
end

-- The buff button rebuilds its tooltip after UpdateDuration, which put Blizzard's line back every time:
-- add the minutes again once the tooltip is built.
local function afterTooltip(tooltip)
  if not enabled or tooltip ~= GameTooltip then return end
  local button = tooltip:GetOwner()
  if minutesFor[button] then updateTooltip(button, minutesFor[button]) end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
    and Enum.TooltipDataType.UnitAura then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.UnitAura, afterTooltip)
elseif GameTooltip then
  for _, method in ipairs({ "SetUnitAura", "SetUnitBuff" }) do
    if GameTooltip[method] then hooksecurefunc(GameTooltip, method, afterTooltip) end
  end
end

Q.On("buffMinutes", apply)
C_Timer.After(0, apply)
