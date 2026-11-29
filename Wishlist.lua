local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end
local UI, L, Q = FLT.UI, FLT.L, FLT.QoL

function UI.EnchantWishKey(enchant)
  return "ench:" .. (enchant.s and ("s" .. enchant.s) or ("i" .. tostring(enchant.i)))
end

local function wishlist()
  return OneForAllCharDB and OneForAllCharDB.wishlist or {}
end

hooksecurefunc(FLT, "ToggleWishlist", UI.RefreshWishlistOverview)
Q.On("wishlistGroupSources", UI.RefreshWishlistOverview)

local confirm = UI.Confirm
function UI.Confirm(text, onYes, label, ...)
  if label == L["Clear all"] or label == L["Clear smart"] then
    return confirm(text, function(...)
      onYes(...)
      UI.RefreshWishlistOverview()
    end, label, ...)
  end
  return confirm(text, onYes, label, ...)
end

local create = UI.CreateGearPlanner
function UI.CreateGearPlanner(parent)
  local tabLabels = {[L["Suggested"]] = true, [L["Cheap Upgrades"]] = true,
    [L["BiS List"]] = true, [L["Wishlist"]] = true}
  local createdTabs = {}
  local goldButton = UI.GoldButton
  UI.GoldButton = function(owner, label, ...)
    local button = goldButton(owner, label, ...)
    if tabLabels[label] then createdTabs[button] = label end
    return button
  end
  local ok, frame = pcall(create, parent)
  UI.GoldButton = goldButton
  if not ok then error(frame, 0) end
  local search = frame.searchBox
  if not search then return frame end
  local right = search:GetParent()
  local wishTab
  for tab, label in pairs(createdTabs) do
    if tab:GetParent() == right and label == L["Wishlist"] then wishTab = tab; break end
  end
  if not wishTab then return frame end
  local button = UI.GoldButton(right, L["Overview"], 96, 20, nil, 11)
  button:SetPoint("TOPRIGHT", -32, -76)
  button:Hide()
  button:SetScript("OnClick", function()
    search:ClearFocus()
    UI.OpenWishlistOverview(right, wishlist, function() frame:Refresh() end)
  end)
  hooksecurefunc(search, "SetPoint", function(self, point, x, y)
    if button:IsShown() and point == "TOPRIGHT" and x == -32 and y == -76 then
      self:ClearAllPoints()
      self:SetPoint("TOPLEFT", 16, -76)
      self:SetPoint("RIGHT", button, "LEFT", -8, 0)
    end
  end)
  for tab in pairs(createdTabs) do
    if tab:GetParent() == right then
      local onClick = tab:GetScript("OnClick")
      tab:SetScript("OnClick", function(self, ...)
        button:SetShown(self == wishTab)
        if self ~= wishTab then UI.HideInlineWishlistOverview() end
        onClick(self, ...)
      end)
    end
  end
  frame:HookScript("OnHide", UI.HideInlineWishlistOverview)
  return frame
end
