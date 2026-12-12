-- Restocking: spell reagents and poison ranks (static item tables).
local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end

enhancer.RestockingItems = {
  -- Spell reagents by item ID and class, with the first spell level.
  reagents = {
    [17034] = {DRUID = 20}, -- Maple Seed
    [17035] = {DRUID = 30}, -- Stranglethorn Seed
    [17036] = {DRUID = 40}, -- Ashwood Seed
    [17037] = {DRUID = 50}, -- Hornbeam Seed
    [17038] = {DRUID = 60}, -- Ironwood Seed
    [17021] = {DRUID = 50}, -- Wild Berries
    [17026] = {DRUID = 60}, -- Wild Thornroot
    [17031] = {MAGE = 20}, -- Rune of Teleportation
    [17032] = {MAGE = 40}, -- Rune of Portals
    [17020] = {MAGE = 56}, -- Arcane Powder
    [17056] = {MAGE = 12, PRIEST = 34}, -- Light Feather
    [17033] = {PALADIN = 30}, -- Symbol of Divinity
    [21177] = {PALADIN = 52}, -- Symbol of Kings
    [17028] = {PRIEST = 48}, -- Holy Candle
    [17029] = {PRIEST = 56}, -- Sacred Candle
    [5140] = {ROGUE = 22}, -- Flash Powder
    [5530] = {ROGUE = 34}, -- Blinding Powder
    [17030] = {SHAMAN = 30}, -- Ankh
    [17057] = {SHAMAN = 22}, -- Shiny Fish Scales
    [17058] = {SHAMAN = 28}, -- Fish Oil
    [5565] = {WARLOCK = 50}, -- Infernal Stone
    [16583] = {WARLOCK = 60}, -- Demonic Figurine
  },
  -- Poison ranks, lowest rank first; every rank counts as the first one.
  poisonRanks = {
    {
      6947, -- Instant Poison
      6949, -- Instant Poison II
      6950, -- Instant Poison III
      8926, -- Instant Poison IV
      8927, -- Instant Poison V
      8928, -- Instant Poison VI
    },
    {
      2892, -- Deadly Poison
      2893, -- Deadly Poison II
      8984, -- Deadly Poison III
      8985, -- Deadly Poison IV
      20844, -- Deadly Poison V
    },
    {
      3775, -- Crippling Poison
      3776, -- Crippling Poison II
    },
    {
      5237, -- Mind-numbing Poison
      6951, -- Mind-numbing Poison II
      9186, -- Mind-numbing Poison III
    },
    {
      10918, -- Wound Poison
      10920, -- Wound Poison II
      10921, -- Wound Poison III
      10922, -- Wound Poison IV
    },
  },
}
