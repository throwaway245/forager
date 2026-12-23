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

const DEFAULT_SAVE_PATH: String = "user://clicky_save.json"
const AUTOSAVE_SECONDS: float = 120.0
const BASE_HOUSING: int = 2
const BASE_SHIP_CAPACITY: int = 30
const BASE_SHIP_COOLDOWN: float = 8.0
const BASE_ARTIFACT_SLOTS: int = 3
const DUPLICATE_RELIC_REPUTATION: int = 10
const CAULDRON_WOOD_COST: int = 40
const CAULDRON_BERRY_COST: int = 25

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

# === Active island run state ===
## Matches the island a new game starts on, so that a save brings back the same one.
var run_seed: int = IslandMap.DEFAULT_SEED
## Island size this run was settled with. Perks bought mid-run apply to the next one.
var run_size_tier: int = 0
## Off where there is no way to assign workers: production buildings then run by themselves.
var buildings_need_workers: bool = true
var stage: int = 1
var gold: int = 0
var resources: Dictionary = {}
var gold_upgrades: Dictionary = {}
var active_blessings: Array[StringName] = []
var active_challenges: Array[StringName] = []
var market_sell_resource: StringName = &"planks"
var hover_click_enabled: bool = false
var run_clicks: int = 0
var run_fossils_dug: int = 0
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
	reset_run_values_only(run_seed)


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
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
		var rate: float = float(assigned) * speed_mult * (1.5 if has_golem else 1.0)
		if kind == &"market" and has_perk(&"market_boost"):
			rate *= 1.45
		var prog: float = _f(bld["progress"]) + delta * rate
		if prog >= cycle:
			if kind == &"market":
				if _run_market_sale():
					prog -= cycle
					changed = true
				else:
					prog = cycle
			else:
				if _try_run_recipe(def, bld):
					prog -= cycle
					changed = true
				else:
					prog = cycle
		bld["progress"] = prog

	# 5. Challenge checks
	_check_challenges()

	# 6. Autosave every 2 minutes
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
	if has_perk(&"click_boost_1"):
		power += 1
	if has_perk(&"click_boost_2"):
		power += 2
	if has_blessing(&"swift_hands"):
		power = ceili(float(power) * 1.35)
	if has_artifact(&"grand_cookie"):
		power *= 2
	return maxi(1, power)


func get_double_drop_chance() -> float:
	var chance: float = 0.10 * _f(gold_upgrades.get(&"double_drop", 0))
	if has_artifact(&"lucky_dice"):
		chance += 0.20
	if has_blessing(&"double_yield"):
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
	if stage >= 9:
		mult *= 1.40
	return mult


func get_export_value_multiplier() -> float:
	var mult: float = 1.0 + 0.18 * _f(gold_upgrades.get(&"export_value", 0))
	if has_perk(&"export_mastery"):
		mult *= 1.30
	if has_blessing(&"golden_tide"):
		mult *= 1.25
	if stage >= 8:
		mult *= 1.25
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
			cap += h + extra_per_house
	return cap


func get_comfort() -> float:
	var total: float = extra_comfort_bonus
	var extra_per_house: float = 1.5 if has_artifact(&"no_trespassing") else 0.0
	for bld: Dictionary in buildings:
		var def: Dictionary = ClickyCatalog.BUILDINGS[bld["kind"]]
		total += _f(def["comfort"])
		if _i(def["housing"]) > 0:
			total += extra_per_house
	if has_blessing(&"cozy_village"):
		total += 4.0
	return total


func get_ruin_spawn_count() -> int:
	var count: int = 2
	if has_perk(&"extra_ruins"):
		count += 2
	if has_artifact(&"broken_fossil"):
		count += 1
	if stage >= 8:
		count += 1
	return count


func get_resource(res_id: StringName) -> int:
	return _i(resources.get(res_id, 0))


func add_resource(res_id: StringName, amount: int) -> void:
	if amount == 0:
		return
	resources[res_id] = maxi(0, get_resource(res_id) + amount)
	if res_id == &"fossils" and amount > 0:
		unopened_fossils += amount
		run_fossils_dug += amount
	state_changed.emit()


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	total_gold_lifetime += amount
	state_changed.emit()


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


# === Buildings & Production ===

func can_build(kind: StringName) -> bool:
	var def: Dictionary = ClickyCatalog.BUILDINGS.get(kind, {})
	if def.is_empty():
		return false
	if stage < _i(def["stage"]):
		return false
	var dcost: Dictionary = def["cost"]
	return can_afford(_i(def["gold"]), dcost)


func place_building(kind: StringName, world_pos: Vector2) -> Dictionary:
	if not can_build(kind):
		return {}
	var def: Dictionary = ClickyCatalog.BUILDINGS[kind]
	var scost: Dictionary = def["cost"]
	if not spend(_i(def["gold"]), scost):
		return {}
	var rec: Dictionary = {
		"id": _next_entity_id,
		"kind": kind,
		"pos_x": world_pos.x,
		"pos_y": world_pos.y,
		"progress": 0.0,
	}
	_next_entity_id += 1
	buildings.append(rec)
	var rep_gain: int = _i(def["rep"])
	if rep_gain > 0:
		reputation += rep_gain
	state_changed.emit()
	return rec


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
	for k: Variant in outputs.keys():
		var rid: StringName = _sn(k)
		var amt: int = _i(outputs[k])
		if _rng.randf() < get_double_drop_chance():
			amt *= 2
		resources[rid] = get_resource(rid) + amt
		var rdef_o: Dictionary = ClickyCatalog.RESOURCES.get(rid, {})
		var col: Color = rdef_o.get("color", Color.WHITE)
		floating_text.emit(pos, "+%d %s" % [amt, ClickyCatalog.RESOURCES[rid]["name"]], col)
	return true


func _run_market_sale() -> bool:
	var rid: StringName = market_sell_resource
	if get_resource(rid) <= 0:
		return false
	var unit_price: int = get_resource_sell_price(rid)
	if unit_price <= 0:
		return false
	var qty: int = mini(get_resource(rid), 3)
	resources[rid] = get_resource(rid) - qty
	var earned: int = qty * unit_price
	add_gold(earned)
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
		&"tools", &"pearls", &"cider", &"berry_pie", &"iron_ingots", &"amber",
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
		notice.emit("Artifact slots full! Unlock more in Meta Tree.")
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
				var staffed: int = 0
				for w: Dictionary in workers:
					if _s(w["target_kind"]) != "":
						staffed += 1
				done = staffed >= 6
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
		if done:
			completed_challenges.append(cid)
			var rep_gain: int = _i(ClickyCatalog.get_challenge(cid)["rep"])
			reputation += rep_gain
			challenge_completed.emit(cid, rep_gain)
			notice.emit("Challenge Complete: %s (+%d Rep)!" % [ClickyCatalog.get_challenge(cid)["name"], rep_gain])
			state_changed.emit()


# === Prestige / Set Sail to New Procedural Island ===

func set_sail_to_new_island(new_seed: int = -1) -> void:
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
	run_clicks = 0
	run_fossils_dug = 0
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


# === Save / Load Persistence ===

func to_save_dict() -> Dictionary:
	var res_out: Dictionary = {}
	for k: Variant in resources.keys():
		res_out[_s(k)] = _i(resources[k])
	var upg_out: Dictionary = {}
	for k: Variant in gold_upgrades.keys():
		upg_out[_s(k)] = _i(gold_upgrades[k])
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
		})
	return {
		"version": 1,
		"reputation": reputation,
		"unlocked_perks": _to_str_array(unlocked_perks),
		"unopened_fossils": unopened_fossils,
		"owned_artifacts": _to_str_array(owned_artifacts),
		"equipped_artifacts": _to_str_array(equipped_artifacts),
		"completed_challenges": _to_str_array(completed_challenges),
		"best_stage": best_stage,
		"islands_settled": islands_settled,
		"total_gold_lifetime": total_gold_lifetime,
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
		"run_clicks": run_clicks,
		"run_fossils_dug": run_fossils_dug,
		"hired_workers_count": hired_workers_count,
		"hired_before_town2": hired_before_town2,
		"extra_housing_bonus": extra_housing_bonus,
		"extra_comfort_bonus": extra_comfort_bonus,
		"buildings": bld_out,
		"workers": workers,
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
	run_clicks = _i(data.get("run_clicks", 0))
	run_fossils_dug = _i(data.get("run_fossils_dug", 0))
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
		})
	workers.clear()
	for w_var: Variant in data.get("workers", []):
		var w: Dictionary = w_var
		workers.append({
			"id": _i(w["id"]),
			"is_golem": w.get("is_golem", false) == true,
			"target_kind": _s(w.get("target_kind", "")),
			"target_id": _i(w.get("target_id", -1)),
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
