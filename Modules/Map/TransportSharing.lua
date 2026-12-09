local _, enhancer = ...
local FLT = enhancer.OneForAll
local T = enhancer.TransportCore
if not (FLT and T) then return end

-- Sharing sightings with other Enhancer users in the guild, party or raid: requests, replies and relayed estimates.
local Q = FLT.QoL
local data, comms, api = T.data, T.comms, T.api
local routesByWire = T.routesByWire
local realmKeys, realmTag, sameRealm = T.realm.Keys, T.realm.Tag, T.realm.Matches
local trace, fresh, peerEnabled, eventOffset = T.trace, T.fresh, T.peerEnabled, T.eventOffset
local record, report, sendTransport = T.record, T.report, T.sendTransport
local realmSightings, sightingAge, timingVersion = T.realmSightings, T.sightingAge, T.timingVersion

local retryRoutes, retryChannel, retryAt, retryIndex
local retryIntervals = { 5, 10, 15 }
function T.resetRetry() retryRoutes, retryChannel, retryAt = nil, nil, nil end
function T.retryMissing(missing, clock)
  local channel = next(missing) and comms and Q.Get(T.shareKey) and comms.HomeGroupChannel()
  local realm = channel and realmTag()
  if not realm then
    T.resetRetry()
    return
  end
  local wires = {}
  for _, route in ipairs(data.ROUTES) do
    if missing[route.wire] then wires[#wires + 1] = route.wire end
  end
  local routes = table.concat(wires)
  if not retryRoutes or routes:find("[^" .. retryRoutes .. "]") or retryChannel ~= channel then
    retryAt, retryIndex = clock, 1
  end
  retryRoutes, retryChannel = routes, channel
  if clock < retryAt then return end
  trace("Sync requested missing routes: " .. routes)
  sendTransport(T.groupRequestTopic, realm .. "\t" .. routes, channel)
  retryAt, retryIndex = clock + (retryIntervals[retryIndex] or 60), math.min(retryIndex + 1, 4)
end

local replies, lastReply = {}, {}
local groupReplies, lastGroupReply = {}, {}
-- Group roster changes drop pending group replies; turning sharing off drops every pending reply.
function T.resetReplies(all)
  if all then replies = {} end
  groupReplies = {}
end

local conflicts = {}
function T.acceptPeer(stop, event, seen, sender, source)
  local now, route = GetServerTime(), stop.route
  if seen < T.invalidBefore or seen > now or now - seen > sightingAge then
    trace("Sync rejected expired or invalid sighting: " .. route.id)
    return
  end
  local offset = eventOffset(route, event)
  local localSightings, peers = realmSightings(), realmSightings(true, true)
  if not peers then return end
  local id = route.id
  local prior = peers[id]
  if peerEnabled(prior) and fresh(prior, now) and prior.source ~= "relayed-estimate" and prior.seen >= seen then return end
  local zero = seen - offset
  local own = localSightings and localSightings[id]
  if fresh(own, now) and T.confirmed[id] == own then
    local phase = (zero - own.zero) % route.loop
    if math.min(phase, route.loop - phase) > 5 then
      if source == "peer-waypoint" then return end
      local prior = conflicts[id]
      if not prior or now - prior.seen > 300 then
        conflicts[id] = { zero = zero, seen = seen, sender = sender }
        return
      end
      phase = (zero - prior.zero) % route.loop
      if sender == prior.sender or math.min(phase, route.loop - phase) > 5 then return end
      conflicts[id] = nil
      T.confirmed[id] = nil
    end
  end
  peers[id] = { zero = zero, seen = seen, event = event, timing = timingVersion, source = source }
  if api then api.Changed(stop) end
  return true
end

function T.receive(payload, channel, sender, source)
  local realm, records = payload:match("^([^\t]+)\t([A-Z%d]+)$")
  if not realm or not sameRealm(realm) or #records % T.recordBytes ~= 0 then
    trace("Sync rejected report: realm or record format")
    return
  end
  T.readRestart()
  local now, accepted = GetServerTime(), false
  for i = 1, #records, T.recordBytes do
    local wire, event, seen = records:sub(i, i + T.recordBytes - 1):match("^(%u)(%d)(%d+)$")
    local route = routesByWire[wire]
    if route then
      event, seen = tonumber(event), tonumber(seen)
      local stop = route.stops[math.floor(event / 2) + 1]
      if stop and seen <= now and now - seen <= sightingAge then
        local pending = replies[channel]
        if pending then
          local heard = source == "peer-waypoint" and pending.estimated or pending.observed
          heard[wire] = math.max(heard[wire] or 0, seen)
        end
        if T.acceptPeer(stop, event, seen, sender, source or "peer") then accepted = true end
      end
    end
  end
  if accepted then T.refreshNow() end
end

function T.receiveEstimates(payload, channel)
  if (channel ~= "PARTY" and channel ~= "RAID") or comms.HomeGroupChannel() ~= channel then return end
  local realm, timing, records = payload:match("^([^\t]+)\t(%d+)\t([A-Z%d]+)$")
  local width = 21
  if not realm or not sameRealm(realm) or tonumber(timing) ~= timingVersion or #records % width ~= 0 then
    trace("Sync rejected estimates: realm, timing or record format")
    return
  end
  T.readRestart()
  local now, accepted = GetServerTime(), false
  local saved, peers = realmSightings(), realmSightings(true, true)
  if not peers then return end
  for i = 1, #records, width do
    local wire, phase, stamp = records:sub(i, i + width - 1):match("^(%u)(%d%d%d%d%d%d%d%d%d%d)(%d+)$")
    local route, zero, seen = routesByWire[wire], tonumber(phase), tonumber(stamp)
    if route and zero <= now and now - zero <= route.loop + 60 then
      local estimate = { zero = zero, seen = seen, timing = timingVersion, source = "relayed-estimate" }
      local own, prior = saved and saved[route.id], peers[route.id]
      if fresh(estimate, now) and not fresh(own, now) and
          (not peerEnabled(prior) or not fresh(prior, now) or (prior.source == estimate.source and seen > prior.seen)) then
        peers[route.id], accepted = estimate, true
        trace("Sync accepted estimate: " .. route.id)
        if api then api.Changed(route.stops[1]) end
      else
        trace("Sync skipped estimate: older, expired or stronger timer for " .. route.id)
      end
    end
  end
  if accepted then T.refreshNow() end
end

local function relayEstimate(route, peer, now)
  if peerEnabled(peer) and fresh(peer, now) then return peer.zero, peer.seen end
  if not enhancer.TransportDockWatch then return end
  for _, stop in ipairs(route.stops) do
    local left, docked, _, seen = enhancer.TransportDockWatch(stop)
    if left and seen and seen >= T.invalidBefore and seen <= now and now - seen <= sightingAge then
      local offset = docked and stop.departure or stop.arrival
      return now + left - offset, seen
    end
  end
end

function T.replyToGroup(payload, channel)
  if channel ~= "PARTY" and channel ~= "RAID" then return end
  local realm, wires = payload:match("^([^\t]+)\t([A-Z]+)$")
  if not realm or not sameRealm(realm) or #wires > #data.ROUTES then
    trace("Sync rejected group request: realm or routes")
    return
  end
  local pending = groupReplies[channel] or {}
  for wire in wires:gmatch(".") do if routesByWire[wire] then pending[wire] = true end end
  if groupReplies[channel] or not next(pending) then return end
  groupReplies[channel] = pending
  local delay = lastGroupReply[channel] and 5 - (GetTime() - lastGroupReply[channel]) or 0
  C_Timer.After(math.max(delay, 1 + math.random() * 3), function()
    if groupReplies[channel] ~= pending then return end
    groupReplies[channel] = nil
    if not sameRealm(realm) or comms.HomeGroupChannel() ~= channel then return end
    lastGroupReply[channel] = GetTime()
    T.readRestart()
    local saved, peers, now = realmSightings(), T.sharedSightings(), GetServerTime()
    local observed, estimated, relayed = {}, {}, {}
    for _, route in ipairs(data.ROUTES) do
      if pending[route.wire] then
        local own = saved and saved[route.id]
        if fresh(own, now) then
          local records = own.source == "waypoint" and estimated or observed
          records[#records + 1] = record(route, own)
        else
          local zero, seen = relayEstimate(route, peers and peers[route.id], now)
          if zero then
            zero = zero + math.floor((now - zero) / route.loop) * route.loop
            relayed[#relayed + 1] = ("%s%010d%010d"):format(route.wire, math.floor(zero), math.floor(seen))
          end
        end
      end
    end
    local tag = realmTag()
    if not tag then return end
    report(T.reportTopic, observed, channel, tag)
    report(T.fixTopic, estimated, channel, tag)
    report(T.estimateTopic, relayed, channel, tag .. "\t" .. timingVersion)
    if #observed + #estimated + #relayed == 0 then trace("Sync reply has no eligible timer") end
  end)
end

function T.reply(realm, channel)
  if not sameRealm(realm) then trace("Sync rejected request: realm"); return end
  if replies[channel] then return end
  local now = GetTime()
  local remaining = lastReply[channel] and math.max(0, 30 - (now - lastReply[channel])) or 0
  local pending = { observed = {}, estimated = {} }
  replies[channel] = pending
  C_Timer.After(remaining + 1 + math.random() * 3, function()
    if replies[channel] ~= pending then return end
    replies[channel] = nil
    if not sameRealm(realm) then return end
    lastReply[channel] = GetTime()
    local saved, nowServer = realmSightings(), GetServerTime()
    local observed, estimated = {}, {}
    for _, route in ipairs(data.ROUTES) do
      local sighting = saved and saved[route.id]
      if fresh(sighting, nowServer) then
        local heard, records = pending.observed[route.wire] or 0, observed
        if sighting.source == "waypoint" then
          heard, records = math.max(heard, pending.estimated[route.wire] or 0), estimated
        end
        if math.floor(sighting.seen) > heard then records[#records + 1] = record(route, sighting) end
      end
    end
    report(T.reportTopic, observed, channel, realm)
    report(T.fixTopic, estimated, channel, realm)
  end)
end

local lastRequest, requestPending
function T.requestSightings()
  if not (comms and Q.Get(T.shareKey)) then return end
  local realm = realmKeys()
  if not realm then return end
  local remaining = lastRequest and (15 - (GetTime() - lastRequest)) or 0
  if remaining <= 0 then
    lastRequest = GetTime()
    if T.debugLog then trace("Sync requested snapshot on login or roster change") end
    local channel = comms.HomeGroupChannel()
    if channel then sendTransport(T.requestTopic, realm, channel) end
    sendTransport(T.requestTopic, realm, "GUILD")
  elseif not requestPending then
    requestPending = true
    C_Timer.After(remaining, function()
      requestPending = nil
      T.requestSightings()
    end)
  end
end
