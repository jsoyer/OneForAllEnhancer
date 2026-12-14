-- Dungeon boss quest marks: marks bosses that drop or finish a quest in OneForAll's dungeon view and adds
-- the matching setting to its quest tracker.
local _, enhancer = ...
local FLT = enhancer.OneForAll
if not (FLT and FLT.QoL.Get("dungeonQuestLinks")) then return end
local function N(s) return s end -- marks a text that is translated where it is shown
local UI, L, RT = FLT.UI, FLT.L, FLT.RunTracker
local openQuest

local function findInView(frame, match)
  if not frame:IsShown() then return end
  if match(frame) then return frame end
  for _, child in ipairs({frame:GetChildren()}) do
    local result = findInView(child, match)
    if result then return result end
  end
end

for _, spec in ipairs(UI.panels) do
  if spec.key == "dungeons" then
    local create = spec.create
    spec.create = function(parent)
      local panel = create(parent)
      local open = UI.OpenDungeon
      if not open then return panel end
      openQuest = function(dungeon, questID)
        local mode = "quests"
        local target
        if questID then
          for _, quest in ipairs(dungeon and dungeon.quests or {}) do
            if quest.id == questID then target = quest; break end
          end
        end
        if not target then return open(dungeon, nil, mode, questID) end

        local db = OneForAllCharDB
        local previous = db and db.dqShowAll
        local reveal = db and not previous and target.class and target.class ~= select(2, UnitClass("player"))
        if reveal then db.dqShowAll = true end
        local ok, err = pcall(function()
          open(dungeon, nil, mode, questID)
          local faction = target.side
          if (faction == "Horde" or faction == "Alliance") and faction ~= UnitFactionGroup("player") then
            local button = findInView(panel, function(widget)
              return widget._label and widget._label:GetText() == L[faction] and widget:GetScript("OnClick")
            end)
            if button then button:GetScript("OnClick")(button) end
          end
          local title = FLT.Name and FLT.Name(target.name) or target.name
          local row = findInView(panel, function(widget)
            local owner = widget:GetParent()
            local scroll = owner and owner:GetParent()
            if not (scroll and scroll.GetScrollChild and scroll:GetScrollChild() == owner
                and widget.GetScript and widget:GetScript("OnClick")) then return end
            for _, region in ipairs({widget:GetRegions()}) do
              if region.GetText and region:GetText() == title then return true end
            end
          end)
          if row then
            row:GetScript("OnClick")(row)
            local scroll = row:GetParent():GetParent()
            local _, _, _, _, y = row:GetPoint()
            if y then scroll:SetVerticalScroll(math.min(-y, scroll:GetVerticalScrollRange() or 0)) end
          end
        end)
        if reveal then db.dqShowAll = previous end
        if not ok then error(err, 0) end
      end
      return panel
    end
    break
  end
end

if not (RT and RT.BossMarks and RT.Paint and RT.Show) then return end
local function lower(value) return type(value) == "string" and value:lower() or "" end

local function bossQuest(dungeon, boss, nativeTitle)
  local status = UI.DungeonHelpers and UI.DungeonHelpers.getDungeonQuestStatus
  if not status then return end
  local drops = boss.npcID and FLT.QUEST_DROPS and FLT.QUEST_DROPS[boss.npcID]
  local db = LibQuestieDB and LibQuestieDB.Quest
  local name = lower(boss.name)
  local missing
  for _, quest in ipairs(dungeon.quests or {}) do
    if quest.id then
      local matches = (drops and ("," .. drops):find("," .. quest.id .. ":", 1, true))
        or (name ~= "" and lower(quest.objective):find(name, 1, true))
      if not matches and boss.npcID and db and db.objectives then
        local objectives = db.objectives(quest.id)
        for _, npc in ipairs(objectives and objectives[1] or {}) do
          if npc[1] == boss.npcID then matches = true; break end
        end
      end
      if matches then
        local state = status(dungeon, quest)
        if state == "inlog" then
          local title = FLT.Name and FLT.Name(quest.name) or quest.name
          if not nativeTitle or nativeTitle == title then return quest, true end
        end
        if state == "available" or state == "chain" then missing = missing or quest end
      end
    end
  end
  if not nativeTitle then return missing, false end
end

local function trackerSettings()
  return OneForAllDB and OneForAllDB.runTracker
end

local questLinks = setmetatable({}, {__mode = "k"})
local bossMarks = RT.BossMarks
function RT.BossMarks(dungeon, boss, ...)
  local result = bossMarks(dungeon, boss, ...)
  local quest, active = bossQuest(dungeon, boss, result.quest)
  questLinks[boss] = quest and {quest = quest, active = active} or nil
  return result
end

hooksecurefunc(RT, "Paint", function()
  local frame = OneForAllRunTracker
  local settings = trackerSettings()
  if not (frame and frame.bosses and settings) then return end
  for _, row in ipairs(frame.bosses) do
    local button = row.enhancerQuest
    local link = RT.active and row:IsShown() and not settings.hideBossQuests and questLinks[row.boss]
    if link or settings.hideBossQuests then row.quest:Hide() end
    if link then
      local quest, active = link.quest, link.active
      if not button then
        button = CreateFrame("Button", nil, row)
        button:SetSize(17, 22)
        button:SetFrameLevel(frame:GetFrameLevel() + 21)
        button.text = FLT.NewFS(button, nil, "OVERLAY", "GameFontNormalLarge")
        button.text:SetPoint("CENTER")
        button.text:SetText("?")
        button:SetScript("OnEnter", function(self)
          GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
          GameTooltip:AddLine(FLT.Name and FLT.Name(self.quest.name) or self.quest.name)
          GameTooltip:AddLine(L[self.active and N"In log" or N"Missing"], self.text:GetTextColor())
          GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        button:SetScript("OnClick", function(self)
          GameTooltip:Hide()
          FLT:OpenPanel("dungeons")
          if openQuest and RT.active then openQuest(RT.active, self.quest.id) end
        end)
        row.enhancerQuest = button
      end
      button.quest, button.active = quest, active
      local shade = active and 0.82 or 0.65
      button.text:SetTextColor(FLT.TextC(active and 1 or shade, shade, active and 0.2 or shade))
      button:ClearAllPoints()
      if row.grid then
        -- portrait tiles (OneForAll 6.13+): OneForAll's quest corner, no name to make room for
        button:SetSize(18, 18)
        button:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", -1, -1)
      else
        button:SetSize(17, 22)
        local _, _, _, x = row.quest:GetPoint()
        if x then
          if row.time:IsShown() then x = -14 - (row.time:GetStringWidth() or 30) end
          -- OneForAll puts its Real token where its own quest mark would be when that is not shown
          local realX = row.real and row.real:IsShown() and select(4, row.real:GetPoint())
          if realX and realX >= x - 13 then x = realX - 15 end
          button:SetPoint("RIGHT", row, "RIGHT", x + 2, 0)
          row.name:SetPoint("RIGHT", x - 18, 0)
        end
      end
    end
    if button then button:SetShown(not not link) end
  end
end)

local function addTrackerSetting()
  local pop = OneForAllTrackerSettings
  local settings = trackerSettings()
  if not (pop and settings) then return end
  if not pop.enhancerQuest then
    local check = CreateFrame("CheckButton", nil, pop, "UICheckButtonTemplate")
    check:SetSize(24, 24)
    check:SetPoint("BOTTOMLEFT", 14, 4)
    local label = FLT.NewFS(check, nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", check, "RIGHT", 3, 0)
    label:SetText(L["Hide boss quest markers"])
    check:SetScript("OnClick", function(self)
      trackerSettings().hideBossQuests = self:GetChecked()
      RT.Paint(true)
    end)
    pop:SetHeight(pop:GetHeight() + 28)
    pop.enhancerQuest = check
  end
  pop.enhancerQuest:SetChecked(settings.hideBossQuests)
end

local settingsHooked
local function hookSettings()
  if RT._openSettings and not settingsHooked then
    settingsHooked = true
    hooksecurefunc(RT, "_openSettings", addTrackerSetting)
  end
end
hooksecurefunc(RT, "Show", hookSettings)
-- OneForAll 6.9+: Quality of Life > Tools > Dungeon tracker > Settings builds the tracker without RT.Show
if RT.OpenSettings then
  hooksecurefunc(RT, "OpenSettings", function()
    if not settingsHooked then hookSettings(); addTrackerSetting() end
  end)
end

local level = CreateFrame("Frame")
level:RegisterEvent("PLAYER_LEVEL_UP")
level:SetScript("OnEvent", function()
  if OneForAllRunTracker and OneForAllRunTracker:IsShown() then
    C_Timer.After(1, function() RT.Paint(true) end)
  end
end)
