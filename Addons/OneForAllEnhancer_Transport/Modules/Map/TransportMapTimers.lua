local _, enhancer = ...
local FLT = enhancer.OneForAll
local T = enhancer.TransportCore
if not (FLT and T) then return end
local function N(s) return s end -- marks a text that is translated where it is shown

-- Our timers in OneForAll's map: labels beside Map Landmarks pins, and its dock window and pin tooltips.
local Q, L = FLT.QoL, FLT.L
local data, view, stopsByMap = T.data, T.view, T.stopsByMap
local countdown, countdownText = T.countdown, T.countdownText
local clockTime = T.clockTime

function T.destinationName(stop, showTrack)
  local name = data.PLACES[stop.nextStop.place].name
  name = FLT.PlaceText and FLT.PlaceText(name) or name
  local track = stop.route.track
  if track and showTrack then
    local key = N"Track %d"
    return name .. " · " .. (L[key] or key):format(track)
  end
  return name
end
local destinationName = T.destinationName

function T.preferTram(best, bestDocked, left, docked)
  if left == nil then return false end
  if best == nil or (docked and not bestDocked) then return true end
  return docked == bestDocked and left < best
end
local preferTram = T.preferTram

-- Our stops behind a OneForAll landmark destination: same pier, and a route that reaches the destination's map.
local landmarkDest = { zeppelin = 4, tram = 4, ship = 5, air = 5 }
local dockStops = {}
local function serves(route, mapID)
  for _, stop in ipairs(route.stops) do if stop.pin[1] == mapID then return true end end
end
local function stopsFor(mapID, dest)
  local key = tostring(mapID) .. ":" .. tostring(dest)
  if dockStops[key] then return dockStops[key] end
  local found, landmarks = {}, FLT.MAP_LANDMARKS or {}
  local at = FLT.TRANSPORT_TIMES and FLT.TRANSPORT_TIMES.at and FLT.TRANSPORT_TIMES.at[key]
  for kind, first in pairs(landmarkDest) do
    for _, mark in ipairs(landmarks[kind] or {}) do
      for i = first, mark[1] == mapID and #mark or 0 do
        if mark[i] == dest then
          for _, stop in ipairs(stopsByMap[mapID] or {}) do
            if stop.pin[2] == mark[2] and stop.pin[3] == mark[3] and (not at or serves(stop.route, at.map)) then
              found[#found + 1] = stop
            end
          end
        end
      end
    end
  end
  dockStops[key] = found
  return found
end

-- OneForAll's clock estimate for one of our stops at this pin (never our own timer: that one already had no answer).
local function estimate(stop, entry, mapID)
  if not clockTime then return end
  for _, dest in ipairs(entry.dest or {}) do
    for _, candidate in ipairs(stopsFor(mapID, dest)) do
      if candidate == stop then
        local state, left = clockTime(mapID, dest)
        if left then return countdownText(left, state == "dock", true), left, state == "dock" end
      end
    end
  end
end

function T.refreshMap(saved, now, peers)
  view.Map(function(entry, mapID)
    local mapStops = stopsByMap[mapID]
    if not mapStops then return end
    local lines = {}
    local tram, tramTime, tramLeft, tramDocked
    for _, stop in ipairs(mapStops) do
      local coords = stop.pin
      local kind = entry.kind
      local matches = (stop.route.vehicle == "ship" and (kind == "shipA" or kind == "shipH"))
        or (stop.route.track and kind == "tram")
        or ((stop.route.vehicle == "zeppelin" or stop.route.vehicle == "skycutter") and kind == "zeppelin")
      if matches and entry.x == coords[2] and entry.y == coords[3] then
        local message, _, left, docked = countdown(stop, saved, now, peers)
        if not message then message, left, docked = estimate(stop, entry, mapID) end
        message = message or L["No Timer Available"] or "No Timer Available"
        if stop.route.track then
          if not tram or preferTram(tramLeft, tramDocked, left, docked) then
            tram, tramTime, tramLeft, tramDocked = stop, message, left, docked
          end
        else
          lines[#lines + 1] = destinationName(stop) .. " · " .. message
        end
      end
    end
    if tram then lines[#lines + 1] = destinationName(tram, tramLeft ~= nil) .. " · " .. tramTime end
    if #lines > 0 then return table.concat(lines, "\n") end
  end, Q.Get(T.mapKey) and Q.Get("mapLandmarks"))
end

function enhancer.TransportCountdown(mapID, dest)
  local saved, now, peers = T.realmSightings(), GetServerTime(), T.sharedSightings()
  local message, left, docked
  for _, stop in ipairs(stopsFor(mapID, dest)) do
    local text, _, stopLeft, stopDocked = countdown(stop, saved, now, peers)
    if preferTram(left, docked, stopLeft, stopDocked) then message, left, docked = text, stopLeft, stopDocked end
  end
  return message, left, docked
end

-- OneForAll's dock window and pin tooltips read FLT.TransportTime once a second; a fresh Enhancer timer wins over its clock
-- estimate. now = 0 is OneForAll's "is this a dock" check and always goes to the original.
if clockTime then
  function FLT.TransportTime(mapID, dest, now)
    if now == nil and mapID and dest and Q.Get(T.nearbyKey) then
      local _, left, docked = enhancer.TransportCountdown(mapID, dest)
      if left then return docked and "dock" or "away", left end
    end
    return clockTime(mapID, dest, now)
  end
end
