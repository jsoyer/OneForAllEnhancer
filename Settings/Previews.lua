local _, enhancer = ...
local FLT = enhancer.OneForAll
local Settings = enhancer.Settings
if not (FLT and Settings) then return end
local UI, L = FLT.UI, FLT.L

-- Picture previews behind the spyglass of a settings row, keyed by the row's label (Builder:row adds the spyglass).
-- [label] = { texture in Assets\Previews, shown width, height, texcoord right, bottom }; made by Dev/make_previews.py
Settings.previews = {
  ["Sparkles on lootable corpses"] = { "corpse_sparkles", 545, 560, 545/1024, 560/1024 },
  ["Sparkles on skinnable corpses"] = { "skin_sparkles", 489, 435, 489/512, 435/512 },
  ["Sparkles on living enemies"] = { "enemy_sparkles", 468, 393, 468/512, 393/512 },
  ["Sparkles on quest objects"] = { "quest_object_sparkles", 412, 403, 412/512, 403/512 },
  ["Highlight learned recipes"] = { "known_recipes", 582, 482, 582/1024, 482/512 },
  ["Class trainer spell details"] = { "trainer_details", 605, 560, 605/1024, 560/1024 },
  ["Train All button"] = { "train_all", 615, 397, 615/1024, 397/512 },
  ["Quest reward vendor prices"] = { "quest_reward_prices", 550, 225, 550/1024, 225/256 },
  ["Keep or Toss"] = { "keep_or_toss", 625, 340, 625/1024, 340/512 },
  ["Player talent summary"] = { "player_talents", 322, 216, 322/512, 216/256 },
  ["Show collection status"] = { "flight_status", 421, 316, 421/512, 316/512 },
  ["Wowhead quest links"] = { "wowhead_link", 600, 52, 600/1024, 52/64 },
  ["Fishing skill on the world map"] = { "fishing_levels", 640, 78, 640/1024, 78/128 },
  ["Spirit Healers on the world map"] = { "spirit_healers", 640, 330, 640/1024, 330/512 },
  ["Wishlist overview"] = { "wishlist_overview", 593, 560, 593/1024, 560/1024 },
  ["Group wishlist by source"] = { "wishlist_overview", 593, 560, 593/1024, 560/1024 },
  ["Open wishlist in a separate window"] = { "wishlist_overview", 593, 560, 593/1024, 560/1024 },
  ["Group finder filters"] = { "group_finder_filters", 640, 497, 640/1024, 497/512 },
  ["Offer new spells for the action bar"] = { "new_spell_bar", 573, 133, 573/1024, 133/256 },
  ["Show Bagnon slot padlocks"] = { "bagnon_padlocks", 514, 276, 514/1024, 276/512 },
  ["Reminder in the middle of the screen"] = { "buffer_reminder", 640, 144, 640/1024, 144/256 },
  ["Buffs"] = { "buffer_list", 640, 501, 640/1024, 501/512 },
  ["DamageMeter"] = { "meter_modes", 612, 526, 612/1024, 526/1024 },
  ["Lock all meter windows"] = { "meter_lock", 627, 267, 627/1024, 267/512 },
  ["KickTracker"] = { "kick_tracker", 415, 265, 415/512, 265/512 },
  ["Layer Swap"] = { "layer_swap", 472, 441, 472/512, 441/512 },
  ["Rare creatures on the world map"] = { "rare_map", 462, 300, 462/512, 300/512 },
  ["Roll Tracker"] = { "loot_rolls", 640, 413, 640/1024, 413/512 },
  ["Roll window"] = { "roll_window", 474, 511, 474/512, 511/512 },
  ["Transport timers on the world map"] = { "transport_map", 280, 135, 280/512, 135/256 },
}

local frame
function Settings.ShowPreview(label)
  local preview = Settings.previews[label]
  if not preview then return end
  if not frame then
    frame = CreateFrame("Frame", "OneForAllEnhancerPreview", UIParent)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    if UISpecialFrames then table.insert(UISpecialFrames, "OneForAllEnhancerPreview") end -- Esc closes it
    if UI.FramedPanel then UI.FramedPanel(frame) end
    frame.title = FLT.NewFS(frame, nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", 16, -14)
    local close = UI.CloseButton(frame, function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -10, -10)
    frame.picture = frame:CreateTexture(nil, "ARTWORK")
    frame.picture:SetPoint("TOPLEFT", 16, -42)
    local note = FLT.NewFS(frame, nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("BOTTOMLEFT", 16, 12)
    note:SetText(L["Example from the game. Drag to move, Escape to close."])
  end
  frame.title:SetText(L[label])
  frame.picture:SetTexture("Interface\\AddOns\\OneForAllEnhancer\\Assets\\Previews\\" .. preview[1])
  frame.picture:SetTexCoord(0, preview[4], 0, preview[5])
  frame.picture:SetSize(preview[2], preview[3])
  frame:SetSize(math.max(preview[2] + 32, 380), preview[3] + 76)
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", 0, 60)
  frame:Show()
  frame:Raise()
end
