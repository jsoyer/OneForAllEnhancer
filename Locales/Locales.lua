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

-- Buff thanks: Enhancer replaces OneForAll's short hint and explains its chat messages in the tooltip
-- (OneForAll's texts of 6.9+, when it began to send only emotes).
local thankShort = "Empty = /thank. Or another emote: /hello, /bow, /cheer ..."
local thankTip = "The emote is done at the player. Your own text (/emote ...) can not be sent: the game lets addons write in the chat only on a key press or click, so /thank is used instead."
L[thankShort] = L["Empty = /thank. Another emote, or /say, /yell, /whisper followed by a message."]
L[thankTip] = L[thankTip] .. " " .. L["For chat, enter /say, /yell or /whisper followed by your message. %n is the player's name. A confirmation window pops up before it is sent."]
