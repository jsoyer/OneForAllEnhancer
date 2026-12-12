local _, enhancer = ...
local FLT = enhancer.OneForAll
local T = enhancer.TransportCore
if not (FLT and T) then return end
-- The core is shared only while the transport files load.
enhancer.TransportCore = nil

-- Transport timers: the panel rows, the half-second tick, events and settings. The parts live in
-- TransportSightings (core), TransportRide, TransportMapTimers and TransportSharing.
local Q, L, UI = FLT.QoL, FLT.L, FLT.UI
local data, view, stops = T.data, T.view, T.stops
local lifts, comms, sync, api, measurements = T.lifts, T.comms, T.sync, T.api, T.measurements
local nearbyKey, mapKey, liftKey, shareKey = T.nearbyKey, T.mapKey, T.liftKey, T.shareKey
local dockPeerKey, discoverKey = T.dockPeerKey, T.discoverKey
local realmKeys, realmSightings, sharedSightings = T.realm.Keys, T.realmSightings, T.sharedSightings
local fresh, peerEnabled, countdown, countdownText = T.fresh, T.peerEnabled, T.countdown, T.countdownText
local allowed, distance, position = T.allowed, T.distance, T.position
local destinationName, preferTram, refreshMap = T.destinationName, T.preferTram, T.refreshMap
local clockTime, range = T.clockTime, T.range

SLASH_ONEFORALL_ENHANCER_TRANSPORTDEBUG1 = "/ofatransportdebug"
SlashCmdList.ONEFORALL_ENHANCER_TRANSPORTDEBUG = function(message)
  local command = (message or ""):match("^%s*(%a*)"):lower()
  if command == "on" then
    T.debugLog, T.debugState, T.debugSources = {}, nil, {}
    T.trace(("Started (nearby=%s, map=%s, sharing=%s)"):format(
      tostring(Q.Get(nearbyKey)), tostring(Q.Get(mapKey)), tostring(Q.Get(shareKey))))
    print("OFA transport debug on. Use /ofatransportdebug show after the ride.")
  elseif command == "off" then
    T.debugLog, T.debugState = nil, nil
    print("OFA transport debug off.")
  elseif T.debugLog then
    for _, line in ipairs(T.debugLog) do print("OFA transport: " .. line) end
  else
    print("Start with /ofatransportdebug on before boarding.")
  end
end

local icons = { ship = "landmark_ship", tram = "landmark_tram", zeppelin = "landmark_zeppelin", skycutter = "landmark_zeppelin" }
local function showTransportRow(index, stop, message, progress)
  view.Row(index, UI.ASSET_ROOT .. icons[stop.route.vehicle], destinationName(stop, message ~= nil), message, progress)
end

local function refreshNearby(at, taxi, faction, saved, now, peers)
  local count = 0
  local missing = {}
  local ride = T.ride
  local aboard = ride and ride.certain
  if Q.Get(nearbyKey) and aboard then
    local elapsed = GetTime() - ride.origin.clock
    count = 1
    showTransportRow(count, aboard, countdownText(aboard.trip - elapsed, false, false), math.min(1, elapsed / aboard.trip))
  elseif Q.Get(nearbyKey) and at and not FLT.IsSecret(taxi) and not taxi then
    local tram, tramTime, tramProgress, tramLeft, tramDocked
    for _, stop in ipairs(stops) do
      if allowed(stop, faction) and distance(stop.pier, at) <= (stop.route.track and 110 or range) then
        local message, progress, left, docked = countdown(stop, saved, now, peers)
        if stop.route.track then
          if not tram or preferTram(tramLeft, tramDocked, left, docked) then
            tram, tramTime, tramProgress, tramLeft, tramDocked = stop, message, progress, left, docked
          end
        else
          if not message then missing[stop.route.wire] = true end
          if not clockTime then
            count = count + 1
            showTransportRow(count, stop, message, progress)
          end
        end
      end
    end
    if tram then
      count = count + 1
      if not tramTime then missing[tram.route.wire] = true end
      showTransportRow(count, tram, tramTime, tramProgress)
    end
  end
  if lifts and Q.Get(liftKey) and not FLT.IsSecret(taxi) and not taxi then
    local name, left, docked = lifts.AtLanding(at, GetTime())
    if name then
      count = count + 1
      view.Row(count, UI.ASSET_ROOT .. icons.tram, L[name] or name, left and countdownText(left, docked, true))
    end
  end
  view.Finish(count)
  return missing
end

local ticker, nextRefresh, restartAt
local events = CreateFrame("Frame")

local function tick()
  local clock, now, at = GetTime(), GetServerTime(), position()
  local faction, taxi = UnitFactionGroup("player"), UnitOnTaxi and UnitOnTaxi("player")
  if restartAt and now >= restartAt then
    T.invalidBefore, restartAt = restartAt, nil
    local realm, alias = realmKeys()
    if realm and type(OneForAllDB) == "table" then
      OneForAllDB.enhancerTransportRestarts = OneForAllDB.enhancerTransportRestarts or {}
      OneForAllDB.enhancerTransportRestarts[realm] = T.invalidBefore
      if alias then OneForAllDB.enhancerTransportRestarts[alias] = T.invalidBefore end
    end
    T.resetRide()
    T.confirmed = {}
    T.resetCalls()
    T.previousDeparture, T.arrivals = {}, {}
    if measurements then measurements.Reset() end
    if api then api.Emit("RESTART_UPDATED", { at = T.invalidBefore, expected = false }) end
  end
  T.sample(at, clock, now, taxi)
  if sync then sync.Tick() end
  if not nextRefresh or clock >= nextRefresh then
    nextRefresh = clock + 1
    T.readRestart()
    local saved, peers = realmSightings(), sharedSightings()
    local missing = refreshNearby(at, taxi, faction, saved, now, peers)
    T.retryMissing(missing, clock)
    refreshMap(saved, now, peers)
    if api then api.Update() end
  end
end

function T.refreshNow()
  local now, faction, saved = GetServerTime(), UnitFactionGroup("player"), realmSightings()
  local peers = sharedSightings()
  refreshNearby(position(), UnitOnTaxi and UnitOnTaxi("player"), faction, saved, now, peers)
  refreshMap(saved, now, peers)
end
local refreshNow = T.refreshNow

local function apply()
  local active = Q.Get(nearbyKey) or Q.Get(mapKey) or (lifts and Q.Get(liftKey)) or (comms and Q.Get(shareKey))
    or (sync and (Q.Get(dockPeerKey) or Q.Get(discoverKey))) or (api and Q.Get("provideDockWatchAPI"))
  if active and not ticker then
    events:RegisterEvent("GROUP_ROSTER_UPDATE")
    events:RegisterEvent("CHAT_MSG_MONSTER_SAY")
    events:RegisterEvent("CHAT_MSG_MONSTER_YELL")
    events:RegisterEvent("CHAT_MSG_MONSTER_EMOTE")
    if measurements then events:RegisterEvent("CHAT_MSG_SYSTEM") end
    ticker = C_Timer.NewTicker(0.5, function() FLT.SafeCall("TransportTimers", tick) end)
  elseif not active and ticker then
    ticker:Cancel()
    ticker, nextRefresh = nil, nil
    events:UnregisterAllEvents()
    T.resetRide()
  end
  refreshNow()
end

local sharing
local function applySharing()
  if not comms then return end
  local enabled = Q.Get(shareKey) and true or false
  if sharing == enabled then return end
  sharing = enabled
  comms.Listen(T.requestTopic, enabled and T.reply or nil)
  comms.Listen(T.groupRequestTopic, enabled and T.replyToGroup or nil)
  comms.Listen(T.estimateTopic, enabled and T.receiveEstimates or nil)
  comms.Listen(T.reportTopic, enabled and T.receive or nil)
  comms.Listen(T.fixTopic, enabled and function(payload, channel, sender)
    T.receive(payload, channel, sender, "peer-waypoint")
  end or nil)
  if enabled then
    events:RegisterEvent("PLAYER_GUILD_UPDATE")
    T.requestSightings()
  else
    events:UnregisterEvent("PLAYER_GUILD_UPDATE")
    T.resetReplies(true)
    T.resetRetry()
  end
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, ...)
  if event == "PLAYER_LOGIN" then
    self:UnregisterEvent(event)
    T.readRestart()
    if api then
      api.Start(function(stop, now)
        local id = stop.route.id
        local saved, peers = realmSightings(), sharedSightings()
        local own, peer = saved and saved[id], peers and peers[id]
        local localFresh = fresh(own, now)
        if peerEnabled(peer) and fresh(peer, now) and (not localFresh or (T.confirmed[id] ~= own and peer.seen > own.seen)) then
          return { zero = peer.zero, seen = peer.seen, source = peer.source or "peer", approximate = true }
        end
        if localFresh then
          return { zero = own.zero, seen = own.seen, source = own.source or "local",
            approximate = T.confirmed[id] ~= own or own.source == "waypoint" }
        end
      end, function()
        local ride = T.ride
        local stop = ride and ride.certain
        if stop then return stop, math.max(0, stop.trip - (GetTime() - ride.origin.clock)) end
      end, function()
        local at, faction = position(), UnitFactionGroup("player")
        local nearby = {}
        if at then
          for _, stop in ipairs(stops) do
            if allowed(stop, faction) and distance(stop.pier, at) <= range then nearby[#nearby + 1] = stop end
          end
        end
        return { stops = nearby, faction = faction, instanceId = at and at.instance,
          flying = UnitOnTaxi and UnitOnTaxi("player") }
      end)
    end
    if sync then
      sync.Start(stops, function(stop, stamp, sender)
        local accepted = T.acceptPeer(stop, (stop.index - 1) * 2, stamp, sender, "dockwatch-peer")
        if accepted then refreshNow() end
        return accepted
      end, function(now)
        local saved, result = realmSightings(), {}
        for _, route in ipairs(data.ROUTES) do
          local sighting = saved and saved[route.id]
          if fresh(sighting, now) and sighting.source ~= "waypoint" and sighting.event and sighting.event % 2 == 0 then
            result[#result + 1] = { stop = route.stops[sighting.event / 2 + 1], stamp = sighting.seen }
          end
        end
        return result
      end)
      sync.Apply()
    end
    FLT.SafeCall("TransportTimers", apply)
    FLT.SafeCall("TransportTimers", applySharing)
  elseif event == "GROUP_ROSTER_UPDATE" then
    T.confirmed = {}
    T.resetCalls()
    T.resetRide()
    T.resetReplies(false)
    T.resetRetry()
    if lifts then lifts.Reset() end
    FLT.SafeCall("TransportTimers", refreshNow)
    T.requestSightings()
  elseif event == "PLAYER_GUILD_UPDATE" then
    T.requestSightings()
  elseif event == "CHAT_MSG_SYSTEM" then
    local message = ...
    if not FLT.IsSecret(message) then
      local delay = measurements.Restart(message)
      if delay ~= nil then
        restartAt = delay and GetServerTime() + delay or nil
        if api then api.Emit("RESTART_UPDATED", { at = restartAt, expected = restartAt ~= nil }) end
      end
    end
  else
    FLT.SafeCall("TransportTimers", T.arrivalCall, ...)
  end
end)
Q.On(nearbyKey, apply)
Q.On(mapKey, apply)
Q.On(liftKey, function()
  if lifts and not Q.Get(liftKey) then lifts.Reset() end
  apply()
end)
Q.On("useLiveDockWatchTimings", refreshNow)
if api then Q.On("provideDockWatchAPI", function() api.Publish(); apply() end) end
Q.On(dockPeerKey, function() if sync then sync.Apply() end; apply() end)
Q.On(discoverKey, function() if sync then sync.Apply() end; apply() end)
Q.On(shareKey, function()
  apply()
  applySharing()
end)
local LM = FLT.MapLandmarks
if LM and LM.Refresh then
  hooksecurefunc(LM, "Refresh", function()
    if Q.Get(mapKey) then FLT.SafeCall("TransportTimers", refreshMap, realmSightings(), GetServerTime(), sharedSightings()) end
  end)
end
