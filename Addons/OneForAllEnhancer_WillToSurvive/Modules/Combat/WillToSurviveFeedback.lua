-- Will to Survive feedback: the activation banner and the confirmed-action notices.
local _, enhancer = ...
local FLT = enhancer.OneForAll
local W = enhancer.WillToSurvive
if not (FLT and W and W.Active and FLT.NewFS and UIParent and C_Timer.NewTimer) then return end

local Q, L, read = FLT.QoL, FLT.L, W.Read
local frame, banner, notices, timer, press, events

function W.ClearFeedback()
  press = nil
  if timer then timer:Cancel(); timer = nil end
  if frame then frame:Hide() end
end

local function display()
  if not frame then
    frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetPoint("TOP", UIParent, "TOP", 0, -180)
    frame:SetWidth(330)
    frame:SetFrameStrata("HIGH")
    if enhancer.NativeSkin then
      enhancer.NativeSkin.alertBackdrop(frame) -- the Native UI skin's tooltip box
    else
      frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
      frame:SetBackdropColor(.06, .06, .08, .96)
      frame:SetBackdropBorderColor(.85, .64, .24, 1)
    end
    banner = FLT.NewFS(frame, nil, "OVERLAY", "GameFontNormalLarge")
    banner:SetPoint("TOP", 0, -8)
    notices = FLT.NewFS(frame, nil, "OVERLAY", "GameFontHighlightSmall")
    notices:SetPoint("TOPLEFT", 10, -31)
    notices:SetPoint("TOPRIGHT", -10, -31)
  end
  local title = Q.Get("willToSurviveBanner")
  banner:SetText(title and L["Will to Survive activated"] or "")
  local lines = {}
  for _, row in ipairs(press.confirmed) do
    local detail
    if row.items then detail = L["%d remaining"]:format(W.Count(row))
    else
      local seconds = W.Cooldown(row)
      if seconds and seconds > 0 then detail = L["Cooldown: %d s"]:format(seconds) end
    end
    lines[#lines + 1] = detail and (row.name .. " · " .. detail) or row.name
  end
  notices:SetText(table.concat(lines, "\n"))
  frame:SetHeight(31 + #lines * 18)
  frame:SetShown(title or #lines > 0)
end

local function cast(_, event, unit, _, id)
  if not press or not Q.Get("willToSurvive") then return end
  if event == "BAG_UPDATE_DELAYED" then
    if #press.confirmed > 0 then display() end
    return
  end
  local secret = issecretvalue
  if secret and (secret(unit) or secret(id)) then return end
  if unit ~= "player" or type(id) ~= "number" or GetTime() > press.untilTime then return end
  local name = read(C_Spell and C_Spell.GetSpellName or GetSpellInfo, id)
  local entry = press.items[id] or (name and press.spells[name])
  if not entry or press.seen[entry.key] then return end
  press.seen[entry.key] = true
  press.confirmed[#press.confirmed + 1] = entry
  display()
end

function W.Pressed()
  if not Q.Get("willToSurvive") then return end
  if not (Q.Get("willToSurviveBanner") or Q.Get("willToSurviveNotices")) then return end
  W.ClearFeedback()
  local rows, _, shiftMode = W.Active()
  local shift = IsShiftKeyDown and IsShiftKeyDown() and shiftMode ~= "off"
  press = { items = {}, spells = {}, seen = {}, confirmed = {}, untilTime = GetTime() + 4 }
  if Q.Get("willToSurviveNotices") then
    if not events then
      events = CreateFrame("Frame")
      events:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
      events:RegisterEvent("BAG_UPDATE_DELAYED")
      events:SetScript("OnEvent", cast)
    end
    for _, row in ipairs(rows) do
      if row.included and (not shift or row.shift) then
        for _, name in ipairs(row.names or {}) do press.spells[name] = row end
        for _, item in ipairs(row.items or {}) do
          local name, spell = read(C_Item and C_Item.GetItemSpell or GetItemSpell, item)
          if type(spell) == "number" then press.items[spell] = row end
          if type(name) == "string" then press.spells[name] = row end
        end
      end
    end
  end
  display()
  timer = C_Timer.NewTimer(5, W.ClearFeedback)
end
