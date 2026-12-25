class_name EndgameCatalog
extends RefCounted
## Static definitions for the 50-hour expansion:
## BTD6-style Defense Towers & Raider Waves, Star Gem Relic Forge,
## 11 Ascension Realms, 10 rotating Bounty Contract templates, and 36 Achievement Medals.

const TOWER_ORDER: Array[StringName] = [&"arrow", &"cannon", &"frost", &"tesla", &"ballista", &"beacon", &"hive"]

const TOWERS: Dictionary = {
	&"arrow": {
		"name": "Arrow Tower",
		"gold": 25,
		"cost": {&"wood": 8},
		"range": 105.0,
		"damage": 12.0,
		"fire_rate": 1.35,
		"color": Color("#d9a45c"),
		"accent": Color("#f5e6c4"),
		"desc": "Fast single-target arrows",
	},
	&"cannon": {
		"name": "Cannon Tower",
		"gold": 55,
		"cost": {&"stone": 12},
		"range": 96.0,
		"damage": 30.0,
		"fire_rate": 0.62,
		"splash": 34.0,
		"color": Color("#636873"),
		"accent": Color("#ff8844"),
		"desc": "Explosive AoE shells",
	},
	&"frost": {
		"name": "Frost Spire",
		"gold": 70,
		"cost": {&"stone": 10, &"berries": 8},
		"range": 92.0,
		"damage": 10.0,
		"fire_rate": 0.90,
		"slow_factor": 0.48,
		"slow_time": 2.4,
		"color": Color("#5db4d9"),
		"accent": Color("#d8f6ff"),
		"desc": "Slows foes 48% (+Winter)",
	},
	&"tesla": {
		"name": "Tesla Coil",
		"gold": 115,
		"cost": {&"stone": 16, &"planks": 10},
		"range": 108.0,
		"damage": 22.0,
		"fire_rate": 0.95,
		"chains": 3,
		"color": Color("#8b6bd9"),
		"accent": Color("#c8f2ff"),
		"desc": "Chain hits 3+ foes",
	},
	&"ballista": {
		"name": "Siege Ballista",
		"gold": 145,
		"cost": {&"planks": 14, &"iron_ore": 8},
		"range": 152.0,
		"damage": 62.0,
		"fire_rate": 0.55,
		"pierce": 2,
		"armor_pierce": true,
		"color": Color("#9c6342"),
		"accent": Color("#ffd56a"),
		"desc": "Long-range armor pierce",
	},
	&"hive": {
		"name": "Hive Tower",
		"gold": 130,
		"cost": {&"planks": 10, &"honey": 6},
		"range": 118.0,
		"damage": 16.0,
		"fire_rate": 1.10,
		"pierce": 2,
		"splash": 16.0,
		"slow_time": 1.6,
		"color": Color("#c9962e"),
		"accent": Color("#ffe27a"),
		"desc": "Bee swarms sting & slow (Spring +25%)",
	},
	&"beacon": {
		"name": "Sun Beacon",
		"gold": 195,
		"cost": {&"bricks": 12, &"amber": 3},
		"range": 128.0,
		"damage": 28.0,
		"fire_rate": 1.15,
		"aura_buff": 0.18,
		"color": Color("#e0b23a"),
		"accent": Color("#fff8b0"),
		"desc": "Solar beam · +18% ally rate",
	},
}

## BTD6 specialization paths: pick one at Lv.3, it doubles in strength at Lv.5.
## Stat keys: dmg/rate/range/splash are multipliers; pierce_add/chains_add are flat;
## slow_time_add extends frost slows; aura_add adds to the Sun Beacon buff fraction.
const TOWER_PATHS: Dictionary = {
	&"arrow": {
		&"a": {"name": "Sharpshooter", "short": "SHARP", "desc": "+60% dmg, +20% range", "dmg": 1.60, "rate": 1.0, "range": 1.20, "splash": 1.0, "pierce_add": 0, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0},
		&"b": {"name": "Multishot", "short": "MULTI", "desc": "+35% rate, +1 pierce", "dmg": 1.05, "rate": 1.35, "range": 1.0, "splash": 1.0, "pierce_add": 1, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0},
	},
	&"cannon": {
		&"a": {"name": "Mortar", "short": "MORTAR", "desc": "+50% splash, +30% dmg", "dmg": 1.30, "rate": 1.0, "range": 1.05, "splash": 1.50, "pierce_add": 0, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0},
		&"b": {"name": "Cluster Shells", "short": "CLUSTER", "desc": "+45% rate, +15% splash", "dmg": 1.10, "rate": 1.45, "range": 1.0, "splash": 1.15, "pierce_add": 0, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0},
	},
	&"frost": {
		&"a": {"name": "Deep Chill", "short": "CHILL", "desc": "Frost slows last +1.4s", "dmg": 1.15, "rate": 1.0, "range": 1.05, "splash": 1.0, "pierce_add": 0, "chains_add": 0, "slow_time_add": 1.4, "aura_add": 0.0},
		&"b": {"name": "Ice Shards", "short": "SHARDS", "desc": "+55% dmg, +30% rate", "dmg": 1.55, "rate": 1.30, "range": 1.0, "splash": 1.0, "pierce_add": 0, "chains_add": 0, "slow_time_add": 0.3, "aura_add": 0.0},
	},
	&"tesla": {
		&"a": {"name": "Arc Storm", "short": "ARC", "desc": "+2 chain targets", "dmg": 1.10, "rate": 1.0, "range": 1.0, "splash": 1.0, "pierce_add": 0, "chains_add": 2, "slow_time_add": 0.0, "aura_add": 0.0},
		&"b": {"name": "Overcharger", "short": "OVERCHG", "desc": "+70% rate, +30% dmg", "dmg": 1.30, "rate": 1.70, "range": 1.0, "splash": 1.0, "pierce_add": 0, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0},
	},
	&"ballista": {
		&"a": {"name": "Siege Piercer", "short": "PIERCE", "desc": "+40% dmg, +2 pierce", "dmg": 1.40, "rate": 1.0, "range": 1.05, "splash": 1.0, "pierce_add": 2, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0},
		&"b": {"name": "Deadeye", "short": "DEADEYE", "desc": "+80% dmg, +45% range", "dmg": 1.80, "rate": 1.0, "range": 1.45, "splash": 1.0, "pierce_add": 0, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0},
	},
	&"hive": {
		&"a": {"name": "Royal Guard", "short": "ROYAL", "desc": "+35% dmg, +1 pierce sting", "dmg": 1.35, "rate": 1.0, "range": 1.0, "splash": 1.0, "pierce_add": 1, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0},
		&"b": {"name": "Honey Trap", "short": "TRAP", "desc": "Slow +1.2s, +40% splash cloud", "dmg": 1.0, "rate": 1.15, "range": 1.0, "splash": 1.40, "pierce_add": 0, "chains_add": 0, "slow_time_add": 1.2, "aura_add": 0.0},
	},
	&"beacon": {
		&"a": {"name": "Solar Lance", "short": "LANCE", "desc": "+80% dmg, +10% range", "dmg": 1.80, "rate": 1.0, "range": 1.10, "splash": 1.0, "pierce_add": 0, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0},
		&"b": {"name": "War Aura", "short": "AURA", "desc": "Ally buff +17% rate, +15% range", "dmg": 1.10, "rate": 1.0, "range": 1.15, "splash": 1.0, "pierce_add": 0, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.17},
	},
}

const WAVE_AFFIX_ORDER: Array[StringName] = [&"swift", &"armored", &"regen", &"giant", &"phasing", &"brooding"]
const WAVE_AFFIXES: Dictionary = {
	&"swift": {"name": "Swift", "desc": "Fast, fragile raiders"},
	&"armored": {"name": "Armored", "desc": "+20% armor on every raider"},
	&"regen": {"name": "Regenerating", "desc": "Raiders mend wounds over time"},
	&"giant": {"name": "Giant", "desc": "Huge, slow, gem-rich raiders"},
	&"phasing": {"name": "Phasing", "desc": "Ghostly raiders ignore slows"},
	&"brooding": {"name": "Brooding", "desc": "Raiders burst into scouts on death"},
}

const RAIDER_TYPES: Dictionary = {
	&"scout": {"name": "Crab Scout", "hp": 26.0, "speed": 46.0, "gold": 4, "xp": 5, "color": Color("#e05c4d"), "radius": 5.5},
	&"swarm": {"name": "Slimelet", "hp": 14.0, "speed": 54.0, "gold": 2, "xp": 3, "color": Color("#66c96c"), "radius": 4.2},
	&"runner": {"name": "Raider Skiff", "hp": 22.0, "speed": 68.0, "gold": 5, "xp": 6, "color": Color("#f59e0b"), "radius": 4.9},
	&"brute": {"name": "Boar Brute", "hp": 72.0, "speed": 28.0, "gold": 9, "xp": 10, "color": Color("#8c573c"), "radius": 7.0},
	&"regen": {"name": "Moss Troll", "hp": 84.0, "speed": 26.0, "gold": 11, "xp": 12, "color": Color("#3fa86b"), "radius": 6.8, "regen": 4.5},
	&"shield": {"name": "Shell Guard", "hp": 96.0, "speed": 24.0, "gold": 13, "xp": 13, "color": Color("#567494"), "radius": 7.2, "armor": 0.35},
	&"siege": {"name": "Longboat Ram", "hp": 165.0, "speed": 20.0, "gold": 22, "xp": 22, "gems": 1, "color": Color("#7c4738"), "radius": 8.8, "armor": 0.25, "splits": 2},
	&"lurker": {"name": "Storm Heron", "hp": 20.0, "speed": 88.0, "gold": 8, "xp": 9, "color": Color("#9fd8e8"), "radius": 4.6},
	&"golem_hulk": {"name": "Stone Golem", "hp": 260.0, "speed": 16.0, "gold": 30, "xp": 30, "gems": 2, "color": Color("#8b8fa3"), "radius": 9.5, "armor": 0.45},
	&"elder_kraken": {"name": "Elder Kraken", "hp": 520.0, "speed": 17.0, "gold": 95, "xp": 100, "gems": 8, "color": Color("#6b3fa0"), "radius": 13.0, "armor": 0.15, "splits": 2, "is_boss": true},
	&"boss": {"name": "Kraken Lord", "hp": 320.0, "speed": 21.0, "gold": 48, "xp": 55, "gems": 3, "color": Color("#c93b6b"), "radius": 10.5, "is_boss": true},
}

const GEM_UPGRADE_ORDER: Array[StringName] = [
	&"fever_core", &"crit_lens", &"tower_overclock", &"meteor_magnet", &"xp_surge", &"fossil_fortune", &"harmony_core",
]

const GEM_UPGRADES: Dictionary = {
	&"fever_core": {"name": "Fever Core", "base_gems": 4, "mult": 1.65, "max": 12, "desc": "+1.5s combo hold & +10% fever"},
	&"crit_lens": {"name": "Crit Lens", "base_gems": 5, "mult": 1.70, "max": 10, "desc": "+4% critical harvest chance"},
	&"tower_overclock": {"name": "Tower Overclock", "base_gems": 6, "mult": 1.75, "max": 15, "desc": "+18% tower damage & speed"},
	&"meteor_magnet": {"name": "Event Magnet", "base_gems": 5, "mult": 1.65, "max": 10, "desc": "+25% event loot & spawn rate"},
	&"xp_surge": {"name": "XP Surge", "base_gems": 4, "mult": 1.60, "max": 15, "desc": "+20% Mastery XP earned"},
	&"fossil_fortune": {"name": "Relic Sense", "base_gems": 8, "mult": 1.80, "max": 8, "desc": "+8% Fossil drop on events/boss"},
	&"harmony_core": {"name": "Harmony Core", "base_gems": 6, "mult": 1.70, "max": 8, "desc": "+15% Beauty tier bonuses per level"},
}

const REALMS: Array[Dictionary] = [
	{"level": 0, "name": "First Landing", "mult": 1.0, "color": Color("#9ec480")},
	{"level": 1, "name": "Emerald Frontier", "mult": 2.0, "color": Color("#5ad47a")},
	{"level": 2, "name": "Amber Archipelago", "mult": 4.0, "color": Color("#f2a63d")},
	{"level": 3, "name": "Sapphire Atoll", "mult": 8.0, "color": Color("#4fa8e8")},
	{"level": 4, "name": "Obsidian Reef", "mult": 16.0, "color": Color("#9972e8")},
	{"level": 5, "name": "Gilded Expanse", "mult": 32.0, "color": Color("#ffd54f")},
	{"level": 6, "name": "Starlight Chain", "mult": 64.0, "color": Color("#7ef5ff")},
	{"level": 7, "name": "Mythic Horizon", "mult": 128.0, "color": Color("#ff7ab8")},
	{"level": 8, "name": "Astral Dominion", "mult": 256.0, "color": Color("#b4ff7a")},
	{"level": 9, "name": "Celestial Crown", "mult": 512.0, "color": Color("#ffe48f")},
	{"level": 10, "name": "Eternal Sovereign", "mult": 1024.0, "color": Color("#ff944d")},
	{"level": 11, "name": "Primordial Expanse", "mult": 2048.0, "color": Color("#e879f9")},
]

const CONTRACT_TEMPLATES: Array[Dictionary] = [
	{"id": &"gather_any", "label": "Gather %d resources", "base": 24, "scale": 1.65, "gold": 35, "xp": 35, "gems": 1},
	{"id": &"earn_gold", "label": "Earn %d gold", "base": 90, "scale": 1.80, "gold": 40, "xp": 40, "gems": 1},
	{"id": &"build_any", "label": "Build %d structures", "base": 2, "scale": 1.45, "gold": 45, "xp": 45, "gems": 2},
	{"id": &"combo_hit", "label": "Reach a %dx combo", "base": 8, "scale": 1.35, "gold": 40, "xp": 50, "gems": 2},
	{"id": &"clear_waves", "label": "Clear %d defense waves", "base": 2, "scale": 1.50, "gold": 55, "xp": 60, "gems": 2},
	{"id": &"kill_raiders", "label": "Defeat %d raiders", "base": 12, "scale": 1.65, "gold": 45, "xp": 50, "gems": 2},
	{"id": &"dig_fossil", "label": "Dig %d fossils", "base": 1, "scale": 1.45, "gold": 60, "xp": 55, "gems": 2},
	{"id": &"catch_event", "label": "Claim %d world events", "base": 1, "scale": 1.45, "gold": 50, "xp": 50, "gems": 2},
	{"id": &"place_tower", "label": "Build/upgrade %d towers", "base": 2, "scale": 1.45, "gold": 50, "xp": 45, "gems": 2},
	{"id": &"crit_hits", "label": "Land %d critical hits", "base": 5, "scale": 1.50, "gold": 45, "xp": 50, "gems": 2},
	{"id": &"trade_any", "label": "Complete %d trades", "base": 2, "scale": 1.50, "gold": 50, "xp": 50, "gems": 2},
]

# 36 Achievement Medals (4 tiers per category across 9 categories = ~50h mastery checklist!)
const ACHIEVEMENTS: Array[Dictionary] = [
	# Gathering
	{"id": &"g_1", "cat": "Gather", "tier": "Bronze", "name": "Forager", "desc": "Gather 250 lifetime resources", "gems": 2, "bonus": 0.02},
	{"id": &"g_2", "cat": "Gather", "tier": "Silver", "name": "Timber Baron", "desc": "Gather 2,500 lifetime resources", "gems": 5, "bonus": 0.03},
	{"id": &"g_3", "cat": "Gather", "tier": "Gold", "name": "Island Harvester", "desc": "Gather 15,000 lifetime resources", "gems": 10, "bonus": 0.05},
	{"id": &"g_4", "cat": "Gather", "tier": "Mythic", "name": "World Reaver", "desc": "Gather 100,000 lifetime resources", "gems": 20, "bonus": 0.08},
	# Wealth
	{"id": &"w_1", "cat": "Wealth", "tier": "Bronze", "name": "Pocket Change", "desc": "Earn 500 lifetime gold", "gems": 2, "bonus": 0.02},
	{"id": &"w_2", "cat": "Wealth", "tier": "Silver", "name": "Merchant Prince", "desc": "Earn 10,000 lifetime gold", "gems": 5, "bonus": 0.03},
	{"id": &"w_3", "cat": "Wealth", "tier": "Gold", "name": "Gilded Fleet", "desc": "Earn 100,000 lifetime gold", "gems": 10, "bonus": 0.05},
	{"id": &"w_4", "cat": "Wealth", "tier": "Mythic", "name": "Golden Emperor", "desc": "Earn 1,000,000 lifetime gold", "gems": 25, "bonus": 0.08},
	# Combo & Crits
	{"id": &"c_1", "cat": "Combo", "tier": "Bronze", "name": "In The Rhythm", "desc": "Reach a 10x harvest combo", "gems": 2, "bonus": 0.02},
	{"id": &"c_2", "cat": "Combo", "tier": "Silver", "name": "Hot Streak", "desc": "Reach a 25x harvest combo", "gems": 4, "bonus": 0.03},
	{"id": &"c_3", "cat": "Combo", "tier": "Gold", "name": "Fever Dream", "desc": "Reach a 50x harvest combo", "gems": 8, "bonus": 0.05},
	{"id": &"c_4", "cat": "Combo", "tier": "Mythic", "name": "Unstoppable", "desc": "Reach a 100x harvest combo", "gems": 15, "bonus": 0.08},
	# Defense Waves
	{"id": &"d_1", "cat": "Defense", "tier": "Bronze", "name": "First Watch", "desc": "Clear Wave 3", "gems": 3, "bonus": 0.02},
	{"id": &"d_2", "cat": "Defense", "tier": "Silver", "name": "Kraken Slayer", "desc": "Defeat 10 wave bosses", "gems": 6, "bonus": 0.04},
	{"id": &"d_3", "cat": "Defense", "tier": "Gold", "name": "Iron Bastion", "desc": "Clear Wave 25", "gems": 12, "bonus": 0.06},
	{"id": &"d_4", "cat": "Defense", "tier": "Mythic", "name": "Wave Centurion", "desc": "Clear Wave 100", "gems": 30, "bonus": 0.10},
	# Kills
	{"id": &"k_1", "cat": "Slayer", "tier": "Bronze", "name": "Pest Control", "desc": "Defeat 25 raiders", "gems": 2, "bonus": 0.02},
	{"id": &"k_2", "cat": "Slayer", "tier": "Silver", "name": "Defender", "desc": "Defeat 250 raiders", "gems": 5, "bonus": 0.03},
	{"id": &"k_3", "cat": "Slayer", "tier": "Gold", "name": "Warden", "desc": "Defeat 1,500 raiders", "gems": 10, "bonus": 0.05},
	{"id": &"k_4", "cat": "Slayer", "tier": "Mythic", "name": "Island Legend", "desc": "Defeat 10,000 raiders", "gems": 22, "bonus": 0.08},
	# Mastery Level
	{"id": &"m_1", "cat": "Mastery", "tier": "Bronze", "name": "Apprentice", "desc": "Reach Mastery Level 5", "gems": 2, "bonus": 0.02},
	{"id": &"m_2", "cat": "Mastery", "tier": "Silver", "name": "Artisan", "desc": "Reach Mastery Level 15", "gems": 5, "bonus": 0.04},
	{"id": &"m_3", "cat": "Mastery", "tier": "Gold", "name": "Grandmaster", "desc": "Reach Mastery Level 40", "gems": 12, "bonus": 0.06},
	{"id": &"m_4", "cat": "Mastery", "tier": "Mythic", "name": "Timeless", "desc": "Reach Mastery Level 100", "gems": 30, "bonus": 0.10},
	# Contracts & Events
	{"id": &"b_1", "cat": "Bounty", "tier": "Bronze", "name": "Errand Runner", "desc": "Complete 3 bounty contracts", "gems": 2, "bonus": 0.02},
	{"id": &"b_2", "cat": "Bounty", "tier": "Silver", "name": "Mercenary", "desc": "Complete 20 bounty contracts", "gems": 6, "bonus": 0.03},
	{"id": &"b_3", "cat": "Bounty", "tier": "Gold", "name": "Event Chaser", "desc": "Claim 15 world events", "gems": 8, "bonus": 0.05},
	{"id": &"b_4", "cat": "Bounty", "tier": "Mythic", "name": "Fortune Seeker", "desc": "Complete 100 contracts", "gems": 25, "bonus": 0.08},
	# Islands & Artifacts
	{"id": &"i_1", "cat": "Voyage", "tier": "Bronze", "name": "Castaway", "desc": "Settle 2 islands", "gems": 3, "bonus": 0.02},
	{"id": &"i_2", "cat": "Voyage", "tier": "Silver", "name": "Relic Hunter", "desc": "Own 6 Artifacts", "gems": 6, "bonus": 0.04},
	{"id": &"i_3", "cat": "Voyage", "tier": "Gold", "name": "Curator", "desc": "Own all 15 Artifacts", "gems": 15, "bonus": 0.06},
	{"id": &"i_4", "cat": "Voyage", "tier": "Mythic", "name": "World Hopper", "desc": "Settle 25 islands", "gems": 24, "bonus": 0.08},
	# Kingdom & Ascension
	{"id": &"a_1", "cat": "Ascend", "tier": "Bronze", "name": "True Monarch", "desc": "Reach Base Level 10 Kingdom", "gems": 8, "bonus": 0.04},
	{"id": &"a_2", "cat": "Ascend", "tier": "Silver", "name": "Emerald Ascent", "desc": "Ascend to Realm 1", "gems": 12, "bonus": 0.05},
	{"id": &"a_3", "cat": "Ascend", "tier": "Gold", "name": "Gilded Ascent", "desc": "Ascend to Realm 5", "gems": 22, "bonus": 0.08},
	{"id": &"a_4", "cat": "Ascend", "tier": "Mythic", "name": "Eternal Sovereign", "desc": "Ascend to Realm 10", "gems": 50, "bonus": 0.15},
	# Hearth & Harvest (Batch 6b: decor, trades, honey, weather, crew, empire)
	{"id": &"x_1", "cat": "Hearth", "tier": "Bronze", "name": "Home Decorator", "desc": "Place 5 decorations", "gems": 2, "bonus": 0.02},
	{"id": &"x_2", "cat": "Hearth", "tier": "Silver", "name": "Picture Perfect", "desc": "Reach 25 Island Beauty", "gems": 5, "bonus": 0.03},
	{"id": &"x_3", "cat": "Hearth", "tier": "Bronze", "name": "Trader's Friend", "desc": "Complete 10 caravan trades", "gems": 2, "bonus": 0.02},
	{"id": &"x_4", "cat": "Hearth", "tier": "Gold", "name": "Honey Baron", "desc": "Earn 300 lifetime Honey", "gems": 8, "bonus": 0.05},
	{"id": &"x_5", "cat": "Hearth", "tier": "Silver", "name": "Mead Master", "desc": "Brew 15 lifetime Mead", "gems": 5, "bonus": 0.03},
	{"id": &"x_6", "cat": "Hearth", "tier": "Bronze", "name": "Storm Rider", "desc": "Weather 3 storms", "gems": 3, "bonus": 0.02},
	{"id": &"x_7", "cat": "Hearth", "tier": "Gold", "name": "Master Foreman", "desc": "Train a worker to Lv.5", "gems": 10, "bonus": 0.05},
	{"id": &"x_8", "cat": "Hearth", "tier": "Mythic", "name": "Empire Builder", "desc": "Reach Base Lv.11 Empire", "gems": 20, "bonus": 0.08},
	{"id": &"x_9", "cat": "Hearth", "tier": "Gold", "name": "Smoke Signal", "desc": "Smoke 25 lifetime Smoked Fish", "gems": 10, "bonus": 0.05},
	{"id": &"x_10", "cat": "Defense", "tier": "Mythic", "name": "Elder Slayer", "desc": "Defeat the Elder Kraken", "gems": 20, "bonus": 0.08},
]


static func get_tower_cost(kind: StringName, level: int = 1) -> Dictionary:
	var def: Dictionary = TOWERS.get(kind, {})
	if def.is_empty():
		return {"gold": 999999, "cost": {}}
	var mult: float = pow(1.75, float(maxi(0, level - 1)))
	var base_gold: float = def["gold"]
	var g: int = roundi(base_gold * mult)
	var out_cost: Dictionary = {}
	var base_cost: Dictionary = def["cost"]
	for k: Variant in base_cost.keys():
		var rid: StringName = StringName(str(k))
		var b_amt: float = base_cost[k]
		out_cost[rid] = maxi(1, roundi(b_amt * mult))
	return {"gold": g, "cost": out_cost}


static func get_gem_upgrade_cost(id: StringName, level: int) -> int:
	var def: Dictionary = GEM_UPGRADES.get(id, {})
	if def.is_empty():
		return 999999
	var base_g: float = def["base_gems"]
	var mult_g: float = def["mult"]
	return maxi(1, roundi(base_g * pow(mult_g, float(level))))


static func get_realm(level: int) -> Dictionary:
	if level < REALMS.size():
		return REALMS[clampi(level, 0, REALMS.size() - 1)]
	return {
		"level": level,
		"name": "Eternal Sovereign +%d" % (level - 10),
		"mult": pow(2.0, float(level)),
		"color": Color("#ff944d"),
	}


static func xp_for_level(level: int) -> int:
	return roundi(60.0 * pow(1.22, float(maxi(0, level - 1))))


static func get_wave_affix(wave: int) -> StringName:
	if wave < 10 or wave % 10 != 0:
		return &""
	var tier_idx: int = floori(float(wave) / 10.0) - 1
	return WAVE_AFFIX_ORDER[posmod(tier_idx, WAVE_AFFIX_ORDER.size())]


static func get_wave_affix_name(wave: int) -> String:
	var affix: StringName = get_wave_affix(wave)
	if affix == &"":
		return ""
	var affix_name: String = WAVE_AFFIXES[affix]["name"]
	return affix_name


static func wave_enemy_plan(wave: int, realm: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hp_scale: float = pow(1.17, float(maxi(0, wave - 1))) * (1.0 + float(realm) * 0.45)
	var affix: StringName = get_wave_affix(wave)
	var total: int = 5 + wave * 2 + mini(24, floori(float(wave) / 3.0))
	for i: int in total:
		var kind: StringName = &"scout"
		if wave >= 2 and i % 4 == 2:
			kind = &"swarm"
		if wave >= 3 and i % 5 == 4:
			kind = &"brute"
		if wave >= 4 and i % 6 == 3:
			kind = &"runner"
		if wave >= 6 and i % 7 == 6:
			kind = &"shield"
		if wave >= 8 and i % 9 == 5:
			kind = &"regen"
		if wave >= 10 and i % 11 == 10:
			kind = &"siege"
		if wave >= 12 and i % 13 == 12:
			kind = &"lurker"
		if wave >= 15 and i % 15 == 14:
			kind = &"golem_hulk"
		out.append({"kind": kind, "hp_scale": hp_scale, "affix": affix})
	if wave % 10 == 0:
		out.append({"kind": &"elder_kraken", "hp_scale": hp_scale * (1.15 + float(wave) * 0.045), "affix": &""})
	elif wave % 5 == 0:
		out.append({"kind": &"boss", "hp_scale": hp_scale * (1.1 + float(wave) * 0.04), "affix": &""})
	return out


static func wave_forecast(wave: int) -> String:
	var tags: Array[String] = ["Scouts"]
	if wave >= 2:
		tags.append("Swarm")
	if wave >= 3:
		tags.append("Brutes")
	if wave >= 4:
		tags.append("Skiffs")
	if wave >= 6:
		tags.append("Armored")
	if wave >= 8:
		tags.append("Regen")
	if wave >= 10:
		tags.append("Siege")
	if wave >= 12:
		tags.append("Hunters")
	if wave >= 15:
		tags.append("Golems")
	if wave % 10 == 0:
		tags.append("ELDER BOSS!")
	elif wave % 5 == 0:
		tags.append("BOSS!")
	var affix_name: String = get_wave_affix_name(wave)
	if affix_name != "":
		tags.append(affix_name + "!")
	return " · ".join(tags)


static func get_achievement(ach_id: StringName) -> Dictionary:
	for a: Dictionary in ACHIEVEMENTS:
		if a["id"] == ach_id:
			return a
	return {}


static func get_contract_template(cid: StringName) -> Dictionary:
	for c: Dictionary in CONTRACT_TEMPLATES:
		if c["id"] == cid:
			return c
	return {}


static func get_tower_path(kind: StringName, path: StringName) -> Dictionary:
	var by_kind: Dictionary = TOWER_PATHS.get(kind, {})
	return by_kind.get(path, {})


static func get_tower_path_stats(kind: StringName, path: StringName, level: int) -> Dictionary:
	var base: Dictionary = {
		"dmg": 1.0, "rate": 1.0, "range": 1.0, "splash": 1.0,
		"pierce_add": 0, "chains_add": 0, "slow_time_add": 0.0, "aura_add": 0.0,
	}
	if level < 3 or not (path == &"a" or path == &"b"):
		return base
	var pdef: Dictionary = get_tower_path(kind, path)
	if pdef.is_empty():
		return base
	var grow: float = 1.8 if level >= 5 else 1.0
	var out: Dictionary = {}
	for key: StringName in [&"dmg", &"rate", &"range", &"splash"]:
		var v: float = pdef.get(key, 1.0)
		out[key] = 1.0 + (v - 1.0) * grow
	for key: StringName in [&"pierce_add", &"chains_add"]:
		var raw_i: int = pdef.get(key, 0)
		out[key] = roundi(float(raw_i) * grow)
	for key: StringName in [&"slow_time_add", &"aura_add"]:
		var raw_f: float = pdef.get(key, 0.0)
		out[key] = raw_f * grow
	return out


static func get_tower_path_cost(level: int, already_has_path: bool) -> int:
	if not already_has_path:
		return 0
	return roundi(20.0 * pow(1.8, float(maxi(0, level - 1))))
