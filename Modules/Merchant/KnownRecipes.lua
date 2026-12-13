-- Known recipes: marks recipes you already know in green at merchants.
local _, enhancer = ...
local FLT = enhancer.OneForAll
local Q = FLT and FLT.QoL
local itemInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local recipeClass = Enum and Enum.ItemClass and Enum.ItemClass.Recipe or LE_ITEM_CLASS_RECIPE
if not (Q and Q.Get and Q.On and itemInfo and recipeClass and ITEM_SPELL_KNOWN
    and MerchantFrame and MerchantFrame_UpdateMerchantInfo and MERCHANT_ITEMS_PER_PAGE
    and GetMerchantItemLink and GetMerchantNumItems and CreateFrame and UIParent and hooksecurefunc
    and SetItemButtonNameFrameVertexColor and SetItemButtonSlotVertexColor
    and SetItemButtonTextureVertexColor and SetItemButtonNormalTextureVertexColor) then return end

local key = "merchantKnownRecipes"
local tooltip
local pending = {}
local events = CreateFrame("Frame")

local function known(link)
  if not tooltip then
    tooltip = CreateFrame("GameTooltip", "OneForAllEnhancerKnownRecipeTooltip", UIParent, "GameTooltipTemplate")
  end
  tooltip:SetOwner(UIParent, "ANCHOR_NONE")
  tooltip:ClearLines()
  tooltip:SetHyperlink(link)
  for i = 2, tooltip:NumLines() do
    local line = _G[tooltip:GetName() .. "TextLeft" .. i]
    if line and line:GetText() == ITEM_SPELL_KNOWN then return true end
  end
  return false
end

local function markRecipes()
  pending = {}
  if not Q.Get(key) then return end
  local page = MerchantFrame.page or 1
  local count = GetMerchantNumItems()
  for slot = 1, MERCHANT_ITEMS_PER_PAGE do
    local index = (page - 1) * MERCHANT_ITEMS_PER_PAGE + slot
    if index > count then break end
    local link = GetMerchantItemLink(index)
    local item = link or (GetMerchantItemID and GetMerchantItemID(index))
    if item then
      local id, _, _, _, _, class = itemInfo(item)
      if not class or class == recipeClass then
        id = id or (link and tonumber(link:match("item:(%d+)"))) or (type(item) == "number" and item)
        if link and class == recipeClass and known(link) then
          local row = _G["MerchantItem" .. slot]
          local button = _G["MerchantItem" .. slot .. "ItemButton"]
          if row and button then
            SetItemButtonNameFrameVertexColor(row, 0, 1, 0)
            SetItemButtonSlotVertexColor(row, 0, 1, 0)
            SetItemButtonTextureVertexColor(button, 0, 0.9, 0)
            SetItemButtonNormalTextureVertexColor(button, 0, 0.9, 0)
          end
        elseif id and not pending[id] and C_Item and C_Item.IsItemDataCachedByID
            and not C_Item.IsItemDataCachedByID(id) then
          pending[id] = true
          if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
        end
      end
    end
  end
end

local function refresh()
  if not (MerchantFrame:IsShown() and MerchantFrame.selectedTab == 1) then return end
  if InCombatLockdown and InCombatLockdown() then
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    return
  end
  MerchantFrame_UpdateMerchantInfo()
end

hooksecurefunc("MerchantFrame_UpdateMerchantInfo", markRecipes)
Q.On(key, refresh)
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
pcall(events.RegisterEvent, events, "ITEM_DATA_LOAD_RESULT")
events:RegisterEvent("SPELLS_CHANGED")
events:SetScript("OnEvent", function(_, event, id, success)
  if event == "PLAYER_REGEN_ENABLED" then
    events:UnregisterEvent(event)
  elseif event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
    if not pending[id] then return end
    pending[id] = nil
    if not success then return end
  elseif not Q.Get(key) then
    return
  end
  refresh()
end)
