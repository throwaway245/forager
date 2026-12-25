class_name CreatureCatalog
extends RefCounted
## Definitions for neutral island wildlife, nocturnal unlit-area mobs/monsters,
## and the Day/Night dynamic lighting system.

const DAY_CYCLE_SECONDS: float = 96.0
const DUSK_START: float = 0.58
const NIGHT_START: float = 0.68
const DAWN_START: float = 0.92

const BASE_CAMP_LIGHT_RADIUS: float = 138.0
const PLAYER_LIGHT_RADIUS: float = 92.0
const BUILDING_LIGHT_RADIUS: float = 76.0
const TOWER_LIGHT_RADIUS: float = 92.0
const WATCHTOWER_LIGHT_RADIUS: float = 160.0
const BEACON_LIGHT_RADIUS: float = 190.0
const SHRINE_LIGHT_RADIUS: float = 84.0
const SAFE_SPAWN_MIN_PLAYER_DIST: float = 140.0

const MAX_WILDLIFE: int = 10
const MAX_MONSTERS: int = 12
const BUILDING_MAX_HP: float = 100.0

const WILDLIFE_ORDER: Array[StringName] = [&"bunny", &"deer", &"duck", &"fox", &"pond_turtle"]

const WILDLIFE: Dictionary = {
	&"bunny": {
		"name": "Meadow Bunny",
		"hp": 10.0,
		"speed": 26.0,
		"color": Color("#ece6dc"),
		"accent": Color("#f5a9bc"),
		"drop_res": &"berries",
		"drop_amt": 2,
		"gold": 4,
		"xp": 6,
		"lore": 0,
	},
	&"deer": {
		"name": "Forest Stag",
		"hp": 22.0,
		"speed": 22.0,
		"color": Color("#a97548"),
		"accent": Color("#e8d5b7"),
		"drop_res": &"wood",
		"drop_amt": 4,
		"gold": 9,
		"xp": 12,
		"lore": 2,
	},
	&"duck": {
		"name": "Shore Duck",
		"hp": 12.0,
		"speed": 20.0,
		"color": Color("#d8c85c"),
		"accent": Color("#4e9e68"),
		"drop_res": &"fish",
		"drop_amt": 2,
		"gold": 6,
		"xp": 8,
		"lore": 0,
	},
	&"fox": {
		"name": "Amber Fox",
		"hp": 16.0,
		"speed": 34.0,
		"color": Color("#de7336"),
		"accent": Color("#fff5e6"),
		"drop_res": &"amber",
		"drop_amt": 1,
		"gold": 12,
		"xp": 14,
		"lore": 2,
	},
	&"pond_turtle": {
		"name": "Pond Turtle",
		"hp": 34.0,
		"speed": 11.0,
		"color": Color("#56713f"),
		"accent": Color("#8aa864"),
		"drop_res": &"fish",
		"drop_amt": 3,
		"gold": 8,
		"xp": 10,
		"lore": 1,
	},
}

const MONSTER_ORDER: Array[StringName] = [&"slime", &"goblin", &"wolf", &"golem", &"wraith", &"imp"]

const MONSTERS: Dictionary = {
	&"slime": {
		"name": "Night Slime",
		"hp": 28.0,
		"speed": 30.0,
		"damage": 1,
		"struct_dmg": 7.0,
		"gold": 6,
		"xp": 9,
		"gems": 0,
		"lore": 1,
		"armor": 0.0,
		"color": Color("#4ec98f"),
		"eye": Color("#ffe066"),
		"drop_res": &"berries",
		"drop_amt": 1,
		"radius": 6.5,
		"target": &"player",
	},
	&"goblin": {
		"name": "Shadow Raider",
		"hp": 40.0,
		"speed": 42.0,
		"damage": 1,
		"struct_dmg": 11.0,
		"gold": 10,
		"xp": 13,
		"gems": 0,
		"lore": 1,
		"armor": 0.08,
		"color": Color("#5d6b58"),
		"eye": Color("#ff5b5b"),
		"drop_res": &"wood",
		"drop_amt": 3,
		"radius": 6.0,
		"target": &"villager",
	},
	&"wolf": {
		"name": "Dire Wolf",
		"hp": 52.0,
		"speed": 50.0,
		"damage": 2,
		"struct_dmg": 9.0,
		"gold": 13,
		"xp": 16,
		"gems": 0,
		"lore": 2,
		"armor": 0.0,
		"color": Color("#4a4e69"),
		"eye": Color("#ff9f43"),
		"drop_res": &"stone",
		"drop_amt": 2,
		"radius": 7.0,
		"target": &"player",
	},
	&"imp": {
		"name": "Ember Imp",
		"hp": 18.0,
		"speed": 46.0,
		"damage": 1,
		"struct_dmg": 5.0,
		"gold": 11,
		"xp": 12,
		"gems": 0,
		"lore": 1,
		"armor": 0.0,
		"color": Color("#e06834"),
		"eye": Color("#ffd54f"),
		"drop_res": &"honey",
		"drop_amt": 2,
		"radius": 5.0,
		"target": &"player",
	},
	&"golem": {
		"name": "Stone Crawler",
		"hp": 115.0,
		"speed": 22.0,
		"damage": 2,
		"struct_dmg": 19.0,
		"gold": 22,
		"xp": 26,
		"gems": 1,
		"lore": 3,
		"armor": 0.30,
		"color": Color("#636675"),
		"eye": Color("#ff6b6b"),
		"drop_res": &"iron_ore",
		"drop_amt": 3,
		"radius": 8.6,
		"target": &"building",
	},
	&"wraith": {
		"name": "Dusk Wraith",
		"hp": 78.0,
		"speed": 38.0,
		"damage": 2,
		"struct_dmg": 14.0,
		"gold": 26,
		"xp": 32,
		"gems": 2,
		"lore": 5,
		"armor": 0.12,
		"color": Color("#6b4ca5"),
		"eye": Color("#7ef5ff"),
		"drop_res": &"amber",
		"drop_amt": 1,
		"radius": 7.5,
		"target": &"player",
	},
}


static func get_wildlife(kind: StringName) -> Dictionary:
	return WILDLIFE.get(kind, WILDLIFE[&"bunny"])


static func get_monster(kind: StringName) -> Dictionary:
	return MONSTERS.get(kind, MONSTERS[&"slime"])


static func is_night_time(t: float) -> bool:
	return t >= NIGHT_START and t < DAWN_START


static func is_dusk_or_night(t: float) -> bool:
	return t >= DUSK_START and t < DAWN_START


static func night_alpha(t: float) -> float:
	if t >= DUSK_START and t < NIGHT_START:
		return ((t - DUSK_START) / (NIGHT_START - DUSK_START)) * 0.56
	if t >= NIGHT_START and t < DAWN_START:
		return 0.56
	if t >= DAWN_START:
		return (1.0 - (t - DAWN_START) / (1.0 - DAWN_START)) * 0.56
	return 0.0


static func time_phase_label(t: float) -> String:
	if t < DUSK_START:
		return "Day"
	if t < NIGHT_START:
		return "Dusk"
	if t < DAWN_START:
		return "Night"
	return "Dawn"
