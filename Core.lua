local addon, enhancer = ...
local FLT = OneForAll
if not (FLT and FLT.QoL and FLT.QoL.DEFAULTS and FLT.UI and FLT.SafeCall) then
  if GetLocale and GetLocale() == "ruRU" then
    print("Не удалось запустить OneForAll Enhancer. Настройки и интерфейс OneForAll недоступны.")
  else
    print("OneForAll Enhancer could not start. OneForAll's settings and UI are unavailable.")
  end
  return
end
enhancer.OneForAll = FLT

local Q = FLT.QoL
local defaults = {
  playerTooltipTalents = true,
  gatheringSkillRequirements = false,
  shareGroupLanguage = true,
  showGroupLanguage = true,
  questRewardVendorPrices = true,
  nearbyRareAlerts = false,
  bagnonBlizzardStyleSort = false,
  bagnonAltClickLock = false,
  bagnonLockIcons = true,
  tipMouseNoFade = false, tipMouseNoUnitFrames = false,
  healBotLowRank = false,
  lootFeedTextStyle = "standard",
  lootFeedStyling = true,
  trainerSpellEnhancements = true,
  bookAlertDisableButton = true,
  dungeonQuestLinks = true,
  transportPinLinks = true,
  infoBarRates = true,
  enhancedMinimapCollector = true,
  autoMinimapTracking = false, autoMinimapTrackingSpell = 2383,
  russianContentNames = true,
  mmCollectButtonSize = 100,
  chatScrollback = false, chatScrollbackLines = 200, hideCombatLog = false,
  wishlistOverview = true, wishlistGroupSources = true, wishlistPopout = false, wishlistAuctionatorSync = false,
  mmExcludedButtons = {}, mapFadeWhileMoving = true,
  nearbyTransportTimers = true, mapTransportTimers = true,
  shareTransportTimers = true,
  lmFlightStatus = true, lmFlightTooltipColor = true,
  lmFlightKnownColor = { 0.3, 1, 0.3 },
  lmFlightLockedColor = { 1, 0.45, 0.45 },
  lmFlightUnknownColor = { 0.8, 0.8, 0.8 },
}
for key, value in pairs(defaults) do Q.DEFAULTS[key] = value end

-- Suppress OneForAll's collector callbacks while Enhancer runs its collector.
if Q.Get("enhancedMinimapCollector") then
  local safeCall = FLT.SafeCall
  function FLT.SafeCall(tag, fn, ...)
    if tag == "Collector" then return end
    return safeCall(tag, fn, ...)
  end
end

SLASH_ONEFORALL_ENHANCER1 = "/ofaenhancer"
SlashCmdList.ONEFORALL_ENHANCER = function()
  local version = C_AddOns and C_AddOns.GetAddOnMetadata(addon, "Version")
  FLT:OpenPanel("qol")
  if enhancer.settingsAttached then
    FLT.UI.QoLSelect("enhancer")
    print(FLT.L["OneForAll Enhancer %s loaded. Settings opened."]:format(version or ""))
  else
    print(FLT.L["OneForAll Enhancer %s loaded. Quality of Life settings did not attach."]:format(version or ""))
  end
end

local lastBagUpdate

local events = CreateFrame("Frame")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_CLOSED")
events:SetScript("OnEvent", function(_, event)
  local restocking = FLT.Restocking
  if event == "BAG_UPDATE" then
    lastBagUpdate = GetTime()
  elseif event == "MERCHANT_CLOSED" then
    events:UnregisterEvent("BAG_UPDATE")
    restocking.Close()
  else
    -- Let the release's junk-sale ticker finish updating bags before buying.
    lastBagUpdate = GetTime()
    events:RegisterEvent("BAG_UPDATE")
    restocking.Open(IsShiftKeyDown and IsShiftKeyDown(), function()
      return not Q.Get("sellJunk") or GetTime() - lastBagUpdate >= 0.5
    end)
  end
end)
