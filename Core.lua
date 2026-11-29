local addon, enhancer = ...
local FLT = OneForAll
if not (FLT and FLT.QoL and FLT.QoL.DEFAULTS and FLT.UI and FLT.SafeCall) then
  print("OneForAll Enhancer could not start. OneForAll's settings and UI are unavailable.")
  return
end
enhancer.OneForAll = FLT

local Q = FLT.QoL
local defaults = {
  playerTooltipTalents = true,
  questRewardVendorPrices = true,
  chatScrollback = false, chatScrollbackLines = 200,
  wishlistGroupSources = true, wishlistPopout = false,
  mmExcludedButtons = {}, mapFogTint = false, mapFadeWhileMoving = true,
  lmFlightStatus = true, lmFlightTooltipColor = true,
  lmFlightKnownColor = { 0.3, 1, 0.3 },
  lmFlightLockedColor = { 1, 0.45, 0.45 },
  lmFlightUnknownColor = { 0.8, 0.8, 0.8 },
}
for key, value in pairs(defaults) do Q.DEFAULTS[key] = value end

-- Suppress OneForAll's collector callbacks while Enhancer runs its collector.
local safeCall = FLT.SafeCall
function FLT.SafeCall(tag, fn, ...)
  if tag == "Collector" then return end
  return safeCall(tag, fn, ...)
end

SLASH_ONEFORALL_ENHANCER1 = "/ofaenhancer"
SlashCmdList.ONEFORALL_ENHANCER = function()
  local version = C_AddOns and C_AddOns.GetAddOnMetadata(addon, "Version")
  FLT:OpenPanel("qol")
  if enhancer.settingsAttached then
    FLT.UI.QoLSelect("restocking")
    print("OneForAll Enhancer " .. (version or "") .. " loaded. Restocking opened.")
  else
    print("OneForAll Enhancer " .. (version or "") .. " loaded. Quality of Life settings did not attach.")
  end
end

local lastSale
if UseContainerItem or (C_Container and C_Container.UseContainerItem) then
  local function itemUsed()
    if MerchantFrame and MerchantFrame:IsShown() then lastSale = GetTime() end
  end
  if UseContainerItem then hooksecurefunc("UseContainerItem", itemUsed) end
  if C_Container and C_Container.UseContainerItem then
    hooksecurefunc(C_Container, "UseContainerItem", itemUsed)
  end
end

local events = CreateFrame("Frame")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_CLOSED")
events:SetScript("OnEvent", function(_, event)
  local restocking = FLT.Restocking
  if event == "MERCHANT_CLOSED" then
    restocking.Close()
  else
    -- Let the release's 0.15 s junk-sale ticker finish using merchant inventory.
    lastSale = GetTime()
    restocking.Open(IsShiftKeyDown and IsShiftKeyDown(), function()
      return not Q.Get("sellJunk") or GetTime() - lastSale >= 0.5
    end)
  end
end)
