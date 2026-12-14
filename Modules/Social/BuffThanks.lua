-- Buff thanks: sends OneForAll's thank-you messages in the chosen channel after a click.
local _, enhancer = ...
local FLT = enhancer.OneForAll
if not (FLT and FLT.QoL.ThankAction and SendChatMessage and C_ChatInfo and setfenv) then return end

local Q = FLT.QoL
local thankAction = Q.ThankAction
local channels = { say = "SAY", yell = "YELL", whisper = "WHISPER" }
local marker = "\001OFAEnhancerThanks\002"
local pending = {}
local function showNext()
  if pending[1] then StaticPopup_Show("OFA_ENHANCER_BUFF_THANKS", pending[1].message, nil, pending[1]) end
end
StaticPopupDialogs.OFA_ENHANCER_BUFF_THANKS = {
  text = FLT.L["Send buff thanks?\n%s"],
  button1 = YES,
  button2 = NO,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  OnAccept = function(_, item)
    SendChatMessage(item.message, item.channel, nil, item.target)
    table.remove(pending, 1)
    C_Timer.After(0, showNext)
  end,
  OnCancel = function()
    table.remove(pending, 1)
    C_Timer.After(0, showNext)
  end,
}

-- OneForAll (6.9+) sends a thanks only as an emote: C_ChatInfo.PerformEmote(token, buffer). A channel thanks is
-- handed over as a marked token; the game lets an addon send a chat line only from a click, so it waits in a popup.
local function performEmote(token, target, ...)
  if type(token) == "string" and token:sub(1, #marker) == marker then
    local channel, body = token:sub(#marker + 1):match("^(%u+)\002(.*)$")
    if channels[channel and channel:lower()] and type(target) == "string" then
      body = body:gsub("%%[nN]", function() return target end)
      pending[#pending + 1] = { message = body, channel = channel, target = channel == "WHISPER" and target or nil }
      if #pending == 1 then showNext() end
      return
    end
  end
  return C_ChatInfo.PerformEmote(token, target, ...)
end
-- Replacing a Blizzard global would taint every emote and chat line the game sends. Only the OneForAll function
-- asking for the thanks token sees this C_ChatInfo; all its other globals still come from _G.
local chatInfo = setmetatable({ PerformEmote = performEmote }, { __index = C_ChatInfo })
local thanksEnv = setmetatable({ C_ChatInfo = chatInfo }, { __index = _G, __newindex = _G })

function Q.ThankAction(text)
  local command, message
  if type(text) == "string" then command, message = text:match("^%s*/(%a+)%s*(.-)%s*$") end
  local channel = command and channels[command:lower()]
  if not channel then return thankAction(text) end
  if message == "" then return nil end
  pcall(setfenv, 3, thanksEnv) -- level 3: pcall -> this function -> its caller (OneForAll's sendThank)
  return "emote", marker .. channel .. "\002" .. message, text
end
