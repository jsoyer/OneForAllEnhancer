local _, enhancer = ...
local FLT = enhancer.OneForAll
if not (FLT and FLT.L) then return end
local L = FLT.L

-- "Copy Macro" on the settings pages: an account-wide macro that runs a module's slash command, with a fitting Blizzard
-- icon, put on the cursor to drop on an action bar. An existing macro of that name is reused and gets the command back.
local function say(text) DEFAULT_CHAT_FRAME:AddMessage("OneForAll Enhancer: " .. text, 1, 1, 1) end

function enhancer.CopyMacro(name, body, icon)
  if not (CreateMacro and EditMacro and GetMacroIndexByName and PickupMacro) then return end
  if InCombatLockdown and InCombatLockdown() then say(L["Macros cannot be changed in combat."]); return end
  icon = GetFileIDFromPath and GetFileIDFromPath("Interface\\Icons\\" .. icon) or icon
  local index = GetMacroIndexByName(name)
  if index and index > 0 then
    index = EditMacro(index, name, icon, body) or index
  else
    index = CreateMacro(name, icon, body, false)
  end
  if not index or index == 0 then say(L["No free macro slot."]); return end
  PickupMacro(index)
end
