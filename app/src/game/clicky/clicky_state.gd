class_name ClickyState
extends Node
## Complete simulation state for the Clicky Islands gameplay loop:
## resources, production chains, workers, comfort, shipping boat, markets,
## ancient ruins/fossils/artifacts, cauldron blessings, 10 stages, reputation
## meta-tree, run challenges, save/load persistence, and prestige island resets.

signal state_changed
signal floating_text(world_pos: Vector2, text: String, color: Color)
signal ship_departed
signal ship_arrived(earned_gold: int)
signal stage_upgraded(new_stage: int)
signal blessing_offer_ready(choices: Array[StringName])
signal challenge_completed(challenge_id: StringName, rep_reward: int)
signal chest_spawned
signal island_regenerated(seed_value: int, size_tier: int)
signal notice(text: String)
signal combo_changed(count: int, fever_mult: float)
signal mastery_leveled_up(new_level: int)
signal achievement_unlocked(ach_id: StringName, title: String, gems: int)
signal contract_completed(index: int, desc: String)
signal ascended(new_realm: int)
signal wave_cleared(wave: int, gold_reward: int, gem_reward: int)
signal season_changed(season_id: StringName, year_num: int)
signal feast_started(duration: float)
signal lore_unlocked(lore_id: StringName)
signal rally_triggered(duration: float)
signal shrine_activated(shrine_id: StringName, duration: float)
signal expedition_completed(exp_id: StringName, summary: String)
signal gear_upgraded(tier: int)
signal synergy_triggered(world_pos: Vector2, bonus_pct: int, label: String)
signal chronicle_objective_claimed(chronicle_id: StringName)
signal trader_trade(desc: String)
signal trader_offers_refreshed
signal weather_changed(weather_id: StringName)

const DEFAULT_SAVE_PATH: String = "user://clicky_save.json"
const AUTOSAVE_SECONDS: float = 120.0
const BASE_HOUSING: int = 2
const BASE_SHIP_CAPACITY: int = 30
const BASE_SHIP_COOLDOWN: float = 8.0
const BASE_ARTIFACT_SLOTS: int = 3
const DUPLICATE_RELIC_REPUTATION: int = 10
const CAULDRON_WOOD_COST: int = 40
const CAULDRON_BERRY_COST: int = 25
const TRADER_REFRESH_SECONDS: float = 75.0
const TRADER_REROLL_GOLD: int = 25
const TRADER_OFFER_COUNT: int = 3
const WEATHER_ROLL_SECONDS: float = 40.0

var save_path: String = DEFAULT_SAVE_PATH
var enable_autosave: bool = true

# === Persistent meta progression (survives Set Sail resets) ===
var reputation: int = 0
var unlocked_perks: Array[StringName] = []
var unopened_fossils: int = 0
var owned_artifacts: Array[StringName] = []
var equipped_artifacts: Array[StringName] = []
var completed_challenges: Array[StringName] = []
var best_stage: int = 1
var islands_settled: int = 0
var total_gold_lifetime: int = 0
var island_history: Array[Dictionary] = []
var discovered_biomes: Array[StringName] = []
var discovered_resources: Array[StringName] = []
var discovered_buildings: Array[StringName] = []

# === 50-hour Endgame / Juice Meta Progression ===
var star_gems: int = 0
var gem_upgrades: Dictionary = {}
var ascension_level: int = 0
var mastery_level: int = 1
var mastery_xp: int = 0
var best_combo: int = 0
var total_resources_lifetime: int = 0
var total_kills: int = 0
var bosses_defeated: int = 0
var elder_kills: int = 0
var highest_wave: int = 0
var contracts_completed: int = 0
var events_collected: int = 0
var unlocked_achievements: Array[StringName] = []
var active_contracts: Array[Dictionary] = []
var last_save_unix: int = 0

# === Active run juice & defense ===
var combo_count: int = 0
var combo_timer: float = 0.0
var crit_hits_run: int = 0
var current_wave: int = 0
var auto_wave: bool = false
var towers: Array[Dictionary] = []
var _next_tower_id: int = 1
var _contract_tier: int = 1

# === Grand Cross-Genre Expansion (Northgard / BTD6 / Bad North / Lego Fortnite / Mini Land / Terrafactor / Forager) ===
var season_index: int = 0
var season_timer: float = 0.0
var year: int = 1
var winter_warm: bool = true
var lore: int = 0
var unlocked_lore: Array[StringName] = []
var feast_timer: float = 0.0
var rally_timer: float = 0.0
var rally_cooldown: float = 0.0
var gear_tier: int = 0
var active_shrine: StringName = &""
var shrine_timer: float = 0.0
var active_expeditions: Array[Dictionary] = []
var biome_lookup: Callable = Callable()
var _winter_tick_timer: float = 0.0
var _lore_tick_timer: float = 0.0
var _drone_timer: float = 0.0
var day_number: int = 1
var monsters_slain: int = 0
var wildlife_befriended: int = 0

# === Living Charter lifetime counters (survive Set Sail & Ascension) ===
var chronicle_claimed: Array[StringName] = []
var lifetime_buildings_placed: int = 0
var lifetime_workers_hired: int = 0
var lifetime_fossils: int = 0
var lifetime_waves_cleared: int = 0
var lifetime_expeditions: int = 0
var lifetime_lore_learned: int = 0
var lifetime_brews: int = 0
var lifetime_feasts: int = 0
var lifetime_ship_voyages: int = 0
var lifetime_buildings_upgraded: int = 0
var lifetime_towers_placed: int = 0
var best_gear_tier: int = 0
var highest_year: int = 1
var peak_comfort: float = 0.0
var lifetime_honey: int = 0
var lifetime_smoked_fish: int = 0
var lifetime_mead: int = 0
var lifetime_decor_placed: int = 0
var peak_beauty: float = 0.0
var lifetime_trades: int = 0
var best_worker_level: int = 1
var trader_offers: Array[Dictionary] = []
var trader_timer: float = 0.0
var weather: StringName = &"clear"
var weather_timer: float = 0.0
var lifetime_storms: int = 0
var lifetime_weather_rolls: int = 0

# === Active island run state ===
## Matches the island a new game starts on, so that a save brings back the same one.
var run_seed: int = IslandMap.DEFAULT_SEED
## Island size this run was settled with. Perks bought mid-run apply to the next one.
var run_size_tier: int = 0
## Off where there is no way to assign workers: production buildings then run by themselves.
var buildings_need_workers: bool = true
## When on (the live world), placing a production building auto-staffs it with an idle worker.
var auto_assign_workers: bool = false
var stage: int = 1
var gold: int = 0
var resources: Dictionary = {}
var gold_upgrades: Dictionary = {}
var active_blessings: Array[StringName] = []
var active_challenges: Array[StringName] = []
var market_sell_resource: StringName = &"planks"
var hover_click_enabled: bool = false
var sound_muted: bool = false
var run_clicks: int = 0
var run_fossils_dug: int = 0
var run_gold_earned: int = 0
var run_resources_gathered: int = 0
var run_biomes_explored: Array[StringName] = []
var run_time_seconds: float = 0.0
var run_challenges_completed: Array[StringName] = []
var hired_workers_count: int = 0
var hired_before_town2: int = 0
var extra_housing_bonus: int = 0
var extra_comfort_bonus: float = 0.0
var extra_golems: int = 0
var victory_shown: bool = false

# World entities tracked by ID for saving/simulation
var buildings: Array[Dictionary] = []
var workers: Array[Dictionary] = []
var ship_cooldown_left: float = 0.0
var ship_in_transit: bool = false
var ship_pending_gold: int = 0
var ship_cargo: Dictionary = {}

var _next_entity_id: int = 1
var _autosave_timer: float = 0.0
var _coin_jar_timer: float = 0.0
var _treasure_map_timer: float = 0.0
var _cauldron_brews: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for gid: StringName in EndgameCatalog.GEM_UPGRADE_ORDER:
		if not gem_upgrades.has(gid):
			gem_upgrades[gid] = 0
	reset_run_values_only(run_seed)
	_ensure_contracts()


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	run_time_seconds += delta
	peak_comfort = maxf(peak_comfort, get_comfort())
	peak_beauty = maxf(peak_beauty, get_beauty())
	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0 and combo_count > 0:
			combo_count = 0
			combo_changed.emit(0, 1.0)
	# 1. Ship voyage timer
	if ship_in_transit:
		ship_cooldown_left -= delta
		if ship_cooldown_left <= 0.0:
			ship_in_transit = false
			ship_cooldown_left = 0.0
			var earned: int = ship_pending_gold
			ship_pending_gold = 0
			add_gold(earned)
			ship_arrived.emit(earned)
			notice.emit("Ship returned with +%d Gold!" % earned)
			state_changed.emit()

	# 2. Idle worker Lazy Coin Jar passive gold
	if has_artifact(&"lazy_coin_jar"):
		_coin_jar_timer += delta
		if _coin_jar_timer >= 5.0:
			_coin_jar_timer = 0.0
			var idle_count: int = get_idle_worker_count()
			if idle_count > 0:
				var jar_gold: int = idle_count * 3
				add_gold(jar_gold)
				notice.emit("Lazy Coin Jar: +%d Gold" % jar_gold)

	# 3. Treasure Map periodic coastal chest
	if has_artifact(&"treasure_map"):
		_treasure_map_timer += delta
		if _treasure_map_timer >= 45.0:
			_treasure_map_timer = 0.0
			chest_spawned.emit()
			notice.emit("Treasure Map revealed a coastal chest!")

	# 4. Production building cycles (only when staffed!)
	var speed_mult: float = get_worker_speed_multiplier()
	var changed: bool = false
	for bld: Dictionary in buildings:
		var assigned: int = count_workers_on(&"building", _i(bld["id"])) if buildings_need_workers else 1
		if assigned <= 0:
			continue
		var kind: StringName = bld["kind"]
		var def: Dictionary = ClickyCatalog.BUILDINGS[kind]
		var cycle: float = _f(def["cycle"])
		if cycle <= 0.0:
			continue
		var has_golem: bool = _has_golem_assigned(&"building", _i(bld["id"]))
		var craft_sum: float = get_track_mult_sum(&"building", _i(bld["id"]), &"craft")
		if craft_sum <= 0.0:
			craft_sum = float(assigned)
		var rate: float = craft_sum * speed_mult * (1.5 if has_golem else 1.0)
		rate *= ClickyCatalog.get_building_level_speed_mult(get_building_level(bld))
		if kind == &"market":
			if has_perk(&"market_boost"):
				rate *= 1.45
			if has_temperament(&"guild_port"):
				rate *= 1.50
		var prog: float = _f(bld["progress"]) + delta * rate
		if prog >= cycle:
			if kind == &"market":
				if _run_market_sale(get_building_level(bld)):
					prog -= cycle
					changed = true
					credit_worker_xp(&"building", _i(bld["id"]), &"craft", 1)
				else:
					prog = cycle
			else:
				if _try_run_recipe(def, bld):
					prog -= cycle
					changed = true
					credit_worker_xp(&"building", _i(bld["id"]), &"craft", 1)
				else:
					prog = cycle
		bld["progress"] = prog

	# 5. Cross-genre simulation (Seasons, Winter warmth, Lore, Feast, Rally, Shrines, Drone, Expeditions)
	_step_grand_systems(delta)

	# 5b. Trader caravan rotation
	if not trader_offers.is_empty():
		trader_timer -= delta
		if trader_timer <= 0.0:
			_generate_trader_offers(true)

	# 6. Challenge checks
	_check_challenges()

	# 7. Autosave every 2 minutes
	if enable_autosave:
		_autosave_timer += delta
		if _autosave_timer >= AUTOSAVE_SECONDS:
			_autosave_timer = 0.0
			save_to_disk()

	if changed:
		state_changed.emit()


# === Modifiers & Derived Stats ===

func has_perk(perk_id: StringName) -> bool:
	return perk_id in unlocked_perks


func has_artifact(artifact_id: StringName) -> bool:
	return artifact_id in equipped_artifacts


func has_blessing(blessing_id: StringName) -> bool:
	return blessing_id in active_blessings


func get_island_size_tier() -> int:
	var tier: int = 0
	if has_perk(&"island_size_1"):
		tier += 1
	if has_perk(&"island_size_2"):
		tier += 1
	return tier


func get_artifact_slot_limit() -> int:
	var limit: int = BASE_ARTIFACT_SLOTS
	if has_perk(&"artifact_slot_1"):
		limit += 1
	if has_perk(&"artifact_slot_2"):
		limit += 1
	return limit


func get_challenge_slot_limit() -> int:
	return 2 if has_perk(&"double_challenge") else 1


func get_click_power() -> int:
	var power: int = 1 + _i(gold_upgrades.get(&"click_power", 0))
	power += _i(GrandCatalog.get_gear_tier(gear_tier).get("click_bonus", 0))
	if has_perk(&"click_boost_1"):
		power += 1
	if has_perk(&"click_boost_2"):
		power += 2
	if has_blessing(&"swift_hands"):
		power = ceili(float(power) * 1.35)
	if has_artifact(&"grand_cookie"):
		power *= 2
	var mult: float = 1.0
	if has_lore(&"eco_1"):
		mult *= 1.20
	if get_current_season() == &"autumn":
		mult *= 1.30
	if feast_timer > 0.0:
		mult *= 1.65 if has_lore(&"eco_4") else 1.40
	if active_shrine == &"industry" and shrine_timer > 0.0:
		mult *= 1.60
	return maxi(1, roundi(float(power) * mult))


func get_double_drop_chance() -> float:
	var chance: float = 0.10 * _f(gold_upgrades.get(&"double_drop", 0))
	if has_artifact(&"lucky_dice"):
		chance += 0.20
	if has_blessing(&"double_yield"):
		chance += 0.25
	if active_shrine == &"luck" and shrine_timer > 0.0:
		chance += 0.25
	return clampf(chance, 0.0, 0.95)


func get_worker_speed_multiplier() -> float:
	var mult: float = 1.0 + 0.20 * _f(gold_upgrades.get(&"worker_speed", 0))
	if has_perk(&"worker_boost_1"):
		mult *= 1.25
	if has_artifact(&"swift_boots"):
		mult *= 1.35
	var comfort_bonus: float = get_comfort() * (0.045 if has_perk(&"comfort_mastery") else 0.03)
	mult *= (1.0 + comfort_bonus)
	mult *= (1.0 + _f(GrandCatalog.get_comfort_tier(get_comfort()).get("speed_bonus", 0.0)))
	if stage >= 9:
		mult *= 1.40
	if stage >= 12:
		mult *= 1.15
	if has_lore(&"auto_1"):
		mult *= 1.20
	if feast_timer > 0.0:
		mult *= 1.65 if has_lore(&"eco_4") else 1.40
	if active_shrine == &"industry" and shrine_timer > 0.0:
		mult *= 1.60
	if get_current_season() == &"winter" and not winter_warm and not has_lore(&"eco_2"):
		mult *= 0.72
	if weather == &"storm" and not has_artifact(&"storm_lantern"):
		mult *= 0.85
	elif weather == &"snow" and not has_artifact(&"storm_lantern"):
		mult *= 0.88
	elif weather == &"fog" and not has_artifact(&"storm_lantern"):
		mult *= 0.92
	mult *= get_automation_chain_mult()
	var beauty_speed: float = _f(GrandCatalog.get_beauty_tier(get_beauty()).get("speed_bonus", 0.0))
	beauty_speed *= 1.0 + 0.15 * float(get_gem_upgrade_level(&"harmony_core"))
	mult *= (1.0 + beauty_speed)
	return mult


func get_export_value_multiplier() -> float:
	var mult: float = 1.0 + 0.18 * _f(gold_upgrades.get(&"export_value", 0))
	if has_perk(&"export_mastery"):
		mult *= 1.30
	if has_blessing(&"golden_tide"):
		mult *= 1.25
	if stage >= 8:
		mult *= 1.25
	if stage >= 11:
		mult *= 1.40
	if stage >= 12:
		mult *= 1.25
	if get_current_season() == &"summer":
		mult *= 1.20
	if has_lore(&"eco_3"):
		mult *= 1.25
	if active_shrine == &"wealth" and shrine_timer > 0.0:
		mult *= 1.75
	if has_temperament(&"golden_shoals"):
		mult *= 1.35
	if has_artifact(&"merchants_seal"):
		mult *= 1.25
	var beauty_export: float = _f(GrandCatalog.get_beauty_tier(get_beauty()).get("export_bonus", 0.0))
	beauty_export *= 1.0 + 0.15 * float(get_gem_upgrade_level(&"harmony_core"))
	mult *= (1.0 + beauty_export)
	return mult


func get_resource_sell_price(res_id: StringName) -> int:
	var def: Dictionary = ClickyCatalog.RESOURCES.get(res_id, {})
	var base: float = _f(def.get("sell", 0))
	if base <= 0.0:
		return 0
	var mult: float = get_export_value_multiplier()
	if has_perk(&"pearl_amber_value") and (res_id == &"amber" or res_id == &"pearls"):
		mult *= 1.50
	return maxi(1, roundi(base * mult))


## Sells `amount` of a resource straight to the ship's crew for gold.
## A negative amount sells everything the player carries.
func sell_resource(res_id: StringName, amount: int = -1) -> int:
	var def: Dictionary = ClickyCatalog.RESOURCES.get(res_id, {})
	var rname: String = str(def.get("name", String(res_id)))
	var have: int = get_resource(res_id)
	if have <= 0:
		return 0
	var qty: int = have if amount < 0 else mini(have, amount)
	var price: int = get_resource_sell_price(res_id)
	if qty <= 0 or price <= 0:
		notice.emit("%s is not worth anything here." % rname)
		return 0
	add_resource(res_id, -qty)
	var earned: int = price * qty
	add_gold(earned)
	notice.emit("Sold %d %s for %dg." % [qty, rname, earned])
	return earned


## The current gold price of one unit of `res_id`.
func sell_price(res_id: StringName) -> int:
	return get_resource_sell_price(res_id)


func get_ship_capacity() -> int:
	var cap: int = BASE_SHIP_CAPACITY + 20 * _i(gold_upgrades.get(&"ship_capacity", 0))
	if has_perk(&"ship_boost"):
		cap += 25
	return cap


func get_ship_cooldown() -> float:
	var cd: float = BASE_SHIP_COOLDOWN * pow(0.88, _f(gold_upgrades.get(&"ship_speed", 0)))
	if has_perk(&"ship_boost"):
		cd *= 0.85
	if has_blessing(&"merchant_favor"):
		cd *= 0.70
	return maxf(2.0, cd)


func get_housing_capacity() -> int:
	var cap: int = BASE_HOUSING + extra_housing_bonus
	var extra_per_house: int = 1 if has_artifact(&"borrowed_sugar") else 0
	for bld: Dictionary in buildings:
		var def: Dictionary = ClickyCatalog.BUILDINGS[bld["kind"]]
		var h: int = _i(def["housing"])
		if h > 0:
			cap += h * get_building_level(bld) + extra_per_house
	return cap


func get_comfort() -> float:
	var total: float = extra_comfort_bonus
	var extra_per_house: float = 1.5 if has_artifact(&"no_trespassing") else 0.0
	for bld: Dictionary in buildings:
		var def: Dictionary = ClickyCatalog.BUILDINGS[bld["kind"]]
		total += _f(def["comfort"]) * (1.0 + 0.5 * float(get_building_level(bld) - 1))
		if _i(def["housing"]) > 0:
			total += extra_per_house
	if has_blessing(&"cozy_village"):
		total += 4.0
	return total


## Sum of decoration beauty on this island (Lv.3 decor counts double).
func get_beauty() -> float:
	var total: float = 0.0
	for bld: Dictionary in buildings:
		var def: Dictionary = ClickyCatalog.BUILDINGS[bld["kind"]]
		var b: float = _f(def.get("beauty", 0.0))
		if b > 0.0:
			total += b * (1.0 + 0.5 * float(get_building_level(bld) - 1))
	return total


func get_beauty_tier() -> Dictionary:
	return GrandCatalog.get_beauty_tier(get_beauty())


func get_ruin_spawn_count() -> int:
	var count: int = 2
	if has_perk(&"extra_ruins"):
		count += 2
	if has_artifact(&"broken_fossil"):
		count += 1
	if stage >= 8:
		count += 1
	if stage >= 11:
		count += 1
	if has_perk(&"grand_surveyor"):
		count += 1
	return count


func get_resource(res_id: StringName) -> int:
	return _i(resources.get(res_id, 0))


func add_resource(res_id: StringName, amount: int) -> void:
	if amount == 0:
		return
	resources[res_id] = maxi(0, get_resource(res_id) + amount)
	if amount > 0:
		run_resources_gathered += amount
		total_resources_lifetime += amount
		if res_id == &"honey":
			lifetime_honey += amount
		elif res_id == &"mead":
			lifetime_mead += amount
		elif res_id == &"smoked_fish":
			lifetime_smoked_fish += amount
		discover_resource(res_id)
		track_contract(&"gather_any", amount)
	if res_id == &"fossils" and amount > 0:
		unopened_fossils += amount
		run_fossils_dug += amount
		lifetime_fossils += amount
		track_contract(&"dig_fossil", amount)
	check_achievements()
	state_changed.emit()


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	run_gold_earned += amount
	total_gold_lifetime += amount
	track_contract(&"earn_gold", amount)
	check_achievements()
	state_changed.emit()


func discover_biome(biome_id: StringName) -> void:
	var changed: bool = false
	if not (biome_id in discovered_biomes):
		discovered_biomes.append(biome_id)
		changed = true
	if not (biome_id in run_biomes_explored):
		run_biomes_explored.append(biome_id)
		changed = true
	if changed:
		state_changed.emit()


func discover_resource(res_id: StringName) -> void:
	if not (res_id in discovered_resources):
		discovered_resources.append(res_id)


func discover_building(bld_id: StringName) -> void:
	if not (bld_id in discovered_buildings):
		discovered_buildings.append(bld_id)


## Breakdown of Prestige Points (Reputation) earned for how well you did on this island.
func get_prestige_breakdown() -> Dictionary:
	var stage_pts: int = (stage - 1) * 8 + (60 if stage >= 10 else 0)
	var building_pts: int = buildings.size() * 3
	var gold_pts: int = floori(float(run_gold_earned) / 120.0)
	var resource_pts: int = floori(float(run_resources_gathered) / 40.0)
	var fossil_pts: int = run_fossils_dug * 5
	var biome_pts: int = run_biomes_explored.size() * 6
	var total: int = stage_pts + building_pts + gold_pts + resource_pts + fossil_pts + biome_pts
	return {
		"stage_points": stage_pts,
		"building_points": building_pts,
		"gold_points": gold_pts,
		"resource_points": resource_pts,
		"fossil_points": fossil_pts,
		"biome_points": biome_pts,
		"total": total,
	}


func get_pending_prestige_points() -> int:
	return _i(get_prestige_breakdown()["total"])


func can_afford(gold_cost: int, res_cost: Dictionary) -> bool:
	if gold < gold_cost:
		return false
	for k: Variant in res_cost.keys():
		var res_id: StringName = _sn(k)
		if get_resource(res_id) < _i(res_cost[k]):
			return false
	return true


func spend(gold_cost: int, res_cost: Dictionary) -> bool:
	if not can_afford(gold_cost, res_cost):
		return false
	gold -= gold_cost
	for k: Variant in res_cost.keys():
		var res_id: StringName = _sn(k)
		resources[res_id] = get_resource(res_id) - _i(res_cost[k])
	state_changed.emit()
	return true


# === Gathering & Clicking ===

func manual_gather(res_id: StringName, world_pos: Vector2, is_fossil_ruin: bool = false) -> int:
	run_clicks += 1
	if has_artifact(&"gloves_of_midas"):
		add_gold(2)
	return _perform_gather(res_id, world_pos, is_fossil_ruin, true)


func worker_gather(res_id: StringName, world_pos: Vector2, is_golem: bool, is_fossil_ruin: bool = false) -> int:
	var amount: int = 2 if is_golem else 1
	if has_blessing(&"bountiful_harvest"):
		amount += 1
	if has_temperament(&"bountiful"):
		amount = ceili(float(amount) * 1.30)
	amount = ceili(float(amount) * _weather_gather_mult(res_id))
	if _rng.randf() < get_double_drop_chance():
		amount *= 2
	if is_fossil_ruin:
		add_resource(&"fossils", 1)
		floating_text.emit(world_pos, "+1 Fossil!", Color("#e6dcc5"))
		return 1
	add_resource(res_id, amount)
	var rdef_w: Dictionary = ClickyCatalog.RESOURCES.get(res_id, {})
	var col: Color = rdef_w.get("color", Color.WHITE)
	floating_text.emit(world_pos, "+%d %s" % [amount, ClickyCatalog.RESOURCES[res_id]["name"]], col)
	return amount


func _perform_gather(res_id: StringName, world_pos: Vector2, is_fossil_ruin: bool, from_click: bool) -> int:
	if is_fossil_ruin:
		add_resource(&"fossils", 1)
		floating_text.emit(world_pos, "+1 Fossil!", Color("#e6dcc5"))
		return 1
	var amount: int = get_click_power() if from_click else 1
	if has_blessing(&"bountiful_harvest"):
		amount = ceili(float(amount) * 1.30)
	if has_temperament(&"bountiful"):
		amount = ceili(float(amount) * 1.30)
	amount = ceili(float(amount) * _weather_gather_mult(res_id))
	var doubled: bool = _rng.randf() < get_double_drop_chance()
	if doubled:
		amount *= 2
	add_resource(res_id, amount)
	var res_def: Dictionary = ClickyCatalog.RESOURCES.get(res_id, {})
	var col: Color = res_def.get("color", Color.WHITE)
	var label: String = "+%d %s%s" % [amount, res_def.get("name", String(res_id)), "!" if doubled else ""]
	floating_text.emit(world_pos, label, col)
	return amount


# === Workers ===

func get_worker_hire_cost() -> Dictionary:
	var n: int = hired_workers_count
	return {
		"gold": roundi(10.0 * pow(1.45, float(n))),
		"berries": 4 + n * 2,
	}


func hire_worker() -> bool:
	if workers.size() >= get_housing_capacity():
		notice.emit("Build a Hut or Cottage for more housing!")
		return false
	var cost: Dictionary = get_worker_hire_cost()
	if not spend(_i(cost["gold"]), {&"berries": _i(cost["berries"])}):
		return false
	hired_workers_count += 1
	lifetime_workers_hired += 1
	if stage < 4:
		hired_before_town2 += 1
	_spawn_worker_record(false)
	state_changed.emit()
	return true


func _spawn_worker_record(is_golem: bool) -> Dictionary:
	var rec: Dictionary = {
		"id": _next_entity_id,
		"is_golem": is_golem,
		"target_kind": "",  # "", "node", "building"
		"target_id": -1,
	}
	_next_entity_id += 1
	workers.append(rec)
	return rec


func get_idle_worker_count() -> int:
	var n: int = 0
	for w: Dictionary in workers:
		if _s(w["target_kind"]) == "":
			n += 1
	return n


func count_workers_on(target_kind: StringName, target_id: int) -> int:
	var n: int = 0
	for w: Dictionary in workers:
		if _sn(w["target_kind"]) == target_kind and _i(w["target_id"]) == target_id:
			n += 1
	return n


func toggle_assign_worker(target_kind: StringName, target_id: int) -> String:
	# Unassign if already staffed? No: Clicky Islands assigns idle worker, or unassigns if none idle.
	var idle_idx: int = -1
	var assigned_idx: int = -1
	for i: int in range(workers.size()):
		var w: Dictionary = workers[i]
		if _sn(w["target_kind"]) == target_kind and _i(w["target_id"]) == target_id:
			assigned_idx = i
		elif _s(w["target_kind"]) == "" and idle_idx == -1:
			idle_idx = i
	if idle_idx != -1:
		workers[idle_idx]["target_kind"] = String(target_kind)
		workers[idle_idx]["target_id"] = target_id
		state_changed.emit()
		return "assigned"
	if assigned_idx != -1:
		workers[assigned_idx]["target_kind"] = ""
		workers[assigned_idx]["target_id"] = -1
		state_changed.emit()
		return "unassigned"
	notice.emit("No idle workers — hire more!")
	return "none"


func _has_golem_assigned(target_kind: StringName, target_id: int) -> bool:
	for w: Dictionary in workers:
		if _sn(w["target_kind"]) == target_kind and _i(w["target_id"]) == target_id and (w["is_golem"] == true):
			return true
	return false


# === Worker Professions (gather / craft XP tracks) ===

const SKILL_XP_PER_LEVEL: int = 25
const SKILL_MAX_LEVEL: int = 10
const SKILL_SPEED_PER_LEVEL: float = 0.06


func get_worker_track_level(w: Dictionary, track: StringName) -> int:
	var xp_key: String = String(track) + "_xp"
	var xp_val: int = _i(w.get(xp_key, 0))
	return clampi(1 + floori(float(xp_val) / float(SKILL_XP_PER_LEVEL)), 1, SKILL_MAX_LEVEL)


func get_worker_skill_mult(w: Dictionary, track: StringName) -> float:
	var lvl: int = get_worker_track_level(w, track)
	return 1.0 + SKILL_SPEED_PER_LEVEL * float(lvl - 1)


func get_track_mult_sum(target_kind: StringName, target_id: int, track: StringName) -> float:
	var total: float = 0.0
	for w: Dictionary in workers:
		if _sn(w["target_kind"]) == target_kind and _i(w["target_id"]) == target_id:
			total += get_worker_skill_mult(w, track)
	return total


func get_best_track_level_on(target_kind: StringName, target_id: int, track: StringName) -> int:
	var best: int = 1
	for w: Dictionary in workers:
		if _sn(w["target_kind"]) == target_kind and _i(w["target_id"]) == target_id:
			best = maxi(best, get_worker_track_level(w, track))
	return best


func get_best_worker_level(track: StringName) -> int:
	var best: int = 1
	for w: Dictionary in workers:
		best = maxi(best, get_worker_track_level(w, track))
	return best


func credit_worker_xp(target_kind: StringName, target_id: int, track: StringName, amount: int) -> void:
	if amount <= 0:
		return
	if has_perk(&"foreman"):
		amount += 1
	var xp_key: String = String(track) + "_xp"
	for wi: int in range(workers.size()):
		var w: Dictionary = workers[wi]
		if _sn(w["target_kind"]) != target_kind or _i(w["target_id"]) != target_id:
			continue
		var before: int = get_worker_track_level(w, track)
		var new_xp: int = _i(w.get(xp_key, 0)) + amount
		w[xp_key] = new_xp
		workers[wi] = w
		var after: int = get_worker_track_level(w, track)
		if after > before:
			best_worker_level = maxi(best_worker_level, after)
			var who: String = "Golem" if (w["is_golem"] == true) else "Villager"
			notice.emit("%s #%d reached %s Lv.%d! (+%d%% %s speed)" % [
				who, _i(w["id"]), String(track).capitalize(), after,
				roundi(SKILL_SPEED_PER_LEVEL * float(after - 1) * 100.0), String(track),
			])


# === Buildings & Production ===

func get_building_cost(kind: StringName) -> Dictionary:
	var def: Dictionary = ClickyCatalog.BUILDINGS.get(kind, {})
	if def.is_empty():
		return {"gold": 999999, "cost": {}}
	var g: int = maxi(1, _i(def["gold"]))
	var out_cost: Dictionary = {}
	var raw_cost: Dictionary = def["cost"]
	for k: Variant in raw_cost.keys():
		var rid: StringName = _sn(k)
		out_cost[rid] = maxi(1, _i(raw_cost[k]))
	return {"gold": g, "cost": out_cost}


func can_build(kind: StringName) -> bool:
	var def: Dictionary = ClickyCatalog.BUILDINGS.get(kind, {})
	if def.is_empty():
		return false
	if stage < _i(def["stage"]):
		return false
	var info: Dictionary = get_building_cost(kind)
	var dcost: Dictionary = info["cost"]
	return can_afford(_i(info["gold"]), dcost)


func place_building(kind: StringName, world_pos: Vector2) -> Dictionary:
	if not can_build(kind):
		return {}
	var def: Dictionary = ClickyCatalog.BUILDINGS[kind]
	var info: Dictionary = get_building_cost(kind)
	var scost: Dictionary = info["cost"]
	if not spend(_i(info["gold"]), scost):
		return {}
	var rec: Dictionary = {
		"id": _next_entity_id,
		"kind": kind,
		"pos_x": world_pos.x,
		"pos_y": world_pos.y,
		"progress": 0.0,
		"level": 1,
	}
	_next_entity_id += 1
	buildings.append(rec)
	lifetime_buildings_placed += 1
	var is_decor: bool = ClickyCatalog.is_decor(kind)
	if is_decor:
		lifetime_decor_placed += 1
	if auto_assign_workers and _f(def.get("cycle", 0.0)) > 0.0:
		for w: Dictionary in workers:
			if _s(w["target_kind"]) == "":
				w["target_kind"] = "building"
				w["target_id"] = _i(rec["id"])
				break
	discover_building(kind)
	track_contract(&"build_any", 1)
	add_xp(18)
	if not is_decor:
		add_lore(3)
	var syn: Dictionary = get_building_adjacency_bonus(kind, world_pos)
	var syn_bonus: float = _f(syn.get("bonus", 0.0))
	if syn_bonus > 0.0:
		synergy_triggered.emit(world_pos, roundi(syn_bonus * 100.0), _s(syn.get("label", "SYNERGY")))
	var rep_gain: int = _i(def["rep"])
	if rep_gain > 0:
		reputation += rep_gain
	state_changed.emit()
	return rec


func get_building_level(bld: Dictionary) -> int:
	return clampi(_i(bld.get("level", 1)), 1, ClickyCatalog.MAX_BUILDING_LEVEL)


func get_building_record(building_id: int) -> Dictionary:
	for bld: Dictionary in buildings:
		if _i(bld["id"]) == building_id:
			return bld
	return {}


func get_building_upgrade_cost_for(building_id: int) -> Dictionary:
	var bld: Dictionary = get_building_record(building_id)
	if bld.is_empty():
		return {"gold": 999999, "cost": {}}
	return ClickyCatalog.get_building_upgrade_cost(_sn(bld["kind"]), get_building_level(bld))


func can_upgrade_building(building_id: int) -> bool:
	var bld: Dictionary = get_building_record(building_id)
	if bld.is_empty() or get_building_level(bld) >= ClickyCatalog.MAX_BUILDING_LEVEL:
		return false
	var info: Dictionary = get_building_upgrade_cost_for(building_id)
	var dcost: Dictionary = info["cost"]
	return can_afford(_i(info["gold"]), dcost)


func upgrade_building(building_id: int) -> bool:
	var bld: Dictionary = get_building_record(building_id)
	if bld.is_empty():
		return false
	var new_level: int = get_building_level(bld) + 1
	if new_level > ClickyCatalog.MAX_BUILDING_LEVEL:
		return false
	var info: Dictionary = get_building_upgrade_cost_for(building_id)
	var dcost: Dictionary = info["cost"]
	if not spend(_i(info["gold"]), dcost):
		return false
	bld["level"] = new_level
	lifetime_buildings_upgraded += 1
	add_xp(14 * new_level)
	var bname: String = _s(ClickyCatalog.BUILDINGS[_sn(bld["kind"])]["name"])
	notice.emit("%s upgraded to Lv.%d! (+%d%% speed)" % [bname, new_level, roundi((ClickyCatalog.get_building_level_speed_mult(new_level) - 1.0) * 100.0)])
	state_changed.emit()
	return true


func get_building_sell_refund(building_id: int) -> int:
	var bld: Dictionary = get_building_record(building_id)
	if bld.is_empty():
		return 0
	var def: Dictionary = ClickyCatalog.BUILDINGS.get(_sn(bld["kind"]), {})
	return maxi(1, roundi(float(_i(def.get("gold", 0))) * 0.5 * float(get_building_level(bld))))


## Demolish a building (Lego Fortnite rebuild freedom): 50% gold refund per level,
## assigned workers are freed. Reputation already earned is kept.
func sell_building(building_id: int) -> bool:
	for i: int in buildings.size():
		if _i(buildings[i]["id"]) == building_id:
			var refund: int = get_building_sell_refund(building_id)
			var bname: String = _s(ClickyCatalog.BUILDINGS[_sn(buildings[i]["kind"])]["name"])
			buildings.remove_at(i)
			for w: Dictionary in workers:
				if _sn(w["target_kind"]) == &"building" and _i(w["target_id"]) == building_id:
					w["target_kind"] = ""
					w["target_id"] = -1
			add_gold(refund)
			notice.emit("%s demolished (+%dg). Rebuild anywhere!" % [bname, refund])
			state_changed.emit()
			return true
	return false


func worker_target_has_golem(target_kind: StringName, target_id: int) -> bool:
	return _has_golem_assigned(target_kind, target_id)


func _try_run_recipe(def: Dictionary, bld: Dictionary) -> bool:
	var inputs: Dictionary = def["in"]
	for k: Variant in inputs.keys():
		if get_resource(_sn(k)) < _i(inputs[k]):
			return false
	for k: Variant in inputs.keys():
		var rid: StringName = _sn(k)
		resources[rid] = get_resource(rid) - _i(inputs[k])
	var outputs: Dictionary = def["out"]
	var pos := Vector2(_f(bld["pos_x"]), _f(bld["pos_y"]) - 14.0)
	var kind: StringName = _sn(bld["kind"])
	var syn: Dictionary = get_building_adjacency_bonus(kind, Vector2(_f(bld["pos_x"]), _f(bld["pos_y"])))
	var syn_mult: float = 1.0 + _f(syn.get("bonus", 0.0))
	if kind == &"farm" and get_current_season() == &"spring":
		syn_mult *= 1.25
	elif kind == &"farm" and get_current_season() == &"winter":
		syn_mult *= 0.75
	if kind == &"apiary" and get_current_season() == &"spring":
		syn_mult *= 1.35
	elif kind == &"apiary" and get_current_season() == &"winter":
		syn_mult *= 0.60
	if kind == &"apiary" and has_perk(&"bee_whisperer"):
		syn_mult *= 1.60
	if kind == &"apiary" and has_artifact(&"queens_veil"):
		syn_mult *= 1.50
	if kind == &"apiary" and has_temperament(&"beekeepers"):
		syn_mult *= 1.40
	if kind in [&"farm", &"apiary", &"meadery"] and has_blessing(&"harvest_moon"):
		syn_mult *= 1.40
	if kind in [&"farm", &"apiary"]:
		if weather == &"rain":
			syn_mult *= 1.30
		elif weather == &"storm":
			syn_mult *= 0.60
		elif weather == &"snow":
			syn_mult *= 0.85 if kind == &"farm" else 0.80
		elif weather == &"fog" and kind == &"apiary":
			syn_mult *= 1.30
	if has_lore(&"auto_4"):
		syn_mult *= 1.45
	if has_temperament(&"fertile") and kind in [&"farm", &"bakery", &"brewery", &"apiary", &"meadery"]:
		syn_mult *= 1.40
	if has_temperament(&"stony_reach") and kind in [&"masonry", &"smeltery", &"jeweler"]:
		syn_mult *= 1.40
	for k: Variant in outputs.keys():
		var rid: StringName = _sn(k)
		var base_amt: float = float(_i(outputs[k])) * syn_mult
		var amt: int = maxi(1, roundi(base_amt))
		if _rng.randf() < get_double_drop_chance():
			amt *= 2
		resources[rid] = get_resource(rid) + amt
		run_resources_gathered += amt
		if rid == &"honey":
			lifetime_honey += amt
		elif rid == &"mead":
			lifetime_mead += amt
		elif rid == &"smoked_fish":
			lifetime_smoked_fish += amt
		discover_resource(rid)
		var rdef_o: Dictionary = ClickyCatalog.RESOURCES.get(rid, {})
		var col: Color = rdef_o.get("color", Color.WHITE)
		floating_text.emit(pos, "+%d %s" % [amt, ClickyCatalog.RESOURCES[rid]["name"]], col)
	return true


func _run_market_sale(level: int = 1) -> bool:
	var rid: StringName = market_sell_resource
	if get_resource(rid) <= 0:
		return false
	var unit_price: int = get_resource_sell_price(rid)
	if unit_price <= 0:
		return false
	var qty: int = mini(get_resource(rid), 2 + clampi(level, 1, ClickyCatalog.MAX_BUILDING_LEVEL))
	resources[rid] = get_resource(rid) - qty
	var earned: int = qty * unit_price
	add_gold(earned)
	return true


# === Trader Caravan (rotating offers) ===

func get_trader_offers() -> Array[Dictionary]:
	if trader_offers.is_empty():
		_generate_trader_offers(false)
	return trader_offers


func _trader_pool() -> Array[StringName]:
	var pool: Array[StringName] = []
	for rid: StringName in ClickyCatalog.RESOURCE_ORDER:
		if rid == &"fossils":
			continue
		var rdef: Dictionary = ClickyCatalog.RESOURCES.get(rid, {})
		var sell_val: int = rdef.get("sell", 0)
		var unlock_stage: int = rdef.get("stage", 1)
		if sell_val > 0 and unlock_stage <= stage:
			pool.append(rid)
	return pool


func _pick_trader_resource(pool: Array[StringName], exclude: StringName) -> StringName:
	if pool.is_empty():
		return &"wood"
	for _try: int in range(8):
		var pick: StringName = pool[_rng.randi_range(0, pool.size() - 1)]
		if pick != exclude:
			return pick
	return pool[0]


func _generate_trader_offers(announce: bool) -> void:
	trader_offers.clear()
	trader_timer = TRADER_REFRESH_SECONDS
	var pool: Array[StringName] = _trader_pool()
	var guild_bonus: float = 1.10 if has_temperament(&"guild_port") else 1.0
	if has_perk(&"master_trader"):
		guild_bonus *= 1.25
	if has_blessing(&"golden_caravan"):
		guild_bonus *= 1.25
	guild_bonus *= 1.0 + 0.12 * float(_i(gold_upgrades.get(&"caravan_favor", 0)))
	for i: int in range(TRADER_OFFER_COUNT):
		var roll: float = _rng.randf()
		var kind: StringName = &"swap"
		if roll >= 0.75:
			kind = &"sell"
		elif roll >= 0.50:
			kind = &"buy"
		if kind == &"swap":
			var give_id: StringName = _pick_trader_resource(pool, &"")
			var get_id: StringName = _pick_trader_resource(pool, give_id)
			var give_amt: int = _rng.randi_range(6, 18)
			var give_def: Dictionary = ClickyCatalog.RESOURCES[give_id]
			var get_def: Dictionary = ClickyCatalog.RESOURCES[get_id]
			var give_sell: int = give_def["sell"]
			var get_sell: int = get_def["sell"]
			var factor: float = (0.85 + _rng.randf() * 0.40) * guild_bonus
			var get_amt: int = clampi(roundi(float(give_amt) * float(give_sell) / float(maxi(1, get_sell)) * factor), 1, 80)
			trader_offers.append({
				"kind": "swap", "give_id": String(give_id), "give_amt": give_amt,
				"get_id": String(get_id), "get_amt": get_amt, "gold": 0, "sold": false,
			})
		elif kind == &"buy":
			var buy_id: StringName = _pick_trader_resource(pool, &"")
			var buy_amt: int = _rng.randi_range(4, 12)
			var buy_def: Dictionary = ClickyCatalog.RESOURCES[buy_id]
			var buy_sell: int = buy_def["sell"]
			var buy_factor: float = (1.15 + _rng.randf() * 0.45) / guild_bonus
			var buy_gold: int = maxi(1, roundi(float(buy_amt) * float(buy_sell) * buy_factor))
			trader_offers.append({
				"kind": "buy", "give_id": "", "give_amt": 0,
				"get_id": String(buy_id), "get_amt": buy_amt, "gold": buy_gold, "sold": false,
			})
		else:
			var sell_id: StringName = _pick_trader_resource(pool, &"")
			var sell_amt: int = _rng.randi_range(4, 12)
			var sell_def: Dictionary = ClickyCatalog.RESOURCES[sell_id]
			var sell_sell: int = sell_def["sell"]
			var sell_factor: float = (1.10 + _rng.randf() * 0.25) * guild_bonus
			var sell_gold: int = maxi(1, roundi(float(sell_amt) * float(sell_sell) * sell_factor))
			trader_offers.append({
				"kind": "sell", "give_id": String(sell_id), "give_amt": sell_amt,
				"get_id": "", "get_amt": 0, "gold": sell_gold, "sold": false,
			})
	trader_offers_refreshed.emit()
	if announce:
		notice.emit("A trader caravan docks! Its offers are listed at the ship.")


func describe_trade_offer(offer: Dictionary) -> String:
	var kind: String = _s(offer.get("kind", "swap"))
	var give_id: StringName = _sn(offer.get("give_id", ""))
	var get_id: StringName = _sn(offer.get("get_id", ""))
	var give_def: Dictionary = ClickyCatalog.RESOURCES.get(give_id, {})
	var get_def: Dictionary = ClickyCatalog.RESOURCES.get(get_id, {})
	var give_label: String = _s(give_def.get("name", String(give_id)))
	var recv_label: String = _s(get_def.get("name", String(get_id)))
	if kind == "buy":
		return "Buy %d %s for %dg" % [_i(offer.get("get_amt", 0)), recv_label, _i(offer.get("gold", 0))]
	if kind == "sell":
		return "Sell %d %s for %dg" % [_i(offer.get("give_amt", 0)), give_label, _i(offer.get("gold", 0))]
	return "Give %d %s → %d %s" % [_i(offer.get("give_amt", 0)), give_label, _i(offer.get("get_amt", 0)), recv_label]


func can_execute_trade(index: int) -> bool:
	if index < 0 or index >= trader_offers.size():
		return false
	var offer: Dictionary = trader_offers[index]
	var sold_flag: bool = offer.get("sold", false)
	if sold_flag:
		return false
	var kind: String = _s(offer.get("kind", ""))
	if kind == "buy":
		return gold >= _i(offer.get("gold", 0))
	var give_id: StringName = _sn(offer.get("give_id", ""))
	return get_resource(give_id) >= _i(offer.get("give_amt", 0))


func execute_trade(index: int) -> bool:
	if not can_execute_trade(index):
		return false
	var offer: Dictionary = trader_offers[index]
	var kind: String = _s(offer.get("kind", ""))
	var give_id: StringName = _sn(offer.get("give_id", ""))
	var get_id: StringName = _sn(offer.get("get_id", ""))
	var give_amt: int = _i(offer.get("give_amt", 0))
	var get_amt: int = _i(offer.get("get_amt", 0))
	var gold_amt: int = _i(offer.get("gold", 0))
	if kind == "buy":
		if not spend(gold_amt, {}):
			return false
		add_resource(get_id, get_amt)
	elif kind == "sell":
		if not spend(0, {give_id: give_amt}):
			return false
		add_gold(gold_amt)
	else:
		if not spend(0, {give_id: give_amt}):
			return false
		add_resource(get_id, get_amt)
	var sold_dict: Dictionary = trader_offers[index]
	sold_dict["sold"] = true
	trader_offers[index] = sold_dict
	lifetime_trades += 1
	track_contract(&"trade_any", 1)
	add_xp(12)
	var desc: String = describe_trade_offer(offer)
	trader_trade.emit(desc)
	notice.emit("Trade done: %s!" % desc)
	state_changed.emit()
	return true


func reroll_trader() -> bool:
	if gold < TRADER_REROLL_GOLD:
		notice.emit("Need %dg to attract new traders." % TRADER_REROLL_GOLD)
		return false
	if not spend(TRADER_REROLL_GOLD, {}):
		return false
	_generate_trader_offers(true)
	state_changed.emit()
	return true


# === Shipping Boat ===

func get_ship_cargo_total() -> int:
	var total: int = 0
	for k: Variant in ship_cargo.keys():
		total += _i(ship_cargo[k])
	return total


func get_ship_value() -> int:
	var val: float = 0.0
	for k: Variant in ship_cargo.keys():
		val += float(_i(ship_cargo[k]) * get_resource_sell_price(_sn(k)))
	if has_artifact(&"iron_compass"):
		val *= 1.25
	return roundi(val)


func load_ship_resource(res_id: StringName, amount: int) -> int:
	if ship_in_transit:
		return 0
	var space: int = get_ship_capacity() - get_ship_cargo_total()
	var available: int = get_resource(res_id)
	var take: int = mini(space, mini(available, amount))
	if take <= 0:
		return 0
	resources[res_id] = available - take
	ship_cargo[res_id] = _i(ship_cargo.get(res_id, 0)) + take
	state_changed.emit()
	return take


func auto_fill_ship() -> int:
	if ship_in_transit:
		return 0
	var loaded_total: int = 0
	# Prefer high-value export goods first!
	var order: Array[StringName] = [
		&"mead", &"smoked_fish", &"tools", &"pearls", &"cider", &"berry_pie", &"iron_ingots", &"amber", &"wax", &"honey",
		&"bread", &"bricks", &"flour", &"planks", &"iron_ore", &"fish", &"wheat", &"berries", &"stone", &"wood",
	]
	for rid: StringName in order:
		if get_ship_cargo_total() >= get_ship_capacity():
			break
		loaded_total += load_ship_resource(rid, 9999)
	return loaded_total


func clear_ship_cargo() -> void:
	if ship_in_transit:
		return
	for k: Variant in ship_cargo.keys():
		var rid: StringName = _sn(k)
		resources[rid] = get_resource(rid) + _i(ship_cargo[k])
	ship_cargo.clear()
	state_changed.emit()


func launch_ship() -> bool:
	if ship_in_transit:
		return false
	if get_ship_cargo_total() <= 0:
		auto_fill_ship()
	var value: int = get_ship_value()
	if value <= 0:
		notice.emit("Load goods onto the ship first!")
		return false
	ship_pending_gold = value
	lifetime_ship_voyages += 1
	ship_cargo.clear()
	ship_in_transit = true
	ship_cooldown_left = get_ship_cooldown()
	ship_departed.emit()
	state_changed.emit()
	return true


# === Gold Upgrades & Stage Progression ===

func buy_gold_upgrade(upgrade_id: StringName) -> bool:
	var def: Dictionary = ClickyCatalog.get_gold_upgrade(upgrade_id)
	if def.is_empty():
		return false
	var lvl: int = _i(gold_upgrades.get(upgrade_id, 0))
	if lvl >= _i(def["max"]):
		return false
	var cost: int = ClickyCatalog.upgrade_cost(upgrade_id, lvl)
	if not spend(cost, {}):
		return false
	gold_upgrades[upgrade_id] = lvl + 1
	state_changed.emit()
	return true


func can_upgrade_stage() -> bool:
	if stage >= ClickyCatalog.STAGES.size():
		return false
	var next_def: Dictionary = ClickyCatalog.get_stage(stage + 1)
	var ncost: Dictionary = next_def["cost"]
	return can_afford(_i(next_def["gold"]), ncost)


func upgrade_stage() -> bool:
	if not can_upgrade_stage():
		return false
	var next_def: Dictionary = ClickyCatalog.get_stage(stage + 1)
	var nscost: Dictionary = next_def["cost"]
	if not spend(_i(next_def["gold"]), nscost):
		return false
	stage += 1
	reputation += _i(next_def["rep"])
	if stage > best_stage:
		best_stage = stage
	stage_upgraded.emit(stage)
	notice.emit("Stage %d: %s! (+%d Rep)" % [stage, next_def["name"], _i(next_def["rep"])])
	if stage == 10 and not victory_shown:
		victory_shown = true
		islands_settled += 1
	_check_challenges()
	state_changed.emit()
	return true


# === Witch's Cauldron Blessings ===

func get_cauldron_cost() -> Dictionary:
	var mult: float = pow(1.6, float(_cauldron_brews))
	return {
		&"wood": roundi(float(CAULDRON_WOOD_COST) * mult),
		&"berries": roundi(float(CAULDRON_BERRY_COST) * mult),
	}


func brew_blessing() -> bool:
	var cost: Dictionary = get_cauldron_cost()
	if not spend(0, cost):
		notice.emit("Need more Wood & Berries to brew!")
		return false
	_cauldron_brews += 1
	lifetime_brews += 1
	_trigger_blessing_draft()
	return true


func _trigger_blessing_draft() -> void:
	var pool: Array[StringName] = []
	for b: Dictionary in ClickyCatalog.BLESSINGS:
		pool.append(b["id"])
	var choices: Array[StringName] = []
	while choices.size() < 3 and not pool.is_empty():
		var idx: int = _rng.randi_range(0, pool.size() - 1)
		choices.append(pool[idx])
		pool.remove_at(idx)
	blessing_offer_ready.emit(choices)


func choose_blessing(blessing_id: StringName) -> void:
	active_blessings.append(blessing_id)
	match blessing_id:
		&"extra_settlers":
			extra_housing_bonus += 4
			for _widx: int in 3:
				_spawn_worker_record(false)
		&"summon_golem":
			extra_housing_bonus += 1
			extra_golems += 1
			_spawn_worker_record(true)
	notice.emit("Blessing gained: %s!" % _s(ClickyCatalog.get_blessing(blessing_id).get("name", "")))
	state_changed.emit()


# === Fossils & Artifacts (Researcher's Table) ===

func crack_fossil() -> StringName:
	if unopened_fossils <= 0:
		return &""
	unopened_fossils -= 1
	var unowned: Array[StringName] = []
	for a: Dictionary in ClickyCatalog.ARTIFACTS:
		var aid: StringName = a["id"]
		if not (aid in owned_artifacts):
			unowned.append(aid)
	var found: StringName
	if unowned.is_empty():
		reputation += DUPLICATE_RELIC_REPUTATION
		notice.emit("Duplicate relic converted to +%d Reputation!" % DUPLICATE_RELIC_REPUTATION)
		state_changed.emit()
		return &"duplicate_rep"
	found = unowned[_rng.randi_range(0, unowned.size() - 1)]
	owned_artifacts.append(found)
	notice.emit("Discovered Artifact: %s!" % ClickyCatalog.get_artifact(found)["name"])
	state_changed.emit()
	return found


func crack_all_fossils() -> Array[StringName]:
	var out: Array[StringName] = []
	while unopened_fossils > 0:
		var aid: StringName = crack_fossil()
		if aid != &"":
			out.append(aid)
	return out


func toggle_equip_artifact(artifact_id: StringName) -> bool:
	if not (artifact_id in owned_artifacts):
		return false
	if artifact_id in equipped_artifacts:
		equipped_artifacts.erase(artifact_id)
		state_changed.emit()
		return true
	if equipped_artifacts.size() >= get_artifact_slot_limit():
		notice.emit("Artifact slots full! Unlock more aboard the ship.")
		return false
	equipped_artifacts.append(artifact_id)
	state_changed.emit()
	return true


# === Meta Tree Perks (Buy & Right-Click Refund!) ===

func can_buy_perk(perk_id: StringName) -> bool:
	if has_perk(perk_id):
		return false
	var def: Dictionary = ClickyCatalog.get_meta_perk(perk_id)
	if def.is_empty():
		return false
	if reputation < _i(def["cost"]):
		return false
	for req: Variant in def["req"]:
		if not has_perk(_sn(req)):
			return false
	return true


func buy_perk(perk_id: StringName) -> bool:
	if not can_buy_perk(perk_id):
		return false
	var def: Dictionary = ClickyCatalog.get_meta_perk(perk_id)
	reputation -= _i(def["cost"])
	unlocked_perks.append(perk_id)
	state_changed.emit()
	return true


func refund_perk(perk_id: StringName) -> bool:
	if not has_perk(perk_id):
		return false
	# Cannot refund if another unlocked perk depends on it
	for p: Dictionary in ClickyCatalog.META_PERKS:
		var pid_c: StringName = p["id"]
		if has_perk(pid_c):
			for req: Variant in p["req"]:
				if _sn(req) == perk_id:
					notice.emit("Refund outer branch perks first!")
					return false
	unlocked_perks.erase(perk_id)
	reputation += _i(ClickyCatalog.get_meta_perk(perk_id)["cost"])
	state_changed.emit()
	return true


## Refunds every unlocked perk and returns the Reputation given back.
func reset_perks() -> int:
	var refunded: int = 0
	for perk_id: StringName in unlocked_perks:
		refunded += _i(ClickyCatalog.get_meta_perk(perk_id).get("cost", 0))
	if unlocked_perks.is_empty():
		return 0
	unlocked_perks.clear()
	reputation += refunded
	state_changed.emit()
	return refunded


# === Challenges ===

func toggle_challenge(challenge_id: StringName) -> bool:
	if challenge_id in active_challenges:
		active_challenges.erase(challenge_id)
		state_changed.emit()
		return true
	if active_challenges.size() >= get_challenge_slot_limit():
		return false
	active_challenges.append(challenge_id)
	state_changed.emit()
	return true


func _check_challenges() -> void:
	for cid: StringName in active_challenges.duplicate():
		if cid in completed_challenges:
			continue
		var done: bool = false
		match cid:
			&"taskmaster":
				done = workers.size() >= 6
			&"five_star_resort":
				done = get_comfort() >= 10.0
			&"petrified":
				done = run_fossils_dug >= 3
			&"idle_god":
				done = stage >= 3 and run_clicks == 0
			&"one_man_army":
				done = stage >= 4 and hired_before_town2 <= 1
			&"kingdom_rush":
				done = stage >= 10
			&"elder_bane":
				done = elder_kills >= 1
		if done:
			completed_challenges.append(cid)
			if not (cid in run_challenges_completed):
				run_challenges_completed.append(cid)
			var rep_gain: int = _i(ClickyCatalog.get_challenge(cid)["rep"])
			reputation += rep_gain
			challenge_completed.emit(cid, rep_gain)
			notice.emit("Challenge Complete: %s (+%d Rep)!" % [ClickyCatalog.get_challenge(cid)["name"], rep_gain])
			state_changed.emit()


# === Prestige / Set Sail to New Procedural Island ===

func set_sail_to_new_island(new_seed: int = -1) -> void:
	# Award Prestige Points based on how well you did on this island and log the voyage!
	var breakdown: Dictionary = get_prestige_breakdown()
	var prestige_earned: int = _i(breakdown["total"])
	if prestige_earned > 0:
		reputation += prestige_earned
	if stage > best_stage:
		best_stage = stage
	var stage_name: String = ClickyCatalog.get_stage(stage)["name"]
	islands_settled += 1
	var entry: Dictionary = {
		"run_number": islands_settled,
		"name": ClickyCatalog.generate_island_name(run_seed),
		"seed": run_seed,
		"stage": stage,
		"stage_name": stage_name,
		"gold_earned": run_gold_earned,
		"resources_gathered": run_resources_gathered,
		"buildings_built": buildings.size(),
		"fossils_dug": run_fossils_dug,
		"biomes": _to_str_array(run_biomes_explored),
		"challenges_done": _to_str_array(run_challenges_completed),
		"prestige_earned": prestige_earned,
		"time_seconds": roundi(run_time_seconds),
	}
	island_history.push_front(entry)
	if prestige_earned > 0:
		notice.emit("Prestiged from %s! (+%d Reputation)" % [entry["name"], prestige_earned])

	if new_seed < 0:
		new_seed = _rng.randi_range(1000, 999999)
	run_seed = new_seed
	reset_run_values_only(new_seed)
	save_to_disk()
	island_regenerated.emit(run_seed, get_island_size_tier())
	state_changed.emit()
	if has_artifact(&"ace_card"):
		call_deferred("_trigger_blessing_draft")


func reset_run_values_only(seed_value: int) -> void:
	run_seed = seed_value
	run_size_tier = get_island_size_tier()
	stage = 2 if has_perk(&"starting_stage") else 1
	gold = 0
	resources.clear()
	for rid: StringName in ClickyCatalog.RESOURCE_ORDER:
		resources[rid] = 0
	gold_upgrades.clear()
	for u: Dictionary in ClickyCatalog.GOLD_UPGRADES:
		gold_upgrades[u["id"]] = 0
	active_blessings.clear()
	buildings.clear()
	workers.clear()
	ship_cargo.clear()
	ship_in_transit = false
	ship_cooldown_left = 0.0
	ship_pending_gold = 0
	towers.clear()
	current_wave = 0
	combo_count = 0
	combo_timer = 0.0
	crit_hits_run = 0
	season_index = 0
	season_timer = 0.0
	year = 1
	winter_warm = true
	lore = 0
	unlocked_lore.clear()
	feast_timer = 0.0
	rally_timer = 0.0
	rally_cooldown = 0.0
	gear_tier = 0
	active_shrine = &""
	shrine_timer = 0.0
	active_expeditions.clear()
	_winter_tick_timer = 0.0
	_lore_tick_timer = 0.0
	_drone_timer = 0.0
	run_clicks = 0
	run_fossils_dug = 0
	run_gold_earned = 0
	run_resources_gathered = 0
	run_biomes_explored.clear()
	run_time_seconds = 0.0
	run_challenges_completed.clear()
	hired_workers_count = 0
	hired_before_town2 = 0
	extra_housing_bonus = 0
	extra_comfort_bonus = 0.0
	extra_golems = 0
	victory_shown = false
	_cauldron_brews = 0
	_coin_jar_timer = 0.0
	_treasure_map_timer = 0.0
	market_sell_resource = &"planks"
	trader_offers.clear()
	trader_timer = 0.0
	_generate_trader_offers(false)
	weather = &"clear"
	weather_timer = WEATHER_ROLL_SECONDS

	# Apply Meta Tree starting perks & artifacts
	var start_workers: int = 1 # 1 starter villager always ready!
	if has_perk(&"initial_units_1"):
		start_workers += 1
	if has_perk(&"initial_units_2"):
		start_workers += 2
	for _widx: int in start_workers:
		_spawn_worker_record(false)
	if has_artifact(&"golem_heart"):
		extra_housing_bonus += 1
		_spawn_worker_record(true)
	if has_perk(&"starting_blessing"):
		var b_id: StringName = ClickyCatalog.BLESSINGS[_rng.randi_range(0, ClickyCatalog.BLESSINGS.size() - 1)]["id"]
		choose_blessing(b_id)


# === 50-Hour Expansion Systems ===

## Combo Fever: chaining actions quickly ramps yield multiplier up to 5.0x!
func get_combo_hold_seconds() -> float:
	return 3.8 + float(get_gem_upgrade_level(&"fever_core")) * 1.5


func get_fever_multiplier() -> float:
	var base: float = 1.0
	if combo_count >= 40:
		base = 5.0
	elif combo_count >= 25:
		base = 3.0
	elif combo_count >= 12:
		base = 2.0
	elif combo_count >= 5:
		base = 1.5
	if base > 1.0:
		base *= (1.0 + float(get_gem_upgrade_level(&"fever_core")) * 0.10)
	return base


func get_crit_chance() -> float:
	var chance: float = 0.08 + float(mastery_level - 1) * 0.01 + float(get_gem_upgrade_level(&"crit_lens")) * 0.04
	chance += _f(GrandCatalog.get_gear_tier(gear_tier).get("crit_bonus", 0.0))
	return clampf(chance, 0.05, 0.85)


func register_hit(can_crit: bool = true) -> bool:
	combo_count += 1
	combo_timer = get_combo_hold_seconds()
	if combo_count > best_combo:
		best_combo = combo_count
	track_contract_max(&"combo_hit", combo_count)
	combo_changed.emit(combo_count, get_fever_multiplier())
	var is_crit: bool = can_crit and _rng.randf() < get_crit_chance()
	if is_crit:
		crit_hits_run += 1
		track_contract(&"crit_hits", 1)
	check_achievements()
	return is_crit


## Mastery XP & Leveling (Lv.1 -> Lv.100+)
func get_mastery_yield_mult() -> float:
	return 1.0 + float(mastery_level - 1) * 0.04


func get_achievement_bonus() -> float:
	var total: float = 0.0
	for aid: StringName in unlocked_achievements:
		var def: Dictionary = EndgameCatalog.get_achievement(aid)
		if not def.is_empty():
			total += _f(def.get("bonus", 0.0))
	return total


func get_realm_multiplier() -> float:
	var r: Dictionary = EndgameCatalog.get_realm(ascension_level)
	return _f(r.get("mult", 1.0))


func get_global_yield_mult() -> float:
	return get_realm_multiplier() * get_mastery_yield_mult() * (1.0 + get_achievement_bonus())


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	var xp_mult: float = 1.0 + float(get_gem_upgrade_level(&"xp_surge")) * 0.20
	var season_def: Dictionary = GrandCatalog.get_season(get_current_season())
	xp_mult *= _f(season_def.get("xp_mult", 1.0))
	if feast_timer > 0.0:
		xp_mult *= 2.0
	if active_shrine == &"wisdom" and shrine_timer > 0.0:
		xp_mult *= 2.0
	var scaled: int = maxi(1, roundi(float(amount) * xp_mult))
	mastery_xp += scaled
	var leveled: bool = false
	while mastery_xp >= EndgameCatalog.xp_for_level(mastery_level):
		mastery_xp -= EndgameCatalog.xp_for_level(mastery_level)
		mastery_level += 1
		leveled = true
		mastery_leveled_up.emit(mastery_level)
		notice.emit("Mastery Level %d! (+4%% Global Yield, +1%% Crit)" % mastery_level)
	if leveled:
		check_achievements()
	state_changed.emit()


## Star Gems & Permanent Relic Forge
func get_gem_upgrade_level(id: StringName) -> int:
	return _i(gem_upgrades.get(id, 0))


func buy_gem_upgrade(id: StringName) -> bool:
	var def: Dictionary = EndgameCatalog.GEM_UPGRADES.get(id, {})
	if def.is_empty():
		return false
	var lvl: int = get_gem_upgrade_level(id)
	if lvl >= _i(def["max"]):
		return false
	var cost: int = EndgameCatalog.get_gem_upgrade_cost(id, lvl)
	if star_gems < cost:
		return false
	star_gems -= cost
	gem_upgrades[id] = lvl + 1
	notice.emit("Forged %s Lv.%d!" % [str(def["name"]), lvl + 1])
	state_changed.emit()
	return true


## Ascension Realms (Endgame Loop after Base Lv.10 Kingdom)
func can_ascend() -> bool:
	return stage >= 10


func ascend_realm() -> bool:
	if not can_ascend():
		return false
	var gem_reward: int = 80 + ascension_level * 35 + mini(100, highest_wave * 2)
	ascension_level += 1
	star_gems += gem_reward
	reputation = 0
	unlocked_perks.clear()
	set_sail_to_new_island(-1)
	ascended.emit(ascension_level)
	var rname: String = str(EndgameCatalog.get_realm(ascension_level)["name"])
	notice.emit("ASCENDED to Realm %d: %s! (+%d Star Gems, %.0fx Mult)" % [
		ascension_level, rname, gem_reward, get_realm_multiplier(),
	])
	check_achievements()
	state_changed.emit()
	return true


## BTD6-style Defense Towers
func can_place_tower(kind: StringName) -> bool:
	var info: Dictionary = EndgameCatalog.get_tower_cost(kind, 1)
	var req_cost: Dictionary = info["cost"]
	return can_afford(_i(info["gold"]), req_cost)


func place_tower(kind: StringName, world_pos: Vector2) -> Dictionary:
	if not can_place_tower(kind):
		return {}
	var info: Dictionary = EndgameCatalog.get_tower_cost(kind, 1)
	var req_cost: Dictionary = info["cost"]
	if not spend(_i(info["gold"]), req_cost):
		return {}
	var rec: Dictionary = {
		"id": _next_tower_id,
		"kind": kind,
		"level": 1,
		"pos_x": world_pos.x,
		"pos_y": world_pos.y,
		"target_mode": "first",
		"path": "",
	}
	_next_tower_id += 1
	lifetime_towers_placed += 1
	towers.append(rec)
	track_contract(&"place_tower", 1)
	add_xp(16)
	state_changed.emit()
	return rec


func can_upgrade_tower(tower_id: int) -> bool:
	for t: Dictionary in towers:
		if _i(t["id"]) == tower_id:
			var lvl: int = _i(t["level"])
			if lvl >= 5:
				return false
			var info: Dictionary = EndgameCatalog.get_tower_cost(_sn(t["kind"]), lvl + 1)
			var req_cost: Dictionary = info["cost"]
			return can_afford(_i(info["gold"]), req_cost)
	return false


func upgrade_tower(tower_id: int, path: StringName = &"") -> bool:
	for t: Dictionary in towers:
		if _i(t["id"]) == tower_id:
			var lvl: int = _i(t["level"])
			if lvl >= 5:
				return false
			var info: Dictionary = EndgameCatalog.get_tower_cost(_sn(t["kind"]), lvl + 1)
			var req_cost: Dictionary = info["cost"]
			if not spend(_i(info["gold"]), req_cost):
				return false
			t["level"] = lvl + 1
			lifetime_towers_placed += 1
			if lvl + 1 >= 3 and (path == &"a" or path == &"b") and _s(t.get("path", "")) == "":
				t["path"] = _s(path)
			track_contract(&"place_tower", 1)
			add_xp(14 * (lvl + 1))
			state_changed.emit()
			return true
	return false


func can_choose_tower_path(tower_id: int, path: StringName) -> bool:
	if not (path == &"a" or path == &"b"):
		return false
	for t: Dictionary in towers:
		if _i(t["id"]) == tower_id:
			if _i(t["level"]) < 3 or _sn(t.get("path", "")) == path:
				return false
			var cost: int = EndgameCatalog.get_tower_path_cost(_i(t["level"]), _s(t.get("path", "")) != "")
			return gold >= cost
	return false


## Pick (free) or respec (gold) a BTD6 specialization path. Available from Lv.3.
func choose_tower_path(tower_id: int, path: StringName) -> bool:
	if not can_choose_tower_path(tower_id, path):
		return false
	for t: Dictionary in towers:
		if _i(t["id"]) == tower_id:
			var cost: int = EndgameCatalog.get_tower_path_cost(_i(t["level"]), _s(t.get("path", "")) != "")
			if cost > 0:
				gold -= cost
			t["path"] = _s(path)
			var pdef: Dictionary = EndgameCatalog.get_tower_path(_sn(t["kind"]), path)
			notice.emit("%s specialized: %s!" % [_s(EndgameCatalog.TOWERS[_sn(t["kind"])]["name"]), _s(pdef.get("name", "Path A" if path == &"a" else "Path B"))])
			state_changed.emit()
			return true
	return false


func sell_tower(tower_id: int) -> bool:
	for i: int in towers.size():
		if _i(towers[i]["id"]) == tower_id:
			var info: Dictionary = EndgameCatalog.get_tower_cost(_sn(towers[i]["kind"]), _i(towers[i]["level"]))
			add_gold(maxi(5, roundi(float(_i(info["gold"])) * 0.65)))
			towers.remove_at(i)
			state_changed.emit()
			return true
	return false


func get_tower_overclock_mult() -> float:
	var mult: float = 1.0 + float(get_gem_upgrade_level(&"tower_overclock")) * 0.18
	if has_lore(&"war_2"):
		mult *= 1.25
	if active_shrine == &"fury" and shrine_timer > 0.0:
		mult *= 1.55
	if rally_timer > 0.0:
		mult *= 1.60
	if has_artifact(&"ember_charm"):
		mult *= 1.10
	return mult


func get_tower_range_mult() -> float:
	return 1.18 if has_lore(&"war_1") else 1.0


func get_base_hp_max() -> int:
	var hp: int = 15 if has_lore(&"war_4") else 10
	if has_blessing(&"stone_skin"):
		hp += 4
	return hp


## Island Temperaments: two seeded mutators rolled from run_seed (see GrandCatalog).
func get_temperaments() -> Array[StringName]:
	return GrandCatalog.get_temperaments_for_seed(run_seed)


func has_temperament(temp_id: StringName) -> bool:
	return temp_id in get_temperaments()


func get_wave_hp_mult() -> float:
	return 1.18 if has_temperament(&"raider_seas") else 1.0


func get_temperament_frost_mult() -> float:
	return 1.30 if has_temperament(&"frostbitten") else 1.0


func cycle_tower_target_mode(tower_id: int) -> StringName:
	for t: Dictionary in towers:
		if _i(t["id"]) == tower_id:
			var cur: StringName = _sn(t.get("target_mode", "first"))
			var nxt: StringName = GrandCatalog.next_target_mode(cur)
			t["target_mode"] = _s(nxt)
			state_changed.emit()
			return nxt
	return &"first"


func record_kill(is_boss: bool, gold_val: int, xp_val: int, gem_val: int = 0) -> void:
	total_kills += 1
	if is_boss:
		bosses_defeated += 1
	var g_mult: float = get_global_yield_mult()
	add_gold(maxi(1, roundi(float(gold_val) * g_mult)))
	add_xp(xp_val)
	if gem_val > 0:
		var bonus_gems: int = gem_val + (2 if is_boss and has_lore(&"war_4") else 0)
		star_gems += bonus_gems
	if is_boss:
		add_lore(12)
	track_contract(&"kill_raiders", 1)
	if is_boss and _rng.randf() < (0.35 + float(get_gem_upgrade_level(&"fossil_fortune")) * 0.08):
		add_resource(&"fossils", 1)
	check_achievements()


func record_wave_clear(wave_num: int) -> Dictionary:
	lifetime_waves_cleared += 1
	current_wave = wave_num
	if wave_num > highest_wave:
		highest_wave = wave_num
	var g_reward: int = roundi((25.0 + float(wave_num) * 18.0) * get_global_yield_mult())
	if has_temperament(&"raider_seas"):
		g_reward = roundi(float(g_reward) * 1.40)
	var gem_reward: int = 2 + floori(float(wave_num) / 5.0) * 2
	if has_temperament(&"raider_seas"):
		gem_reward += 2
	if has_temperament(&"frostbitten"):
		gem_reward = maxi(gem_reward, roundi(float(gem_reward) * 1.30))
	if get_current_season() == &"winter":
		gem_reward = maxi(gem_reward + 1, roundi(float(gem_reward) * 1.25))
	add_gold(g_reward)
	star_gems += gem_reward
	add_xp(30 + wave_num * 8)
	add_lore(6 + floori(float(wave_num) / 2.0))
	track_contract(&"clear_waves", 1)
	wave_cleared.emit(wave_num, g_reward, gem_reward)
	notice.emit("Wave %d Cleared! +%dg, +%d ★ Gems" % [wave_num, g_reward, gem_reward])
	check_achievements()
	state_changed.emit()
	return {"gold": g_reward, "gems": gem_reward}


func record_event_collected(gold_amt: int, gem_amt: int, xp_amt: int, bonus_fossil: bool) -> void:
	events_collected += 1
	var mult: float = (1.0 + float(get_gem_upgrade_level(&"meteor_magnet")) * 0.25) * get_global_yield_mult()
	add_gold(roundi(float(gold_amt) * mult))
	var event_gems: int = maxi(0, gem_amt)
	if has_temperament(&"frostbitten") and event_gems > 0:
		event_gems = maxi(event_gems, roundi(float(event_gems) * 1.30))
	star_gems += event_gems
	add_xp(xp_amt)
	if bonus_fossil:
		add_resource(&"fossils", 1)
	track_contract(&"catch_event", 1)
	check_achievements()
	state_changed.emit()


## Rotating 3-Contract Bounty Board
func _ensure_contracts() -> void:
	while active_contracts.size() < 3:
		active_contracts.append(_roll_contract())


func _roll_contract() -> Dictionary:
	var pool: Array[Dictionary] = EndgameCatalog.CONTRACT_TEMPLATES
	var tpl: Dictionary = pool[_rng.randi_range(0, pool.size() - 1)]
	var tier: int = clampi(_contract_tier, 1, 5)
	var mult: float = pow(_f(tpl["scale"]), float(tier - 1))
	var target: int = maxi(1, roundi(_f(tpl["base"]) * mult))
	return {
		"id": _s(tpl["id"]),
		"label": _s(tpl["label"]) % target,
		"target": target,
		"progress": 0,
		"tier": tier,
		"gold": roundi(_f(tpl["gold"]) * (1.0 + float(tier - 1) * 0.85)),
		"xp": roundi(_f(tpl["xp"]) * (1.0 + float(tier - 1) * 0.55)),
		"gems": _i(tpl["gems"]) + (tier - 1),
		"claimed": false,
	}


func track_contract(cid: StringName, amount: int) -> void:
	if amount <= 0:
		return
	var sid: String = _s(cid)
	for i: int in active_contracts.size():
		var c: Dictionary = active_contracts[i]
		if _s(c.get("id", "")) == sid and _i(c.get("progress", 0)) < _i(c.get("target", 1)):
			c["progress"] = mini(_i(c["target"]), _i(c["progress"]) + amount)
			if _i(c["progress"]) >= _i(c["target"]):
				contract_completed.emit(i, _s(c["label"]))
				notice.emit("Bounty Ready: %s! (Claim it at the camp)" % _s(c["label"]))


func track_contract_max(cid: StringName, value: int) -> void:
	var sid: String = _s(cid)
	for i: int in active_contracts.size():
		var c: Dictionary = active_contracts[i]
		if _s(c.get("id", "")) == sid and value > _i(c.get("progress", 0)):
			c["progress"] = mini(_i(c["target"]), value)
			if _i(c["progress"]) >= _i(c["target"]):
				contract_completed.emit(i, _s(c["label"]))
				notice.emit("Bounty Ready: %s! (Claim it at the camp)" % _s(c["label"]))


func claim_contract(index: int) -> bool:
	if index < 0 or index >= active_contracts.size():
		return false
	var c: Dictionary = active_contracts[index]
	if _i(c["progress"]) < _i(c["target"]):
		return false
	add_gold(roundi(float(_i(c["gold"])) * get_global_yield_mult()))
	add_xp(_i(c["xp"]))
	star_gems += _i(c["gems"])
	reputation += 4 + _i(c["tier"]) * 2
	contracts_completed += 1
	if contracts_completed % 3 == 0:
		_contract_tier = mini(5, _contract_tier + 1)
	active_contracts[index] = _roll_contract()
	check_achievements()
	state_changed.emit()
	return true


# === Grand Cross-Genre Systems ===

func toggle_sound() -> bool:
	sound_muted = not sound_muted
	notice.emit("Sound %s. (M to toggle)" % ("OFF" if sound_muted else "ON"))
	state_changed.emit()
	return sound_muted


func get_weather() -> StringName:
	return weather


func get_weather_label() -> String:
	var wdef: Dictionary = GrandCatalog.get_weather(weather)
	var wname: String = wdef.get("name", "Clear Skies")
	return wname


func _weather_gather_mult(res_id: StringName) -> float:
	if weather == &"fog":
		return 0.85
	if weather == &"rain" and (res_id == &"berries" or res_id == &"wheat"):
		return 1.30
	if weather == &"snow" and res_id == &"berries":
		return 0.80
	if has_temperament(&"deepwater") and (res_id == &"fish" or res_id == &"pearls"):
		return 1.30
	return 1.0


func _roll_weather(announce: bool) -> void:
	var weights: Dictionary = GrandCatalog.WEATHER_WEIGHTS.get(get_current_season(), {})
	var table: Dictionary = {}
	var total: int = 0
	for wid: StringName in GrandCatalog.WEATHER_ORDER:
		var w: int = _i(weights.get(wid, 0))
		if wid == &"snow" and has_temperament(&"frostbitten"):
			w += 18
		if wid == &"storm" and has_temperament(&"raider_seas"):
			w += 10
		if wid == &"clear" and has_temperament(&"frostbitten"):
			w = maxi(0, w - 8)
		table[wid] = w
		total += w
	var next_weather: StringName = weather
	if total > 0:
		var roll: int = _rng.randi_range(1, total)
		var acc: int = 0
		for wid: StringName in GrandCatalog.WEATHER_ORDER:
			acc += _i(table.get(wid, 0))
			if roll <= acc:
				next_weather = wid
				break
	if weather == &"storm" and next_weather != &"storm":
		lifetime_storms += 1
	weather = next_weather
	weather_timer = WEATHER_ROLL_SECONDS
	lifetime_weather_rolls += 1
	check_achievements()
	weather_changed.emit(weather)
	if announce and weather != &"clear":
		var wdef: Dictionary = GrandCatalog.get_weather(weather)
		var wname: String = wdef.get("name", "Clear")
		var wdesc: String = wdef.get("desc", "")
		notice.emit("Weather: %s — %s" % [wname, wdesc])
	state_changed.emit()


func get_current_season() -> StringName:
	return GrandCatalog.SEASON_ORDER[posmod(season_index, GrandCatalog.SEASON_ORDER.size())]


func get_season_progress() -> float:
	return clampf(season_timer / GrandCatalog.SEASON_DURATION, 0.0, 1.0)


func has_lore(lore_id: StringName) -> bool:
	return lore_id in unlocked_lore


func add_lore(amount: int) -> void:
	if amount <= 0:
		return
	var mult: float = 1.0
	if active_shrine == &"wisdom" and shrine_timer > 0.0:
		mult *= 2.0
	if has_temperament(&"lore_ruins"):
		mult *= 1.50
	lore += maxi(1, roundi(float(amount) * mult))
	state_changed.emit()


func can_unlock_lore(lore_id: StringName) -> bool:
	if has_lore(lore_id):
		return false
	var def: Dictionary = GrandCatalog.get_lore(lore_id)
	if def.is_empty():
		return false
	if lore < _i(def["cost"]):
		return false
	var reqs: Array = def.get("req", [])
	for r: Variant in reqs:
		if not has_lore(_sn(r)):
			return false
	return true


func unlock_lore(lore_id: StringName) -> bool:
	if not can_unlock_lore(lore_id):
		return false
	var def: Dictionary = GrandCatalog.get_lore(lore_id)
	lore -= _i(def["cost"])
	unlocked_lore.append(lore_id)
	lifetime_lore_learned += 1
	lore_unlocked.emit(lore_id)
	notice.emit("Lore Learned: %s!" % _s(def["name"]))
	state_changed.emit()
	return true


func get_feast_cost() -> Dictionary:
	var disc: float = 0.50 if has_lore(&"eco_4") else 1.0
	return {
		"gold": maxi(5, roundi(float(GrandCatalog.FEAST_GOLD_COST) * disc)),
		"berries": maxi(2, roundi(float(GrandCatalog.FEAST_BERRY_COST) * disc)),
	}


func can_start_feast() -> bool:
	if feast_timer > 0.0:
		return false
	var fc: Dictionary = get_feast_cost()
	return can_afford(_i(fc["gold"]), {&"berries": _i(fc["berries"])})


func start_feast() -> bool:
	if not can_start_feast():
		return false
	var fc: Dictionary = get_feast_cost()
	if not spend(_i(fc["gold"]), {&"berries": _i(fc["berries"])}):
		return false
	var dur: float = GrandCatalog.FEAST_DURATION
	feast_timer = dur
	winter_warm = true
	lifetime_feasts += 1
	feast_started.emit(dur)
	add_xp(25)
	notice.emit("FEAST! +40%% Output & 2x XP for %.0fs!" % dur)
	state_changed.emit()
	return true


func can_trigger_rally() -> bool:
	return rally_cooldown <= 0.0


func trigger_rally() -> bool:
	if not can_trigger_rally():
		return false
	var dur: float = GrandCatalog.RALLY_DURATION + (4.0 if has_lore(&"war_3") else 0.0)
	var cd: float = GrandCatalog.RALLY_COOLDOWN
	if has_lore(&"war_3"):
		cd *= 0.70
	rally_timer = dur
	rally_cooldown = cd
	rally_triggered.emit(dur)
	notice.emit("RALLY HORN! Towers +60%% Overdrive (%.0fs)!" % dur)
	state_changed.emit()
	return true


func activate_shrine(shrine_id: StringName) -> bool:
	if not (shrine_id in GrandCatalog.SHRINE_ORDER):
		return false
	active_shrine = shrine_id
	shrine_timer = GrandCatalog.SHRINE_DURATION
	var sdef: Dictionary = GrandCatalog.get_shrine(shrine_id)
	add_lore(8)
	add_xp(22)
	shrine_activated.emit(shrine_id, shrine_timer)
	notice.emit("%s! %s" % [_s(sdef["name"]), _s(sdef["desc"])])
	state_changed.emit()
	return true


func can_upgrade_gear() -> bool:
	if gear_tier >= GrandCatalog.GEAR_TIERS.size() - 1:
		return false
	var nxt: Dictionary = GrandCatalog.get_gear_tier(gear_tier + 1)
	var gcost: Dictionary = nxt["cost"]
	return can_afford(_i(nxt["gold"]), gcost)


func upgrade_gear() -> bool:
	if not can_upgrade_gear():
		return false
	var nxt: Dictionary = GrandCatalog.get_gear_tier(gear_tier + 1)
	var gcost: Dictionary = nxt["cost"]
	if not spend(_i(nxt["gold"]), gcost):
		return false
	gear_tier += 1
	best_gear_tier = maxi(best_gear_tier, gear_tier)
	gear_upgraded.emit(gear_tier)
	add_xp(30 * gear_tier)
	add_lore(6 * gear_tier)
	notice.emit("Crafted %s! (+%d Click, +%.0f%% Crit)" % [
		_s(nxt["name"]), _i(nxt["click_bonus"]), _f(nxt["crit_bonus"]) * 100.0,
	])
	state_changed.emit()
	return true


func get_automation_chain_mult() -> float:
	var unique_prod: Dictionary = {}
	for bld: Dictionary in buildings:
		var kind: StringName = _sn(bld["kind"])
		var def: Dictionary = ClickyCatalog.BUILDINGS.get(kind, {})
		if _f(def.get("cycle", 0.0)) > 0.0 and kind != &"market":
			unique_prod[kind] = true
	var bonus: float = float(unique_prod.size()) * 0.10
	return 1.0 + minf(1.25, bonus)


func get_building_adjacency_bonus(kind: StringName, world_pos: Vector2) -> Dictionary:
	var syn: Dictionary = GrandCatalog.BUILDING_SYNERGY.get(kind, {})
	if syn.is_empty():
		return {"bonus": 0.0, "label": ""}
	var matched: bool = false
	var target_biome: StringName = _sn(syn.get("biome", ""))
	if biome_lookup.is_valid() and target_biome != &"":
		var actual_biome: Variant = biome_lookup.call(world_pos)
		if actual_biome is StringName and actual_biome == target_biome:
			matched = true
	if not matched:
		var near_list: Array = syn.get("near", [])
		for bld: Dictionary in buildings:
			var bpos := Vector2(_f(bld["pos_x"]), _f(bld["pos_y"]))
			if bpos.distance_to(world_pos) < 1.0 or bpos.distance_to(world_pos) > GrandCatalog.SYNERGY_RADIUS:
				continue
			if _sn(bld["kind"]) in near_list:
				matched = true
				break
	if not matched:
		return {"bonus": 0.0, "label": ""}
	var bonus: float = _f(syn.get("bonus", 0.0))
	if has_lore(&"auto_2"):
		bonus *= 2.0
	return {"bonus": bonus, "label": _s(syn.get("label", "Synergy"))}


func can_start_expedition(exp_id: StringName) -> bool:
	var def: Dictionary = GrandCatalog.get_expedition(exp_id)
	if def.is_empty():
		return false
	for ex: Dictionary in active_expeditions:
		if _sn(ex.get("id", "")) == exp_id:
			return false
	return gold >= _i(def["gold_cost"])


func start_expedition(exp_id: StringName) -> bool:
	if not can_start_expedition(exp_id):
		return false
	var def: Dictionary = GrandCatalog.get_expedition(exp_id)
	if not spend(_i(def["gold_cost"]), {}):
		return false
	var dur: float = _f(def["duration"])
	active_expeditions.append({"id": _s(exp_id), "left": dur, "total": dur})
	notice.emit("Expedition sent: %s (%.0fs)!" % [_s(def["name"]), dur])
	state_changed.emit()
	return true


func _step_grand_systems(delta: float) -> void:
	# 1. Seasonal cycle (Northgard)
	season_timer += delta
	if season_timer >= GrandCatalog.SEASON_DURATION:
		season_timer -= GrandCatalog.SEASON_DURATION
		season_index = (season_index + 1) % GrandCatalog.SEASON_ORDER.size()
		if season_index == 0:
			year += 1
			highest_year = maxi(highest_year, year)
		var sid: StringName = get_current_season()
		var sdef: Dictionary = GrandCatalog.get_season(sid)
		season_changed.emit(sid, year)
		notice.emit("Year %d · %s (%s): %s" % [year, _s(sdef["name"]), _s(sdef["tag"]), _s(sdef["desc"])])
		if sid == &"winter":
			winter_warm = true
		state_changed.emit()

	# 2. Winter warmth check
	if get_current_season() == &"winter":
		_winter_tick_timer += delta
		if _winter_tick_timer >= 15.0:
			_winter_tick_timer = 0.0
			if has_lore(&"eco_2"):
				winter_warm = true
			elif get_resource(&"wood") >= 2 and (get_resource(&"berries") >= 2 or get_resource(&"bread") >= 1):
				resources[&"wood"] = get_resource(&"wood") - 2
				if get_resource(&"bread") >= 1:
					resources[&"bread"] = get_resource(&"bread") - 1
				else:
					resources[&"berries"] = get_resource(&"berries") - 2
				winter_warm = true
			else:
				winter_warm = false
				notice.emit("Camp is cold! Gather Wood & Food (or learn Hearth Wood).")
				state_changed.emit()

	# 3. Passive Lore from Comfort Tier + Watchtowers + Cauldrons
	_lore_tick_timer += delta
	if _lore_tick_timer >= 12.0:
		_lore_tick_timer = 0.0
		var ctier: Dictionary = GrandCatalog.get_comfort_tier(get_comfort())
		var per_min: int = _i(ctier.get("lore_per_min", 2))
		for bld: Dictionary in buildings:
			var bk: StringName = _sn(bld["kind"])
			if bk == &"cauldron" or bk == &"watchtower":
				per_min += 4 * get_building_level(bld)
		var tick_lore: int = maxi(1, roundi(float(per_min) * 0.2))
		add_lore(tick_lore)

	# 4. Active timers (Feast, Rally Horn, Shrine)
	if feast_timer > 0.0:
		feast_timer = maxf(0.0, feast_timer - delta)
	if rally_timer > 0.0:
		rally_timer = maxf(0.0, rally_timer - delta)
	if rally_cooldown > 0.0:
		rally_cooldown = maxf(0.0, rally_cooldown - delta)
	if shrine_timer > 0.0:
		shrine_timer = maxf(0.0, shrine_timer - delta)
		if shrine_timer <= 0.0:
			active_shrine = &""

	# 5. Terrafactor Auto-Harvester Drone
	if has_lore(&"auto_3"):
		_drone_timer += delta
		if _drone_timer >= 6.0:
			_drone_timer = 0.0
			var picks: Array[StringName] = [&"wood", &"stone", &"berries"]
			if stage >= 4:
				picks.append(&"iron_ore")
			if stage >= 5:
				picks.append(&"amber")
			var rid: StringName = picks[_rng.randi_range(0, picks.size() - 1)]
			var amt: int = maxi(2, roundi(float(2 + stage) * get_global_yield_mult()))
			add_resource(rid, amt)
			add_xp(4)

	# 6. Timed Expeditions
	var exp_changed: bool = false
	for i: int in range(active_expeditions.size() - 1, -1, -1):
		var ex: Dictionary = active_expeditions[i]
		var left: float = _f(ex["left"]) - delta
		ex["left"] = left
		if left <= 0.0:
			var eid: StringName = _sn(ex["id"])
			active_expeditions.remove_at(i)
			_complete_expedition(eid)
			exp_changed = true
	if exp_changed:
		state_changed.emit()

	# 7. Weather fronts (rain / storm / snow by season & temperament)
	if weather_timer > 0.0:
		weather_timer -= delta
		if weather_timer <= 0.0:
			_roll_weather(true)


func _complete_expedition(exp_id: StringName) -> void:
	lifetime_expeditions += 1
	var def: Dictionary = GrandCatalog.get_expedition(exp_id)
	if def.is_empty():
		return
	var g_amt: int = roundi(float(_i(def["gold"])) * get_global_yield_mult())
	add_gold(g_amt)
	add_lore(_i(def["lore"]))
	var gems: int = _i(def["gems"])
	star_gems += gems
	add_xp(32)
	var res_dict: Dictionary = def.get("res", {})
	for k: Variant in res_dict.keys():
		var rid: StringName = _sn(k)
		add_resource(rid, _i(res_dict[k]))
	var got_fossil: bool = _rng.randf() < _f(def.get("fossil_chance", 0.0))
	if got_fossil:
		add_resource(&"fossils", 1)
	var summary: String = "+%dg · +%d★ · +%d Lore" % [g_amt, gems, _i(def["lore"])] + (" · +1 Fossil!" if got_fossil else "")
	expedition_completed.emit(exp_id, summary)
	notice.emit("%s returned! %s" % [_s(def["name"]), summary])


## 36 Achievement Medals
func check_achievements() -> void:
	for a: Dictionary in EndgameCatalog.ACHIEVEMENTS:
		var aid: StringName = a["id"]
		if aid in unlocked_achievements:
			continue
		var done: bool = false
		match aid:
			&"g_1": done = total_resources_lifetime >= 250
			&"g_2": done = total_resources_lifetime >= 2500
			&"g_3": done = total_resources_lifetime >= 15000
			&"g_4": done = total_resources_lifetime >= 100000
			&"w_1": done = total_gold_lifetime >= 500
			&"w_2": done = total_gold_lifetime >= 10000
			&"w_3": done = total_gold_lifetime >= 100000
			&"w_4": done = total_gold_lifetime >= 1000000
			&"c_1": done = best_combo >= 10
			&"c_2": done = best_combo >= 25
			&"c_3": done = best_combo >= 50
			&"c_4": done = best_combo >= 100
			&"d_1": done = highest_wave >= 3
			&"d_2": done = bosses_defeated >= 10
			&"d_3": done = highest_wave >= 25
			&"d_4": done = highest_wave >= 100
			&"k_1": done = total_kills >= 25
			&"k_2": done = total_kills >= 250
			&"k_3": done = total_kills >= 1500
			&"k_4": done = total_kills >= 10000
			&"m_1": done = mastery_level >= 5
			&"m_2": done = mastery_level >= 15
			&"m_3": done = mastery_level >= 40
			&"m_4": done = mastery_level >= 100
			&"b_1": done = contracts_completed >= 3
			&"b_2": done = contracts_completed >= 20
			&"b_3": done = events_collected >= 15
			&"b_4": done = contracts_completed >= 100
			&"i_1": done = islands_settled >= 2
			&"i_2": done = owned_artifacts.size() >= 6
			&"i_3": done = owned_artifacts.size() >= 15
			&"i_4": done = islands_settled >= 25
			&"a_1": done = maxi(best_stage, stage) >= 10
			&"a_2": done = ascension_level >= 1
			&"a_3": done = ascension_level >= 5
			&"a_4": done = ascension_level >= 10
			&"x_1": done = lifetime_decor_placed >= 5
			&"x_2": done = peak_beauty >= 25.0
			&"x_3": done = lifetime_trades >= 10
			&"x_4": done = lifetime_honey >= 300
			&"x_5": done = lifetime_mead >= 15
			&"x_6": done = lifetime_storms >= 3
			&"x_7": done = best_worker_level >= 5
			&"x_8": done = maxi(best_stage, stage) >= 11
			&"x_9": done = lifetime_smoked_fish >= 25
			&"x_10": done = elder_kills >= 1
		if done:
			unlocked_achievements.append(aid)
			var gems: int = _i(a.get("gems", 2))
			star_gems += gems
			var aname: String = _s(a.get("name", ""))
			achievement_unlocked.emit(aid, aname, gems)
			notice.emit("MEDAL: %s! (+%d ★ Gems, +%.0f%% Yield)" % [aname, gems, _f(a.get("bonus", 0.0)) * 100.0])


## Passive Offline Earnings (capped at 8 hours)
func claim_offline_progress() -> Dictionary:
	var now: int = int(Time.get_unix_time_from_system())
	if last_save_unix <= 0:
		last_save_unix = now
		return {}
	var elapsed: int = clampi(now - last_save_unix, 0, 28800)
	last_save_unix = now
	if elapsed < 90 or buildings.is_empty():
		return {}
	var rate: float = float(buildings.size() * 0.25 + workers.size() * 0.2) * get_global_yield_mult()
	var offline_gold: int = roundi(rate * float(elapsed) * 0.35)
	var offline_wood: int = roundi(rate * float(elapsed) * 0.22)
	if offline_gold > 0:
		add_gold(offline_gold)
	if offline_wood > 0:
		add_resource(&"wood", offline_wood)
	notice.emit("Welcome back! Idle haul: +%dg, +%d Wood" % [offline_gold, offline_wood])
	return {"seconds": elapsed, "gold": offline_gold, "wood": offline_wood}


# === Living Charter (guided 50-hour campaign) ===

func get_chronicle_metric(metric: StringName) -> int:
	match metric:
		&"resources":
			return total_resources_lifetime
		&"gold":
			return total_gold_lifetime
		&"buildings_placed":
			return lifetime_buildings_placed
		&"workers_hired":
			return lifetime_workers_hired
		&"stage_best":
			return maxi(best_stage, stage)
		&"fossils":
			return lifetime_fossils
		&"artifacts":
			return owned_artifacts.size()
		&"brewings":
			return lifetime_brews
		&"towers":
			return lifetime_towers_placed
		&"waves_cleared":
			return lifetime_waves_cleared
		&"kills":
			return total_kills
		&"bosses":
			return bosses_defeated
		&"highest_year":
			return highest_year
		&"lore_learned":
			return lifetime_lore_learned
		&"gear_tier":
			return best_gear_tier
		&"feasts":
			return lifetime_feasts
		&"ship_voyages":
			return lifetime_ship_voyages
		&"buildings_upgraded":
			return lifetime_buildings_upgraded
		&"contracts":
			return contracts_completed
		&"expeditions":
			return lifetime_expeditions
		&"mastery":
			return mastery_level
		&"islands":
			return islands_settled
		&"realm":
			return ascension_level
		&"combo":
			return best_combo
		&"events":
			return events_collected
		&"monsters":
			return monsters_slain
		&"decor_placed":
			return lifetime_decor_placed
		&"beauty_peak":
			return roundi(peak_beauty)
		&"trades":
			return lifetime_trades
		&"honey":
			return lifetime_honey
		&"mead":
			return lifetime_mead
		&"storms":
			return lifetime_storms
		&"weather_rolls":
			return lifetime_weather_rolls
		&"worker_level":
			return best_worker_level
		&"smoked_fish":
			return lifetime_smoked_fish
		&"elder_kills":
			return elder_kills
	return 0


func get_chronicle_current() -> Dictionary:
	for o: Dictionary in ChronicleCatalog.OBJECTIVES:
		var oid: StringName = o["id"]
		if not (oid in chronicle_claimed):
			var out: Dictionary = o.duplicate()
			var metric_id: StringName = o["metric"]
			var target_i: int = _i(o["target"])
			var current_i: int = get_chronicle_metric(metric_id)
			out["current"] = current_i
			out["can_claim"] = current_i >= target_i
			out["claimed_count"] = chronicle_claimed.size()
			out["total_count"] = ChronicleCatalog.OBJECTIVES.size()
			return out
	return {}


func get_chronicle_progress() -> Dictionary:
	return get_chronicle_current()


func can_claim_chronicle() -> bool:
	var cur: Dictionary = get_chronicle_current()
	return not cur.is_empty() and cur.get("can_claim", false) == true


func claim_chronicle_current() -> bool:
	var cur: Dictionary = get_chronicle_current()
	if cur.is_empty() or cur.get("can_claim", false) != true:
		return false
	var oid: StringName = cur["id"]
	chronicle_claimed.append(oid)
	var reward: Dictionary = cur.get("reward", {})
	var gold_amt: int = _i(reward.get("gold", 0))
	if gold_amt > 0:
		add_gold(gold_amt)
	var gem_amt: int = _i(reward.get("gems", 0))
	if gem_amt > 0:
		star_gems += gem_amt
	var lore_amt: int = _i(reward.get("lore", 0))
	if lore_amt > 0:
		add_lore(lore_amt)
	var xp_amt: int = _i(reward.get("xp", 0))
	if xp_amt > 0:
		add_xp(xp_amt)
	var rep_amt: int = _i(reward.get("rep", 0))
	if rep_amt > 0:
		reputation += rep_amt
	chronicle_objective_claimed.emit(oid)
	notice.emit("Charter fulfilled: %s! (%s)" % [_s(cur.get("name", "")), ChronicleCatalog.format_reward(cur)])
	state_changed.emit()
	return true


# === Save / Load Persistence ===

func to_save_dict() -> Dictionary:
	var res_out: Dictionary = {}
	for k: Variant in resources.keys():
		res_out[_s(k)] = _i(resources[k])
	var upg_out: Dictionary = {}
	for k: Variant in gold_upgrades.keys():
		upg_out[_s(k)] = _i(gold_upgrades[k])
	var gem_upg_out: Dictionary = {}
	for k: Variant in gem_upgrades.keys():
		gem_upg_out[_s(k)] = _i(gem_upgrades[k])
	var cargo_out: Dictionary = {}
	for k: Variant in ship_cargo.keys():
		cargo_out[_s(k)] = _i(ship_cargo[k])
	var bld_out: Array = []
	for b: Dictionary in buildings:
		bld_out.append({
			"id": _i(b["id"]),
			"kind": _s(b["kind"]),
			"pos_x": _f(b["pos_x"]),
			"pos_y": _f(b["pos_y"]),
			"progress": _f(b["progress"]),
			"level": clampi(_i(b.get("level", 1)), 1, 3),
		})
	var w_out: Array = []
	for w: Dictionary in workers:
		w_out.append(w.duplicate())
	var tow_out: Array = []
	for t: Dictionary in towers:
		tow_out.append({
			"id": _i(t["id"]),
			"kind": _s(t["kind"]),
			"level": _i(t["level"]),
			"pos_x": _f(t["pos_x"]),
			"pos_y": _f(t["pos_y"]),
			"target_mode": _s(t.get("target_mode", "first")),
			"path": _s(t.get("path", "")),
		})
	last_save_unix = int(Time.get_unix_time_from_system())
	return {
		"version": 3,
		"season_index": season_index,
		"season_timer": season_timer,
		"year": year,
		"winter_warm": winter_warm,
		"lore": lore,
		"unlocked_lore": _to_str_array(unlocked_lore),
		"feast_timer": feast_timer,
		"gear_tier": gear_tier,
		"active_shrine": _s(active_shrine),
		"shrine_timer": shrine_timer,
		"active_expeditions": active_expeditions,
		"day_number": day_number,
		"monsters_slain": monsters_slain,
		"wildlife_befriended": wildlife_befriended,
		"chronicle_claimed": _to_str_array(chronicle_claimed),
		"lifetime_buildings_placed": lifetime_buildings_placed,
		"lifetime_workers_hired": lifetime_workers_hired,
		"lifetime_fossils": lifetime_fossils,
		"lifetime_waves_cleared": lifetime_waves_cleared,
		"lifetime_expeditions": lifetime_expeditions,
		"lifetime_lore_learned": lifetime_lore_learned,
		"lifetime_brews": lifetime_brews,
		"lifetime_feasts": lifetime_feasts,
		"lifetime_ship_voyages": lifetime_ship_voyages,
		"lifetime_buildings_upgraded": lifetime_buildings_upgraded,
		"lifetime_towers_placed": lifetime_towers_placed,
		"best_gear_tier": best_gear_tier,
		"highest_year": highest_year,
		"peak_comfort": peak_comfort,
		"lifetime_honey": lifetime_honey,
		"lifetime_mead": lifetime_mead,
		"lifetime_smoked_fish": lifetime_smoked_fish,
		"lifetime_decor_placed": lifetime_decor_placed,
		"peak_beauty": peak_beauty,
		"lifetime_trades": lifetime_trades,
		"best_worker_level": best_worker_level,
		"trader_offers": trader_offers,
		"trader_timer": trader_timer,
		"weather": String(weather),
		"weather_timer": weather_timer,
		"lifetime_storms": lifetime_storms,
		"lifetime_weather_rolls": lifetime_weather_rolls,
		"reputation": reputation,
		"unlocked_perks": _to_str_array(unlocked_perks),
		"unopened_fossils": unopened_fossils,
		"owned_artifacts": _to_str_array(owned_artifacts),
		"equipped_artifacts": _to_str_array(equipped_artifacts),
		"completed_challenges": _to_str_array(completed_challenges),
		"best_stage": best_stage,
		"islands_settled": islands_settled,
		"total_gold_lifetime": total_gold_lifetime,
		"total_resources_lifetime": total_resources_lifetime,
		"island_history": island_history,
		"discovered_biomes": _to_str_array(discovered_biomes),
		"discovered_resources": _to_str_array(discovered_resources),
		"discovered_buildings": _to_str_array(discovered_buildings),
		"star_gems": star_gems,
		"gem_upgrades": gem_upg_out,
		"ascension_level": ascension_level,
		"mastery_level": mastery_level,
		"mastery_xp": mastery_xp,
		"best_combo": best_combo,
		"total_kills": total_kills,
		"bosses_defeated": bosses_defeated,
		"elder_kills": elder_kills,
		"highest_wave": highest_wave,
		"contracts_completed": contracts_completed,
		"events_collected": events_collected,
		"unlocked_achievements": _to_str_array(unlocked_achievements),
		"active_contracts": active_contracts,
		"contract_tier": _contract_tier,
		"last_save_unix": last_save_unix,
		"towers": tow_out,
		"next_tower_id": _next_tower_id,
		"current_wave": current_wave,
		"auto_wave": auto_wave,
		"run_seed": run_seed,
		"run_size_tier": run_size_tier,
		"stage": stage,
		"gold": gold,
		"resources": res_out,
		"gold_upgrades": upg_out,
		"active_blessings": _to_str_array(active_blessings),
		"active_challenges": _to_str_array(active_challenges),
		"market_sell_resource": String(market_sell_resource),
		"hover_click_enabled": hover_click_enabled,
		"sound_muted": sound_muted,
		"run_clicks": run_clicks,
		"run_fossils_dug": run_fossils_dug,
		"run_gold_earned": run_gold_earned,
		"run_resources_gathered": run_resources_gathered,
		"run_biomes_explored": _to_str_array(run_biomes_explored),
		"run_time_seconds": run_time_seconds,
		"run_challenges_completed": _to_str_array(run_challenges_completed),
		"hired_workers_count": hired_workers_count,
		"hired_before_town2": hired_before_town2,
		"extra_housing_bonus": extra_housing_bonus,
		"extra_comfort_bonus": extra_comfort_bonus,
		"buildings": bld_out,
		"workers": w_out,
		"ship_cargo": cargo_out,
		"next_entity_id": _next_entity_id,
	}


func from_save_dict(data: Dictionary) -> void:
	reputation = _i(data.get("reputation", 0))
	unlocked_perks = _to_name_array(data.get("unlocked_perks", []))
	unopened_fossils = _i(data.get("unopened_fossils", 0))
	owned_artifacts = _to_name_array(data.get("owned_artifacts", []))
	equipped_artifacts = _to_name_array(data.get("equipped_artifacts", []))
	completed_challenges = _to_name_array(data.get("completed_challenges", []))
	best_stage = _i(data.get("best_stage", 1))
	islands_settled = _i(data.get("islands_settled", 0))
	total_gold_lifetime = _i(data.get("total_gold_lifetime", 0))
	island_history.clear()
	var hist_in: Variant = data.get("island_history", [])
	if hist_in is Array:
		for item_var: Variant in hist_in:
			if item_var is Dictionary:
				var hdict: Dictionary = item_var
				island_history.append(hdict)
	discovered_biomes = _to_name_array(data.get("discovered_biomes", []))
	discovered_resources = _to_name_array(data.get("discovered_resources", []))
	discovered_buildings = _to_name_array(data.get("discovered_buildings", []))
	total_resources_lifetime = _i(data.get("total_resources_lifetime", 0))
	star_gems = _i(data.get("star_gems", 0))
	gem_upgrades.clear()
	var gupg_in: Dictionary = data.get("gem_upgrades", {})
	for gid: StringName in EndgameCatalog.GEM_UPGRADE_ORDER:
		gem_upgrades[gid] = _i(gupg_in.get(_s(gid), 0))
	ascension_level = _i(data.get("ascension_level", 0))
	mastery_level = maxi(1, _i(data.get("mastery_level", 1)))
	mastery_xp = _i(data.get("mastery_xp", 0))
	best_combo = _i(data.get("best_combo", 0))
	total_kills = _i(data.get("total_kills", 0))
	bosses_defeated = _i(data.get("bosses_defeated", 0))
	elder_kills = _i(data.get("elder_kills", 0))
	highest_wave = _i(data.get("highest_wave", 0))
	contracts_completed = _i(data.get("contracts_completed", 0))
	events_collected = _i(data.get("events_collected", 0))
	unlocked_achievements = _to_name_array(data.get("unlocked_achievements", []))
	active_contracts.clear()
	var c_in: Variant = data.get("active_contracts", [])
	if c_in is Array:
		for cv: Variant in c_in:
			if cv is Dictionary:
				var cd: Dictionary = cv
				active_contracts.append(cd)
	_contract_tier = maxi(1, _i(data.get("contract_tier", 1)))
	_ensure_contracts()
	last_save_unix = _i(data.get("last_save_unix", 0))
	towers.clear()
	var tw_in: Variant = data.get("towers", [])
	if tw_in is Array:
		for tv: Variant in tw_in:
			if tv is Dictionary:
				var td: Dictionary = tv
				towers.append({
					"id": _i(td["id"]),
					"kind": _sn(td["kind"]),
					"level": maxi(1, _i(td.get("level", 1))),
					"pos_x": _f(td["pos_x"]),
					"pos_y": _f(td["pos_y"]),
					"target_mode": _s(td.get("target_mode", "first")),
					"path": _s(td.get("path", "")),
				})
	season_index = _i(data.get("season_index", 0))
	season_timer = _f(data.get("season_timer", 0.0))
	year = maxi(1, _i(data.get("year", 1)))
	winter_warm = data.get("winter_warm", true) == true
	lore = _i(data.get("lore", 0))
	unlocked_lore = _to_name_array(data.get("unlocked_lore", []))
	feast_timer = _f(data.get("feast_timer", 0.0))
	gear_tier = clampi(_i(data.get("gear_tier", 0)), 0, GrandCatalog.GEAR_TIERS.size() - 1)
	active_shrine = _sn(data.get("active_shrine", ""))
	shrine_timer = _f(data.get("shrine_timer", 0.0))
	active_expeditions.clear()
	var ex_in: Variant = data.get("active_expeditions", [])
	if ex_in is Array:
		for ev: Variant in ex_in:
			if ev is Dictionary:
				var ed: Dictionary = ev
				active_expeditions.append(ed)
	day_number = maxi(1, _i(data.get("day_number", 1)))
	monsters_slain = _i(data.get("monsters_slain", 0))
	wildlife_befriended = _i(data.get("wildlife_befriended", 0))
	chronicle_claimed = _to_name_array(data.get("chronicle_claimed", []))
	lifetime_buildings_placed = _i(data.get("lifetime_buildings_placed", 0))
	lifetime_workers_hired = _i(data.get("lifetime_workers_hired", 0))
	lifetime_fossils = _i(data.get("lifetime_fossils", 0))
	lifetime_waves_cleared = _i(data.get("lifetime_waves_cleared", 0))
	lifetime_expeditions = _i(data.get("lifetime_expeditions", 0))
	lifetime_lore_learned = _i(data.get("lifetime_lore_learned", 0))
	lifetime_brews = _i(data.get("lifetime_brews", 0))
	lifetime_feasts = _i(data.get("lifetime_feasts", 0))
	lifetime_ship_voyages = _i(data.get("lifetime_ship_voyages", 0))
	lifetime_buildings_upgraded = _i(data.get("lifetime_buildings_upgraded", 0))
	lifetime_towers_placed = _i(data.get("lifetime_towers_placed", 0))
	best_gear_tier = clampi(_i(data.get("best_gear_tier", 0)), 0, GrandCatalog.GEAR_TIERS.size() - 1)
	highest_year = maxi(1, _i(data.get("highest_year", 1)))
	peak_comfort = _f(data.get("peak_comfort", 0.0))
	lifetime_honey = _i(data.get("lifetime_honey", 0))
	lifetime_mead = _i(data.get("lifetime_mead", 0))
	lifetime_smoked_fish = _i(data.get("lifetime_smoked_fish", 0))
	lifetime_decor_placed = _i(data.get("lifetime_decor_placed", 0))
	peak_beauty = _f(data.get("peak_beauty", 0.0))
	lifetime_trades = _i(data.get("lifetime_trades", 0))
	best_worker_level = maxi(1, _i(data.get("best_worker_level", 1)))
	trader_offers.clear()
	var tro_in: Variant = data.get("trader_offers", [])
	if tro_in is Array:
		for tv2: Variant in tro_in:
			if tv2 is Dictionary:
				var tod: Dictionary = tv2
				trader_offers.append(tod)
	trader_timer = _f(data.get("trader_timer", TRADER_REFRESH_SECONDS))
	weather = _sn(data.get("weather", "clear"))
	if weather not in GrandCatalog.WEATHER_ORDER:
		weather = &"clear"
	weather_timer = _f(data.get("weather_timer", WEATHER_ROLL_SECONDS))
	lifetime_storms = _i(data.get("lifetime_storms", 0))
	lifetime_weather_rolls = _i(data.get("lifetime_weather_rolls", 0))
	_next_tower_id = maxi(1, _i(data.get("next_tower_id", 1)))
	current_wave = _i(data.get("current_wave", 0))
	auto_wave = data.get("auto_wave", false) == true
	run_seed = _i(data.get("run_seed", IslandMap.DEFAULT_SEED))
	run_size_tier = _i(data.get("run_size_tier", get_island_size_tier()))
	stage = _i(data.get("stage", 1))
	gold = _i(data.get("gold", 0))
	resources.clear()
	var res_in: Dictionary = data.get("resources", {})
	for rid: StringName in ClickyCatalog.RESOURCE_ORDER:
		resources[rid] = _i(res_in.get(String(rid), 0))
	gold_upgrades.clear()
	var upg_in: Dictionary = data.get("gold_upgrades", {})
	for u: Dictionary in ClickyCatalog.GOLD_UPGRADES:
		gold_upgrades[u["id"]] = _i(upg_in.get(_s(u["id"]), 0))
	active_blessings = _to_name_array(data.get("active_blessings", []))
	active_challenges = _to_name_array(data.get("active_challenges", []))
	market_sell_resource = _sn(data.get("market_sell_resource", "planks"))
	hover_click_enabled = data.get("hover_click_enabled", false) == true
	sound_muted = data.get("sound_muted", false) == true
	run_clicks = _i(data.get("run_clicks", 0))
	run_fossils_dug = _i(data.get("run_fossils_dug", 0))
	run_gold_earned = _i(data.get("run_gold_earned", 0))
	run_resources_gathered = _i(data.get("run_resources_gathered", 0))
	run_biomes_explored = _to_name_array(data.get("run_biomes_explored", []))
	run_time_seconds = _f(data.get("run_time_seconds", 0.0))
	run_challenges_completed = _to_name_array(data.get("run_challenges_completed", []))
	hired_workers_count = _i(data.get("hired_workers_count", 0))
	hired_before_town2 = _i(data.get("hired_before_town2", 0))
	extra_housing_bonus = _i(data.get("extra_housing_bonus", 0))
	extra_comfort_bonus = _f(data.get("extra_comfort_bonus", 0.0))
	buildings.clear()
	for b_var: Variant in data.get("buildings", []):
		var b: Dictionary = b_var
		buildings.append({
			"id": _i(b["id"]),
			"kind": _sn(b["kind"]),
			"pos_x": _f(b["pos_x"]),
			"pos_y": _f(b["pos_y"]),
			"progress": _f(b.get("progress", 0.0)),
			"level": clampi(_i(b.get("level", 1)), 1, 3),
		})
	workers.clear()
	for w_var: Variant in data.get("workers", []):
		var w: Dictionary = w_var
		workers.append({
			"id": _i(w["id"]),
			"is_golem": w.get("is_golem", false) == true,
			"target_kind": _s(w.get("target_kind", "")),
			"target_id": _i(w.get("target_id", -1)),
			"gather_xp": _i(w.get("gather_xp", 0)),
			"craft_xp": _i(w.get("craft_xp", 0)),
		})
	ship_cargo.clear()
	var cargo_in: Dictionary = data.get("ship_cargo", {})
	for k: Variant in cargo_in.keys():
		ship_cargo[_sn(k)] = _i(cargo_in[k])
	_next_entity_id = maxi(1, _i(data.get("next_entity_id", 10)))
	state_changed.emit()


func save_to_disk() -> bool:
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_save_dict()))
	file.close()
	return true


func load_from_disk() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return false
	var pdict: Dictionary = parsed
	from_save_dict(pdict)
	return true


func _to_str_array(arr: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for item: StringName in arr:
		out.append(_s(item))
	return out


func _to_name_array(arr: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if arr is Array:
		for item: Variant in arr:
			out.append(_sn(item))
	return out

static func _i(v: Variant) -> int:
	if v is int:
		return v
	if v is float:
		var fval: float = v
		return int(fval)
	if v is bool:
		return 1 if v else 0
	return 0

static func _f(v: Variant) -> float:
	if v is float:
		return v
	if v is int:
		var ival: int = v
		return float(ival)
	return 0.0

static func _s(v: Variant) -> String:
	if v is String:
		return v
	if v is StringName:
		var sn: StringName = v
		return String(sn)
	return ""

static func _sn(v: Variant) -> StringName:
	if v is StringName:
		return v
	if v is String:
		var st: String = v
		return StringName(st)
	return &""
