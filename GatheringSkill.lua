local _, enhancer = ...
local FLT = enhancer.OneForAll
local guide = FLT and FLT.GATHER_GUIDE
local tooltip = GameTooltip
local objectType = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Object
if not (guide and guide.Herbalism and guide.Herbalism.nodes and guide.Mining and guide.Mining.nodes
    and tooltip and tooltip.GetPrimaryTooltipData
    and objectType and TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall) then return end

local L, Q = FLT.L, FLT.QoL
local skillLines = { Herbalism = 182, Mining = 186 }
local miningRanks = {}
for _, node in ipairs(guide.Mining.nodes) do miningRanks[node[1]] = node[2] end
local veins = {
  ["Copper Vein"] = miningRanks[2770],
  ["Poor Copper Vein"] = miningRanks[2770],
  ["Tin Vein"] = miningRanks[2771],
  ["Incendicite Mineral Vein"] = miningRanks[3340],
  ["Silver Vein"] = miningRanks[2775],
  ["Ooze Covered Silver Vein"] = miningRanks[2775],
  ["Lesser Bloodstone Deposit"] = miningRanks[4278],
  ["Iron Deposit"] = miningRanks[2772],
  ["Indurium Mineral Vein"] = miningRanks[5833],
  ["Gold Vein"] = miningRanks[2776],
  ["Ooze Covered Gold Vein"] = miningRanks[2776],
  ["Mithril Deposit"] = miningRanks[3858],
  ["Ooze Covered Mithril Deposit"] = miningRanks[3858],
  ["Truesilver Deposit"] = miningRanks[7911],
  ["Ooze Covered Truesilver Deposit"] = miningRanks[7911],
  ["Dark Iron Deposit"] = miningRanks[11370],
  ["Small Thorium Vein"] = miningRanks[10620],
  ["Ooze Covered Thorium Vein"] = miningRanks[10620],
  ["Rich Thorium Vein"] = 275,
  ["Ooze Covered Rich Thorium Vein"] = 275,
  ["Hakkari Thorium Vein"] = 275,
}

local function isPublic(value)
  return not (issecretvalue and issecretvalue(value))
end

local function isPublicTable(value)
  return isPublic(value) and type(value) == "table" and not (issecrettable and issecrettable(value))
end

local herbRanks, herbNames = {}, {}
local function requirement(name)
  -- shortcut: exact known node names only, expand when more client names are verified.
  if veins[name] then return "Mining", veins[name] end
  for vein, rank in pairs(veins) do
    if FLT.Name and name == FLT.Name(vein) then return "Mining", rank end
  end

  if herbRanks[name] then return "Herbalism", herbRanks[name] end
  if not (C_Item and C_Item.GetItemNameByID) then return end
  for _, node in ipairs(guide.Herbalism.nodes) do
    local itemID, rank = node[1], node[2]
    if not herbNames[itemID] then
      local herb = C_Item.GetItemNameByID(itemID)
      if isPublic(herb) and type(herb) == "string" and herb ~= "" then
        herbRanks[herb] = rank
        herbNames[itemID] = herb
      elseif herbNames[itemID] == nil and C_Item.RequestLoadItemDataByID then
        herbNames[itemID] = false
        C_Item.RequestLoadItemDataByID(itemID)
      end
    end
  end
  if herbRanks[name] then return "Herbalism", herbRanks[name] end
end

local function playerSkill(profession)
  if not (GetProfessions and GetProfessionInfo) then return end
  local professions = { GetProfessions() }
  local complete = true
  for slot = 1, 6 do
    local index = professions[slot]
    if not isPublic(index) then
      complete = false
    elseif index then
      local _, _, rank, _, _, _, skillLine, modifier = GetProfessionInfo(index)
      if not isPublic(skillLine) or type(skillLine) ~= "number" then
        complete = false
      elseif skillLine == skillLines[profession] then
        if isPublic(rank) and type(rank) == "number" and isPublic(modifier)
            and (modifier == nil or type(modifier) == "number") then
          return rank + (modifier or 0)
        end
        return
      end
    end
  end
  if complete then return nil, true end
end

local added = false
tooltip:HookScript("OnTooltipCleared", function() added = false end)
TooltipDataProcessor.AddTooltipPostCall(objectType, function(frame, data)
  if frame ~= tooltip or added or frame:IsForbidden() or frame.ShownAsMapIcon
      or not Q.Get("gatheringSkillRequirements") or not isPublicTable(data) then return end
  local primary = frame:GetPrimaryTooltipData()
  if not isPublicTable(primary) or data ~= primary or not isPublicTable(data.lines) then return end
  local title = data.lines[1]
  if not isPublicTable(title) then return end
  local name = title.leftText
  if not isPublic(name) or type(name) ~= "string" then return end

  local profession, rank = requirement(name)
  if not profession then return end
  local skill, unlearned = playerSkill(profession)
  local label = L[profession]
  added = true
  if unlearned then
    frame:AddLine(L["%s %d required (not learned)"]:format(label, rank), 1, 0.3, 0.3)
  elseif not skill then
    frame:AddLine(L["%s %d required"]:format(label, rank))
  elseif skill < rank then
    frame:AddLine(L["%s %d / %d required (%d short)"]:format(label, skill, rank, rank - skill), 1, 0.3, 0.3)
  else
    frame:AddLine(L["%s %d / %d required"]:format(label, skill, rank))
  end
end)
