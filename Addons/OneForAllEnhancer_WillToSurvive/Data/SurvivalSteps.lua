local _, enhancer = ...
if not enhancer.OneForAll then return end

-- Spell IDs identify spellbook families. Resolve the names and known ranks at runtime.
enhancer.SurvivalSteps = {
  WARRIOR = { {12975}, {871, condition = "stance:2", alternate = {20230, "stance:1"}}, {5246, manual = true} },
  PALADIN = { {642}, {498, fallbackFor = 642}, {633, self = true}, {102, self = true, manual = true},
    {635, self = true, heal = true, lead = 20216} },
  HUNTER = { {5384}, {19263, manual = true}, {13163, manual = true} },
  ROGUE = { {5277}, {1856}, {2983, manual = true} },
  PRIEST = { {17, self = true}, {13908}, {586}, {8122, manual = true},
    {2061, self = true, heal = true, lead = 14751} },
  MAGE = { {11958}, {122}, {1463}, {11426, manual = true}, {1953, manual = true} },
  WARLOCK = { {6789, condition = "harm,nodead"}, {7812, condition = "pet"},
    {6229, manual = true}, {5484, manual = true} },
  DRUID = { {22812, alternate = {22842, "form:1"}, condition = "noform:1"},
    {5185, self = true, condition = "noform", heal = true, lead = 17116, needsLead = true},
    {8936, self = true, condition = "noform", heal = true, lead = 17116, needsLead = true, manual = true} },
  SHAMAN = { {5730, manual = true}, {8177, manual = true},
    {8004, self = true, heal = true, lead = 16188, pairedHeal = 331} },
  racials = { Dwarf = 20594, Human = 59752, Gnome = 20589, NightElf = 20580, Orc = "Shatter Curse",
    Tauren = 20549, Scourge = 7744, Troll = 26297 },
  stones = {
    {9421, 48, 19012, 19013}, {5510, 36, 19010, 19011}, {5509, 24, 19008, 19009},
    {5511, 12, 19006, 19007}, {5512, 1, 19004, 19005},
  },
  potions = { {13446, 45}, {3928, 35}, {1710, 21}, {929, 12}, {858, 3}, {118, 1} },
  discolored = { {241650, 60}, {247242, 35}, {247241, 21}, {247240, 12}, {247239, 3}, {4596, 5} },
  extras = { {11951, 45}, {11952, 45}, {3387, 45} },
}
