class_name ChronicleCatalog
extends RefCounted
## The Living Charter: a 50-objective guided campaign that stitches every
## system together into one long, replayable journey (roughly 50 hours):
## gather and build, work the production chains, defend the shore, survive
## the Northgard year, reach Kingdom, then chase waves, mastery and realms.
##
## Objectives are claimed strictly in order. Progress is read from lifetime
## counters on ClickyState (see get_chronicle_metric), so Set Sail and
## Ascension never lose Charter progress.

const CHAPTER_FIRST_LAW: StringName = &"first_law"
const CHAPTER_WORKSHOP: StringName = &"workshop"
const CHAPTER_SHORE: StringName = &"guard_shore"
const CHAPTER_YEAR: StringName = &"northgard_year"
const CHAPTER_KING: StringName = &"king_and_forge"
const CHAPTER_ETERNAL: StringName = &"eternal"
const CHAPTER_HEARTH: StringName = &"hearth_eternal"
const CHAPTER_SMOKE_ELDER: StringName = &"smoke_elder"

const CHAPTER_NAMES: Dictionary = {
	&"first_law": "Chapter I · First Law",
	&"workshop": "Chapter II · The Workshop",
	&"guard_shore": "Chapter III · Guard the Shore",
	&"northgard_year": "Chapter IV · The Northgard Year",
	&"king_and_forge": "Chapter V · King & Forge",
	&"eternal": "Chapter VI · Eternal",
	&"hearth_eternal": "Chapter VII · The Eternal Hearth",
	&"smoke_elder": "Chapter VIII · Smoke & Elder",
}

## Metric key -> player-facing description of what is being counted.
const METRIC_LABELS: Dictionary = {
	&"resources": "Resources gathered (lifetime)",
	&"gold": "Gold earned (lifetime)",
	&"buildings_placed": "Buildings placed (lifetime)",
	&"workers_hired": "Workers hired (lifetime)",
	&"stage_best": "Best Base Level reached",
	&"fossils": "Fossils dug (lifetime)",
	&"artifacts": "Artifacts owned",
	&"brewings": "Cauldron blessings brewed (lifetime)",
	&"towers": "Towers built or upgraded (lifetime)",
	&"waves_cleared": "Defense waves cleared (lifetime)",
	&"kills": "Raiders defeated (lifetime)",
	&"bosses": "Wave bosses defeated (lifetime)",
	&"highest_year": "Highest year reached",
	&"lore_learned": "Lore nodes learned (lifetime)",
	&"gear_tier": "Best gear tier crafted",
	&"feasts": "Feasts hosted (lifetime)",
	&"ship_voyages": "Ship voyages completed (lifetime)",
	&"buildings_upgraded": "Building upgrades (lifetime)",
	&"contracts": "Bounty contracts completed (lifetime)",
	&"expeditions": "Expeditions completed (lifetime)",
	&"mastery": "Mastery level",
	&"islands": "Islands settled (lifetime)",
	&"realm": "Ascension realm",
	&"combo": "Best harvest combo",
	&"events": "World events claimed (lifetime)",
	&"monsters": "Night monsters slain (lifetime)",
	&"decor_placed": "Decorations placed (lifetime)",
	&"beauty_peak": "Peak Island Beauty",
	&"trades": "Caravan trades completed (lifetime)",
	&"honey": "Honey earned (lifetime)",
	&"mead": "Mead brewed (lifetime)",
	&"storms": "Storms weathered (lifetime)",
	&"weather_rolls": "Weather fronts rolled (lifetime)",
	&"worker_level": "Best worker skill level",
	&"smoked_fish": "Smoked Fish smoked (lifetime)",
	&"elder_kills": "Elder Krakens defeated (lifetime)",
}

const OBJECTIVES: Array[Dictionary] = [
	# Chapter I · First Law — learn to gather, build, hire and sell.
	{"id": &"c_gather_25", "chapter": &"first_law", "name": "First Basket", "desc": "Gather 25 resources. Click berry bushes, stone and driftwood deposits, or chop trees!", "metric": &"resources", "target": 25, "reward": {"gold": 20}},
	{"id": &"c_build_1", "chapter": &"first_law", "name": "Raise a Roof", "desc": "Place your first building from the Town (B) Build tab.", "metric": &"buildings_placed", "target": 1, "reward": {"gold": 30}},
	{"id": &"c_workers_2", "chapter": &"first_law", "name": "Hands Make Hearth", "desc": "Hire 2 workers in the Town Upgrades tab, then right-click a building or deposit to put them to work.", "metric": &"workers_hired", "target": 2, "reward": {"gold": 40}},
	{"id": &"c_stage_2", "chapter": &"first_law", "name": "Hamlet Promise", "desc": "Upgrade the island to Base Lv.2 (Hamlet).", "metric": &"stage_best", "target": 2, "reward": {"gold": 60, "gems": 1}},
	{"id": &"c_ship_1", "chapter": &"first_law", "name": "First Cargo", "desc": "Load the ship and complete 1 coin voyage from the Town Sell tab.", "metric": &"ship_voyages", "target": 1, "reward": {"gold": 80, "lore": 6}},
	# Chapter II · The Workshop — production chains, fossils and trade.
	{"id": &"c_gather_1000", "chapter": &"workshop", "name": "Working Hands", "desc": "Gather 1,000 resources over your whole journey.", "metric": &"resources", "target": 1000, "reward": {"gold": 150}},
	{"id": &"c_gold_1000", "chapter": &"workshop", "name": "Coin Under the Tongue", "desc": "Earn 1,000 gold (lifetime).", "metric": &"gold", "target": 1000, "reward": {"gold": 100, "gems": 2}},
	{"id": &"c_fossil_1", "chapter": &"workshop", "name": "Something Old", "desc": "Dig a fossil from an Ancient Ruin, then crack it at Voyage (V) Research.", "metric": &"fossils", "target": 1, "reward": {"gold": 120, "lore": 10}},
	{"id": &"c_stage_4", "chapter": &"workshop", "name": "Village II Charter", "desc": "Reach Base Lv.4 (Village II) and unlock the Market's auto-sell.", "metric": &"stage_best", "target": 4, "reward": {"gold": 300, "gems": 2}},
	{"id": &"c_buildings_8", "chapter": &"workshop", "name": "A Small Town Grows", "desc": "Place 8 buildings over your journey. Upgrade them to Lv.3 later for speed!", "metric": &"buildings_placed", "target": 8, "reward": {"gold": 250, "lore": 15}},
	{"id": &"c_brew_1", "chapter": &"workshop", "name": "The Witch Agrees", "desc": "Brew a blessing at the Cauldron (Base Lv.3).", "metric": &"brewings", "target": 1, "reward": {"gold": 200, "xp": 60}},
	# Chapter III · Guard the Shore — BTD6 + Bad North coast defense.
	{"id": &"c_tower_1", "chapter": &"guard_shore", "name": "First Watch", "desc": "Build a defense tower from the Town Defend tab.", "metric": &"towers", "target": 1, "reward": {"gold": 120}},
	{"id": &"c_wave_5", "chapter": &"guard_shore", "name": "Hold the Beach", "desc": "Clear 5 defense waves (lifetime). Upgrade towers and choose a specialization path at Lv.3!", "metric": &"waves_cleared", "target": 5, "reward": {"gold": 250, "gems": 3}},
	{"id": &"c_kills_100", "chapter": &"guard_shore", "name": "The Shore Remembers", "desc": "Defeat 100 raiders (lifetime).", "metric": &"kills", "target": 100, "reward": {"gold": 300, "xp": 120}},
	{"id": &"c_boss_3", "chapter": &"guard_shore", "name": "Three Kraken Lords", "desc": "Defeat 3 wave bosses. They arrive every 5th wave.", "metric": &"bosses", "target": 3, "reward": {"gold": 300, "gems": 5}},
	# Chapter IV · The Northgard Year — seasons, lore, gear and feasts.
	{"id": &"c_year_2", "chapter": &"northgard_year", "name": "Another Year", "desc": "Reach Year 2. Stockpile wood and food before Winter, or learn Hearth Wood lore!", "metric": &"highest_year", "target": 2, "reward": {"gold": 400, "gems": 4, "lore": 20}},
	{"id": &"c_lore_3", "chapter": &"northgard_year", "name": "Tales by Firelight", "desc": "Learn 3 Lore Tree nodes in the Town Clan tab (lifetime).", "metric": &"lore_learned", "target": 3, "reward": {"gold": 300, "lore": 40}},
	{"id": &"c_gear_3", "chapter": &"northgard_year", "name": "Iron in Hand", "desc": "Craft Iron Gear (tier 3) at the Build tab workbench.", "metric": &"gear_tier", "target": 3, "reward": {"gold": 600, "gems": 5}},
	{"id": &"c_feast_1", "chapter": &"northgard_year", "name": "Set a Long Table", "desc": "Host a Feast from the Clan tab. It also keeps the camp warm in winter!", "metric": &"feasts", "target": 1, "reward": {"gold": 300, "xp": 150}},
	# Chapter V · King & Forge — the long mastery road.
	{"id": &"c_stage_10", "chapter": &"king_and_forge", "name": "Kingdom!", "desc": "Raise an island to Base Lv.10 (Kingdom).", "metric": &"stage_best", "target": 10, "reward": {"gold": 1500, "gems": 10, "rep": 30}},
	{"id": &"c_upgraded_5", "chapter": &"king_and_forge", "name": "Stone Upon Stone", "desc": "Upgrade buildings 5 times (Lv.2/Lv.3) from the Build tab's Your Town list.", "metric": &"buildings_upgraded", "target": 5, "reward": {"gold": 800, "gems": 8}},
	{"id": &"c_artifacts_6", "chapter": &"king_and_forge", "name": "Relic Hunter", "desc": "Own 6 different artifacts. Crack fossils at Voyage (V) Research.", "metric": &"artifacts", "target": 6, "reward": {"gold": 800, "gems": 10}},
	{"id": &"c_mastery_15", "chapter": &"king_and_forge", "name": "Artisan", "desc": "Reach Mastery Level 15.", "metric": &"mastery", "target": 15, "reward": {"gold": 1000, "gems": 8}},
	{"id": &"c_contracts_20", "chapter": &"king_and_forge", "name": "Mercenary", "desc": "Complete 20 bounty contracts from the Meta tab.", "metric": &"contracts", "target": 20, "reward": {"gold": 1200, "gems": 10}},
	# Chapter VI · Eternal — endless waves, islands and realms.
	{"id": &"c_wave_50", "chapter": &"eternal", "name": "Iron Bastion", "desc": "Clear 50 defense waves over your whole journey.", "metric": &"waves_cleared", "target": 50, "reward": {"gold": 3000, "gems": 20}},
	{"id": &"c_realm_1", "chapter": &"eternal", "name": "Emerald Ascent", "desc": "Ascend to Realm 1 from the Meta tab.", "metric": &"realm", "target": 1, "reward": {"gold": 2500, "gems": 25}},
	{"id": &"c_islands_10", "chapter": &"eternal", "name": "World Hopper", "desc": "Settle 10 islands. Every island rolls 2 new Temperaments!", "metric": &"islands", "target": 10, "reward": {"gold": 2500, "gems": 20, "rep": 50}},
	{"id": &"c_mastery_40", "chapter": &"eternal", "name": "Grandmaster", "desc": "Reach Mastery Level 40.", "metric": &"mastery", "target": 40, "reward": {"gold": 5000, "gems": 30}},
	{"id": &"c_wave_100", "chapter": &"eternal", "name": "Wave Centurion", "desc": "Clear 100 defense waves (lifetime).", "metric": &"waves_cleared", "target": 100, "reward": {"gold": 6000, "gems": 40}},
	{"id": &"c_realm_5", "chapter": &"eternal", "name": "Eternal Sovereign", "desc": "Ascend to Realm 5 (Gilded Expanse) and keep going — the Charter is yours forever.", "metric": &"realm", "target": 5, "reward": {"gold": 10000, "gems": 60, "rep": 100}},
	# Chapter VII · The Eternal Hearth — decor, caravans, honey, storms, crew, empire.
	{"id": &"c_decor_10", "chapter": &"hearth_eternal", "name": "A Pretty Place", "desc": "Place 10 decorations (flower beds, lanterns, statues...) from the Build tab.", "metric": &"decor_placed", "target": 10, "reward": {"gold": 400}},
	{"id": &"c_beauty_25", "chapter": &"hearth_eternal", "name": "Picture Perfect", "desc": "Reach 25 Island Beauty at once (decorations raise it; tiers boost speed & exports).", "metric": &"beauty_peak", "target": 25, "reward": {"gems": 12}},
	{"id": &"c_honey_250", "chapter": &"hearth_eternal", "name": "Honey Baron", "desc": "Earn 250 Honey (wild beehives from Base Lv.3, or staff an Apiary).", "metric": &"honey", "target": 250, "reward": {"gold": 800, "lore": 30}},
	{"id": &"c_trades_15", "chapter": &"hearth_eternal", "name": "Caravan Regular", "desc": "Complete 15 caravan trades in the Town Trade tab.", "metric": &"trades", "target": 15, "reward": {"gold": 900}},
	{"id": &"c_mead_25", "chapter": &"hearth_eternal", "name": "Mead Master", "desc": "Brew 25 Mead in a Meadery (2 Honey + 1 Wheat each).", "metric": &"mead", "target": 25, "reward": {"gems": 18}},
	{"id": &"c_storms_5", "chapter": &"hearth_eternal", "name": "Storm Rider", "desc": "Weather 5 storms. Check the season label — rain feeds farms, storms slow workers!", "metric": &"storms", "target": 5, "reward": {"xp": 600}},
	{"id": &"c_weather_40", "chapter": &"hearth_eternal", "name": "Child of the Skies", "desc": "Experience 40 weather fronts (a new front rolls about every 40 seconds).", "metric": &"weather_rolls", "target": 40, "reward": {"gold": 1200}},
	{"id": &"c_worker_lv5", "chapter": &"hearth_eternal", "name": "Master Foreman", "desc": "Train any worker to skill Lv.5 (they earn Gather/Craft XP on the job).", "metric": &"worker_level", "target": 5, "reward": {"gems": 25}},
	{"id": &"c_empire_11", "chapter": &"hearth_eternal", "name": "Empire Builder", "desc": "Raise any island to Base Lv.11 (Empire).", "metric": &"stage_best", "target": 11, "reward": {"gems": 30, "rep": 150}},
	{"id": &"c_eternal_gear", "chapter": &"hearth_eternal", "name": "Eternal Gear", "desc": "Craft Eternal Gear (tier 7) at the workbench — the Charter's last word.", "metric": &"gear_tier", "target": 7, "reward": {"gold": 8000, "gems": 50, "rep": 100}},
	# Chapter VIII · Smoke & Elder — clearwater provisions, deep waves, horizons.
	{"id": &"c_smoke_25", "chapter": &"smoke_elder", "name": "Smokehouse Regular", "desc": "Smoke 25 fish in a Smokehouse (2 Fish + 1 Wood each; a Fishing Pier keeps the nets full).", "metric": &"smoked_fish", "target": 25, "reward": {"gold": 900}},
	{"id": &"c_elder_1", "chapter": &"smoke_elder", "name": "Elder Down", "desc": "Defeat the Elder Kraken! It anchors every 10th wave and bursts into scouts.", "metric": &"elder_kills", "target": 1, "reward": {"gems": 25}},
	{"id": &"c_events_40", "chapter": &"smoke_elder", "name": "Treasure Hunter", "desc": "Claim 40 world events: fallen stars, golden beetles, treasure bottles, spring blooms and harvest bounties.", "metric": &"events", "target": 40, "reward": {"gems": 20}},
	{"id": &"c_smoke_100", "chapter": &"smoke_elder", "name": "Smoke Tycoon", "desc": "Smoke 100 fish over your whole journey.", "metric": &"smoked_fish", "target": 100, "reward": {"gold": 2500, "lore": 40}},
	{"id": &"c_boss_10", "chapter": &"smoke_elder", "name": "Krakenbane", "desc": "Defeat 10 wave bosses (Kraken Lords every 5th wave, Elder Krakens every 10th).", "metric": &"bosses", "target": 10, "reward": {"gold": 3000, "gems": 25}},
	{"id": &"c_elder_3", "chapter": &"smoke_elder", "name": "Triple Crown", "desc": "Defeat the Elder Kraken 3 times.", "metric": &"elder_kills", "target": 3, "reward": {"gold": 4000, "gems": 30}},
	{"id": &"c_beauty_60", "chapter": &"smoke_elder", "name": "Eternal Garden", "desc": "Reach 60 Island Beauty at once. Fountains, statues and banners — upgraded decorations shine brighter.", "metric": &"beauty_peak", "target": 60, "reward": {"gems": 35}},
	{"id": &"c_mead_100", "chapter": &"smoke_elder", "name": "Mead Hall Legend", "desc": "Brew 100 Mead in a Meadery (2 Honey + 1 Wheat each).", "metric": &"mead", "target": 100, "reward": {"gold": 5000, "lore": 60}},
	{"id": &"c_realm_8", "chapter": &"smoke_elder", "name": "Realmwalker", "desc": "Ascend to Realm 8 (Astral Dominion) from the Meta tab.", "metric": &"realm", "target": 8, "reward": {"gems": 60, "rep": 150}},
	{"id": &"c_eternal_12", "chapter": &"smoke_elder", "name": "Eternal Master", "desc": "Raise any island to Base Lv.12 (Eternal Realm) — the Charter's grand horizon.", "metric": &"stage_best", "target": 12, "reward": {"gold": 15000, "gems": 80, "rep": 200}},
]


static func get_objective(objective_id: StringName) -> Dictionary:
	for o: Dictionary in OBJECTIVES:
		if o["id"] == objective_id:
			return o
	return {}


static func get_chapter_name(chapter_id: StringName) -> String:
	var cname: String = CHAPTER_NAMES.get(chapter_id, "Living Charter")
	return cname


static func format_reward(objective: Dictionary) -> String:
	var reward: Dictionary = objective.get("reward", {})
	var parts: Array[String] = []
	var gold_v: int = reward.get("gold", 0)
	if gold_v > 0:
		parts.append("+%dg" % gold_v)
	var gems_v: int = reward.get("gems", 0)
	if gems_v > 0:
		parts.append("+%d Gems" % gems_v)
	var lore_v: int = reward.get("lore", 0)
	if lore_v > 0:
		parts.append("+%d Lore" % lore_v)
	var xp_v: int = reward.get("xp", 0)
	if xp_v > 0:
		parts.append("+%d XP" % xp_v)
	var rep_v: int = reward.get("rep", 0)
	if rep_v > 0:
		parts.append("+%d Rep" % rep_v)
	return " · ".join(parts) if not parts.is_empty() else "Honour"
