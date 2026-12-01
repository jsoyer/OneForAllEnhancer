local _, enhancer = ...
local FLT = enhancer.OneForAll
if not (FLT and FLT.QoL.ThankAction and SendChatMessage) then return end

local Q = FLT.QoL
local thankAction, sendChatMessage = Q.ThankAction, SendChatMessage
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
    sendChatMessage(item.message, item.channel)
    table.remove(pending, 1)
    C_Timer.After(0, showNext)
  end,
  OnCancel = function()
    table.remove(pending, 1)
    C_Timer.After(0, showNext)
  end,
}

function Q.ThankAction(text)
  local command, message
  if type(text) == "string" then command, message = text:match("^%s*/(%a+)%s*(.-)%s*$") end
  local channel = command and channels[command:lower()]
  if not channel then return thankAction(text) end
  if message == "" then return nil end
  return "text", marker .. channel .. "\002%n\002" .. message, text
end

function SendChatMessage(message, chatType, language, target, ...)
  if chatType == "EMOTE" and type(message) == "string" and message:sub(1, #marker) == marker then
    local channel, recipient, body = message:sub(#marker + 1):match("^(%u+)\002([^\002]+)\002(.*)$")
    if channels[channel and channel:lower()] then
      if channel ~= "WHISPER" then
        pending[#pending + 1] = { message = body, channel = channel }
        if #pending == 1 then showNext() end
        return
      end
      return sendChatMessage(body, channel, language, recipient, ...)
    end
  end
  return sendChatMessage(message, chatType, language, target, ...)
end
