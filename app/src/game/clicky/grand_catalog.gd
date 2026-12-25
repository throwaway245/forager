class_name GrandCatalog
extends RefCounted
## Cross-genre expansion definitions blending:
## - Northgard: 4-Season cycle, Winter survival, 3 Clan Doctrines, 12-Node Lore Tree, Feast
## - BTD6 + Bad North: Target Modes, Rally Horn overdrive
## - Lego Fortnite + Mini Land: 6 Gear Tiers, 6 Comfort Tiers, Biome Adjacency Synergies
## - Terrafactor: Factory Automation Chain bonuses
## - Forager: 4 World Shrine Obelisks & 4 Timed Expeditions

const SEASON_ORDER: Array[StringName] = [&"spring", &"summer", &"autumn", &"winter"]
const SEASON_DURATION: float = 75.0
const FEAST_DURATION: float = 30.0
const FEAST_GOLD_COST: int = 35
const FEAST_BERRY_COST: int = 12
const RALLY_DURATION: float = 8.0
const RALLY_COOLDOWN: float = 22.0
const SHRINE_DURATION: float = 45.0
const SYNERGY_RADIUS: float = 68.0

const SEASONS: Dictionary = {
	&"spring": {
		"name": "Spring",
		"tag": "Bloom",
		"color": Color("#8ce07d"),
		"tint": Color(0.95, 1.0, 0.90, 0.06),
		"desc": "+25% Farm/Berry yield",
		"farm_mult": 1.25,
		"gather_mult": 1.0,
		"gold_mult": 1.0,
		"xp_mult": 1.0,
		"winter": false,
	},
	&"summer": {
		"name": "Summer",
		"tag": "Suntide",
		"color": Color("#ffd866"),
		"tint": Color(1.0, 0.92, 0.65, 0.07),
		"desc": "+20% Gold · +15% Beacon",
		"farm_mult": 1.0,
		"gather_mult": 1.0,
		"gold_mult": 1.20,
		"xp_mult": 1.0,
		"winter": false,
	},
	&"autumn": {
		"name": "Autumn",
		"tag": "Harvest",
		"color": Color("#f09448"),
		"tint": Color(0.98, 0.65, 0.30, 0.08),
		"desc": "+30% Gather · +15% XP",
		"farm_mult": 1.0,
		"gather_mult": 1.30,
		"gold_mult": 1.0,
		"xp_mult": 1.15,
		"winter": false,
	},
	&"winter": {
		"name": "Winter",
		"tag": "Frostfall",
		"color": Color("#8cd8ff"),
		"tint": Color(0.55, 0.78, 1.0, 0.12),
		"desc": "+25% Frost & Gems · Needs Food/Wood",
		"farm_mult": 0.75,
		"gather_mult": 1.0,
		"gold_mult": 1.0,
		"xp_mult": 1.25,
		"winter": true,
	},
}

# Island weather, rolled per season (weights) with temperament shifts.
const WEATHER_ORDER: Array[StringName] = [&"clear", &"rain", &"storm", &"snow", &"fog"]
const WEATHERS: Dictionary = {
	&"clear": {"name": "Clear Skies", "desc": "Calm seas, honest work."},
	&"rain": {"name": "Rain", "desc": "Farms & apiaries +30%; berry/wheat gathering +30%."},
	&"storm": {"name": "Storm", "desc": "Farms & apiaries slow to 60%; workers trudge at 85%."},
	&"snow": {"name": "Snowfall", "desc": "Workers at 88% speed; farms & bees slow down."},
	&"fog": {"name": "Coastal Fog", "desc": "Mist hides the shore: gathering at 85%, workers at 92% — but dew-gladdened bees hum 30% faster."},
}
const WEATHER_WEIGHTS: Dictionary = {
	&"spring": {&"clear": 34, &"rain": 40, &"storm": 8, &"snow": 0, &"fog": 12},
	&"summer": {&"clear": 55, &"rain": 22, &"storm": 15, &"snow": 0, &"fog": 4},
	&"autumn": {&"clear": 40, &"rain": 32, &"storm": 12, &"snow": 4, &"fog": 16},
	&"winter": {&"clear": 34, &"rain": 6, &"storm": 8, &"snow": 44, &"fog": 8},
}

const CLAN_ORDER: Array[StringName] = [&"stag", &"wolf", &"raven"]
const CLANS: Dictionary = {
	&"stag": {
		"name": "Stag Clan",
		"role": "Builder",
		"color": Color("#6fd47c"),
		"desc": "-15% Build cost · +25% Comfort · +10s Feast",
	},
	&"wolf": {
		"name": "Wolf Clan",
		"role": "Defender",
		"color": Color("#e86858"),
		"desc": "+25% Tower dmg · +25% Kill gold · Fast Rally",
	},
	&"raven": {
		"name": "Raven Clan",
		"role": "Explorer",
		"color": Color("#6eb4ff"),
		"desc": "+30% Trade gold · +25% Chain · +35% Lore",
	},
}

# 12-Node Northgard-inspired Lore Tree (3 branches x 4 tiers)
const LORE_ORDER: Array[StringName] = [
	&"eco_1", &"eco_2", &"eco_3", &"eco_4",
	&"war_1", &"war_2", &"war_3", &"war_4",
	&"auto_1", &"auto_2", &"auto_3", &"auto_4",
]

const LORE_NODES: Dictionary = {
	&"eco_1": {"branch": "Economy", "name": "Sharp Tools", "cost": 12, "req": [], "desc": "+20% gather yield"},
	&"eco_2": {"branch": "Economy", "name": "Hearth Wood", "cost": 26, "req": [&"eco_1"], "desc": "Immune to Winter chill"},
	&"eco_3": {"branch": "Economy", "name": "Coin Guild", "cost": 48, "req": [&"eco_2"], "desc": "+25% Ship & Market gold"},
	&"eco_4": {"branch": "Economy", "name": "Grand Feast", "cost": 85, "req": [&"eco_3"], "desc": "Feasts cost 50% less & +25%"},
	&"war_1": {"branch": "Warfare", "name": "Watch Fires", "cost": 12, "req": [], "desc": "+18% tower range"},
	&"war_2": {"branch": "Warfare", "name": "Iron Bolts", "cost": 26, "req": [&"war_1"], "desc": "+25% tower damage"},
	&"war_3": {"branch": "Warfare", "name": "War Horn", "cost": 48, "req": [&"war_2"], "desc": "Rally CD -30% & +4s"},
	&"war_4": {"branch": "Warfare", "name": "Citadel", "cost": 85, "req": [&"war_3"], "desc": "+5 Camp HP & Boss +2★"},
	&"auto_1": {"branch": "Automation", "name": "Belt Grease", "cost": 14, "req": [], "desc": "+20% building output speed"},
	&"auto_2": {"branch": "Automation", "name": "Smart Feeders", "cost": 30, "req": [&"auto_1"], "desc": "Synergy bonus doubled"},
	&"auto_3": {"branch": "Automation", "name": "Harvest Drone", "cost": 54, "req": [&"auto_2"], "desc": "Auto-gathers island every 6s"},
	&"auto_4": {"branch": "Automation", "name": "Steam Dynamo", "cost": 92, "req": [&"auto_3"], "desc": "+45% global chain yield"},
}

# 6 Lego Fortnite Gear Tiers
const GEAR_TIERS: Array[Dictionary] = [
	{"tier": 0, "name": "Wood Gear", "gold": 0, "cost": {}, "click_bonus": 0, "crit_bonus": 0.0, "color": Color("#b88342")},
	{"tier": 1, "name": "Stone Gear", "gold": 30, "cost": {&"wood": 15, &"stone": 12}, "click_bonus": 2, "crit_bonus": 0.03, "color": Color("#a8a29e")},
	{"tier": 2, "name": "Copper Gear", "gold": 90, "cost": {&"planks": 12, &"bricks": 8}, "click_bonus": 5, "crit_bonus": 0.06, "color": Color("#d97736")},
	{"tier": 3, "name": "Iron Gear", "gold": 240, "cost": {&"iron_ore": 16, &"bricks": 16}, "click_bonus": 10, "crit_bonus": 0.10, "color": Color("#cbd5e1")},
	{"tier": 4, "name": "Gold Gear", "gold": 680, "cost": {&"iron_ingots": 16, &"amber": 10}, "click_bonus": 18, "crit_bonus": 0.15, "color": Color("#facc15")},
	{"tier": 5, "name": "Sunstone Gear", "gold": 1800, "cost": {&"tools": 16, &"pearls": 10}, "click_bonus": 32, "crit_bonus": 0.22, "color": Color("#ff944d")},
	{"tier": 6, "name": "Starforged Gear", "gold": 4500, "cost": {&"tools": 24, &"mead": 10}, "click_bonus": 48, "crit_bonus": 0.30, "color": Color("#7dd3fc")},
	{"tier": 7, "name": "Eternal Gear", "gold": 9000, "cost": {&"tools": 40, &"pearls": 22, &"mead": 16}, "click_bonus": 70, "crit_bonus": 0.38, "color": Color("#f0abfc")},
	{"tier": 8, "name": "Primordial Gear", "gold": 16000, "cost": {&"tools": 60, &"pearls": 36, &"mead": 28, &"amber": 18}, "click_bonus": 95, "crit_bonus": 0.45, "color": Color("#e879f9")},
]

# 6 Camp Comfort Tiers
const COMFORT_TIERS: Array[Dictionary] = [
	{"min": 0.0, "name": "Rustic", "lore_per_min": 2, "speed_bonus": 0.0, "color": Color("#a8a29e")},
	{"min": 3.0, "name": "Cozy", "lore_per_min": 5, "speed_bonus": 0.10, "color": Color("#86efac")},
	{"min": 7.0, "name": "Lively", "lore_per_min": 9, "speed_bonus": 0.22, "color": Color("#67e8f9")},
	{"min": 13.0, "name": "Grand", "lore_per_min": 15, "speed_bonus": 0.36, "color": Color("#fcd34d")},
	{"min": 20.0, "name": "Royal", "lore_per_min": 24, "speed_bonus": 0.55, "color": Color("#f472b6")},
	{"min": 30.0, "name": "Mythic", "lore_per_min": 38, "speed_bonus": 0.80, "color": Color("#c084fc")},
]

# Island Beauty Tiers (decorations raise Beauty; tiers boost speed & exports)
const BEAUTY_TIERS: Array[Dictionary] = [
	{"min": 0.0, "name": "Barren", "speed_bonus": 0.0, "export_bonus": 0.0, "color": Color("#a8a29e")},
	{"min": 6.0, "name": "Tidy", "speed_bonus": 0.04, "export_bonus": 0.03, "color": Color("#86efac")},
	{"min": 14.0, "name": "Charming", "speed_bonus": 0.08, "export_bonus": 0.06, "color": Color("#67e8f9")},
	{"min": 24.0, "name": "Picturesque", "speed_bonus": 0.12, "export_bonus": 0.10, "color": Color("#fcd34d")},
	{"min": 40.0, "name": "Breathtaking", "speed_bonus": 0.18, "export_bonus": 0.15, "color": Color("#f472b6")},
]

# 4 Forager-style World Shrines
const SHRINE_ORDER: Array[StringName] = [&"industry", &"wealth", &"fury", &"wisdom", &"luck"]
const SHRINES: Dictionary = {
	&"industry": {"name": "Shrine of Industry", "color": Color("#f59e0b"), "desc": "+60% production & gather (45s)"},
	&"wealth": {"name": "Shrine of Wealth", "color": Color("#fde047"), "desc": "+75% Gold value (45s)"},
	&"fury": {"name": "Shrine of Fury", "color": Color("#f87171"), "desc": "+55% Tower dmg & speed (45s)"},
	&"wisdom": {"name": "Shrine of Wisdom", "color": Color("#60a5fa"), "desc": "2x Mastery XP & Lore (45s)"},
	&"luck": {"name": "Shrine of Luck", "color": Color("#a78bfa"), "desc": "+25% double-drop chance (45s)"},
}

# 4 Timed Expeditions
const EXPEDITION_ORDER: Array[StringName] = [&"coastal_dive", &"cliff_quarry", &"sunken_vault", &"kraken_hunt", &"honey_hollow"]
const EXPEDITIONS: Dictionary = {
	&"coastal_dive": {
		"name": "Coastal Dive",
		"duration": 22.0,
		"gold_cost": 20,
		"gold": 45,
		"lore": 10,
		"gems": 2,
		"res": {&"fish": 6, &"pearls": 1},
		"fossil_chance": 0.15,
		"desc": "Fish, Lore & chance for Pearls",
	},
	&"cliff_quarry": {
		"name": "Cliff Quarry",
		"duration": 30.0,
		"gold_cost": 45,
		"gold": 65,
		"lore": 16,
		"gems": 3,
		"res": {&"stone": 14, &"iron_ore": 6},
		"fossil_chance": 0.25,
		"desc": "Stone, Iron & Fossils",
	},
	&"sunken_vault": {
		"name": "Sunken Vault",
		"duration": 42.0,
		"gold_cost": 110,
		"gold": 145,
		"lore": 28,
		"gems": 6,
		"res": {&"amber": 5, &"pearls": 2},
		"fossil_chance": 0.45,
		"desc": "Amber, Pearls & high Fossil odds",
	},
	&"kraken_hunt": {
		"name": "Kraken Hunt",
		"duration": 55.0,
		"gold_cost": 240,
		"gold": 320,
		"lore": 45,
		"gems": 12,
		"res": {&"tools": 4, &"pearls": 3},
		"fossil_chance": 0.65,
		"desc": "Huge Gold, Gems, Lore & Relic!",
	},
	&"honey_hollow": {
		"name": "Honey Hollow",
		"duration": 34.0,
		"gold_cost": 70,
		"gold": 85,
		"lore": 18,
		"gems": 4,
		"res": {&"honey": 14, &"wax": 5},
		"fossil_chance": 0.18,
		"desc": "Honey, Beeswax & wild lore",
	},
}

# Mini Land Adjacency & Biome Synergies
const BUILDING_SYNERGY: Dictionary = {
	&"farm": {"biome": &"plains", "near": [&"bakery", &"brewery", &"apiary"], "bonus": 0.35, "label": "Plains / Mill +35%"},
	&"lumber_mill": {"biome": &"autumn", "near": [&"hut", &"cottage"], "bonus": 0.30, "label": "Autumn / Home +30%"},
	&"masonry": {"biome": &"rock", "near": [&"smeltery"], "bonus": 0.35, "label": "Cliff / Smelter +35%"},
	&"smeltery": {"biome": &"rock", "near": [&"masonry", &"jeweler"], "bonus": 0.35, "label": "Cliff / Forge +35%"},
	&"bakery": {"biome": &"plains", "near": [&"farm"], "bonus": 0.30, "label": "Near Farm +30%"},
	&"brewery": {"biome": &"autumn", "near": [&"farm"], "bonus": 0.30, "label": "Near Farm +30%"},
	&"market": {"biome": &"plains", "near": [&"watchtower", &"cottage"], "bonus": 0.25, "label": "Near Town +25%"},
	&"jeweler": {"biome": &"rock", "near": [&"smeltery", &"market"], "bonus": 0.30, "label": "Near Forge +30%"},
	&"cauldron": {"biome": &"autumn", "near": [&"watchtower", &"jeweler"], "bonus": 0.25, "label": "Mystic Spot +25%"},
	&"apiary": {"biome": &"plains", "near": [&"farm"], "bonus": 0.50, "label": "Near Farm +50% (pollinators!)"},
	&"meadery": {"biome": &"autumn", "near": [&"brewery", &"apiary"], "bonus": 0.35, "label": "Near Brewery/Apiary +35%"},
	&"windmill": {"biome": &"plains", "near": [&"farm", &"bakery"], "bonus": 0.30, "label": "Plains / Farm +30%"},
	&"smokehouse": {"biome": &"plains", "near": [&"market", &"lumber_mill"], "bonus": 0.30, "label": "Near Market +30%"},
	&"fishing_pier": {"biome": &"plains", "near": [&"smokehouse", &"market"], "bonus": 0.30, "label": "Near Smokehouse +30%"},
	&"oyster_farm": {"biome": &"plains", "near": [&"fishing_pier", &"market"], "bonus": 0.30, "label": "Near Pier +30%"},
}

# Island Temperaments: two positive mutators rolled deterministically from the
# island seed, so every island plays differently yet is fully previewable (Voyage).
const TEMPERAMENT_ORDER: Array[StringName] = [
	&"bountiful", &"golden_shoals", &"raider_seas", &"lore_ruins",
	&"fertile", &"stony_reach", &"frostbitten", &"guild_port", &"beekeepers", &"deepwater",
]

const TEMPERAMENTS: Dictionary = {
	&"bountiful": {"name": "Bountiful Isle", "short": "Bountiful", "color": Color("#8ce07d"), "desc": "+30% all gathering (clicks & workers)"},
	&"golden_shoals": {"name": "Golden Shoals", "short": "Golden Shoals", "color": Color("#ffd54f"), "desc": "+35% sell & ship gold value"},
	&"raider_seas": {"name": "Raider Seas", "short": "Raider Seas", "color": Color("#ff7b6e"), "desc": "Raiders +18% HP, but wave rewards +40% gold & gems"},
	&"lore_ruins": {"name": "Lore-Rich Ruins", "short": "Lore-Rich", "color": Color("#7ef5ff"), "desc": "+50% Lore gained everywhere"},
	&"fertile": {"name": "Fertile Crescent", "short": "Fertile", "color": Color("#e0ba45"), "desc": "Farm, Bakery & Brewery output +40%"},
	&"stony_reach": {"name": "Stony Reach", "short": "Stony", "color": Color("#c0b8a8"), "desc": "Masonry, Smeltery & Jeweler output +40%"},
	&"frostbitten": {"name": "Frostbitten", "short": "Frostbitten", "color": Color("#8cd8ff"), "desc": "Star Gem rewards +30% · Frost towers +30% damage"},
	&"guild_port": {"name": "Guild Port", "short": "Guild Port", "color": Color("#6fd47c"), "desc": "Markets auto-sell 50% faster"},
	&"beekeepers": {"name": "Apiarist's Isle", "short": "Apiaries", "color": Color("#f2b63c"), "desc": "Apiaries produce +40% honey & wax"},
	&"deepwater": {"name": "Deepwater Isle", "short": "Deepwater", "color": Color("#4fa8c9"), "desc": "Fish & pearls gathered +30%"},
}

const TARGET_MODES: Array[StringName] = [&"first", &"strong", &"close", &"last"]
const TARGET_MODE_LABELS: Dictionary = {
	&"first": "FIRST",
	&"strong": "STRONG",
	&"close": "CLOSE",
	&"last": "LAST",
}


static func get_weather(weather_id: StringName) -> Dictionary:
	return WEATHERS.get(weather_id, WEATHERS[&"clear"])


static func get_season(season_id: StringName) -> Dictionary:
	return SEASONS.get(season_id, SEASONS[&"spring"])


static func get_clan(clan_id: StringName) -> Dictionary:
	return CLANS.get(clan_id, CLANS[&"stag"])


static func get_lore(lore_id: StringName) -> Dictionary:
	return LORE_NODES.get(lore_id, {})


static func get_gear_tier(tier: int) -> Dictionary:
	return GEAR_TIERS[clampi(tier, 0, GEAR_TIERS.size() - 1)]


static func get_comfort_tier(comfort: float) -> Dictionary:
	var best: Dictionary = COMFORT_TIERS[0]
	for t: Dictionary in COMFORT_TIERS:
		var req: float = t["min"]
		if comfort >= req:
			best = t
	return best


static func get_beauty_tier(beauty: float) -> Dictionary:
	var best: Dictionary = BEAUTY_TIERS[0]
	for t: Dictionary in BEAUTY_TIERS:
		var req: float = t["min"]
		if beauty >= req:
			best = t
	return best


static func get_shrine(shrine_id: StringName) -> Dictionary:
	return SHRINES.get(shrine_id, SHRINES[&"industry"])


static func get_expedition(exp_id: StringName) -> Dictionary:
	return EXPEDITIONS.get(exp_id, {})


static func next_target_mode(current: StringName) -> StringName:
	var idx: int = TARGET_MODES.find(current)
	return TARGET_MODES[(idx + 1) % TARGET_MODES.size()]


static func get_temperament(temp_id: StringName) -> Dictionary:
	return TEMPERAMENTS.get(temp_id, {})


static func get_temperaments_for_seed(seed_val: int) -> Array[StringName]:
	var n: int = TEMPERAMENT_ORDER.size()
	var a: int = posmod(seed_val * 31 + 17, n)
	var b: int = posmod(seed_val * 57 + 91, n)
	if b == a:
		b = (b + 3) % n
	return [TEMPERAMENT_ORDER[a], TEMPERAMENT_ORDER[b]]


static func get_temperament_names_for_seed(seed_val: int) -> String:
	var names: PackedStringArray = []
	for tid: StringName in get_temperaments_for_seed(seed_val):
		var tdef: Dictionary = get_temperament(tid)
		var short_name: String = tdef.get("short", "")
		if short_name == "":
			short_name = String(tid)
		names.append(short_name)
	return " + ".join(names)
