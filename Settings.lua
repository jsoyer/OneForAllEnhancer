local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end
local UI, L, Q, R = FLT.UI, FLT.L, FLT.QoL, FLT.Restocking
local SB = enhancer.ShieldBoard

local function createSettings(parent, category)
  local content = CreateFrame("Frame", nil, parent)
  content:SetSize(parent:GetWidth() - 8, 1)
  local y = -4
  local refreshers = {}
  local function row(label, description, indent, tip)
    local holder = CreateFrame("Button", nil, content)
    holder:SetPoint("TOPLEFT", 0, y)
    holder:SetPoint("TOPRIGHT", 0, y)
    holder:SetHeight(34)
    y = y - 36
    local highlight = holder:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(FLT.SkinC(0.90, 0.66, 0.22, 0.06))
    local title = FLT.NewFS(holder, nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOPLEFT", 60 + (indent or 0), -3)
    title:SetText(L[label])
    local subtitle = FLT.NewFS(holder, nil, "OVERLAY", "GameFontDisableSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    subtitle:SetText(description and L[description] or "")
    if tip then
      holder:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 56, 2)
        GameTooltip:AddLine(L[label], 1, 0.82, 0)
        GameTooltip:AddLine(L[tip], 1, 1, 1, true)
        GameTooltip:Show()
      end)
      holder:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    return holder
  end
  local function heading(label)
    UI.SectionTitle(content, L[label], 4, y, -8)
    y = y - 30
  end
  local function checkbox(label, description, indent, get, set, tip)
    local holder = row(label, description, indent, tip)
    local check = FLT.SkinBlizz(CreateFrame("CheckButton", nil, holder, "UICheckButtonTemplate"))
    check:SetSize(24, 24)
    check:SetPoint("LEFT", 8 + (indent or 0), 0)
    check:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
    holder:SetScript("OnClick", function() check:Click() end)
    refreshers[#refreshers + 1] = function() check:SetChecked(get()) end
  end
  local function option(key, label, description, indent, tip)
    checkbox(label, description, indent, function() return Q.Get(key) end, function(value) Q.Set(key, value) end, tip)
  end

  if category == "combat" then
    local function toggle(key, label, description)
      checkbox(label, description, nil, function() return SB.Get(key) end,
        function(value) SB.Set(key, value) end)
    end
    local function edit(key, label, minimum, maximum, step, description)
      local holder = row(label, description)
      local field = FLT.SkinBlizz(CreateFrame("EditBox", nil, holder, "InputBoxTemplate"))
      field:SetSize(minimum and 65 or 165, 22)
      field:SetPoint("RIGHT", -10, 0)
      field:SetAutoFocus(false)
      field:SetMaxLetters(minimum and 6 or 200)
      local function refresh() field:SetText(tostring(SB.Get(key))) end
      field:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
      field:SetScript("OnEscapePressed", function(self) refresh(); self:ClearFocus() end)
      field:SetScript("OnEditFocusLost", function(self)
        local value = self:GetText()
        if minimum then
          value = tonumber(value)
          if value then
            value = math.max(minimum, math.min(maximum, math.floor(value / step + 0.5) * step))
          end
        end
        if value ~= nil and value ~= SB.Get(key) then SB.Set(key, value) end
        refresh()
      end)
      refreshers[#refreshers + 1] = refresh
    end
    local function chooseColor(key, label)
      local holder = row(label)
      local button = UI.GoldButton(holder, "", 50, 22, nil, 11)
      button:SetPoint("RIGHT", -10, 0)
      local swatch = button:CreateTexture(nil, "OVERLAY")
      swatch:SetSize(30, 12)
      swatch:SetPoint("CENTER")
      local function refresh() swatch:SetColorTexture(unpack(SB.Get(key))) end
      button:SetScript("OnClick", function()
        UI.PickColor(SB.Get(key), function(r, g, b)
          SB.Set(key, { r, g, b })
          refresh()
        end)
      end)
      refreshers[#refreshers + 1] = refresh
    end
    heading("ShieldBoard")
    checkbox("Enable ShieldBoard", "Show absorb shields and class timers near the center of the screen.", nil,
      function() return Q.Get("shieldBoard") end, SB.SetEnabled)
    for _, group in ipairs(SB.options) do
      heading(group[1])
      for i = 2, #group do
        local key, label, value, minimum, maximum, step = unpack(group[i])
        if type(value) == "boolean" then
          toggle(key, label)
        else
          local hint = minimum and (L["Range"] .. " " .. minimum .. "–" .. maximum)
            or L["SharedMedia name or font file path."]
          edit(key, label, minimum, maximum, step or 1, hint)
        end
      end
    end
    heading("Colors and gradients")
    toggle("ownColor", "Use the configured shield color")
    for _, color in ipairs(SB.colors) do
      local key, label = color[1], L[color[2]]
      chooseColor(key .. "Color", label .. " " .. L["color"])
      toggle(key .. "Grad", label .. " " .. L["gradient"])
      chooseColor(key .. "GradColor", label .. " " .. L["gradient color"])
    end
    heading("Sound alerts")
    for _, alert in ipairs(SB.alerts) do
      local key = alert[1]
      toggle(key, alert[2])
      local holder = row("Sound")
      local preview = UI.GoldButton(holder, L["Preview"], 68, 22, nil, 11)
      preview:SetPoint("RIGHT", -10, 0)
      preview:SetScript("OnClick", function() SB.Preview(key) end)
      local picker = FLT.SkinBlizz(CreateFrame("DropdownButton", nil, holder, "WowStyle1DropdownTemplate"))
      picker:SetSize(152, 22)
      picker:SetPoint("RIGHT", preview, "LEFT", -6, 0)
      local function refresh()
        local sound = SB.sounds[SB.Get(key .. "Sound")]
        picker:OverrideText(L[(sound or SB.sounds[alert[3]])[1]])
      end
      picker:SetupMenu(function(_, menu)
        menu:SetScrollMode(240)
        for index, sound in ipairs(SB.sounds) do
          menu:CreateRadio(L[sound[1]], function(id) return SB.Get(key .. "Sound") == id end, function(id)
            SB.Set(key .. "Sound", id)
            refresh()
            if SB.Get(key) then SB.Preview(key) end
          end, index)
        end
      end)
      refreshers[#refreshers + 1] = refresh
      edit(key .. "Custom", "Custom sound", nil, nil, nil, L["SharedMedia name, sound file path, or sound kit ID."])
    end
    row("Based on ShieldBoard by Billie Jeanne and nanShield.")
  elseif category == "restocking" then
    heading("Merchants")
    checkbox("Restock at merchants", "Settings are per character. Hold Shift when opening a merchant to skip purchases.", nil,
      function() return R.Settings().enabled end,
      function(value) R.Settings(true).enabled = value end)
    for _, entry in ipairs({
      {"food", "Food"}, {"drink", "Drinks"}, {"ammo", "Ammo"},
      {"bandage", "Bandages", "Automatic chooses the highest usable bandage the merchant sells."},
      {"poison", "Poisons", "Automatic tops up each usable poison family the merchant sells."},
      {"reagent", "Spell reagents", "Automatic tops up each spell reagent sold for your class and level."},
    }) do
      local kind, label = entry[1], entry[2]
      local itemKey = kind .. "Item"
      local holder = row(label, "Minimum in bags. 0 disables this category.", nil, entry[3] or
        "Automatic uses the highest usable tier and prefers supplies you already carry in that tier. Ammo matches your ranged weapon. Visit merchants to add items to the list.")
      local quantity = FLT.SkinBlizz(CreateFrame("EditBox", nil, holder, "InputBoxTemplate"))
      quantity:SetSize(58, 20)
      quantity:SetPoint("RIGHT", -254, 0)
      quantity:SetAutoFocus(false)
      quantity:SetNumeric(true)
      quantity:SetMaxLetters(5)
      local function showQuantity()
        quantity:SetText(tostring(R.Settings()[kind] or 0))
      end
      quantity:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
      quantity:SetScript("OnEscapePressed", function(self) showQuantity(); self:ClearFocus() end)
      quantity:SetScript("OnEditFocusLost", function(self)
        local value = tonumber(self:GetText())
        if value then R.Settings(true)[kind] = value end
        showQuantity()
      end)
      local dropdown = FLT.SkinBlizz(CreateFrame("DropdownButton", nil, holder, "WowStyle1DropdownTemplate"))
      dropdown:SetSize(232, 22)
      dropdown:SetPoint("RIGHT", -10, 0)
      local function showSelection()
        local settings = R.Settings()
        local selected = settings.items[settings[itemKey]]
        dropdown:OverrideText(selected and selected.name or L["Automatic"])
      end
      dropdown:SetupMenu(function(_, menu)
        local settings = R.Settings()
        local function selected(id) return R.Settings()[itemKey] == id end
        local function choose(id) R.Settings(true)[itemKey] = id; showSelection() end
        menu:CreateRadio(L["Automatic"], selected, choose)
        local choices, level = {}, UnitLevel("player")
        for id, item in pairs(settings.items) do
          if item.kind == kind and (item.level <= level or id == settings[itemKey]) then choices[#choices + 1] = id end
        end
        table.sort(choices, function(a, b)
          local left, right = settings.items[a], settings.items[b]
          if left.level ~= right.level then return left.level > right.level end
          return left.name < right.name
        end)
        if #choices > 10 then menu:SetScrollMode(220) end
        for _, id in ipairs(choices) do
          local item = settings.items[id]
          menu:CreateRadio(("%s (%d)"):format(item.name, item.level), selected, choose, id)
        end
      end)
      refreshers[#refreshers + 1] = function() showQuantity(); showSelection() end
    end

  elseif category == "iface" then
    heading("Wishlist")
    option("wishlistGroupSources", "Group wishlist by source", "Group the overview by dungeon or profession, with the most wished items first.")
    option("wishlistPopout", "Open wishlist in a separate window", "Opens the Wishlist overview in a movable window.")
    option("wishlistAuctionatorSync", "Sync wishlist with Auctionator", "Keeps a separate Auctionator shopping list of this character's tradeable wishlist items.")

  elseif category == "minimap" then
    local sizeRow = row("Collector button size", "Changes the floating collector button (25–300%).", 24)
    local percent = FLT.NewFS(sizeRow, nil, "OVERLAY", "GameFontHighlight")
    percent:SetPoint("RIGHT", -10, 0)
    percent:SetText("%")
    local size = FLT.SkinBlizz(CreateFrame("EditBox", nil, sizeRow, "InputBoxTemplate"))
    size:SetSize(52, 20)
    size:SetPoint("RIGHT", percent, "LEFT", -6, 0)
    size:SetAutoFocus(false)
    size:SetNumeric(true)
    size:SetMaxLetters(8)
    size:SetJustifyH("CENTER")
    local function refreshSize()
      size:SetText(tostring(enhancer.CollectorButtonSize(Q.Get("mmCollectButtonSize"))))
    end
    size:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    size:SetScript("OnEscapePressed", function(self) refreshSize(); self:ClearFocus() end)
    size:SetScript("OnEditFocusLost", function(self)
      local value = tonumber(self:GetText())
      if value then
        local bounded = enhancer.CollectorButtonSize(value)
        if bounded ~= enhancer.CollectorButtonSize(Q.Get("mmCollectButtonSize")) then Q.Set("mmCollectButtonSize", bounded) end
      end
      refreshSize()
    end)
    refreshers[#refreshers + 1] = refreshSize
    local exclusions = row("Minimap button exclusions", "Checked buttons stay on the minimap.", 24)
    local picker = UI.GoldButton(exclusions, "", 150, 22, nil, 11)
    picker:SetPoint("RIGHT", -10, 0)
    local arrow = picker:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(12, 12)
    arrow:SetPoint("RIGHT", -8, 0)
    FLT.SetTex(arrow, UI.ASSET_ROOT .. "chevron")
    arrow:SetRotation(-math.pi / 2)
    local function show()
      local count = 0
      for _, excluded in pairs(Q.Get("mmExcludedButtons")) do if excluded then count = count + 1 end end
      picker:SetLabel(count == 0 and L["None"] or L["%d excluded"]:format(count))
    end
    local function open(self)
      local options = FLT.MinimapCollectorOptions()
      if #options == 0 then options[1] = {label = L["No minimap buttons found"], header = true} end
      UI.OpenDropDown(self, options, nil, function(name)
        local copy = {}
        for key, value in pairs(Q.Get("mmExcludedButtons")) do copy[key] = value end
        copy[name] = not copy[name] or nil
        Q.Set("mmExcludedButtons", copy)
        show()
        open(self)
      end, 220)
    end
    picker:SetScript("OnClick", open)
    refreshers[#refreshers + 1] = show

  elseif category == "loot" then
    local holder = row("Text style", "Choose how Loot Feed text stands out.", 24)
    local picker = UI.GoldButton(holder, "", 128, 22, nil, 11)
    picker:SetPoint("RIGHT", -10, 0)
    local arrow = picker:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(14, 14)
    arrow:SetPoint("RIGHT", -8, 0)
    FLT.SetTex(arrow, UI.ASSET_ROOT .. "chevron")
    arrow:SetTexCoord(0, 0.5, 0, 1)
    local choices, labels = {}, {}
    for _, style in ipairs(enhancer.LootFeedStyles) do
      labels[style.key] = L[style.label]
      choices[#choices + 1] = { key = style.key, label = labels[style.key] }
    end
    local function refreshStyle()
      picker:SetLabel(labels[Q.Get("lootFeedTextStyle")] or labels.standard)
    end
    picker:SetScript("OnClick", function(self)
      UI.OpenDropDown(self, choices, Q.Get("lootFeedTextStyle"), function(key)
        Q.Set("lootFeedTextStyle", key)
        refreshStyle()
      end)
    end)
    refreshers[#refreshers + 1] = refreshStyle
  elseif category == "spells" then
    option("healBotLowRank", "Check HealBot spell ranks", "Offers the highest known rank for HealBot click bindings.")
  elseif category == "tips" then
    option("tipMouseNoFade", "Hide immediately", "Closes mouse-positioned tooltips without fading.", 24)
    option("tipMouseNoUnitFrames", "Keep unit frame tooltips in their usual position", "Keeps party, raid, and other unit frame tooltips away from the mouse.", 24)
  elseif category == "map" then
    checkbox("Fade world map while moving", "Makes the world map transparent while your character moves.", nil,
      function() return C_CVar.GetCVarBool("mapFade") end,
      function(value) Q.Set("mapFadeWhileMoving", value) end)
    option("nearbyTransportTimers", "Boat and zeppelin timers", "Show arrival and departure countdowns near docks and towers.")
    option("mapTransportTimers", "Transport timers on the world map", "Show countdowns beside boat and zeppelin pins from Map Landmarks.")
    option("shareTransportTimers", "Share transport timers", "Exchange recent route sightings with other Enhancer users in your guild, party, or raid.")

  elseif category == "misc" then
    option("bagnonBlizzardStyleSort", "Blizzard-style Bagnon sorting", "Use Blizzard-style ordering with Bagnon's slot locks in your bags and personal bank.")
    option("bagnonAltClickLock", "Alt-click to lock Bagnon slots", "Alt-left-click a slot in your bags or personal bank to lock or unlock it for Bagnon's local sort.")
    option("nearbyRareAlerts", "Nearby rare alerts", "Shows a popup when a rare creature is nearby.")
    option("playerTooltipTalents", "Player talent summary", "Shows the main talent tree and points spent in each tree on player tooltips.")
    option("questRewardVendorPrices", "Quest reward vendor prices", "Shows the vendor price per item on quest rewards.")
    option("hideCombatLog", "Hide combat log", "Hides the docked combat log tab. Requires a UI reload.")
    option("chatScrollback", "Chat history", "Restores chat after reloading or logging in.")
    local historyRow = row("Lines to keep per chat tab", nil, 16,
      "Prat or ForeverPlus controls restoration while its chat history is enabled.")
    local historyPicker = UI.GoldButton(historyRow, "", 92, 22, nil, 11)
    historyPicker:SetPoint("RIGHT", -10, 0)
    local function refreshLimit() historyPicker:SetLabel(tostring(enhancer.ChatHistoryLimit())) end
    local function historyOptions(first, step, selected)
      local options = {}
      for value = first, first + step * 9, step do
        local last = value + step - 1
        local item = {label = step == 1 and tostring(value) or ("%d–%d"):format(value, last)}
        if step == 1 then
          item.key, item.checked = value, value == selected
        else
          item.children = historyOptions(value, step / 10, selected)
          item.part = selected >= value and selected <= last
        end
        options[#options + 1] = item
      end
      return options
    end
    historyPicker:SetScript("OnClick", function(self)
      UI.OpenCascadeMenu(self, function() return historyOptions(1, 100, enhancer.ChatHistoryLimit()) end, function(value)
        Q.Set("chatScrollbackLines", value)
        refreshLimit()
      end, 92)
    end)
    refreshers[#refreshers + 1] = refreshLimit
    heading("Flight Masters")
    option("lmFlightStatus", "Show collection status", "Colours flight master pins and shows collection status in tooltips.")
    option("lmFlightTooltipColor", "Colour tooltip text", "Uses collection colours for the status text.", 16)
    for _, entry in ipairs({
      {"Collected: Yes", "lmFlightKnownColor"},
      {"Collected: No", "lmFlightLockedColor"},
      {"Collected: Unknown", "lmFlightUnknownColor"},
    }) do
      local key = entry[2]
      local holder = row(entry[1], nil, nil, "Click to choose a colour.")
      local button = UI.GoldButton(holder, "", 50, 22, nil, 11)
      button:SetPoint("RIGHT", -10, 0)
      local swatch = button:CreateTexture(nil, "OVERLAY")
      swatch:SetSize(30, 12)
      swatch:SetPoint("CENTER")
      local function show() swatch:SetColorTexture(unpack(Q.Get(key))) end
      button:SetScript("OnClick", function()
        UI.PickColor(Q.Get(key), function(r, g, b)
          Q.Set(key, {r, g, b})
          show()
        end)
      end)
      refreshers[#refreshers + 1] = show
    end
  end
  content:SetHeight(-y + 8)
  content:SetScript("OnShow", function()
    for _, refresh in ipairs(refreshers) do refresh() end
  end)
  content:Hide()
  return content
end

for _, spec in ipairs(UI.panels) do
  if spec.key == "qol" then
    local create = spec.create
    spec.create = function(parent)
      local nav, body, search, scroll
      local sideNav, pageHeader, placeScroll = UI.SideNav, UI.PageHeader, UI.PlaceScrollBar
      UI.SideNav = function(...)
        local frame, y = sideNav(...)
        nav = nav or frame
        return frame, y
      end
      UI.PageHeader = function(frame, ...)
        local header = pageHeader(frame, ...)
        if not body then body, search = frame, header.box end
        return header
      end
      UI.PlaceScrollBar = function(frame, ...)
        if frame:GetParent() == body and not scroll then scroll = frame end
        return placeScroll(frame, ...)
      end
      local ok, panel = pcall(create, parent)
      UI.SideNav, UI.PageHeader, UI.PlaceScrollBar = sideNav, pageHeader, placeScroll
      if not ok then error(panel, 0) end
      local content = scroll and scroll:GetScrollChild()
      if not (nav and body and content and search) then
        FLT.Msg(L["OneForAll Enhancer could not attach to the Quality of Life panel."])
        return panel
      end
      local entries, positions = {}, {}
      local pages = {
        { key = "restocking", after = "loot", label = "Restocking", icon = "Interface\\Icons\\INV_Misc_Food_15",
          description = "Keep supplies in your bags." },
        { key = "combat", after = "spells", label = "Combat", icon = "Interface\\Icons\\Ability_Warrior_ShieldWall",
          description = "Configure the ShieldBoard combat overlay." },
      }
      for _, entry in ipairs({nav:GetChildren()}) do
        if entry.key and entry.SetActive then
          local _, _, _, _, offset = entry:GetPoint()
          positions[entry.key] = offset
          entries[#entries + 1] = entry
        end
      end
      if not (positions.loot and positions.spells) then return panel end
      for _, entry in ipairs(entries) do
        local point, relative, anchor, x, y = entry:GetPoint()
        local offset = 0
        for _, page in ipairs(pages) do
          if y < positions[page.after] then offset = offset + UI.NAV.step end
        end
        if offset > 0 then
          entry:ClearAllPoints()
          entry:SetPoint(point, relative, anchor, x, y - offset)
        end
      end
      local extra = {}
      for _, page in ipairs(pages) do
        local y = positions[page.after] - UI.NAV.step
        for _, other in ipairs(pages) do
          if positions[other.after] > positions[page.after] then y = y - UI.NAV.step end
        end
        page.entry = UI.NavEntry(nav, y, L[page.label], page.icon)
        extra[page.key] = page
      end
      local section, current, resizing = {}, "iface", false
      local categories = {iface = true, map = true, misc = true, tips = true, loot = true, spells = true}
      local function showGroup(key, height, afterLabel)
        local page = section[key] or createSettings(content, key)
        section[key] = page
        local top, boundary, extra = height, nil, page:GetHeight()
        if afterLabel then
          for _, row in ipairs({content:GetChildren()}) do
            if row:IsShown() and row.label and row.label:GetText() == L[afterLabel] then
              local _, _, _, _, offset = row:GetPoint()
              boundary = offset
              top = -offset + row:GetHeight() + 2
              break
            end
          end
        end
        if boundary then
          local function shift(widget)
            local point, relative, anchor, x, y = widget:GetPoint()
            if widget ~= page and widget:IsShown() and point == "TOPLEFT" and y < boundary - 1 then
              widget:ClearAllPoints()
              widget:SetPoint(point, relative or content, anchor or point, x, y - extra)
            end
          end
          for _, widget in ipairs({content:GetChildren()}) do shift(widget) end
          for _, widget in ipairs({content:GetRegions()}) do
            if widget.divider then shift(widget) end
          end
        end
        page:ClearAllPoints()
        page:SetPoint("TOPLEFT", 4, -top)
        page:Show()
        return height + extra
      end
      local function append(height)
        for _, page in pairs(section) do page:Hide() end
        if not categories[current] or (search:GetText() or "") ~= "" then return end
        if current == "iface" then height = showGroup("minimap", height, "Collect minimap buttons") end
        if current == "map" then
          height = showGroup(current, height, "Remove Fog")
        elseif current == "tips" then
          height = showGroup(current, height, "Not in dungeons and raids")
        elseif current == "loot" then
          height = showGroup(current, height, "Show profession skill-ups")
        else
          height = showGroup(current, height)
        end
        resizing = true
        content:SetHeight(height)
        resizing = false
      end
      hooksecurefunc(content, "SetHeight", function(_, height)
        if not resizing then append(height) end
      end)
      append(content:GetHeight())
      local function hideExtra()
        for _, page in ipairs(pages) do
          page.entry:SetActive(false)
          if page.body then page.body:Hide() end
        end
      end
      local function showRelease(key)
        current = key
        hideExtra()
        body:Show()
      end
      for _, entry in ipairs(entries) do
        local onClick = entry:GetScript("OnClick")
        entry:SetScript("OnClick", function(self, ...)
          showRelease(self.key)
          onClick(self, ...)
        end)
      end
      local select = UI.QoLSelect
      UI.QoLSelect = function(key)
        if extra[key] then
          local entry = extra[key].entry
          entry:GetScript("OnClick")(entry)
          return
        end
        showRelease(key)
        select(key)
      end
      for _, page in ipairs(pages) do
        page.entry:SetScript("OnClick", function()
          if search:GetText() ~= "" then search:SetText("") end
          hideExtra()
          current = page.key
          if not page.body then
            page.body = CreateFrame("Frame", nil, panel)
            page.body:SetAllPoints(body)
            local header = UI.PageHeader(page.body, {})
            header:Set(page.icon, L[page.label], L[page.description])
            header.box:Hide()
            local pageScroll = FLT.SkinBlizz(CreateFrame("ScrollFrame", nil, page.body, "UIPanelScrollFrameTemplate"))
            pageScroll:SetPoint("TOPLEFT", 10, -60)
            pageScroll:SetPoint("BOTTOMRIGHT", -28, 8)
            UI.PlaceScrollBar(pageScroll)
            local holder = CreateFrame("Frame", nil, pageScroll)
            holder:SetSize(content:GetWidth(), 1)
            pageScroll:SetScrollChild(holder)
            local settings = createSettings(holder, page.key)
            settings:SetPoint("TOPLEFT", 4, -4)
            holder:SetHeight(settings:GetHeight() + 8)
            settings:Show()
          end
          for _, entry in ipairs(entries) do entry:SetActive(false) end
          page.entry:SetActive(true)
          body:Hide()
          page.body:Show()
        end)
      end
      enhancer.settingsAttached = true
      return panel
    end
    break
  end
end
