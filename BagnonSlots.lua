local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end

local Q, key = FLT.QoL, "bagnonAltClickLock"
local bagnon, enabled
local installed = setmetatable({}, { __mode = "k" })
local hookedGroups = {}

local function liveSlot(button)
  local frame = button.frame
  return (frame.id == "inventory" or (frame.id == "bank" and bagnon.IsForever and button:GetBag() <= bagnon.LastBankBag))
    and frame:GetOwner() == bagnon.player and not button:IsCached()
end

local function refresh(button)
  local cache = enabled and liveSlot(button) and button:GetBagInfo(button:GetBag())
  installed[button]:SetShown(not not (cache and cache.locked and cache.locked[button:GetID()]))
end

local function install(button)
  local icon = button:CreateTexture(nil, "OVERLAY", nil, 7)
  icon:SetAtlas("legionmission-lock")
  icon:SetSize(12, 12)
  icon:SetPoint("TOPLEFT", 1, -1)
  installed[button] = icon

  local function lockCache(self, mouseButton)
    if enabled and mouseButton == "LeftButton" and not bagnon.lockMode and not InCombatLockdown()
      and IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown()
      and not GetCursorInfo() and not SpellIsTargeting() and liveSlot(self) then
      return self:GetBagInfo(self:GetBag())
    end
  end

  local click = button:GetScript("OnClick")
  button:SetScript("OnClick", function(self, mouseButton, down, ...)
    if lockCache(self, mouseButton) then return end
    if click then return click(self, mouseButton, down, ...) end
  end)

  local postClick = button:GetScript("PostClick")
  button:SetScript("PostClick", function(self, mouseButton, down, ...)
    local cache = lockCache(self, mouseButton)
    if cache then
      if not down then
        local locked = GetOrCreateTableEntry(cache, "locked")
        locked[self:GetID()] = not locked[self:GetID()] or nil
        self:SendSignal("LOCKING_TOGGLED")
      end
      return
    end
    if postClick then return postClick(self, mouseButton, down, ...) end
  end)
  hooksecurefunc(button, "UpdateIgnored", refresh)
end

local function refreshGroup(group)
  for _, button in ipairs(group.buttons) do
    if not installed[button] and enabled and not InCombatLockdown() then install(button) end
    if installed[button] then refresh(button) end
  end
end

local function refreshFrame(id, class)
  if not class then return end
  if enabled and not hookedGroups[class] then
    hooksecurefunc(class, "Layout", refreshGroup)
    hookedGroups[class] = true
  end
  local frame = bagnon.Frames:Get(id)
  local group = frame and rawget(frame, "ItemGroup")
  if group then refreshGroup(group) end
end

local function apply()
  if InCombatLockdown() then return end
  enabled = Q.Get(key)
  enhancer.ApplyBagnonSort()
  local addon = _G.Bagnon
  if not bagnon and enabled and addon and addon.Frames then bagnon = addon end
  if not bagnon then return end
  refreshFrame("inventory", bagnon.InventoryItemGroup)
  if bagnon.IsForever then refreshFrame("bank", bagnon.BankItemGroup) end
end

Q.On(key, apply)
Q.On("bagnonBlizzardStyleSort", apply)
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, name)
  if event == "ADDON_LOADED" and name ~= "Bagnon" and name ~= "Bagnon_Bank" then return end
  apply()
end)

local before = {}
local function field(value)
  return value == nil and "?" or tostring(value)
end

local function snapshot(area)
  local addon = _G.Bagnon
  if not addon then return nil, "Sort debug requires Bagnon to be loaded." end
  local bank = area == "bank"
  if bank and not (addon.Events and addon.Events.AtBank) then
    return nil, "Open your personal bank before capturing its layout."
  end

  local C = C_Container
  local version, build = GetBuildInfo()
  local direction = C.GetSortBagsRightToLeft and tostring(C.GetSortBagsRightToLeft()) or "unknown"
  local lines = { ("WoW %s (%s), %s, area=%s, sortRightToLeft=%s"):format(version, build, GetLocale(), area, direction) }
  local flags = Enum.BagSlotFlags or {}
  local bags = bank and addon.BankBags or addon.InventoryBags
  for _, bag in ipairs(bags) do
    local slots = (not bank or bag <= addon.LastBankBag) and C.GetContainerNumSlots(bag) or 0
    if slots > 0 then
      local _, family = C.GetContainerNumFreeSlots(bag)
      local filters = {}
      if bag == BACKPACK_CONTAINER then
        if C.GetBackpackAutosortDisabled and C.GetBackpackAutosortDisabled() then filters[1] = "DisableAutoSort" end
      elseif bag > BACKPACK_CONTAINER and C.GetBagSlotFlag then
        for name, flag in pairs(flags) do
          if (name:match("^Class") or name == "DisableAutoSort") and C.GetBagSlotFlag(bag, flag) then
            filters[#filters + 1] = name
          end
        end
        table.sort(filters)
      end
      lines[#lines + 1] = ("bag=%d slots=%d family=%s filters=%s"):format(bag, slots, tostring(family), table.concat(filters, ","))
      for slot = 1, slots do
        local item = C.GetContainerItemInfo(bag, slot)
        if item then
          local name, _, _, level, required, _, _, maxStack, equip, _, price, class, subclass, _, expansion, _, reagent = C_Item.GetItemInfo(item.hyperlink or item.itemID)
          local id = item.itemID
          local itemFamily = C_Item.GetItemFamily and C_Item.GetItemFamily(id)
          local variant = item.hyperlink and item.hyperlink:match("|H([^|]+)|h")
          if variant then variant = variant:gsub("Player%-%d+%-%x+", "Player-redacted") end
          lines[#lines + 1] = table.concat({ slot, id, field(item.stackCount), field(item.quality), field(class),
            field(subclass), field(level), field(required), field(maxStack), field(equip), field(itemFamily),
            field(expansion), field(reagent), field(price), field(name), field(variant) }, "\t")
        end
      end
    end
  end
  if #lines == 1 then return nil, "No accessible " .. area .. " slots found." end
  return table.concat(lines, "\n")
end

SLASH_ONEFORALL_ENHANCER_SORTDEBUG1 = "/ofasortdebug"
SlashCmdList.ONEFORALL_ENHANCER_SORTDEBUG = function(message)
  local command = strtrim(message):lower()
  local area = "inventory"
  local bankCommand = command:match("^bank%s+(%a+)$")
  if bankCommand then area, command = "bank", bankCommand end
  if command ~= "before" and command ~= "after" then
    print("Usage: /ofasortdebug before|after for bags, or /ofasortdebug bank before|after for your personal bank.")
    return
  end
  local prefix = area == "bank" and "/ofasortdebug bank " or "/ofasortdebug "
  if command == "after" and not before[area] then
    print("Run " .. prefix .. "before first.")
    return
  end
  local current, reason = snapshot(area)
  if not current then
    print(reason)
  elseif command == "before" then
    before[area] = current
    print("Captured " .. area .. ". Sort with Blizzard Sorting, then run " .. prefix .. "after.")
  else
    local header = "slot\tid\tcount\tquality\tclass\tsubclass\tilvl\trequired\tmaxStack\tequip\titemFamily\texpansion\treagent\tvendorCopper\tname\tlinkData"
    FLT.UI.ShowTextBox("Bagnon sort debug", "Copy the selected text with Ctrl+C.",
      header .. "\n\nBEFORE\n" .. before[area] .. "\n\nAFTER\n" .. current)
  end
end
