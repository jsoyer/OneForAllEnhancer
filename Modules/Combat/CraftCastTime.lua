local _, enhancer = ...
local FLT = enhancer.OneForAll
local Q = FLT and FLT.QoL
local view = enhancer.CraftCastTimeView
enhancer.CraftCastTimeView = nil
if not (Q and Q.Get and Q.On and view and UnitCastingInfo and GetTime and CreateFrame and C_Timer and C_Timer.After) then return end

local key = "craftCastTime"
local bar, events, finish, extra, spell, elapsed
local function secret(v)
  return issecretvalue and issecretvalue(v)
end

local function stop()
  if not finish then return end
  finish = nil
  events:SetScript("OnUpdate", nil)
  view.hide()
end

local function update()
  local left = finish - GetTime()
  if left <= 0 then return stop() end
  local total
  if extra > 0 then
    -- CraftLeft is populated only while OneForAll displays its own estimate.
    local X = FLT.QoLExtras
    local n, remaining, id
    if X and X.CraftLeft then n, remaining, id = X.CraftLeft() end
    if not (n and remaining and (not id or not spell or id == spell)) then
      total = math.ceil(left + extra)
    end
  end
  view.draw(bar, left, total)
end

local function tick(_, dt)
  elapsed = elapsed + dt
  if elapsed < 0.1 then return end
  elapsed = elapsed % 0.1
  update()
end

local function refresh()
  local _, _, _, startMS, endMS, trade, _, _, id = UnitCastingInfo("player")
  if secret(trade) or not trade or secret(startMS) or secret(endMS)
      or type(startMS) ~= "number" or type(endMS) ~= "number" or endMS <= startMS then
    return stop()
  end
  local X = FLT.QoLExtras
  local count = X and X.CraftCount and X.CraftCount() or 0
  extra = math.max(0, count - 1) * (endMS - startMS) / 1000
  spell = not secret(id) and id or nil
  finish, elapsed = endMS / 1000, 0
  events:SetScript("OnUpdate", tick)
  update()
end

local function apply()
  if not Q.Get(key) then
    if events then events:UnregisterAllEvents() end
    return stop()
  end
  if not events then
    bar = PlayerCastingBarFrame or CastingBarFrame
    if not (bar and bar.CreateFontString and bar.HookScript) then return end
    bar:HookScript("OnHide", stop)
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", function(_, event)
      if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" then
        refresh()
      else
        stop()
      end
    end)
  end
  for _, suffix in ipairs({"START", "DELAYED", "STOP", "FAILED", "INTERRUPTED"}) do
    events:RegisterUnitEvent("UNIT_SPELLCAST_" .. suffix, "player")
  end
  refresh()
end

Q.On(key, apply)
C_Timer.After(0, apply)
