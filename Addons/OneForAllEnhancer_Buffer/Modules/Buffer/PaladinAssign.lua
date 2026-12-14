local _, enhancer = ...
local FLT = enhancer.OneForAll
local B, D = enhancer.Buffer, enhancer.BufferData
if not (FLT and B and D) then return end
local Q = FLT.QoL

-- Paladin blessing and aura assignment, synced with the other paladins of the group. Uses SmartBuff's addon
-- messages (prefix "Smartbuff", "PA1 ..."), so paladins with SmartBuff and with the Enhancer see each other.
-- Every paladin's own client is the only writer of that paladin's record; others ask with REQ.
local PA = {}
enhancer.PaladinAssign = PA
local PREFIX, MSG = "Smartbuff", "PA1 "
PA.CLASSES = B.CLASSES
PA.BLESSINGS = { "might", "wisdom", "kings", "salvation", "sanctuary", "light" }
PA.AURAS = { "devotion", "retribution", "fire", "frost", "shadow", "sanctity" }
local cache = {} -- other paladins: [name] = { lock, aura, blessings, known }

local function asSet(list) local set = {} for _, key in ipairs(list) do set[key] = true end return set end
local IS_CLASS, IS_BLESSING, IS_AURA = asSet(PA.CLASSES), asSet(PA.BLESSINGS), asSet(PA.AURAS)

local function shortName(name) return name and (name:match("^([^%-]+)") or name) end
local function same(a, b) return a and b and a:lower() == b:lower() end
-- UnitName on Forever gives the first word, addon messages the full name ("Arabella Tink"):
-- two names match when equal, or when one is a single word that starts the other.
local function sameCharacter(a, b)
  if not (a and b) then return false end
  a, b = a:lower(), b:lower()
  if a == b then return true end
  local function startsWithWord(full, word) return word:find("^%S+$") ~= nil and full:match("^%S+") == word end
  return startsWithWord(a, b) or startsWithWord(b, a)
end
local function me() return shortName(UnitName("player")) end

function PA.Active() return select(2, UnitClass("player")) == "PALADIN" end

function PA.Mine()
  local record = B.Settings().paladin
  record.blessings = record.blessings or {}
  return record
end

-- The data entries of a blessing key (Greater first) or an aura key.
local function entries(field, key)
  local found = {}
  for _, entry in ipairs(D.classes.PALADIN) do
    if entry[field] == key then found[#found + 1] = entry end
  end
  return found
end

-- The spell this paladin casts for a key: Greater Blessing when known, else the normal one.
function PA.Preferred(kind, key)
  for _, entry in ipairs(entries(kind == "aura" and "aura" or "bless", key)) do
    if B.Known(entry) then return entry end
  end
end

function PA.Allows(entry, class)
  local mine = PA.Mine()
  if entry.bless then
    return class ~= nil and mine.blessings[class] == entry.bless and PA.Preferred("bless", entry.bless) == entry
  end
  if entry.aura then return mine.aura == entry.aura and PA.Preferred("aura", entry.aura) == entry end
  return true
end

function PA.KnownKeys()
  local keys = {}
  for _, key in ipairs(PA.BLESSINGS) do if PA.Preferred("bless", key) then keys[#keys + 1] = key end end
  for _, key in ipairs(PA.AURAS) do if PA.Preferred("aura", key) then keys[#keys + 1] = key end end
  return keys
end

-- Message format, exactly as SmartBuff writes and reads it.
function PA.EncodeBlessings(blessings)
  local parts = {}
  for _, class in ipairs(PA.CLASSES) do
    local key = blessings and blessings[class]
    if key and IS_BLESSING[key] then parts[#parts + 1] = class .. "=" .. key end
  end
  return #parts == 0 and "-" or table.concat(parts, ",")
end

function PA.DecodeBlessings(text)
  local blessings = {}
  for pair in (text or ""):gmatch("[^,]+") do
    local class, key = pair:match("^([A-Z]+)=([%a]+)$")
    if class and IS_CLASS[class] and IS_BLESSING[key] then blessings[class] = key end
  end
  return blessings
end

-- The spells a paladin can cast, from a comma list; unknown words are dropped.
local function knownSet(text)
  local set = {}
  for key in (text or ""):gmatch("[^,]+") do set[key] = IS_BLESSING[key] or IS_AURA[key] or nil end
  return set
end

-- Records of other paladins, shared with the PallyPower sync.
function PA.Store(name, record) cache[name] = record end
function PA.Cache(name)
  if cache[name] then return cache[name], name end
  for key, record in pairs(cache) do if sameCharacter(key, name) then return record, key end end
end
PA.NamesMatch, PA.Me = sameCharacter, me

function PA.Record(name)
  if same(name, me()) then
    local mine = PA.Mine()
    local known = {}
    for _, key in ipairs(PA.KnownKeys()) do known[key] = true end
    return { lock = mine.lock and true or false, aura = mine.aura, blessings = mine.blessings, known = known }
  end
  return (PA.Cache(name))
end

-- Calls fn with every raid or party unit token (party: the four others).
local function forEachGroupUnit(fn)
  if IsInRaid() then
    for index = 1, GetNumGroupMembers() do fn("raid" .. index) end
  elseif IsInGroup() then
    for index = 1, 4 do fn("party" .. index) end
  end
end

-- Paladins in the group, you first.
function PA.Paladins()
  local list = {}
  if PA.Active() then list[1] = me() end
  forEachGroupUnit(function(unit)
    if UnitExists(unit) and not UnitIsUnit(unit, "player") and select(2, UnitClass(unit)) == "PALADIN" then
      list[#list + 1] = shortName(UnitName(unit))
    end
  end)
  return list
end

local function send(text, channel, target)
  if C_ChatInfo and C_ChatInfo.SendAddonMessage then pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, channel, target) end
end

-- To the group channel and as a whisper to every paladin, because group messages can get lost.
local function toPaladins(text)
  if not (Q.Get("buffer") and IsInGroup()) then return end
  send(text, IsInRaid() and "RAID" or "PARTY")
  forEachGroupUnit(function(unit)
    if UnitExists(unit) and not UnitIsUnit(unit, "player") and UnitIsConnected(unit)
      and select(2, UnitClass(unit)) == "PALADIN" then
      -- WoW Forever: a whisper reaches "First Surname"; UnitFullName's second value is the surname, not a realm
      local name = enhancer.FullName(unit)
      if name and name ~= UNKNOWNOBJECT then send(text, "WHISPER", name) end
    end
  end)
end

function PA.Publish()
  if not PA.Active() then return end
  local mine = PA.Mine()
  local aura = mine.aura and IS_AURA[mine.aura] and mine.aura or "-"
  toPaladins(MSG .. "STATE " .. (mine.lock and "1" or "0") .. " " .. aura .. " " .. PA.EncodeBlessings(mine.blessings))
  local known = PA.KnownKeys()
  toPaladins(MSG .. "KNOWN " .. (#known == 0 and "-" or table.concat(known, ",")))
  if PA.OnPublish then PA.OnPublish() end
end

-- Change one assignment: your own directly, another paladin's by request (refused when that paladin is locked).
-- kind: "bless" (class, key), "aura" (nil, key) or "lock" (nil, on).
function PA.Set(owner, kind, class, value)
  if same(owner, me()) then
    local mine = PA.Mine()
    if kind == "lock" then mine.lock = value and true or false
    elseif kind == "aura" then mine.aura = value
    else mine.blessings[class] = value end
    PA.Publish()
  else
    local record = PA.Record(owner)
    -- PallyPower lets the group leader and assistants change a locked paladin; SmartBuff does not
    if record and record.lock and not (record.pp and PA.IsLeader and PA.IsLeader()) then return false end
    if PA.OnSetOther then PA.OnSetOther(owner, kind, class, value) end
    if kind == "aura" then toPaladins(MSG .. "REQ " .. owner .. " aura " .. (value or "-"))
    elseif kind == "bless" then toPaladins(MSG .. "REQ " .. owner .. " bless " .. class .. " " .. (value or "-")) end
  end
  if PA.OnChange then PA.OnChange() end
  return true
end

-- Handlers for the messages that carry arguments; each returns true when the window should redraw.
local handlers = {}

function handlers.KNOWN(sender, rest, mine)
  if mine then return end
  cache[sender] = cache[sender] or { blessings = {}, known = {} }
  cache[sender].known = knownSet(rest)
  return true
end

function handlers.STATE(sender, rest, mine)
  if mine then return end
  local lock, aura, blessings, known = rest:match("^(%d) (%S+) (%S+) ?(.*)$")
  if not lock then return end
  local record = cache[sender] or { known = {} }
  record.lock, record.aura = lock == "1", IS_AURA[aura] and aura or nil
  record.blessings = PA.DecodeBlessings(blessings)
  if known and known ~= "" then record.known = knownSet(known) end -- older clients send it on this line
  cache[sender] = record
  return true
end

-- Another paladin asks to change one of your assignments.
function handlers.REQ(_, rest, mine)
  if not PA.Active() or mine then return end
  local name, kind, a, b = rest:match("^(%S+) (%S+) (%S+) ?(.*)$")
  if not (name and sameCharacter(name, me())) then return end
  local record = PA.Mine()
  if not record.lock then
    if kind == "aura" then
      record.aura = IS_AURA[a] and a or nil
    elseif kind == "bless" and IS_CLASS[a] then
      record.blessings[a] = IS_BLESSING[b] and b or nil
    else
      return
    end
  end
  PA.Publish() -- a locked paladin answers with the state that stays
  return true
end

function PA.OnMessage(text, sender)
  if type(text) ~= "string" or text:sub(1, #MSG) ~= MSG then return end
  sender = shortName(sender)
  if not sender then return end
  local body, mine = text:sub(#MSG + 1), same(sender, me())
  local changed
  if body == "HELLO" then
    if not mine then PA.Publish() end
    changed = true
  else
    local command, rest = body:match("^(%u+) (.*)$")
    local handler = command and handlers[command]
    changed = handler and handler(sender, rest, mine)
  end
  if changed and PA.OnChange then PA.OnChange() end
end

local events = CreateFrame("Frame")
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
local wasInGroup, queued = false, false
events:SetScript("OnEvent", function(_, event, prefix, text, _, sender)
  if not Q.Get("buffer") then return end
  if event == "CHAT_MSG_ADDON" then
    if prefix == PREFIX then PA.OnMessage(text, sender) end
    return
  end
  local inGroup = IsInGroup()
  if inGroup and not wasInGroup and PA.Active() and Q.Get("bufferPaladinAutoOpen") and PA.Show then PA.Show() end
  wasInGroup = inGroup
  if not inGroup or queued then return end
  -- names of new group members arrive late, so say hello again a little later
  queued = true
  for _, delay in ipairs({ 1, 6 }) do
    C_Timer.After(delay, function()
      if delay == 6 then queued = false end
      PA.Publish()
      toPaladins(MSG .. "HELLO")
    end)
  end
end)
events:RegisterEvent("CHAT_MSG_ADDON")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
