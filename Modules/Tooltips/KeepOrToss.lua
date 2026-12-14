-- Keep or Toss: which quests ask for, need, hand out or start an item, and where the player
-- stands with each. Quest data is read from QuestieDB through its public API.
-- KeepOrTossView.lua writes it on item tooltips through enhancer.KeepOrTossCore.
local addon, enhancer = ...
local FLT = enhancer.OneForAll
if not (FLT and FLT.QoL and FLT.QoL.Get and FLT.QoL.On
    and GetLibQuestieDB and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsOnQuest
    and C_Timer and C_Timer.NewTicker and debugprofilestop and UnitRace and UnitClass and UnitFactionGroup) then return end

local lib = GetLibQuestieDB(6, addon)
if not (lib and lib.Quest and lib.Item) then return end

local Q = FLT.QoL
local KEY = "keepOrTossTooltip"
local ITEM_OBJECTIVES = 3 -- position of the item group in QuestieDB's "objectives"
local INDEX_FIELDS = { "objectives", "requiredSourceItems", "sourceItemId" }
local STATUS_FIELDS = { "name", "requiredRaces", "requiredClasses", "specialFlags", "questLevel" }
-- Race masks QuestieDB uses for "the whole faction"; newer races are not in them.
local FACTION_MASKS = { [77] = "Alliance", [1101] = "Alliance", [178] = "Horde", [690] = "Horde" }
-- Sort rank: what still needs the item comes before what is over with (keep = up to repeatable).
local ORDER = { ready = 1, active = 2, open = 3, repeatable = 4, done = 5, other = 6 }
local IN_LOG = { ready = true, active = true }
local QUEST_CLASS = Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
local itemInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant

local function isQuestItem(itemID)
  return itemInfo ~= nil and select(6, itemInfo(itemID)) == QUEST_CLASS
end

-- Whether bit `id` is set in a QuestieDB race or class mask; a missing or empty mask allows all.
-- Division instead of bit.band, which stops at 32 bits.
local function allows(mask, id)
  if type(mask) ~= "number" or mask == 0 or type(id) ~= "number" then return true end
  return math.floor(mask / 2 ^ (id - 1)) % 2 == 1
end

local index -- [itemID] = { questID, ... }
-- One quest's items are added back to back, so a repeat can only be the list's last entry.
local function add(itemID, questID)
  if type(itemID) ~= "number" or itemID <= 0 then return end
  local list = index[itemID]
  if not list then
    index[itemID] = { questID }
  elseif list[#list] ~= questID then
    table.insert(list, questID)
  end
end

local function addQuest(questID)
  local values = lib.Quest.GetAll(questID, INDEX_FIELDS)
  if not values then return end
  local objectives, required, supplied = values[1], values[2], values[3]
  local items = type(objectives) == "table" and objectives[ITEM_OBJECTIVES]
  for _, entry in ipairs(type(items) == "table" and items or {}) do
    add(type(entry) == "table" and entry[1] or entry, questID)
  end
  for _, itemID in ipairs(type(required) == "table" and required or {}) do add(itemID, questID) end
  add(supplied, questID)
end

-- shortcut: index rebuilt each session on the first item tooltip, no SavedVariables cache;
-- add one if the first seconds miss quests or hitches are reported.
local function buildIndex()
  if index or not Q.Get(KEY) then return end
  index = {}
  -- A few quests per frame, about 2 ms of work every 0.05 s, so the game never stutters.
  local ids, position = lib.Quest.GetAllIds() or {}, 1
  local ticker
  ticker = C_Timer.NewTicker(0.05, function()
    local deadline = debugprofilestop() + 2
    while ids[position] and debugprofilestop() < deadline do
      addQuest(ids[position])
      position = position + 1
    end
    if not ids[position] then ticker:Cancel() end
  end)
end

local function status(questID, races, classes, flags)
  if C_QuestLog.IsOnQuest(questID) then
    return C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID) == true and "ready" or "active"
  end
  local _, _, classID = UnitClass("player")
  local _, _, raceID = UnitRace("player")
  local faction = FACTION_MASKS[races]
  if not allows(classes, classID) or (faction and faction ~= UnitFactionGroup("player"))
      or (not faction and not allows(races, raceID)) then return "other" end
  if type(flags) == "number" and flags % 2 == 1 then return "repeatable" end
  if C_QuestLog.IsQuestFlaggedCompleted(questID) then return "done" end
  return "open"
end

--- The item's quests, most useful first: { name, level, status, starts, keep }.
local function questsFor(itemID)
  if Q.Get("keepOrTossQuestItemsOnly") and not isQuestItem(itemID) then return {} end
  buildIndex()
  local activeOnly = Q.Get("keepOrTossActiveOnly")
  local ids = {}
  for _, questID in ipairs(index and index[itemID] or {}) do ids[#ids + 1] = questID end
  local starts = lib.Item.Get(itemID, "startQuest")
  if type(starts) == "number" and starts > 0 then
    local known = false
    for _, questID in ipairs(ids) do known = known or questID == starts end
    if not known then ids[#ids + 1] = starts end
  end
  local quests = {}
  for _, questID in ipairs(ids) do
    local values = lib.Quest.GetAll(questID, STATUS_FIELDS)
    if values and type(values[1]) == "string" then
      local state = status(questID, values[2], values[3], values[4])
      if not activeOnly or IN_LOG[state] then
        quests[#quests + 1] = { name = values[1], level = values[5], status = state,
          starts = questID == starts, keep = ORDER[state] <= ORDER.repeatable }
      end
    end
  end
  table.sort(quests, function(a, b)
    if a.status ~= b.status then return ORDER[a.status] < ORDER[b.status] end
    return a.name < b.name
  end)
  return quests
end

Q.On(KEY, buildIndex)
enhancer.KeepOrTossCore = { key = KEY, Quests = questsFor }
