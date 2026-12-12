local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end
local function N(s) return s end -- marks a text that is translated where it is shown

-- Shared core of the transport timers: route catalog, timing, saved sightings and countdowns.
-- TransportRide, TransportMapTimers, TransportSharing and TransportTimers read it through enhancer.TransportCore,
-- which TransportTimers removes again once everything is loaded.
local data = enhancer.TransportData
local Q, L = FLT.QoL, FLT.L
local view = enhancer.TransportTimerView
local realm = enhancer.TransportRealm
if not (data and view and realm and Q and Q.Get and Q.On and L and FLT.UI
    and FLT.IsSecret and FLT.SafeCall and CreateFrame and C_Timer and C_Timer.NewTicker) then return end
local realmKeys, realmTag = realm.Keys, realm.Tag
local comms, sync, api = enhancer.PeerComms, enhancer.TransportPeerSync, enhancer.TransportAPI
local measurements = enhancer.TransportMeasurements
local shareKey, dockPeerKey, discoverKey = "shareTransportTimers", "dockWatchPeerSync", "discoverTransportPeers"
local sightingAge, timingVersion = 3 * 60 * 60, 2

local T = {
  data = data, view = view, realm = realm, comms = comms, sync = sync, api = api,
  measurements = measurements, lifts = enhancer.TransportLifts,
  nearbyKey = "nearbyTransportTimers", mapKey = "mapTransportTimers", liftKey = "liftTimers",
  shareKey = shareKey, dockPeerKey = dockPeerKey, discoverKey = discoverKey,
  range = 180, sightingAge = sightingAge, timingVersion = timingVersion,
  requestTopic = "TRQ1", reportTopic = "TRS1", fixTopic = "TRF2",
  groupRequestTopic = "TRQ2", estimateTopic = "TRE1",
  -- Each report record is a route letter, a stop/event digit, and a ten-digit server timestamp.
  recordBytes = 12,
  -- OneForAll 6.9+ shows docks in its own window; older versions keep the dock rows in our panel.
  clockTime = FLT.TransportTime,
  -- Shared state that other transport files reassign: always read it as T.<name>.
  confirmed = {}, invalidBefore = 0, previousDeparture = {}, arrivals = {},
  debugLog = nil, debugState = nil, debugSources = {},
  ride = nil,
}
enhancer.TransportCore = T

function T.trace(message)
  local debugLog = T.debugLog
  if not debugLog then return end
  if #debugLog == 32 then table.remove(debugLog, 1) end
  debugLog[#debugLog + 1] = ("%.1f %s"):format(GetTime(), message)
end
local trace = T.trace

function T.traceState(state, at, speed)
  if not T.debugLog or T.debugState == state then return end
  T.debugState = state
  local location = at and (" map=%d pos=%.0f,%.0f"):format(at.instance, at.y, at.x) or ""
  trace(state .. location .. (speed and (" speed=%.1f"):format(speed) or ""))
end
-- Wire IDs stay fixed when the route catalog changes.
local wireIDs = {
  ["tirisfal-durotar"] = "A", ["gromgol-durotar"] = "B", ["gromgol-tirisfal"] = "C",
  ["bootybay-ratchet"] = "D", ["stormwind-auberdine"] = "E", ["auberdine-ruttheran"] = "F",
  ["auberdine-menethil-southshore"] = "G", ["menethil-theramore"] = "H", ["dalaran-valanaar"] = "I",
  ["valanaar-skywatcher"] = "J", ["powderfuse-steamwheedle"] = "K", ["feralas-feathermoon"] = "L",
  ["deeprun-portal"] = "M", ["deeprun-far"] = 'N',
}
local stops, stopsByMap, routesByWire, routesById = {}, {}, {}, {}
T.stops, T.stopsByMap, T.routesByWire, T.routesById = stops, stopsByMap, routesByWire, routesById

for _, route in ipairs(data.ROUTES) do
  route.wire = wireIDs[route.id]
  routesById[route.id] = route
  routesByWire[route.wire] = route
  local departure = 0
  for index, stop in ipairs(route.stops) do
    local nextStop = route.stops[index % #route.stops + 1]
    stop.route, stop.nextStop, stop.departure, stop.index = route, nextStop, departure, index
    stop.trip = route.legs[index]
    nextStop.arrival = departure + stop.trip
    departure = nextStop.arrival + (nextStop.wait or 0)
    stops[#stops + 1] = stop
    local pin = data.PINS[route.id][index]
    stop.pin = pin
    stopsByMap[pin[1]] = stopsByMap[pin[1]] or {}
    table.insert(stopsByMap[pin[1]], stop)
  end
  local first = route.stops[1]
  first.wait = route.loop - first.arrival
end

local function eventOffset(route, event)
  if type(event) ~= "number" or event < 0 or event % 1 ~= 0 then return end
  local stop = route.stops[math.floor(event / 2) + 1]
  if stop then return event % 2 == 1 and stop.arrival or stop.departure end
end
T.eventOffset = eventOffset

local function updateTiming(saved)
  if not saved then return end
  for _, route in ipairs(data.ROUTES) do
    local old = data.PREVIOUS_OFFSETS[route.id]
    local sighting = saved[route.id]
    if sighting and (old or sighting.event ~= nil) then
      local event = sighting.event
      if event == nil and sighting.timing == nil and old
          and type(sighting.seen) == "number" and type(sighting.zero) == "number" then
        local offset = sighting.seen - sighting.zero
        for i, previous in ipairs(old) do
          if math.abs(offset - previous) < 0.01 then event = i - 1; break end
        end
      end
      local offset = eventOffset(route, event)
      if offset and type(sighting.seen) == "number" then
        sighting.zero, sighting.event, sighting.timing = sighting.seen - offset, event, timingVersion
      elseif old and sighting.timing == nil then
        saved[route.id] = nil
      end
    end
  end
end

local sessionSightings = {}
local function realmSightings(create, fromPeers)
  local realm, alias = realmKeys()
  if not realm or type(OneForAllDB) ~= "table" then
    if not fromPeers then return sessionSightings end
    return
  end
  local key = fromPeers and "enhancerTransportPeers" or "enhancerTransportTimers"
  local pending = not fromPeers and next(sessionSightings)
  local realms = OneForAllDB[key]
  local alternate = realms and alias and realms[alias]
  if create or pending or alternate then
    OneForAllDB[key] = OneForAllDB[key] or {}
    realms = OneForAllDB[key]
    realms[realm] = realms[realm] or {}
  end
  local saved = realms and realms[realm]
  updateTiming(saved)
  if alternate and alternate ~= saved then
    updateTiming(alternate)
    for id, sighting in pairs(alternate) do
      if not saved[id] or (T.confirmed[id] ~= saved[id] and sighting.seen > saved[id].seen) then saved[id] = sighting end
    end
  end
  if pending then
    for id, sighting in pairs(sessionSightings) do
      if not saved[id] or sighting.seen > saved[id].seen then saved[id] = sighting end
    end
    sessionSightings = {}
  end
  return saved
end
T.realmSightings = realmSightings

function T.readRestart()
  local restarts = type(OneForAllDB) == "table" and OneForAllDB.enhancerTransportRestarts
  if not restarts then return end
  local realm, alias = realmKeys()
  T.invalidBefore = math.max(T.invalidBefore, tonumber(restarts[realm]) or 0, tonumber(restarts[alias]) or 0)
end
local function fresh(sighting, now)
  return sighting and type(sighting.seen) == "number" and type(sighting.zero) == "number"
    and (sighting.source ~= "relayed-estimate" or sighting.timing == timingVersion)
    and sighting.seen >= T.invalidBefore and now >= sighting.seen and now - sighting.seen <= sightingAge
end
T.fresh = fresh

local function peerEnabled(sighting)
  if not sighting then return false end
  if sighting.source == "dockwatch-peer" then return Q.Get(dockPeerKey) or Q.Get(discoverKey) end
  return Q.Get(shareKey)
end
T.peerEnabled = peerEnabled

function T.sharedSightings()
  if Q.Get(shareKey) or Q.Get(dockPeerKey) or Q.Get(discoverKey) then return realmSightings(false, true) end
end

function T.record(route, sighting)
  local event = sighting.event
  if event == nil then
    local offset = sighting.seen - sighting.zero
    for index, stop in ipairs(route.stops) do
      if math.abs(offset - stop.departure) < 0.01 then event = (index - 1) * 2; break end
      if math.abs(offset - stop.arrival) < 0.01 then event = (index - 1) * 2 + 1; break end
    end
  end
  if event then return route.wire .. event .. ("%010d"):format(math.floor(sighting.seen)) end
end

function T.sendTransport(topic, payload, channel)
  local ok, result = comms.Send(topic, payload, channel)
  if T.debugLog then
    local detail = ""
    local secret = FLT.IsSecret(result)
    if secret then detail = "restricted"
    elseif type(result) == "number" or type(result) == "boolean" or ok == nil then detail = tostring(result) end
    local status = ok == nil and "unavailable" or ok and (secret or result ~= false) and "API returned" or "API failed"
    trace(("Sync send %s %s %s %s"):format(topic, channel or "group/guild", status, detail))
  end
end
function T.report(topic, records, channel, realm)
  realm = realm or realmKeys()
  if not realm or #records == 0 then return end
  local limit = comms.PayloadLimit(topic) - #realm - 1
  local batch = ""
  for _, entry in ipairs(records) do
    if #entry > limit then return end
    if #batch + #entry > limit then
      T.sendTransport(topic, realm .. "\t" .. batch, channel)
      batch = ""
    end
    batch = batch .. entry
  end
  T.sendTransport(topic, realm .. "\t" .. batch, channel)
end

function T.observe(stop, arrival, observedAt, source)
  local saved = realmSightings(true)
  local id = stop.route.id
  local prior = saved[id]
  if source == "waypoint" and fresh(prior, GetServerTime()) and prior.source ~= "waypoint" then return end
  if prior and prior.seen >= observedAt then
    trace("Ignored older or duplicate sighting: " .. id)
    return
  end
  local event = (stop.index - 1) * 2 + (arrival and 1 or 0)
  saved[id] = { zero = observedAt - eventOffset(stop.route, event), seen = observedAt, event = event, timing = timingVersion, source = source }
  if source ~= "waypoint" then T.confirmed[id] = saved[id] end
  trace("Saved " .. id .. (arrival and " arrival" or " departure")
    .. (saved == sessionSightings and " (session only)" or ""))
  if Q.Get(shareKey) and comms then
    local topic, records = source == "waypoint" and T.fixTopic or T.reportTopic, {T.record(stop.route, saved[id])}
    local channel = comms.HomeGroupChannel()
    if channel then T.report(topic, records, channel, realmTag()) end
    T.report(topic, records, "GUILD")
  end
  if sync and not arrival and source ~= "waypoint" then sync.Send(stop, observedAt) end
  if api then api.Changed(stop) end
end

local timings = {}
local function adjustTiming(route)
  local zero = 0
  for _, stop in ipairs(route.stops) do
    stop.departure = zero
    stop.nextStop.arrival = zero + stop.trip
    zero = stop.nextStop.arrival + stop.nextStop.wait
  end
  route.stops[1].wait = route.loop - route.stops[1].arrival
  local function rebase(saved)
    local sighting = saved and saved[route.id]
    local offset = sighting and eventOffset(route, sighting.event)
    if offset then sighting.zero = sighting.seen - offset end
  end
  rebase(realmSightings())
  rebase(realmSightings(false, true))
end

function T.measure(stop, kind, seconds)
  if not measurements then return end
  local route = stop.route
  local base = timings[stop]
  if not base then
    base = { trip = stop.trip, wait = stop.wait, loop = route.loop }
    timings[stop] = base
  end
  local learned = measurements.Agree(stop, kind, base[kind], seconds)
  if not learned then return end
  local delta = learned - (kind == "loop" and route.loop or stop[kind])
  if kind ~= "loop" then stop[kind] = learned end
  route.loop = route.loop + delta
  adjustTiming(route)
end

function T.measureDeparture(stop, clock)
  local previous = T.previousDeparture[stop]
  if previous then T.measure(stop, "loop", clock - previous) end
  T.previousDeparture[stop] = clock
  if T.arrivals[stop] then
    T.measure(stop, "wait", clock - T.arrivals[stop])
    T.arrivals[stop] = nil
  end
end

local function timeText(left, approximate)
  local seconds = math.ceil(math.max(0, left))
  local time = ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
  return approximate and "~" .. time or time
end

local function countdownText(left, docked, approximate)
  local message = docked and N"Departs in %s" or N"Arrives in %s"
  return (L[message] or message):format(timeText(left, approximate))
end
T.countdownText = countdownText

local function traceSource(stop, source)
  if T.debugLog and T.debugSources[stop] ~= source then
    T.debugSources[stop] = source
    trace(("Timer source %s stop %d: %s"):format(stop.route.id, stop.index, source))
  end
end
function T.countdown(stop, saved, now, peers)
  local route = stop.route
  local sighting = saved and saved[route.id]
  local peer = peers and peers[route.id]
  local personal = fresh(sighting, now)
  local confirmed = T.confirmed
  if (not personal or confirmed[route.id] ~= sighting) and enhancer.TransportDockWatch then
    local left, docked, progress, stamp = enhancer.TransportDockWatch(stop)
    if left then
      traceSource(stop, stamp and "DockWatch" or "DockWatch without observation timestamp")
      return countdownText(left, docked, true), progress, left, docked
    end
  end
  if peerEnabled(peer) and fresh(peer, now)
      and (not personal or (confirmed[route.id] ~= sighting and peer.seen > sighting.seen)) then
    sighting = peer
  elseif not personal then traceSource(stop, "none"); return end
  traceSource(stop, sighting.source or "local observation")
  local phase = (now - sighting.zero) % route.loop
  local departure = stop.departure == 0 and route.loop or stop.departure
  local docked = phase >= stop.arrival and phase < departure
  local left = ((docked and departure or stop.arrival) - phase) % route.loop
  local duration = docked and stop.wait or (route.loop - stop.wait)
  return countdownText(left, docked, confirmed[route.id] ~= sighting), 1 - left / duration, left, docked
end

function T.allowed(stop, faction)
  return stop.route.faction == "both" or stop.route.faction == faction
end

function T.distance(pier, position)
  if pier[1] ~= position.instance then return math.huge end
  local y, x = pier[2] - position.y, pier[3] - position.x
  return math.sqrt(y * y + x * x)
end

function T.position()
  if not UnitPosition then return end
  local y, x, z, instance = UnitPosition("player")
  if FLT.IsSecret(y, x, instance) then return end
  if type(y) == "number" and type(x) == "number" and type(instance) == "number" then
    return { y = y, x = x, z = not FLT.IsSecret(z) and type(z) == "number" and z or nil, instance = instance }
  end
end
