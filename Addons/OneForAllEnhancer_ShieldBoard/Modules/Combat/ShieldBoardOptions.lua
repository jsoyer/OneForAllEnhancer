-- Native implementation inspired by ShieldBoard 1.0.20 (Billie Jeanne) and nanShield.
local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end
local Q = FLT.QoL
local SB = {}
enhancer.ShieldBoard = SB
local function N(s) return s end -- marks a text that is translated where it is shown

-- ShieldBoard settings: the options, colours, alerts and sounds, their defaults, and the sound preview.
-- ShieldBoard.lua (absorb tracking) and ShieldBoardView.lua (drawing) read them through enhancer.ShieldBoard.

SB.options = {
  { N"Display",
    { "minShield", N"Ignore shields smaller than", 40, 0, 1000 },
    { "flashHit", N"Flash when a hit is absorbed", true },
    { "warnLow", N"Low shield warning", true },
    { "showNumber", N"Show absorb amount", true },
    { "showTime", N"Show time left", true },
    { "redSeconds", N"Red countdown in the last 5 seconds", false },
    { "numFont", N"Number font", "Forced Square" },
    { "numSize", N"Number size", 20, 8, 48 },
    { "numX", N"Number horizontal offset", 0, -300, 300 },
    { "numY", N"Number vertical offset", 0, -300, 300 },
  },
  { N"Arc geometry",
    { "mainScale", N"Main arc size (%)", 50, 25, 150, 5 },
    { "curveAngle", N"Curve", 15, 1, 360 },
    { "rotationOffset", N"Rotation", 0, -180, 180 },
    { "segmentCount", N"Segments", 20, 3, 100 },
    { "direction", N"Clockwise", false },
    { "mainX", N"Main arc horizontal offset", -25, -300, 300 },
    { "mainY", N"Main arc vertical offset", -50, -300, 300 },
  },
  { N"Class settings",
    { "wsTimer", N"Weakened Soul timer", true },
    { "showIF", N"Show Inner Fire arc", true },
    { "ifCombatOnly", N"Inner Fire arc only in combat", false },
    { "ifShowCharges", N"Show Inner Fire charges", false },
    { "ifChargesSize", N"Inner Fire charge text size", 20, 8, 48 },
    { "ifShowTime", N"Show Inner Fire time in the last 60 seconds", false },
    { "ifWarn", N"Inner Fire low warning", true },
    { "ifWarnAt", N"Warn at Inner Fire charges", 5, 1, 20 },
    { "flashIF", N"Flash on Inner Fire charge loss", true },
    { "ifUnlock", N"Unlock secondary arc for dragging", false },
    { "ifScale", N"Secondary arc size (%)", 100, 25, 150, 5 },
  },
  { N"Diagnostics",
    { "ifDebug", N"Print Inner Fire combat events", false },
    { "debugEnabled", N"Print ShieldBoard state changes", false },
    { "fixRemoveAura", N"Rescan after aura removal", false },
  },
}

SB.colors = {
  { "shield", N"Shield", { 0.95, 0.89, 0.56 }, { 1, 1, 0.85 } },
  { "ice", N"Ice Barrier", { 0.10, 0.28, 0.75 }, { 0.55, 0.85, 1 } },
  { "fire", N"Fire Ward", { 1, 0.55, 0.10 }, { 1, 0.85, 0.30 } },
  { "frost", N"Frost Ward", { 0.55, 0.85, 1 }, { 0.85, 0.95, 1 } },
  { "mana", N"Mana Shield", { 0.18, 0.48, 0.95 }, { 0.55, 0.80, 1 } },
  { "if", N"Inner Fire", { 1, 0.45, 0 }, { 1, 0.80, 0.20 } },
}
SB.alerts = {
  { "sndGone", N"Shield gone", 1 }, { "sndLow", N"Shield low", 2 },
  { "sndIF", N"Inner Fire low", 3 }, { "sndWS", N"Weakened Soul over", 4 },
}
SB.sounds = {
  { N"Alarm clock (high)", 12889, "ALARM_CLOCK_WARNING_3" },
  { N"Alarm clock (low)", 12867, "ALARM_CLOCK_WARNING_2" },
  { N"Raid warning", 8959, "RAID_WARNING" }, { N"Ready check", 8960, "READY_CHECK" },
  { N"Level up", 888, "LEVEL_UP" }, { N"Whisper", 3081, "TELL_MESSAGE" },
  { N"Map ping", 3175, "MAP_PING" }, { N"PvP queue", 8459, "PVP_THROUGH_QUEUE" },
  { N"Water Drop", 12867 }, { N"Robot Blip", 12867 }, { N"Temple Bell", 12889 },
  { N"Bike Horn", 8959 }, { N"Air Horn", 8959 }, { N"Warning Siren", 8959 },
  { N"Group invite", 880, "IG_PLAYER_INVITE" }, { N"Battle.net toast", 18019, "UI_BNET_TOAST" },
  { N"Spellbook", 829, "IG_SPELLBOOK_OPEN" }, { N"Auction house", 5274, "AUCTION_WINDOW_OPEN" },
  { N"Coins", 120, "LOOT_WINDOW_COIN_SOUND" }, { N"Quest abandoned", 846, "IG_QUEST_LOG_ABANDON_QUEST" },
  { N"Custom" },
}

local ranges = {}
local function default(key, value) Q.DEFAULTS["sb_" .. key] = value end
function SB.Get(key)
  local name = "sb_" .. key
  local value, fallback = Q.Get(name), Q.DEFAULTS[name]
  if type(value) ~= type(fallback) then return fallback end
  if type(value) == "table" then
    for i = 1, #fallback do
      local part = value[i]
      if type(part) ~= "number" or part ~= part or math.abs(part) == math.huge
        or (key ~= "secondaryPosition" and (part < 0 or part > 1)) then return fallback end
    end
  elseif ranges[key] then
    local option = ranges[key]
    if value ~= value then return fallback end
    return math.floor(math.max(option[4], math.min(option[5], value)) + 0.5)
  end
  return value
end
local get = SB.Get
Q.DEFAULTS.shieldBoard = false
default("ownColor", false)
default("secondaryPosition", { 0, 0 })
default("innerMax", 20)
for _, group in ipairs(SB.options) do
  for i = 2, #group do
    local option = group[i]
    default(option[1], option[3])
    if option[4] then ranges[option[1]] = option end
  end
end
ranges.innerMax = { [4] = 20, [5] = 100 }
for _, color in ipairs(SB.colors) do
  local key = color[1]
  default(key .. "Color", color[3])
  default(key .. "Grad", false)
  default(key .. "GradColor", color[4])
end
for _, alert in ipairs(SB.alerts) do
  default(alert[1], false)
  default(alert[1] .. "Sound", alert[3])
  ranges[alert[1] .. "Sound"] = { [4] = 1, [5] = #SB.sounds }
  default(alert[1] .. "Custom", "")
end

function SB.Media(kind, name)
  local media = LibStub and LibStub("LibSharedMedia-3.0", true)
  return media and media:Fetch(kind, name, true)
end

local function play(api, value)
  if api and value then
    local ok, played = pcall(api, value, "Master")
    return ok and played
  end
end

function SB.Preview(key)
  local index = get(key .. "Sound")
  local sound = SB.sounds[index]
  if index == #SB.sounds then
    local custom = get(key .. "Custom"):match("^%s*(.-)%s*$")
    if custom ~= "" and (play(PlaySoundFile, SB.Media("sound", custom))
      or play(PlaySound, tonumber(custom))
      or ((custom:find("[/\\]") or custom:find("%.%a+$")) and play(PlaySoundFile, custom))) then return end
    sound = SB.sounds[Q.DEFAULTS["sb_" .. key .. "Sound"]]
  elseif index and index >= 9 and index <= 14 and sound
    and play(PlaySoundFile, SB.Media("sound", sound[1])) then
    return
  end
  if sound then
    local kit = sound[3] and SOUNDKIT and SOUNDKIT[sound[3]]
    if not play(PlaySound, kit) and sound[2] ~= kit then play(PlaySound, sound[2]) end
  end
end
