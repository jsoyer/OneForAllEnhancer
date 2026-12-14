local _, enhancer = ...
local FLT = enhancer.OneForAll
local Meter, core = enhancer.Meter, enhancer.MeterCore
if not (FLT and FLT.QoL and Meter and core) then return end
local Q = FLT.QoL

-- When the meter clears itself: on logout, login, reload, or on entering a dungeon or raid with another instance ID
-- than the last one. Dying and running back into the same dungeon keeps the numbers.

-- A logout is told apart from a reload (both fire PLAYER_LOGOUT) by the Logout/Quit call that starts it.
local leaving = false
function core.LeaveRequested() leaving = true end
function core.LeaveCancelled() leaving = false end

-- Returns true when the meter was cleared.
function core.OnLogout()
  if not (leaving and Q.Get("meterResetLogout")) then return false end
  Q.Set("meterResetPending", true) -- the server may drop the call while the client closes
  -- Details wraps the reset and would destroy segments already queued for saving.
  if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Details") then return false end
  Meter.Reset()
  return true
end

function core.OnEnterWorld(isLogin, isReload)
  local reset = false
  if isLogin and (Q.Get("meterResetLogin") or (Q.Get("meterResetPending") and Q.Get("meterResetLogout"))) then
    reset = true
  end
  if isReload and Q.Get("meterResetReload") then reset = true end
  if isLogin then Q.Set("meterResetPending", false) end
  local inside, kind = false, nil
  if IsInInstance then inside, kind = IsInInstance() end
  if inside and (kind == "party" or kind == "raid") and GetInstanceInfo then
    local id = select(8, GetInstanceInfo())
    if id and id ~= Q.Get("meterLastInstanceID") then
      Q.Set("meterLastInstanceID", id)
      if Q.Get("meterResetDungeon") then reset = true end
    end
  end
  if reset then Meter.Reset() end
  return reset
end

if hooksecurefunc then
  for _, entry in ipairs({ { "Logout", Logout }, { "Quit", Quit }, { "ForceQuit", ForceQuit } }) do
    if type(entry[2]) == "function" then hooksecurefunc(entry[1], core.LeaveRequested) end
  end
  if type(CancelLogout) == "function" then hooksecurefunc("CancelLogout", core.LeaveCancelled) end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event, isLogin, isReload)
  if event == "PLAYER_LOGOUT" then core.OnLogout() else core.OnEnterWorld(isLogin, isReload) end
end)
