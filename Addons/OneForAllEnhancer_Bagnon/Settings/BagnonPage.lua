-- Settings page of the Bagnon sub-addon.
local _, enhancer = ...
local FLT = enhancer.OneForAll
local Settings = enhancer.Settings
if not (FLT and Settings) then return end
local UI, L, Q = FLT.UI, FLT.L, FLT.QoL

local function bagnonSortSettings(page)
  local key = "bagnonBlizzardStyleSort"
  local refresh
  page:checkbox("Blizzard-style Bagnon sorting", "Use Blizzard-style ordering with Bagnon's slot locks in your bags and personal bank.", nil,
    function() return Q.Get(key) end, function(value)
      Q.Set(key, value)
      if refresh then refresh() end
    end)
  if not enhancer.GetBagnonSortOrder then return end

  local holder = page:row("Sort order", "Reorder groups and free slots for the next Bagnon sort.", 16)
  local edit = UI.GoldButton(holder, L["Edit"], 110, 22)
  edit:SetPoint("RIGHT", -10, 0)
  local opened, rows, order = false, {}
  local finish = page:collapsible(function() return opened end)
  local function move(index, offset)
    if not opened or not Q.Get(key) or not order[index + offset] then return end
    order[index], order[index + offset] = order[index + offset], order[index]
    Q.Set("bagnonSortOrder", order)
    refresh()
  end
  local function editorRow()
    local blank = ""
    local row = page:row(blank, nil, 16)
    -- The editor's changing labels are reached via the searchable Sort order row.
    page.rows[#page.rows] = nil
    return row
  end
  for index in ipairs(enhancer.GetBagnonSortOrder()) do
    local row = editorRow()
    local up = UI.GoldButton(row, L["Move up"], 96, 22)
    local down = UI.GoldButton(row, L["Move down"], 96, 22)
    down:SetPoint("RIGHT", -10, 0)
    up:SetPoint("RIGHT", down, "LEFT", -4, 0)
    up:SetScript("OnClick", function() move(index, -1) end)
    down:SetScript("OnClick", function() move(index, 1) end)
    rows[index] = { title = row.title, up = up, down = down }
  end
  local resetRow = editorRow()
  local reset = UI.GoldButton(resetRow, L["Restore default order"], 190, 22)
  reset:SetPoint("RIGHT", -10, 0)
  reset:SetScript("OnClick", function()
    Q.Set("bagnonSortOrder", {})
    refresh()
  end)
  finish()

  refresh = function()
    local enabled = not not Q.Get(key)
    if not enabled then opened = false end
    edit:SetEnabled(enabled)
    if opened then
      local labels, customized
      order, labels, customized = enhancer.GetBagnonSortOrder()
      reset:SetEnabled(customized)
      for index, row in ipairs(rows) do
        row.title:SetText(L[labels[order[index]]])
        row.up:SetEnabled(index > 1)
        row.down:SetEnabled(index < #rows)
      end
    end
    page.refreshLayout()
  end
  local function toggle()
    if not Q.Get(key) then return end
    opened = not opened
    refresh()
  end
  edit:SetScript("OnClick", toggle)
  holder:SetScript("OnClick", toggle)
  page:addRefresher(refresh)
end

-- The "Bagnon (Enh.)" tab.
function Settings.pages.bagnon(page)
  page:heading("Bagnon")
  bagnonSortSettings(page)
  page:option("bagnonAltClickLock", "Alt-click to lock Bagnon slots", "Alt-left-click a slot in your bags or personal bank to lock or unlock it for Bagnon's local sort.")
  page:option("bagnonLockIcons", "Show Bagnon slot padlocks", "Mark locked slots even outside Bagnon's lock mode.")
end
