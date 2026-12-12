local _, enhancer = ...
local FLT, S = enhancer.OneForAll, enhancer.LayerSwap
if not (FLT and S) then return end
local L, Q = FLT.L, FLT.QoL

-- A letter only for layers you stood on yourself, counted across zones (A, B, … then 27, 28), as LayerSwap users know them.
-- Host replies never add a layer; they only count on a layer you know in this zone.
-- shortcut: letters last for the session; keep them in a saved setting if they should survive a reload.
local rows, hosts = {}, {}
function S.ClearDirectory()
  hosts, S.target = {}, nil
end

local function find(key)
  for _, row in ipairs(rows) do
    if row.key == key and row.zone == S.zone then return row end
  end
end

function S.Remember(id, own)
  local key = S.Key(id)
  if not key or not S.zone then return end
  local row = find(key)
  if row then
    if own then row.id = id end
    return row
  end
  if not own then return end
  local n = #rows + 1
  row = { key = key, id = id, zone = S.zone, label = L["Layer %s"]:format(n <= 26 and string.char(64 + n) or n) }
  rows[n] = row
  return row
end

function S.Record(name, id, mark)
  local key = S.Key(id)
  hosts[name] = mark == "h" and key and { key = key, zone = S.zone, at = GetTime() } or nil
end

function S.Rows()
  local list, here = {}, S.Key(S.current)
  for _, row in ipairs(rows) do
    if row.zone == S.zone then
      row.here, row.count = row.key == here, 0
      list[#list + 1] = row
    end
  end
  for name, host in pairs(hosts) do
    local row = host.zone == S.zone and find(host.key)
    if GetTime() - host.at > 60 then hosts[name] = nil
    elseif row then row.count = row.count + 1 end
  end
  return list
end

function S.Label()
  local row = S.Remember(S.current, true)
  return row and row.label or L["Unknown layer"]
end
