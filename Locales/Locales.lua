local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end
local L = FLT.L

-- Each Locales/<language>.lua puts a function into enhancer.LOCALES; only the chosen language's table is built.
-- Russian.lua loads first, so "ruRU" is already one of OneForAll's languages here.
local make = enhancer.LOCALES and enhancer.LOCALES[FLT.Language()]
if make then
  for key, value in pairs(make()) do L[key] = value end
end

-- Texts that stand next to names from the game client (spell names) follow the client's language, even when
-- OneForAll is set to another one. English keys are the English texts; nil means OneForAll's language is the client's.
local client = FLT.ClientLocale and FLT.ClientLocale() or "enUS"
local clientTexts
if client ~= FLT.Language() then
  local makeClient = enhancer.LOCALES and enhancer.LOCALES[client]
  clientTexts = makeClient and makeClient() or {}
end
enhancer.LOCALES = nil
function enhancer.ClientText(key)
  if clientTexts then return clientTexts[key] or key end
  return L[key]
end

-- Buff thanks: Enhancer replaces OneForAll's short hint and explains its chat messages in the tooltip.
local thankShort = "Empty = /thank. Or another emote (/hello) or your own text (/emote says thank you, %n!)."
local thankTip = "An emote command like /hello, /bow or /cheer is done at the player. /emote, /e, /me or text without a slash becomes an emote line in the chat; %n is the player's name."
L[thankShort] = L["Empty = /thank. Emote, custom text, or /say, /yell, /whisper."]
L[thankTip] = L[thankTip] .. " " .. L["For chat, enter /say, /yell or /whisper followed by your message. %n is the player's name. A confirmation window pops up for /say and /yell. Whispers and emotes do not need confirmation."]
