class_name ClickyCatalog
extends RefCounted
## Static data definitions for the full Clicky Islands gameplay loop:
## resources, 10 island stages, 12 buildings, gold upgrades, 18 meta-tree perks,
## 12 artifacts, 8 cauldron blessings, and 6 run challenges.

const RESOURCE_ORDER: Array[StringName] = [
	&"wood", &"stone", &"berries", &"wheat", &"fish", &"iron_ore", &"amber", &"pearls", &"honey",
	&"planks", &"bricks", &"flour", &"wax", &"bread", &"berry_pie", &"cider", &"iron_ingots", &"tools", &"mead", &"smoked_fish", &"fossils",
]

const RESOURCES: Dictionary = {
	&"wood": {"name": "Wood", "sell": 1, "layer": "raw", "color": Color("#b88342"), "stage": 1},
	&"stone": {"name": "Stone", "sell": 2, "layer": "raw", "color": Color("#91887c"), "stage": 1},
	&"berries": {"name": "Berries", "sell": 2, "layer": "raw", "color": Color("#e05a6d"), "stage": 1},
	&"wheat": {"name": "Wheat", "sell": 2, "layer": "raw", "color": Color("#f0c850"), "stage": 2},
	&"fish": {"name": "Fish", "sell": 4, "layer": "raw", "color": Color("#6cb8d8"), "stage": 2},
	&"iron_ore": {"name": "Iron Ore", "sell": 5, "layer": "raw", "color": Color("#7c8796"), "stage": 4},
	&"amber": {"name": "Amber", "sell": 12, "layer": "raw", "color": Color("#f29d38"), "stage": 5},
	&"pearls": {"name": "Pearls", "sell": 25, "layer": "raw", "color": Color("#eef2f5"), "stage": 7},
	&"honey": {"name": "Honey", "sell": 6, "layer": "raw", "color": Color("#f2b63c"), "stage": 3},
	&"planks": {"name": "Planks", "sell": 4, "layer": "processed", "color": Color("#d49b57"), "stage": 1},
	&"bricks": {"name": "Bricks", "sell": 6, "layer": "processed", "color": Color("#b86b52"), "stage": 2},
	&"flour": {"name": "Flour", "sell": 5, "layer": "processed", "color": Color("#f5edd6"), "stage": 2},
	&"wax": {"name": "Beeswax", "sell": 9, "layer": "processed", "color": Color("#f5d98a"), "stage": 3},
	&"bread": {"name": "Bread", "sell": 10, "layer": "export", "color": Color("#d68e42"), "stage": 2},
	&"berry_pie": {"name": "Berry Pie", "sell": 16, "layer": "export", "color": Color("#c94f7c"), "stage": 3},
	&"cider": {"name": "Cider", "sell": 18, "layer": "export", "color": Color("#e8a838"), "stage": 3},
	&"iron_ingots": {"name": "Ingots", "sell": 14, "layer": "processed", "color": Color("#b6c0cc"), "stage": 5},
	&"tools": {"name": "Tools", "sell": 32, "layer": "export", "color": Color("#6da2d9"), "stage": 6},
	&"mead": {"name": "Mead", "sell": 34, "layer": "export", "color": Color("#e8a83c"), "stage": 5},
	&"smoked_fish": {"name": "Smoked Fish", "sell": 20, "layer": "export", "color": Color("#b0713c"), "stage": 4},
	&"fossils": {"name": "Fossils", "sell": 0, "layer": "meta", "color": Color("#d7ccb8"), "stage": 1},
}

const STAGES: Array[Dictionary] = [
	{"id": 1, "name": "Camp", "gold": 0, "cost": {}, "rep": 0, "unlock": "Gathering, Hut, Lumber Mill, Ship"},
	{"id": 2, "name": "Hamlet", "gold": 40, "cost": {&"wood": 15, &"stone": 10}, "rep": 12, "unlock": "Farm, Bakery, Masonry, Watchtower"},
	{"id": 3, "name": "Village I", "gold": 110, "cost": {&"planks": 15, &"berries": 20}, "rep": 18, "unlock": "Cottage, Brewery, Cauldron, Apiary"},
	{"id": 4, "name": "Village II", "gold": 260, "cost": {&"bricks": 12, &"bread": 10}, "rep": 25, "unlock": "Market (Auto-Sell!), Iron Ore"},
	{"id": 5, "name": "Town I", "gold": 550, "cost": {&"berry_pie": 10, &"cider": 8}, "rep": 32, "unlock": "Smeltery, Amber, Meadery"},
	{"id": 6, "name": "Town II", "gold": 1100, "cost": {&"iron_ingots": 12, &"planks": 35}, "rep": 40, "unlock": "Jeweler & Tools"},
	{"id": 7, "name": "City I", "gold": 2200, "cost": {&"tools": 10, &"bricks": 25}, "rep": 55, "unlock": "Pearl Oysters & Grand Exports"},
	{"id": 8, "name": "City II", "gold": 4500, "cost": {&"pearls": 8, &"tools": 16}, "rep": 70, "unlock": "+25% Export Value & Extra Ruin"},
	{"id": 9, "name": "Capital", "gold": 9000, "cost": {&"amber": 15, &"berry_pie": 25}, "rep": 95, "unlock": "Royal Bonus (+40% All Output)"},
	{"id": 10, "name": "Kingdom", "gold": 18000, "cost": {&"tools": 25, &"pearls": 18, &"cider": 25}, "rep": 150, "unlock": "Victory! Endless Mode Unlocked"},
	{"id": 11, "name": "Empire", "gold": 32000, "cost": {&"tools": 30, &"mead": 20, &"pearls": 24}, "rep": 220, "unlock": "+40% Export Value, +1 Ruin"},
	{"id": 12, "name": "Eternal Realm", "gold": 60000, "cost": {&"tools": 50, &"mead": 40, &"pearls": 40}, "rep": 350, "unlock": "Eternal Glory (+25% Exports, +15% Speed)"},
]

const MAX_BUILDING_LEVEL: int = 3
## Gold / material multipliers for upgrading Lv.1->2 and Lv.2->3 (Lego Fortnite base tiers).
const BUILDING_UPGRADE_GOLD_MULT: Array[float] = [1.2, 2.8]
const BUILDING_UPGRADE_COST_MULT: Array[float] = [1.5, 3.0]

const BUILDING_ORDER: Array[StringName] = [
	&"hut", &"cottage", &"lumber_mill", &"masonry", &"farm", &"bakery",
	&"brewery", &"smeltery", &"jeweler", &"market", &"cauldron", &"watchtower",
	&"apiary", &"meadery", &"windmill", &"smokehouse", &"fishing_pier", &"oyster_farm",
	&"flower_bed", &"park_bench", &"lantern_post", &"banner_pole", &"stone_statue", &"fountain",
]

const BUILDINGS: Dictionary = {
	&"hut": {
		"name": "Hut", "stage": 1, "gold": 12, "cost": {&"wood": 8},
		"housing": 2, "comfort": 1.0, "rep": 3, "cycle": 0.0, "in": {}, "out": {},
		"desc": "+2 Housing, +1 Comfort", "color": Color("#b88342"),
	},
	&"lumber_mill": {
		"name": "Lumber Mill", "stage": 1, "gold": 20, "cost": {&"wood": 12, &"stone": 4},
		"housing": 0, "comfort": 0.0, "rep": 4, "cycle": 3.5, "in": {&"wood": 2}, "out": {&"planks": 1},
		"desc": "2 Wood -> 1 Plank", "color": Color("#9c6b36"),
	},
	&"masonry": {
		"name": "Masonry", "stage": 2, "gold": 35, "cost": {&"wood": 10, &"stone": 12},
		"housing": 0, "comfort": 0.0, "rep": 5, "cycle": 4.0, "in": {&"stone": 2}, "out": {&"bricks": 1},
		"desc": "2 Stone -> 1 Brick", "color": Color("#8b7f76"),
	},
	&"farm": {
		"name": "Farm", "stage": 2, "gold": 30, "cost": {&"wood": 12, &"berries": 6},
		"housing": 0, "comfort": 0.5, "rep": 3, "cycle": 3.2, "in": {}, "out": {&"wheat": 2},
		"desc": "Produces 2 Wheat", "color": Color("#e0ba45"),
	},
	&"bakery": {
		"name": "Bakery", "stage": 2, "gold": 50, "cost": {&"planks": 8, &"stone": 10},
		"housing": 0, "comfort": 1.0, "rep": 6, "cycle": 4.2, "in": {&"wheat": 2, &"berries": 1}, "out": {&"bread": 1, &"berry_pie": 1},
		"desc": "2 Wheat + 1 Berry -> Bread & Pie", "color": Color("#d67a5c"),
	},
	&"watchtower": {
		"name": "Watchtower", "stage": 2, "gold": 45, "cost": {&"planks": 10, &"stone": 10},
		"housing": 0, "comfort": 0.5, "rep": 10, "cycle": 0.0, "in": {}, "out": {},
		"desc": "Lifts the fog around it", "color": Color("#6a7d8f"),
	},
	&"cottage": {
		"name": "Cottage", "stage": 3, "gold": 70, "cost": {&"planks": 12, &"bricks": 6},
		"housing": 4, "comfort": 2.5, "rep": 7, "cycle": 0.0, "in": {}, "out": {},
		"desc": "+4 Housing, +2.5 Comfort", "color": Color("#c8935b"),
	},
	&"brewery": {
		"name": "Brewery", "stage": 3, "gold": 85, "cost": {&"planks": 14, &"bricks": 6},
		"housing": 0, "comfort": 1.0, "rep": 8, "cycle": 4.5, "in": {&"berries": 2, &"wheat": 1}, "out": {&"cider": 1},
		"desc": "2 Berries + 1 Wheat -> 1 Cider", "color": Color("#d99834"),
	},
	&"cauldron": {
		"name": "Cauldron", "stage": 3, "gold": 90, "cost": {&"stone": 18, &"berries": 15},
		"housing": 0, "comfort": 0.0, "rep": 6, "cycle": 0.0, "in": {}, "out": {},
		"desc": "Brew surplus for 1 of 3 Blessings", "color": Color("#8b5ec4"),
	},
	&"market": {
		"name": "Market", "stage": 4, "gold": 120, "cost": {&"planks": 18, &"bricks": 10},
		"housing": 0, "comfort": 1.0, "rep": 9, "cycle": 2.5, "in": {}, "out": {},
		"desc": "Auto-sells chosen resource for Gold", "color": Color("#46a87a"),
	},
	&"smeltery": {
		"name": "Smeltery", "stage": 5, "gold": 180, "cost": {&"bricks": 16, &"iron_ore": 6},
		"housing": 0, "comfort": 0.0, "rep": 11, "cycle": 4.6, "in": {&"iron_ore": 2}, "out": {&"iron_ingots": 1},
		"desc": "2 Iron Ore -> 1 Ingot", "color": Color("#7c8796"),
	},
	&"jeweler": {
		"name": "Jeweler", "stage": 6, "gold": 280, "cost": {&"bricks": 20, &"iron_ingots": 8},
		"housing": 0, "comfort": 2.0, "rep": 14, "cycle": 5.0, "in": {&"iron_ingots": 1, &"amber": 1}, "out": {&"tools": 2},
		"desc": "1 Ingot + 1 Amber -> 2 Tools", "color": Color("#e0a63b"),
	},
	&"apiary": {
		"name": "Apiary", "stage": 3, "gold": 75, "cost": {"planks": 10, "berries": 8},
		"housing": 0, "comfort": 0.5, "rep": 7, "cycle": 5.0, "in": {}, "out": {"honey": 2, "wax": 1},
		"desc": "Bees make 2 Honey + 1 Beeswax", "color": Color("#f2b63c"),
	},
	&"meadery": {
		"name": "Meadery", "stage": 5, "gold": 220, "cost": {"planks": 16, "bricks": 8},
		"housing": 0, "comfort": 1.0, "rep": 12, "cycle": 5.5, "in": {"honey": 2, "wheat": 1}, "out": {"mead": 1},
		"desc": "2 Honey + 1 Wheat -> 1 Mead", "color": Color("#d98a2c"),
	},
	&"windmill": {
		"name": "Windmill", "stage": 3, "gold": 90, "cost": {"planks": 12, "stone": 8},
		"housing": 0, "comfort": 0.5, "rep": 8, "cycle": 4.0, "in": {"wheat": 2}, "out": {"flour": 2},
		"desc": "2 Wheat -> 2 Flour", "color": Color("#cbb37a"),
	},
	&"smokehouse": {
		"name": "Smokehouse", "stage": 4, "gold": 110, "cost": {"planks": 10, "wood": 10},
		"housing": 0, "comfort": 0.5, "rep": 8, "cycle": 4.5, "in": {"fish": 2, "wood": 1}, "out": {"smoked_fish": 1},
		"desc": "2 Fish + 1 Wood -> Smoked Fish", "color": Color("#8a5a3c"),
	},
	&"fishing_pier": {
		"name": "Fishing Pier", "stage": 2, "gold": 40, "cost": {"planks": 8, "wood": 8},
		"housing": 0, "comfort": 0.5, "rep": 5, "cycle": 4.5, "in": {}, "out": {"fish": 2},
		"desc": "Casts nets: 2 Fish", "color": Color("#5b8a72"),
	},
	&"oyster_farm": {
		"name": "Oyster Farm", "stage": 7, "gold": 320, "cost": {"stone": 16, "planks": 12},
		"housing": 0, "comfort": 0.5, "rep": 12, "cycle": 9.0, "in": {}, "out": {"pearls": 1},
		"desc": "Cultivates 1 Pearl", "color": Color("#7fd4c9"),
	},
	&"flower_bed": {
		"name": "Flower Bed", "stage": 2, "gold": 15, "cost": {"berries": 4, "wheat": 2},
		"housing": 0, "comfort": 0.8, "rep": 1, "cycle": 0.0, "in": {}, "out": {},
		"desc": "Decor: +0.8 Comfort, +3 Beauty", "color": Color("#e05a8a"), "decor": true, "beauty": 3.0,
	},
	&"park_bench": {
		"name": "Park Bench", "stage": 2, "gold": 20, "cost": {"planks": 6, "stone": 2},
		"housing": 0, "comfort": 1.2, "rep": 1, "cycle": 0.0, "in": {}, "out": {},
		"desc": "Decor: +1.2 Comfort, +3 Beauty", "color": Color("#9c6b36"), "decor": true, "beauty": 3.0,
	},
	&"lantern_post": {
		"name": "Lantern Post", "stage": 3, "gold": 25, "cost": {"wax": 2, "wood": 3},
		"housing": 0, "comfort": 0.6, "rep": 2, "cycle": 0.0, "in": {}, "out": {},
		"desc": "Decor: +0.6 Comfort, +4 Beauty", "color": Color("#f5c95c"), "decor": true, "beauty": 4.0,
	},
	&"banner_pole": {
		"name": "Banner Pole", "stage": 4, "gold": 60, "cost": {"planks": 8, "berries": 6},
		"housing": 0, "comfort": 0.5, "rep": 2, "cycle": 0.0, "in": {}, "out": {},
		"desc": "Decor: +0.5 Comfort, +5 Beauty", "color": Color("#c94f4f"), "decor": true, "beauty": 5.0,
	},
	&"fountain": {
		"name": "Fountain", "stage": 4, "gold": 45, "cost": {"stone": 14, "planks": 4},
		"housing": 0, "comfort": 1.5, "rep": 2, "cycle": 0.0, "in": {}, "out": {},
		"desc": "Decor: +1.5 Comfort, +5 Beauty", "color": Color("#5b93b5"), "decor": true, "beauty": 5.0,
	},
	&"stone_statue": {
		"name": "Stone Statue", "stage": 5, "gold": 90, "cost": {"stone": 14, "bricks": 4},
		"housing": 0, "comfort": 1.0, "rep": 3, "cycle": 0.0, "in": {}, "out": {},
		"desc": "Decor: +1 Comfort, +7 Beauty", "color": Color("#a8a29e"), "decor": true, "beauty": 7.0,
	},
}

const GOLD_UPGRADES: Array[Dictionary] = [
	{"id": &"click_power", "name": "Click Power", "base_gold": 15, "mult": 1.85, "max": 12, "desc": "+1 resource per click"},
	{"id": &"worker_speed", "name": "Worker Speed", "base_gold": 25, "mult": 1.9, "max": 12, "desc": "+20% worker output speed"},
	{"id": &"ship_capacity", "name": "Ship Cargo", "base_gold": 30, "mult": 1.95, "max": 10, "desc": "+20 ship cargo slots"},
	{"id": &"ship_speed", "name": "Ship Sails", "base_gold": 35, "mult": 1.9, "max": 8, "desc": "-12% voyage cooldown"},
	{"id": &"double_drop", "name": "Lucky Harvest", "base_gold": 40, "mult": 2.0, "max": 8, "desc": "+10% chance for 2x yield"},
	{"id": &"export_value", "name": "Trade Bargain", "base_gold": 50, "mult": 2.1, "max": 10, "desc": "+18% gold sell value"},
	{"id": &"caravan_favor", "name": "Caravan Favor", "base_gold": 45, "mult": 2.0, "max": 10, "desc": "+12% trader offer quality per level"},
]

const META_PERKS: Array[Dictionary] = [
	{"id": &"island_size_1", "name": "Island Size I", "cost": 15, "req": [], "desc": "Larger procedural islands (+20x12 tiles)"},
	{"id": &"initial_units_1", "name": "Initial Units I", "cost": 20, "req": [], "desc": "Start every island with +1 Worker"},
	{"id": &"click_boost_1", "name": "Click Mastery I", "cost": 18, "req": [], "desc": "+1 base click power permanently"},
	{"id": &"worker_boost_1", "name": "Work Ethic I", "cost": 22, "req": [&"initial_units_1"], "desc": "+25% permanent worker speed"},
	{"id": &"ship_boost", "name": "Fleet Rigging", "cost": 25, "req": [&"island_size_1"], "desc": "+25 ship cargo & -15% cooldown"},
	{"id": &"extra_ruins", "name": "Ruin Cartography", "cost": 30, "req": [&"island_size_1"], "desc": "+2 Ancient Ruins on every island"},
	{"id": &"island_size_2", "name": "Island Size II", "cost": 45, "req": [&"island_size_1"], "desc": "Even bigger islands (+20x12 tiles)"},
	{"id": &"double_challenge", "name": "Twin Decrees", "cost": 55, "req": [&"island_size_2"], "desc": "Equip 2 Challenges per run"},
	{"id": &"initial_units_2", "name": "Initial Units II", "cost": 70, "req": [&"worker_boost_1", &"island_size_2"], "desc": "Start every island with +2 Workers"},
	{"id": &"artifact_slot_1", "name": "Relic Pouch I", "cost": 40, "req": [&"extra_ruins"], "desc": "+1 Artifact equip slot"},
	{"id": &"comfort_mastery", "name": "Royal Comfort", "cost": 45, "req": [&"worker_boost_1"], "desc": "+50% Comfort speed bonus"},
	{"id": &"click_boost_2", "name": "Click Mastery II", "cost": 50, "req": [&"click_boost_1"], "desc": "+2 more base click power"},
	{"id": &"market_boost", "name": "Guild Charter", "cost": 60, "req": [&"ship_boost"], "desc": "Markets sell 45% faster"},
	{"id": &"export_mastery", "name": "Royal Tariff", "cost": 75, "req": [&"market_boost"], "desc": "+30% sell value on all goods"},
	{"id": &"pearl_amber_value", "name": "Jewel Monopoly", "cost": 80, "req": [&"export_mastery"], "desc": "+50% Amber & Pearl value"},
	{"id": &"starting_blessing", "name": "Elder Favor", "cost": 65, "req": [&"comfort_mastery"], "desc": "Start each island with 1 Blessing"},
	{"id": &"artifact_slot_2", "name": "Relic Pouch II", "cost": 95, "req": [&"artifact_slot_1"], "desc": "+1 more Artifact equip slot"},
	{"id": &"starting_stage", "name": "Royal Charter", "cost": 120, "req": [&"island_size_2", &"export_mastery"], "desc": "Start new islands at Stage 2 (Hamlet)"},
	{"id": &"master_trader", "name": "Master Trader", "cost": 70, "req": [&"ship_boost"], "desc": "Trader caravan offers are 25% better"},
	{"id": &"foreman", "name": "Foreman", "cost": 65, "req": [&"worker_boost_1"], "desc": "Workers earn +1 bonus XP per task (levels faster)"},
	{"id": &"grand_surveyor", "name": "Grand Surveyor", "cost": 75, "req": [&"extra_ruins"], "desc": "+1 Ancient Ruin on every island"},
	{"id": &"bee_whisperer", "name": "Bee Whisperer", "cost": 55, "req": [&"comfort_mastery"], "desc": "Apiaries produce +60% honey & wax"},
]

const ARTIFACTS: Array[Dictionary] = [
	{"id": &"lazy_coin_jar", "name": "Lazy Coin Jar", "rarity": "Common", "desc": "Idle workers earn +3 gold every 5s"},
	{"id": &"broken_fossil", "name": "Broken Fossil", "rarity": "Common", "desc": "+1 Ancient Ruin per island"},
	{"id": &"iron_compass", "name": "Iron Compass", "rarity": "Common", "desc": "+25% Ship cargo value"},
	{"id": &"lucky_dice", "name": "Lucky Dice", "rarity": "Common", "desc": "+20% chance for double yield"},
	{"id": &"borrowed_sugar", "name": "Borrowed Sugar", "rarity": "Rare", "desc": "Each Hut/Cottage gives +1 extra Housing"},
	{"id": &"no_trespassing", "name": "No Trespassing", "rarity": "Rare", "desc": "Each Hut/Cottage gives +1.5 Comfort"},
	{"id": &"gloves_of_midas", "name": "Gloves of Midas", "rarity": "Rare", "desc": "Every manual click grants +2 Gold"},
	{"id": &"swift_boots", "name": "Swift Boots", "rarity": "Rare", "desc": "+35% Worker speed"},
	{"id": &"treasure_map", "name": "Treasure Map", "rarity": "Epic", "desc": "Spawns a gold Treasure Chest every 45s"},
	{"id": &"grand_cookie", "name": "The Grand Cookie", "rarity": "Epic", "desc": "2x manual click power"},
	{"id": &"ace_card", "name": "Ace Card", "rarity": "Epic", "desc": "Start each island with a free Blessing draft"},
	{"id": &"golem_heart", "name": "Golem Heart", "rarity": "Legendary", "desc": "Start each island with a 2x-speed Golem worker"},
	{"id": &"queens_veil", "name": "Queen's Veil", "rarity": "Rare", "desc": "Apiaries produce +50% (the queen approves)"},
	{"id": &"storm_lantern", "name": "Storm Lantern", "rarity": "Epic", "desc": "Storms & snow no longer slow your workers"},
	{"id": &"merchants_seal", "name": "Merchant's Seal", "rarity": "Legendary", "desc": "+25% gold value on all exports"},
	{"id": &"ember_charm", "name": "Ember Charm", "rarity": "Epic", "desc": "Towers deal +10% damage"},
]

const BLESSINGS: Array[Dictionary] = [
	{"id": &"bountiful_harvest", "name": "Bountiful Harvest", "rarity": "Common", "desc": "+30% resource gathering yield"},
	{"id": &"golden_tide", "name": "Golden Tide", "rarity": "Common", "desc": "+25% gold from Ship & Markets"},
	{"id": &"swift_hands", "name": "Swift Hands", "rarity": "Common", "desc": "+35% click power"},
	{"id": &"cozy_village", "name": "Cozy Village", "rarity": "Rare", "desc": "+4 Island Comfort instantly"},
	{"id": &"merchant_favor", "name": "Merchant's Favor", "rarity": "Rare", "desc": "-30% Ship voyage cooldown"},
	{"id": &"double_yield", "name": "Midwinter Luck", "rarity": "Rare", "desc": "+25% double-drop chance"},
	{"id": &"extra_settlers", "name": "Fleet of Settlers", "rarity": "Epic", "desc": "+3 free Workers & +4 Housing"},
	{"id": &"summon_golem", "name": "Ancient Golem", "rarity": "Legendary", "desc": "Summon a Golem (2x work speed!)"},
	{"id": &"harvest_moon", "name": "Harvest Moon", "rarity": "Rare", "desc": "+40% Farm, Apiary & Meadery output"},
	{"id": &"golden_caravan", "name": "Golden Caravan", "rarity": "Epic", "desc": "Trader offers are 25% better"},
	{"id": &"stone_skin", "name": "Stone Skin", "rarity": "Rare", "desc": "The shore-fort grows thicker (+4 Base HP)"},
]

const CHALLENGES: Array[Dictionary] = [
	{"id": &"taskmaster", "name": "Taskmaster", "rep": 30, "desc": "Have 6 workers on your island", "available": true},
	{"id": &"five_star_resort", "name": "Five-Star Resort", "rep": 40, "desc": "Reach 10 Island Comfort", "available": true},
	{"id": &"petrified", "name": "Petrified", "rep": 55, "desc": "Dig 3 Fossils in a single run", "available": true},
	{"id": &"idle_god", "name": "Idle God", "rep": 65, "desc": "Reach Village I with 0 manual clicks", "available": true},
	{"id": &"one_man_army", "name": "One-Man Army", "rep": 80, "desc": "Reach Village II with <= 1 hired worker", "available": true},
	{"id": &"kingdom_rush", "name": "Royal Governor", "rep": 130, "desc": "Upgrade the island to Kingdom (Stage 10)", "available": true},
	{"id": &"elder_bane", "name": "Elder Bane", "rep": 70, "desc": "Defeat the Elder Kraken (it anchors every 10th wave)", "available": true},
]

const BIOME_ORDER: Array[StringName] = [&"autumn", &"plains", &"rock"]
const BIOMES: Dictionary = {
	&"autumn": {"name": "Autumn Meadow", "color": Color("#c38332")},
	&"plains": {"name": "Plains", "color": Color("#6fa850")},
	&"rock": {"name": "Rocky Cliffs", "color": Color("#a7a6ae")},
}

const ISLAND_PREFIXES: Array[String] = [
	"Sunlit", "Emerald", "Amber", "Windy", "Mistral", "Golden", "Whispering", "Driftwood",
	"Mossy", "Coral", "Harbor", "Cedar", "Clover", "Silver", "Verdant", "Quiet",
]
const ISLAND_SUFFIXES: Array[String] = [
	"Meadow", "Haven", "Cove", "Reach", "Isle", "Atoll", "Hollow", "Key",
	"Point", "Landing", "Basin", "Grove", "Ridge", "Bay", "Shore", "Arch",
]


static func generate_island_name(seed_val: int) -> String:
	var p: int = absi(seed_val * 31 + 17) % ISLAND_PREFIXES.size()
	var s: int = absi(seed_val * 13 + 7) % ISLAND_SUFFIXES.size()
	return "%s %s" % [ISLAND_PREFIXES[p], ISLAND_SUFFIXES[s]]


static func get_stage(stage_num: int) -> Dictionary:
	var idx: int = clampi(stage_num - 1, 0, STAGES.size() - 1)
	return STAGES[idx]


static func get_meta_perk(perk_id: StringName) -> Dictionary:
	for p: Dictionary in META_PERKS:
		if p["id"] == perk_id:
			return p
	return {}


static func get_artifact(artifact_id: StringName) -> Dictionary:
	for a: Dictionary in ARTIFACTS:
		if a["id"] == artifact_id:
			return a
	return {}


static func get_blessing(blessing_id: StringName) -> Dictionary:
	for b: Dictionary in BLESSINGS:
		if b["id"] == blessing_id:
			return b
	return {}


static func get_challenge(challenge_id: StringName) -> Dictionary:
	for c: Dictionary in CHALLENGES:
		if c["id"] == challenge_id:
			return c
	return {}


static func get_gold_upgrade(upgrade_id: StringName) -> Dictionary:
	for u: Dictionary in GOLD_UPGRADES:
		if u["id"] == upgrade_id:
			return u
	return {}


static func upgrade_cost(upgrade_id: StringName, current_level: int) -> int:
	var def: Dictionary = get_gold_upgrade(upgrade_id)
	if def.is_empty():
		return 999999
	var base_g: float = def["base_gold"]
	var mult_g: float = def["mult"]
	return roundi(base_g * pow(mult_g, float(current_level)))


static func get_building_level_speed_mult(level: int) -> float:
	return 1.0 + 0.6 * float(clampi(level, 1, MAX_BUILDING_LEVEL) - 1)


static func is_decor(kind: StringName) -> bool:
	var def: Dictionary = BUILDINGS.get(kind, {})
	var flag: bool = def.get("decor", false)
	return flag


static func get_building_upgrade_cost(kind: StringName, current_level: int) -> Dictionary:
	var def: Dictionary = BUILDINGS.get(kind, {})
	if def.is_empty() or current_level >= MAX_BUILDING_LEVEL:
		return {"gold": 999999, "cost": {}}
	var idx: int = clampi(current_level - 1, 0, BUILDING_UPGRADE_GOLD_MULT.size() - 1)
	var base_gold: float = def["gold"]
	var g: int = roundi(base_gold * BUILDING_UPGRADE_GOLD_MULT[idx])
	var out_cost: Dictionary = {}
	var base_cost: Dictionary = def["cost"]
	for k: Variant in base_cost.keys():
		var rid: StringName = StringName(str(k))
		var b_amt: float = base_cost[k]
		out_cost[rid] = maxi(1, roundi(b_amt * BUILDING_UPGRADE_COST_MULT[idx]))
	return {"gold": g, "cost": out_cost}
