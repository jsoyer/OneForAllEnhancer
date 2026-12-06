local _, enhancer = ...
local FLT = enhancer.OneForAll
if not (FLT and FLT.QoL and FLT.QoL.On and CreateFrame and InCombatLockdown
    and GetLFGRoles and SetLFGRoles and GetLFGMode and LE_LFG_CATEGORY_LFD) then return end

local Q = FLT.QoL
local browser
local pending = Q.Get("defaultDungeonRoleEnabled")

local function apply()
  if not (pending and browser and browser:IsVisible()) or InCombatLockdown() then return end
  if GetLFGMode(LE_LFG_CATEGORY_LFD) then return end

  local role = Q.Get("defaultDungeonRole")
  local tank, healer, damage = role == "TANK", role == "HEALER", role == "DAMAGER"
  local button = tank and LFDQueueFrameRoleButtonTank
      or healer and LFDQueueFrameRoleButtonHealer
      or damage and LFDQueueFrameRoleButtonDPS
  if not (button and button:IsEnabled()) or button.permDisabled
      or (button.lockedIndicator and button.lockedIndicator:IsShown()) then return end

  local leader, currentTank, currentHealer, currentDamage = GetLFGRoles()
  if tank ~= currentTank or healer ~= currentHealer or damage ~= currentDamage then
    if SetLFGRoles(leader, tank, healer, damage) == false then return end
  end
  pending = false
end

local function update()
  pending = Q.Get("defaultDungeonRoleEnabled")
  apply()
end

local function attach()
  if not LFDQueueFrame then return end
  browser = LFDQueueFrame
  browser:HookScript("OnShow", apply)
  apply()
  return true
end

Q.On("defaultDungeonRoleEnabled", update)
Q.On("defaultDungeonRole", update)

if not attach() then
  local events = CreateFrame("Frame")
  events:RegisterEvent("ADDON_LOADED")
  events:SetScript("OnEvent", function(self)
    if attach() then self:UnregisterEvent("ADDON_LOADED") end
  end)
end
