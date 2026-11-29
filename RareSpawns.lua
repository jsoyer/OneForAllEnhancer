local _, enhancer = ...
local FLT = enhancer.OneForAll
if not FLT then return end
local function N(text) return text end

-- Possible rare spawns from CMaNGOS classic-db z2815 (GPL-3.0), creature and creature_spawn_entry.
-- Timmy's spawn is from the CMaNGOS ScriptDevAI Stratholme courtyard event.
-- World X/Y converted to OneForAll canvas yards. Scripted spawn points can include a tooltip.
FLT.DUNGEON_RARE_SPAWNS = {
  [33] = { -- Dungeon: Shadowfang Keep
    [3872] = { { 14942.1, 17258.7 } }, -- Deathsworn Captain
  },
  [34] = { -- Dungeon: The Stockade
    [1720] = { { 16999.6, 16949.8 }, { 17021, 16906.6 }, { 17109.3, 16909.4 }, { 17110, 16967.8 } }, -- Bruegal Ironknuckle
  },
  [36] = { -- Dungeon: Deadmines
    [3586] = { { 17598.8, 17219.7 } }, -- Miner Johnson
  },
  [43] = { -- Dungeon: Wailing Caverns
    [5912] = { { 17115.4, 17062.7 } }, -- Deviate Faerie Dragon
  },
  [47] = { -- Dungeon: Razorfen Kraul
    [4425] = { { 15088.5, 14865.9 } }, -- Blind Hunter
    [4842] = { { 15371.3, 14948.1 } }, -- Earthcaller Halmgar
  },
  [90] = { -- Dungeon: Gnomeregan
    [6228] = { { 16380.6, 17737.6 } }, -- Dark Iron Ambassador
  },
  [129] = { -- Dungeon: Razorfen Downs
    [7354] = { { 16162.1, 14701.9 } }, -- Ragglesnout
  },
  [189] = { -- Dungeon: Scarlet Monastery: Graveyard
    [6488] = { { 15648.5, 15254.4 }, { 15660.9, 15322.2 }, { 15718.9, 15310.9 }, { 15726.2, 15218 }, { 15752.1, 15229.1 }, { 15756.8, 15317.1 } }, -- Fallen Champion
    [6489] = { { 15648.5, 15254.4 }, { 15660.9, 15322.2 }, { 15718.9, 15310.9 }, { 15726.2, 15218 }, { 15752.1, 15229.1 }, { 15756.8, 15317.1 } }, -- Ironspine
    [6490] = { { 15648.5, 15254.4 }, { 15660.9, 15322.2 }, { 15718.9, 15310.9 }, { 15726.2, 15218 }, { 15752.1, 15229.1 }, { 15756.8, 15317.1 } }, -- Azshir the Sleepless
  },
  [209] = { -- Dungeon: Zul'Farrak
    [10080] = { { 16081.7, 15548.1 }, { 16166.2, 15405.2 } }, -- Sandarr Dunereaver
    [10081] = { { 15870.8, 15154.5 }, { 15879.8, 15439.2 }, { 16053.4, 15154.4 }, { 16123.6, 15253.9 } }, -- Dustwraith
    [10082] = { { 16185.2, 15358.8 } }, -- Zerillis
  },
  [229] = { -- Dungeon: Lower and Upper Blackrock Spire
    [9217] = { { 17387.4, 17125.5 } }, -- Spirestone Lord Magus
    [9218] = { { 17373.6, 17119.1 } }, -- Spirestone Battle Lord
    [9219] = { { 17453.7, 17103.7 } }, -- Spirestone Butcher
    [9596] = { { 17471.8, 17141.4 }, { 17495.2, 17093.4 } }, -- Bannok Grimaxe
    [9718] = { { 17364.8, 17117 }, { 17406.4, 17161.6 } }, -- Ghok Bashguud
    [10376] = { { 17535.7, 17205 } }, -- Crystal Fang
    [10509] = { { 17324.5, 16922.1 } }, -- Jed Runewatcher
  },
  [230] = { -- Dungeon: Blackrock Depths
    [8923] = { { 17254.5, 15892.9 } }, -- Panzor the Invincible
  },
  [329] = { -- Dungeon: Stratholme
    [10393] = { { 20384.7, 13585 }, { 20553.5, 13463.1 } }, -- Skul
    [10558] = { { 20400.7, 13382.9 }, { 20429.8, 13373.7 }, { 20576.6, 13470.9 }, { 20579, 13386.4 } }, -- Hearthsinger Forresten
    [10808] = { { 20254.3, 13452.0 }, tip = N"Appears after clearing the Scarlet Crusade courtyard." }, -- Timmy the Cruel
    [10809] = { { 20681.6, 13224.8 } }, -- Stonespine
  },
  [349] = { -- Dungeon: Maraudon
    [12237] = { { 17159.1, 16434.6 } }, -- Meshlok the Harvester
  },
  [429] = { -- Dungeon: Dire Maul: West
    [11467] = { { 16504.9, 16938 } }, -- Tsu'zee
  },
  [2959] = { -- Dungeon: City of Dalaran
    -- Approximate Underbelly room location, aligned to the Forever minimap tiles.
    [247032] = { { 16920, 16784 }, tip = N"Summoned with the Tome of Dalaran. Approximate location." }, -- Lyn the Ignored
  },
}
