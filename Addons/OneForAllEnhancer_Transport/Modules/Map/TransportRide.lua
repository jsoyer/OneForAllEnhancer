local _, enhancer = ...
local FLT = enhancer.OneForAll
local T = enhancer.TransportCore
if not (FLT and T) then return end

-- Ride detection: notices standing still on a pier, being carried away, and the matching arrival.
local Q, data, lifts = FLT.QoL, T.data, T.lifts
local stops, routesById = T.stops, T.routesById
local trace, traceState, observe, distance = T.trace, T.traceState, T.observe, T.distance

local function departurePiers(at)
  local nearby, closest, first, second = {}, nil, math.huge, math.huge
  for _, stop in ipairs(stops) do
    local yards = distance(stop.pier, at)
    local tram = stop.route.track
    if yards <= 110 and (not tram or (math.abs(stop.pier[2] - at.y) <= 16 and yards <= 70)) then
      nearby[#nearby + 1] = { stop = stop, yards = yards }
      if yards < first then
        closest, first, second = stop, yards, first
      elseif yards < second then
        second = yards
      end
    end
  end
  if #nearby > 0 then return nearby, first <= 80 and second - first >= 20 and closest end
end

local previous, restSince, departure
local waypointSamples, waypointTry = {}, nil
function T.resetRide()
  previous, restSince, departure, T.ride = nil, nil, nil, nil
  waypointSamples, waypointTry = {}, nil
  if lifts then lifts.Sample(nil) end
end

local function matchRide(at, clock, now)
  local match = enhancer.MatchTransportWaypoints
  if not match or (T.ride and T.ride.certain) or departure then return end
  local last = waypointSamples[#waypointSamples]
  if last and clock - last.clock < 1 then return end
  while waypointSamples[1] and clock - waypointSamples[1].clock > 40 do table.remove(waypointSamples, 1) end
  waypointSamples[#waypointSamples + 1] = at
  if #waypointSamples < 5 or clock - waypointSamples[1].clock < 16
      or (waypointTry and clock - waypointTry < 3) then return end
  waypointTry = clock
  local path, epoch = match(waypointSamples)
  if not path then return end
  local stop = routesById[path.id].stops[path.stop]
  local elapsed = clock - epoch
  if elapsed < 0 or elapsed >= stop.trip then return end
  local stamp = now - elapsed
  T.ride = { certain = stop, origin = { clock = epoch }, lastPosition = at, lastMotion = clock,
    seen = stamp, partial = true, piers = { { stop = stop, yards = 0 } } }
  observe(stop, false, stamp, "waypoint")
  waypointSamples = {}
end

local function pauseRide(clock)
  previous, restSince = nil, nil
  if lifts then lifts.Sample(nil) end
  if departure and clock - departure.lastMotion > 1.5 then departure = nil end
  if T.ride then T.ride.lastMotion, T.ride.interrupted = clock, true end
end

local function finishPier(aboard)
  local last = aboard.lastPosition
  local elapsed = last.clock - aboard.origin.clock
  local best, first, second = nil, math.huge, math.huge
  for _, candidate in ipairs(aboard.piers) do
    local stop = candidate.stop
    local yards = distance(stop.nextStop.pier, last)
    if yards <= 250 and elapsed >= math.max(30, stop.trip * 0.55) and elapsed <= stop.trip + 60 then
      local score = candidate.yards + yards * 0.25 + math.abs(elapsed - stop.trip) * 0.5
      if score < first then
        best, first, second = stop, score, first
      elseif score < second then
        second = score
      end
    end
  end
  if second - first >= 15 then return best end
end

local function continueRide(aboard, at)
  if aboard.lastPosition.instance == at.instance then return true end
  if aboard.certain then return aboard.certain.nextStop.pier[1] == at.instance end
  local match, count = nil, 0
  for _, candidate in ipairs(aboard.piers) do
    if candidate.stop.nextStop.pier[1] == at.instance then
      match, count = candidate.stop, count + 1
    end
  end
  if count == 1 then
    aboard.certain = match
    observe(match, false, aboard.seen)
  end
  return count > 0
end

function T.sample(at, clock, now, taxi)
  local vehicle = UnitInVehicle and UnitInVehicle("player")
  local falling, flying, swimming = IsFalling and IsFalling(), IsFlying and IsFlying(), IsSwimming and IsSwimming()
  local speed = GetUnitSpeed and GetUnitSpeed("player")
  if FLT.IsSecret(taxi, vehicle, falling, flying, swimming, speed) then
    traceState("Restricted movement data")
    pauseRide(clock)
    return
  end
  if taxi or vehicle or swimming or flying then
    traceState("Transport tracking interrupted", at)
    T.resetRide()
    return
  end
  if T.ride and clock - T.ride.origin.clock > 300 then
    trace("Ride timed out")
    T.resetRide()
  end
  if not at or falling or type(speed) ~= "number" or (InCombatLockdown and InCombatLockdown()) then
    if falling then waypointSamples = {} end
    traceState(not at and "Position unavailable" or "Movement sampling paused", at)
    pauseRide(clock)
    return
  end
  local last = previous
  at.clock, at.passive = clock, speed == 0
  if lifts and Q.Get(T.liftKey) then lifts.Sample(at, clock) end
  previous = at
  if T.ride and not continueRide(T.ride, at) then
    traceState("Unexpected map during ride", at, speed)
    T.ride = nil
  end
  if not last then
    restSince = at.passive and clock or nil
    return
  end

  local elapsed = clock - last.clock
  local yards = distance({ last.instance, last.y, last.x }, at)
  if not at.passive then waypointSamples = {} end
  if last.instance ~= at.instance or elapsed > 3 or yards >= 60 then
    traceState("Position jump or loading gap", at, speed)
    if T.ride and (last.instance ~= at.instance or elapsed > 3) then
      T.ride.lastMotion, T.ride.interrupted = clock, true
    else
      T.ride = nil
    end
    departure, restSince = nil, at.passive and clock or nil
    return
  end

  if departure then
    local origin = departure.origin
    if not at.passive or clock - departure.lastMotion > 1.5
        or (yards <= 0.25 and distance({ origin.instance, origin.y, origin.x }, at) < 2) then
      departure = nil
    end
  end
  if at.passive and last.passive and yards > 0.25 then
    if not T.ride and not departure and restSince and last.clock - restSince >= 3 then
      local piers, certain = departurePiers(last)
      if piers then
        departure = { origin = last, seen = now - elapsed, piers = piers, certain = certain, samples = 0 }
        traceState(certain and ("Departure candidate: " .. certain.route.id) or "Departure candidate: ambiguous pier", last, speed)
      else
        traceState("Carried outside a known pier", last, speed)
      end
    end
    if departure then
      departure.samples = departure.samples + 1
      departure.lastMotion = clock
      local origin = departure.origin
      if departure.samples >= 8 and clock - origin.clock >= 3.5
          and distance({ origin.instance, origin.y, origin.x }, at) >= 12 then
        T.ride, departure = departure, nil
        local ride = T.ride
        traceState(ride.certain and "Departure confirmed" or "Ride confirmed; waiting for destination", at, speed)
        if ride.certain then
          T.measureDeparture(ride.certain, ride.origin.clock)
          observe(ride.certain, false, ride.seen)
        end
      end
    end
    if T.ride then
      T.ride.lastPosition, T.ride.lastMotion = at, clock
      restSince = nil
    end
    matchRide(at, clock, now)
    if not departure and not T.ride and (not restSince or last.clock - restSince < 3) then
      traceState("Carried before standing still long enough", last, speed)
    end
    return
  end

  restSince = at.passive and (restSince or clock) or nil
  if not departure and not T.ride then
    traceState(at.passive and "Standing still" or "Player moving", at, speed)
  end
  local ride = T.ride
  if ride and clock - ride.lastMotion >= 2 then
    local stop = finishPier(ride)
    if stop then
      traceState("Matched arrival: " .. stop.route.id, at, speed)
      if stop ~= ride.certain then observe(stop, false, ride.seen) end
      if T.measurements and not ride.interrupted and not ride.partial and at.passive
          and distance(stop.nextStop.pier, ride.lastPosition) <= 35 then
        T.measure(stop, "trip", ride.lastPosition.clock - ride.origin.clock)
        T.arrivals[stop.nextStop] = ride.lastPosition.clock
        observe(stop.nextStop, true, now - (clock - ride.lastPosition.clock))
      end
      T.ride = nil
    elseif clock - ride.lastMotion > 20 then
      traceState("Ride ended without a matching arrival", at, speed)
      T.ride = nil
    end
  end
end

-- Skycutter crews announce arrivals; a unique nearby pier (or the one the yell names) counts as a sighting.
local lastCall = {}
function T.resetCalls() lastCall = {} end
function T.arrivalCall(message)
  if FLT.IsSecret(message) or type(message) ~= "string" then return end
  message = message:lower()
  if not (message:find("skycutter", 1, true) and message:find("arrived", 1, true))
      or message:find("depart", 1, true) then return end
  local at = T.position()
  if not at then return end
  local unique, named, count, names = nil, nil, 0, 0
  for _, stop in ipairs(stops) do
    if stop.route.vehicle == "skycutter" and distance(stop.pier, at) <= T.range then
      unique, count = stop, count + 1
      local destination = data.PLACES[stop.nextStop.place]
      if message:find(destination.name:lower(), 1, true) or message:find(destination.zone:lower(), 1, true) then
        named, names = stop, names + 1
      end
    end
  end
  local stop = (names == 1 and named) or (count == 1 and unique)
  local now = GetServerTime()
  if stop and (not lastCall[stop] or now - lastCall[stop] >= 60) then
    lastCall[stop] = now
    observe(stop, true, now)
  end
end
