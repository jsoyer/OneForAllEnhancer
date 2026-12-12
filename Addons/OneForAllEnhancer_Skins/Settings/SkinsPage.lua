local _, enhancer = ...
local FLT = enhancer.OneForAll
local Settings = enhancer.Settings
if not (FLT and Settings and enhancer.Skins) then return end
local UI, L, Q = FLT.UI, FLT.L, FLT.QoL

-- The "Skins (Enh.)" tab.
function Settings.pages.skins(page)
  page:heading("Skins")
  local skinRow = page:row("UI skin", "Changes the look of OneForAll's windows. Requires a UI reload.")
  local skinPicker = UI.GoldButton(skinRow, "", 150, 22, nil, 11)
  skinPicker:SetPoint("RIGHT", -10, 0)
  local skinArrow = skinPicker:CreateTexture(nil, "OVERLAY")
  skinArrow:SetSize(14, 14)
  skinArrow:SetPoint("RIGHT", -8, 0)
  FLT.SetTex(skinArrow, UI.ASSET_ROOT .. "chevron")
  skinArrow:SetTexCoord(0, 0.5, 0, 1)
  local skinChoices, skinLabels = {}, {}
  for _, skin in ipairs(enhancer.Skins.list) do
    skinLabels[skin.key] = L[skin.label]
    skinChoices[#skinChoices + 1] = { key = skin.key, label = skinLabels[skin.key] }
  end
  local function refreshSkin() skinPicker:SetLabel(skinLabels[Q.Get("uiSkin")] or skinLabels.oneforall) end
  skinPicker:SetScript("OnClick", function(self)
    UI.OpenDropDown(self, skinChoices, Q.Get("uiSkin"), function(key)
      if key == Q.Get("uiSkin") then return end
      Q.Set("uiSkin", key)
      refreshSkin()
      UI.Confirm(L["The skin changes after a reload of the interface."], nil, L["Reload"], "/reload")
    end)
  end)
  page:addRefresher(refreshSkin)
end
