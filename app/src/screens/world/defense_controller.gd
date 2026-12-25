class_name DefenseController
extends Node2D
## Procedural BTD6-style coastal defense + live world events + juicy burst particles.
## Strictly typed for Godot warnings=2.

signal event_claimed(kind: StringName, pos: Vector2)
signal floating_text_requested(pos: Vector2, text: String, color: Color)
## The player clicked a placed tower, so its menu should open.
signal tower_clicked(tower_id: int)

const BASE_HP_MAX: int = 10
const PATH_COLOR: Color = Color("#e8d49c", 0.34)
const PATH_WARN_COLOR: Color = Color("#ff8844", 0.52)


class EnemyObj:
	var kind: StringName
	var pos: Vector2
	var wp: int
	var hp: float
	var max_hp: float
	var speed: float
	var slow_time: float = 0.0
	var stun_time: float = 0.0
	var armor: float = 0.0
	var regen: float = 0.0
	var splits: int = 0
	var gold: int = 1
	var xp: int = 1
	var gems: int = 0
	var is_boss: bool = false
	var color: Color = Color.WHITE
	var radius: float = 5.0
	var flash: float = 0.0
	var phasing: bool = false


class ProjObj:
	var kind: StringName
	var pos: Vector2
	var target_idx: int
	var target_pos: Vector2
	var speed: float
	var damage: float
	var splash: float
	var slow_time: float
	var armor_pierce: bool = false
	var pierce: int = 1
	var color: Color


class RingObj:
	var pos: Vector2
	var radius: float
	var color: Color
	var life: float
	var max_life: float


class BoltObj:
	var a: Vector2
	var b: Vector2
	var life: float


class ParticleObj:
	var pos: Vector2
	var vel: Vector2
	var life: float
	var max_life: float
	var color: Color
	var size: float


class EventObj:
	var kind: StringName
	var pos: Vector2
	var vel: Vector2
	var life: float
	var bob: float


var state: ClickyState
var ecosystem: Node = null
var center_pos: Vector2 = Vector2(680, 420)
var wave_active: bool = false
var wave_number: int = 0
var base_hp: int = BASE_HP_MAX
var placing_tower_kind: StringName = &""

var _path_points: Array[Vector2] = []
var _spawn_queue: Array[Dictionary] = []
var _spawn_timer: float = 0.0
var _auto_wave_timer: float = 0.0
var _event_spawn_timer: float = 22.0
var _enemies: Array[EnemyObj] = []
var _projectiles: Array[ProjObj] = []
var _lightning: Array[BoltObj] = []
var _rings: Array[RingObj] = []
var _particles: Array[ParticleObj] = []
var _events: Array[EventObj] = []
var _tower_cooldowns: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _mouse_world: Vector2 = Vector2.ZERO
var _time: float = 0.0


func _ready() -> void:
	z_index = 12
	_rng.randomize()


func setup(p_state: ClickyState, p_center: Vector2) -> void:
	state = p_state
	set_camp_center(p_center)


func set_camp_center(p_center: Vector2) -> void:
	center_pos = p_center
	# Runs along the dry coastal terrace flanking the southern starter tent
	_path_points = [
		center_pos + Vector2(158, -12),
		center_pos + Vector2(114, -12),
		center_pos + Vector2(114, -64),
		center_pos + Vector2(54, -64),
		center_pos + Vector2(54, -18),
		center_pos + Vector2(16, -18),
		center_pos + Vector2(0, 0),
	]


func trigger_rally_effect() -> void:
	var r := RingObj.new()
	r.pos = center_pos
	r.radius = 180.0
	r.color = Color("#ffd54f")
	r.life = 0.55
	r.max_life = 0.55
	_rings.append(r)
	spawn_burst(center_pos, Color("#ffe85c"), 20)
	for e: EnemyObj in _enemies:
		e.stun_time = maxf(e.stun_time, 1.35)
		e.flash = 0.14
	floating_text_requested.emit(center_pos + Vector2(0, -44), "RALLY HORN! OVERDRIVE!", Color("#ffd54f"))


func start_next_wave() -> bool:
	if state == null or wave_active:
		return false
	wave_number = state.current_wave + 1
	wave_active = true
	base_hp = state.get_base_hp_max()
	_spawn_queue = EndgameCatalog.wave_enemy_plan(wave_number, state.ascension_level)
	var hp_mult: float = state.get_wave_hp_mult()
	if hp_mult != 1.0:
		for entry: Dictionary in _spawn_queue:
			var entry_scale: float = entry["hp_scale"]
			entry["hp_scale"] = entry_scale * hp_mult
	_spawn_timer = 0.25
	state.notice.emit("Wave %d incoming! (%d raiders)" % [wave_number, _spawn_queue.size()])
	queue_redraw()
	return true


func start_placing_tower(kind: StringName) -> void:
	placing_tower_kind = kind
	queue_redraw()


func cancel_placing_tower() -> void:
	placing_tower_kind = &""
	queue_redraw()


func is_placing_tower() -> bool:
	return placing_tower_kind != &""


## The id of the tower under `world_pos`, or -1 when there is none.
func tower_at(world_pos: Vector2, radius: float = 24.0) -> int:
	if state == null:
		return -1
	for t: Dictionary in state.towers:
		var tx: float = t["pos_x"]
		var ty: float = t["pos_y"]
		if Vector2(tx, ty).distance_to(world_pos) <= radius:
			var found: int = t["id"]
			return found
	return -1


func get_enemy_count() -> int:
	return _enemies.size() + _spawn_queue.size()


func get_event_count() -> int:
	return _events.size()


func spawn_world_event(forced_kind: StringName = &"") -> Dictionary:
	var kind: StringName = forced_kind
	if kind == &"":
		var season_now: StringName = state.get_current_season() if state != null else &"summer"
		var roll: float = _rng.randf()
		if season_now == &"spring":
			if roll < 0.30:
				kind = &"meteor"
			elif roll < 0.54:
				kind = &"beetle"
			elif roll < 0.78:
				kind = &"bloom"
			else:
				kind = &"bottle"
		elif season_now == &"autumn":
			if roll < 0.30:
				kind = &"meteor"
			elif roll < 0.52:
				kind = &"beetle"
			elif roll < 0.80:
				kind = &"harvest"
			else:
				kind = &"bottle"
		elif roll < 0.42:
			kind = &"meteor"
		elif roll < 0.74:
			kind = &"beetle"
		else:
			kind = &"bottle"
	var angle: float = _rng.randf_range(0.0, TAU)
	var dist: float = _rng.randf_range(38.0, 96.0)
	var pos: Vector2 = center_pos + Vector2(cos(angle) * dist, sin(angle) * dist)
	var ev := EventObj.new()
	ev.kind = kind
	ev.pos = pos
	ev.vel = Vector2(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-14.0, 14.0)) if kind == &"beetle" else Vector2.ZERO
	ev.life = 16.0 if kind == &"beetle" else 34.0
	ev.bob = _rng.randf_range(0.0, TAU)
	_events.append(ev)
	spawn_burst(pos, Color("#ffaa44") if kind == &"meteor" else (Color("#ff9ecb") if kind == &"bloom" else (Color("#e8a83c") if kind == &"harvest" else Color("#7ef5ff"))), 10)
	var msg: String = "Falling Star landed!" if kind == &"meteor" else ("Golden Beetle spotted!" if kind == &"beetle" else ("Spring Bloom opened!" if kind == &"bloom" else ("Harvest Bounty gathered!" if kind == &"harvest" else "Treasure Bottle washed up!")))
	floating_text_requested.emit(pos + Vector2(0, -16), msg, Color("#ffe27a"))
	return {"kind": kind, "pos": pos}


func try_claim_event_near(world_pos: Vector2, radius: float = 28.0) -> bool:
	for i: int in range(_events.size() - 1, -1, -1):
		if _events[i].pos.distance_to(world_pos) <= radius:
			_claim_event_index(i)
			return true
	return false


func spawn_burst(pos: Vector2, color: Color, count: int = 8) -> void:
	for _i: int in count:
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(18.0, 62.0)
		var p := ParticleObj.new()
		p.pos = pos
		p.vel = Vector2(cos(ang) * spd, sin(ang) * spd - 12.0)
		p.life = _rng.randf_range(0.28, 0.58)
		p.max_life = 0.58
		p.color = color
		p.size = _rng.randf_range(2.0, 3.6)
		_particles.append(p)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_world = get_global_mouse_position()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and placing_tower_kind != &"":
			cancel_placing_tower()
			get_viewport().set_input_as_handled()
			return
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var click_pos: Vector2 = get_global_mouse_position()
			if placing_tower_kind != &"":
				if state != null and not state.place_tower(placing_tower_kind, click_pos).is_empty():
					spawn_burst(click_pos, Color("#ffd56a"), 12)
					floating_text_requested.emit(click_pos + Vector2(0, -18), "%s Built!" % str(EndgameCatalog.TOWERS[placing_tower_kind]["name"]), Color("#ffd56a"))
					cancel_placing_tower()
				else:
					floating_text_requested.emit(click_pos + Vector2(0, -12), "Need Gold/Resources!", Color("#ff6e6e"))
				get_viewport().set_input_as_handled()
				return
			if try_claim_event_near(click_pos, 26.0):
				get_viewport().set_input_as_handled()
				return
			var hit_tower: int = tower_at(click_pos)
			if hit_tower >= 0:
				tower_clicked.emit(hit_tower)
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	_mouse_world = get_global_mouse_position()
	if state == null:
		return

	var magnet_bonus: float = 1.0 + float(state.get_gem_upgrade_level(&"meteor_magnet")) * 0.25
	_event_spawn_timer -= delta * magnet_bonus
	if _event_spawn_timer <= 0.0 and _events.size() < 2:
		spawn_world_event()
		_event_spawn_timer = _rng.randf_range(26.0, 44.0)

	for i: int in range(_events.size() - 1, -1, -1):
		var ev: EventObj = _events[i]
		ev.life -= delta
		ev.bob += delta * 4.2
		if ev.kind == &"beetle":
			ev.pos += ev.vel * delta
			if ev.pos.distance_to(center_pos) > 110.0:
				ev.vel = (center_pos - ev.pos).normalized() * 20.0
		if ev.life <= 0.0:
			_events.remove_at(i)

	if wave_active:
		if not _spawn_queue.is_empty():
			_spawn_timer -= delta
			if _spawn_timer <= 0.0:
				var next_e: Dictionary = _spawn_queue.pop_front()
				var e_kind: StringName = next_e["kind"]
				var e_scale: float = next_e["hp_scale"]
				var e_affix: StringName = StringName(str(next_e.get("affix", "")))
				_spawn_enemy(e_kind, e_scale, e_affix)
				_spawn_timer = maxf(0.28, 0.72 - float(wave_number) * 0.015)
		_update_enemies(delta)
		_update_towers(delta)
		_update_projectiles(delta)
		if _spawn_queue.is_empty() and _enemies.is_empty() and wave_active:
			wave_active = false
			var res: Dictionary = state.record_wave_clear(wave_number)
			var rg: int = res["gold"]
			var rge: int = res["gems"]
			spawn_burst(center_pos, Color("#ffd54f"), 18)
			floating_text_requested.emit(center_pos + Vector2(0, -48), "WAVE %d CLEAR! +%dg +%d★" % [wave_number, rg, rge], Color("#ffd54f"))
			_auto_wave_timer = 2.6
	else:
		# Between waves, towers still protect villagers & buildings against night monsters!
		if ecosystem != null and ecosystem.has_method(&"get_monster_count"):
			var mc_v: Variant = ecosystem.call(&"get_monster_count")
			var mcount: int = mc_v if mc_v is int else 0
			if mcount > 0 or not _projectiles.is_empty():
				_update_towers(delta)
				_update_projectiles(delta)
		if state.auto_wave:
			_auto_wave_timer -= delta
			if _auto_wave_timer <= 0.0:
				start_next_wave()

	for i: int in range(_lightning.size() - 1, -1, -1):
		_lightning[i].life -= delta
		if _lightning[i].life <= 0.0:
			_lightning.remove_at(i)
	for i: int in range(_rings.size() - 1, -1, -1):
		_rings[i].life -= delta
		if _rings[i].life <= 0.0:
			_rings.remove_at(i)
	for i: int in range(_particles.size() - 1, -1, -1):
		var p: ParticleObj = _particles[i]
		p.life -= delta
		p.vel.y += 95.0 * delta
		p.pos += p.vel * delta
		if p.life <= 0.0:
			_particles.remove_at(i)

	queue_redraw()


func _claim_event_index(idx: int) -> void:
	var ev: EventObj = _events[idx]
	_events.remove_at(idx)
	var kind: StringName = ev.kind
	var pos: Vector2 = ev.pos
	var bonus_fossil: bool = false
	var gold_amt: int = 35 + wave_number * 6 + state.stage * 10
	var gem_amt: int = 1
	var xp_amt: int = 24
	if kind == &"meteor":
		gold_amt = roundi(float(gold_amt) * 1.45)
		gem_amt = 2
		xp_amt = 34
		bonus_fossil = _rng.randf() < (0.28 + float(state.get_gem_upgrade_level(&"fossil_fortune")) * 0.08)
		state.add_resource(&"iron_ore" if state.stage >= 4 else &"stone", 6 + state.stage * 2)
		spawn_burst(pos, Color("#ffaa44"), 16)
	elif kind == &"beetle":
		gem_amt = 3
		xp_amt = 40
		for _h: int in 4:
			state.register_hit(false)
		spawn_burst(pos, Color("#ffe85c"), 18)
	elif kind == &"bloom":
		state.add_resource(&"honey", 10 + state.stage)
		state.add_resource(&"berries", 8 + state.stage * 2)
		gem_amt = 2
		xp_amt = 30
		spawn_burst(pos, Color("#ff9ecb"), 16)
	elif kind == &"harvest":
		state.add_resource(&"wheat", 12 + state.stage * 2)
		state.add_resource(&"berries", 6 + state.stage)
		gem_amt = 1
		xp_amt = 26
		spawn_burst(pos, Color("#e8a83c"), 16)
	else:
		state.add_resource(&"berries", 8 + state.stage * 2)
		gem_amt = 2
		spawn_burst(pos, Color("#7ef5ff"), 14)

	state.record_event_collected(gold_amt, gem_amt, xp_amt, bonus_fossil)
	var label: String = "+%dg  +%d★" % [gold_amt, gem_amt] + ("  +1 Fossil!" if bonus_fossil else "")
	floating_text_requested.emit(pos + Vector2(0, -18), label, Color("#ffe85c"))
	event_claimed.emit(kind, pos)


func _spawn_enemy(kind: StringName, hp_scale: float, affix: StringName = &"") -> void:
	var def: Dictionary = EndgameCatalog.RAIDER_TYPES[kind]
	var base_hp_f: float = def["hp"]
	var spd_f: float = def["speed"]
	var arm_f: float = def.get("armor", 0.0)
	var reg_f: float = def.get("regen", 0.0)
	var spl_i: int = def.get("splits", 0)
	var g_i: int = def["gold"]
	var xp_i: int = def["xp"]
	var gem_i: int = def.get("gems", 0)
	var boss_b: bool = def.get("is_boss", false)
	var col_c: Color = def["color"]
	var rad_f: float = def["radius"]
	var e := EnemyObj.new()
	e.kind = kind
	e.pos = _path_points[0]
	e.wp = 1
	e.max_hp = base_hp_f * hp_scale
	e.speed = spd_f
	e.armor = arm_f
	e.regen = reg_f
	if affix == &"swift":
		e.speed = spd_f * 1.25
		e.max_hp *= 0.85
	elif affix == &"armored":
		e.armor = arm_f + 0.20
	elif affix == &"regen":
		e.regen = reg_f + (3.0 + 3.0 * hp_scale)
	elif affix == &"giant":
		e.max_hp *= 1.70
		e.speed = spd_f * 0.80
		rad_f *= 1.30
		gem_i += 2
	elif affix == &"phasing":
		e.phasing = true
		e.speed = spd_f * 1.10
		e.max_hp *= 0.90
	elif affix == &"brooding":
		spl_i = maxi(spl_i, 1)
	e.hp = e.max_hp
	e.splits = spl_i
	e.gold = g_i
	e.xp = xp_i
	e.gems = gem_i
	e.is_boss = boss_b
	e.color = col_c
	e.radius = rad_f
	_enemies.append(e)


func _update_enemies(delta: float) -> void:
	var winter_active: bool = state != null and state.get_current_season() == &"winter"
	for i: int in range(_enemies.size() - 1, -1, -1):
		var e: EnemyObj = _enemies[i]
		if e.slow_time > 0.0:
			e.slow_time = maxf(0.0, e.slow_time - delta)
		if e.stun_time > 0.0:
			e.stun_time = maxf(0.0, e.stun_time - delta)
		if e.flash > 0.0:
			e.flash = maxf(0.0, e.flash - delta)
		if e.regen > 0.0 and e.slow_time <= 0.0 and e.hp < e.max_hp:
			e.hp = minf(e.max_hp, e.hp + e.regen * delta)
		var slow_mult: float = 0.40 if winter_active else 0.52
		var spd: float = 0.0 if e.stun_time > 0.0 else (e.speed * (slow_mult if e.slow_time > 0.0 else 1.0))
		if e.wp >= _path_points.size():
			_enemies.remove_at(i)
			base_hp -= 3 if e.is_boss else 1
			spawn_burst(center_pos, Color("#ff4d4d"), 10)
			if base_hp <= 0:
				wave_active = false
				_spawn_queue.clear()
				_enemies.clear()
				_projectiles.clear()
				state.notice.emit("Wave %d breached camp! Upgrade towers & try again." % wave_number)
				return
			continue
		var target: Vector2 = _path_points[e.wp]
		var diff: Vector2 = target - e.pos
		var step_dist: float = spd * delta
		if diff.length() <= step_dist:
			e.pos = target
			e.wp += 1
		else:
			e.pos += diff.normalized() * step_dist


func _update_towers(delta: float) -> void:
	var overclock: float = state.get_tower_overclock_mult()
	var range_mult: float = state.get_tower_range_mult()
	var is_spring: bool = state.get_current_season() == &"spring"
	var is_summer: bool = state.get_current_season() == &"summer"
	var is_winter: bool = state.get_current_season() == &"winter"
	# Collect Sun Beacon buffs (position + buff fraction, War Aura path included)
	var beacons: Array[Dictionary] = []
	for bt: Dictionary in state.towers:
		if bt["kind"] == &"beacon":
			var bx: float = bt["pos_x"]
			var by: float = bt["pos_y"]
			var bdef: Dictionary = EndgameCatalog.TOWERS[&"beacon"]
			var blvl_b: int = bt["level"]
			var bstats: Dictionary = EndgameCatalog.get_tower_path_stats(&"beacon", StringName(str(bt.get("path", ""))), blvl_b)
			var baura: float = bdef.get("aura_buff", 0.18)
			var badd: float = bstats.get("aura_add", 0.0)
			var bbuff: float = 1.0 + baura + badd
			beacons.append({"pos": Vector2(bx, by), "buff": bbuff})
	for t: Dictionary in state.towers:
		var tid: int = t["id"]
		var raw_cd: float = _tower_cooldowns.get(tid, 0.0)
		var cd: float = raw_cd - delta
		if cd > 0.0:
			_tower_cooldowns[tid] = cd
			continue
		var kind: StringName = t["kind"]
		var lvl: int = t["level"]
		var tmode: StringName = StringName(str(t.get("target_mode", "first")))
		var def: Dictionary = EndgameCatalog.TOWERS[kind]
		var tx: float = t["pos_x"]
		var ty: float = t["pos_y"]
		var tpos := Vector2(tx, ty)
		var pstats: Dictionary = EndgameCatalog.get_tower_path_stats(kind, StringName(str(t.get("path", ""))), lvl)
		var ps_dmg: float = pstats["dmg"]
		var ps_rate: float = pstats["rate"]
		var ps_range: float = pstats["range"]
		var ps_splash: float = pstats["splash"]
		var ps_slow: float = pstats["slow_time_add"]
		var ps_chains: int = pstats["chains_add"]
		var ps_pierce: int = pstats["pierce_add"]
		var base_range: float = def["range"]
		var rng_dist: float = (base_range + float(lvl - 1) * 12.0) * range_mult * ps_range
		var target_idx: int = _find_target_enemy(tpos, rng_dist, tmode)
		var beacon_buff: float = 1.0
		if kind != &"beacon":
			for binfo: Dictionary in beacons:
				var bpos2: Vector2 = binfo["pos"]
				if tpos.distance_to(bpos2) <= 128.0:
					var bbuff2: float = binfo["buff"]
					beacon_buff = maxf(beacon_buff, bbuff2)
		var base_dmg: float = def["damage"]
		var base_rate: float = def["fire_rate"]
		var dmg: float = base_dmg * pow(1.38, float(lvl - 1)) * overclock * ps_dmg
		if kind == &"beacon" and is_summer:
			dmg *= 1.15
		if kind == &"hive" and is_spring:
			dmg *= 1.25
		if kind == &"frost":
			dmg *= state.get_temperament_frost_mult()
			if is_winter:
				dmg *= 1.25
		var rate: float = base_rate * (1.0 + float(lvl - 1) * 0.14) * overclock * beacon_buff * ps_rate
		if target_idx < 0:
			if _try_fire_at_ecosystem_monster(tpos, rng_dist, kind, dmg, def, is_winter, tmode, ps_slow, ps_splash):
				_tower_cooldowns[tid] = 1.0 / maxf(0.15, rate)
			else:
				_tower_cooldowns[tid] = 0.0
			continue
		_tower_cooldowns[tid] = 1.0 / maxf(0.15, rate)
		if kind == &"tesla":
			var ch: int = def["chains"]
			_fire_tesla(tpos, target_idx, dmg, ch + floori(float(lvl) / 2.0) + ps_chains)
		elif kind == &"beacon":
			var b := BoltObj.new()
			b.a = tpos + Vector2(0, -18)
			b.b = _enemies[target_idx].pos
			b.life = 0.18
			_lightning.append(b)
			_damage_enemy(target_idx, dmg, true)
		else:
			var pr := ProjObj.new()
			pr.kind = kind
			pr.pos = tpos + Vector2(0, -10)
			pr.target_idx = target_idx
			pr.target_pos = _enemies[target_idx].pos
			pr.speed = 290.0 if kind == &"ballista" else (210.0 if kind == &"arrow" else (175.0 if kind == &"hive" else 165.0))
			pr.damage = dmg
			var spl_base: float = def.get("splash", 0.0)
			pr.splash = (spl_base + float(lvl - 1) * 4.0) * ps_splash
			var sl_time: float = def.get("slow_time", 0.0)
			if is_winter and sl_time > 0.0:
				sl_time += 1.0
			pr.slow_time = sl_time + ps_slow
			pr.armor_pierce = def.get("armor_pierce", false)
			var p_cnt: int = def.get("pierce", 1)
			pr.pierce = p_cnt + ps_pierce
			var acc_col: Color = def["accent"]
			pr.color = acc_col
			_projectiles.append(pr)


func _try_fire_at_ecosystem_monster(
	tpos: Vector2,
	rng_dist: float,
	kind: StringName,
	dmg: float,
	def: Dictionary,
	is_winter: bool,
	tmode: StringName,
	slow_add: float = 0.0,
	splash_mult: float = 1.0
) -> bool:
	if ecosystem == null or not ecosystem.has_method(&"get_tower_targets"):
		return false
	var raw_list: Variant = ecosystem.call(&"get_tower_targets")
	if not (raw_list is Array):
		return false
	var list: Array = raw_list
	var best_id: int = -1
	var best_pos: Vector2 = Vector2.ZERO
	var best_score: float = -999999.0
	for item: Variant in list:
		if not (item is Dictionary):
			continue
		var d_item: Dictionary = item
		var mpos: Vector2 = d_item["pos"]
		var dist: float = tpos.distance_to(mpos)
		if dist > rng_dist:
			continue
		var mhp: float = d_item["max_hp"]
		var score: float = mhp * 10.0 if tmode == &"strong" else -dist
		if score > best_score:
			best_score = score
			best_id = d_item["id"]
			best_pos = mpos
	if best_id < 0:
		return false
	var acc_col: Color = def["accent"]
	var b := BoltObj.new()
	b.a = tpos + Vector2(0, -14)
	b.b = best_pos
	b.life = 0.15
	_lightning.append(b)
	var slow_t: float = def.get("slow_time", 0.0)
	if is_winter and slow_t > 0.0:
		slow_t += 1.0
	slow_t += slow_add
	var ap: bool = def.get("armor_pierce", false) or kind == &"beacon"
	ecosystem.call(&"damage_monster_by_id", best_id, dmg, ap, slow_t)
	if kind == &"cannon":
		var splash_r: float = def.get("splash", 34.0) * splash_mult
		var r := RingObj.new()
		r.pos = best_pos
		r.radius = splash_r
		r.color = acc_col
		r.life = 0.22
		r.max_life = 0.22
		_rings.append(r)
		spawn_burst(best_pos, acc_col, 7)
	elif kind == &"hive":
		var hr := RingObj.new()
		hr.pos = best_pos
		hr.radius = 18.0
		hr.color = Color("#ffe27a")
		hr.life = 0.20
		hr.max_life = 0.20
		_rings.append(hr)
		spawn_burst(best_pos, acc_col, 6)
	elif kind == &"frost":
		var rr := RingObj.new()
		rr.pos = best_pos
		rr.radius = 20.0
		rr.color = Color("#7ef5ff")
		rr.life = 0.20
		rr.max_life = 0.20
		_rings.append(rr)
	else:
		spawn_burst(best_pos, acc_col, 4)
	return true


func _find_target_enemy(origin: Vector2, max_range: float, mode: StringName) -> int:
	var best_idx: int = -1
	var best_score: float = -999999.0
	for i: int in _enemies.size():
		var e: EnemyObj = _enemies[i]
		var d: float = origin.distance_to(e.pos)
		if d <= max_range:
			var score: float = float(e.wp) * 1000.0 - d
			if mode == &"strong":
				score = e.max_hp * 10.0 + float(e.wp)
			elif mode == &"close":
				score = -d
			elif mode == &"last":
				score = -float(e.wp) * 1000.0 - d
			if score > best_score:
				best_score = score
				best_idx = i
	return best_idx


func _fire_tesla(origin: Vector2, start_idx: int, dmg: float, chains: int) -> void:
	var hit: Array[int] = []
	var prev_pos: Vector2 = origin + Vector2(0, -14)
	var cur_idx: int = start_idx
	for _c: int in chains:
		if cur_idx < 0 or cur_idx >= _enemies.size():
			break
		var epos: Vector2 = _enemies[cur_idx].pos
		var b := BoltObj.new()
		b.a = prev_pos
		b.b = epos
		b.life = 0.16
		_lightning.append(b)
		hit.append(cur_idx)
		prev_pos = epos
		var next_idx: int = -1
		var best_d: float = 82.0
		for j: int in _enemies.size():
			if j in hit:
				continue
			var d: float = epos.distance_to(_enemies[j].pos)
			if d < best_d:
				best_d = d
				next_idx = j
		cur_idx = next_idx
	hit.sort()
	for k: int in range(hit.size() - 1, -1, -1):
		_damage_enemy(hit[k], dmg * (0.90 if k > 0 else 1.0))


func _update_projectiles(delta: float) -> void:
	for i: int in range(_projectiles.size() - 1, -1, -1):
		var pr: ProjObj = _projectiles[i]
		if pr.target_idx >= 0 and pr.target_idx < _enemies.size():
			pr.target_pos = _enemies[pr.target_idx].pos
		var diff: Vector2 = pr.target_pos - pr.pos
		var step: float = pr.speed * delta
		if diff.length() <= step + 3.0:
			if pr.kind == &"cannon" or pr.splash > 0.0:
				var r := RingObj.new()
				r.pos = pr.target_pos
				r.radius = pr.splash
				r.color = Color("#ff9944") if pr.kind == &"cannon" else Color("#ffe27a")
				r.life = 0.25
				r.max_life = 0.25
				_rings.append(r)
				spawn_burst(pr.target_pos, Color("#ffaa44") if pr.kind == &"cannon" else Color("#ffd75e"), 8)
				for j: int in range(_enemies.size() - 1, -1, -1):
					if pr.target_pos.distance_to(_enemies[j].pos) <= pr.splash:
						if pr.slow_time > 0.0 and not _enemies[j].phasing:
							_enemies[j].slow_time = pr.slow_time
						_damage_enemy(j, pr.damage)
			else:
				if pr.target_idx >= 0 and pr.target_idx < _enemies.size():
					if pr.slow_time > 0.0 and not _enemies[pr.target_idx].phasing:
						_enemies[pr.target_idx].slow_time = pr.slow_time
						var rr := RingObj.new()
						rr.pos = pr.target_pos
						rr.radius = 18.0
						rr.color = Color("#7ef5ff")
						rr.life = 0.22
						rr.max_life = 0.22
						_rings.append(rr)
					_damage_enemy(pr.target_idx, pr.damage, pr.armor_pierce)
					if pr.kind == &"ballista" and pr.pierce > 1:
						for j: int in range(_enemies.size() - 1, -1, -1):
							if j != pr.target_idx and pr.target_pos.distance_to(_enemies[j].pos) <= 34.0:
								_damage_enemy(j, pr.damage * 0.72, true)
								break
			_projectiles.remove_at(i)
		else:
			pr.pos += diff.normalized() * step


func _damage_enemy(idx: int, raw_dmg: float, armor_pierce: bool = false) -> void:
	if idx < 0 or idx >= _enemies.size():
		return
	var e: EnemyObj = _enemies[idx]
	var eff_armor: float = 0.0 if armor_pierce else e.armor
	e.hp -= raw_dmg * (1.0 - eff_armor)
	e.flash = 0.09
	if e.hp <= 0.0:
		var epos: Vector2 = e.pos
		var ewp: int = e.wp
		var esplit: int = e.splits
		var is_boss: bool = e.is_boss
		var g: int = e.gold
		var xp: int = e.xp
		var gems: int = e.gems
		var col: Color = e.color
		_enemies.remove_at(idx)
		if esplit > 0:
			for s_i: int in esplit:
				_spawn_enemy(&"scout", pow(1.12, float(maxi(0, wave_number - 1))))
				var spawned: EnemyObj = _enemies[_enemies.size() - 1]
				spawned.pos = epos + Vector2(float(s_i * 10 - 5), 0.0)
				spawned.wp = ewp
		state.register_hit(false)
		if e.kind == &"elder_kraken":
			state.elder_kills += 1
		state.record_kill(is_boss, g, xp, gems)
		spawn_burst(epos, Color("#ffe85c") if is_boss else col, 18 if is_boss else 7)
		floating_text_requested.emit(
			epos + Vector2(0, -10),
			"+%dg ★%d" % [g, gems] if is_boss else "+%dg" % g,
			Color("#ffe85c") if is_boss else Color("#fff2b0")
		)


func _draw() -> void:
	if wave_active or placing_tower_kind != &"" or (state != null and not state.towers.is_empty()):
		var col: Color = PATH_WARN_COLOR if wave_active else PATH_COLOR
		for i: int in range(_path_points.size() - 1):
			draw_line(_path_points[i], _path_points[i + 1], col, 5.0 if wave_active else 3.0)
		if not _path_points.is_empty():
			draw_circle(_path_points[0], 7.0, Color("#e05c4d", 0.72))
			if wave_active:
				var boat_p: Vector2 = _path_points[0] + Vector2(18, sin(_time * 3.0) * 2.5)
				draw_rect(Rect2(boat_p + Vector2(-12, -4), Vector2(24, 9)), Color("#6e4228"))
				draw_rect(Rect2(boat_p + Vector2(-12, -4), Vector2(24, 9)), Color("#1e1816"), false, 1.2)
				draw_line(boat_p + Vector2(0, -4), boat_p + Vector2(0, -18), Color("#d9c2a3"), 2.0)
				draw_colored_polygon(PackedVector2Array([boat_p + Vector2(0, -17), boat_p + Vector2(-9, -8), boat_p + Vector2(0, -8)]), Color("#c93b4d"))

	if state != null:
		for t: Dictionary in state.towers:
			var kind: StringName = t["kind"]
			var lvl: int = t["level"]
			var def: Dictionary = EndgameCatalog.TOWERS[kind]
			var tx: float = t["pos_x"]
			var ty: float = t["pos_y"]
			var pos := Vector2(tx, ty)
			var base_col: Color = def["color"]
			var acc_col: Color = def["accent"]
			if kind == &"beacon":
				draw_circle(pos, 128.0, Color("#ffe85c", 0.05))
				draw_arc(pos, 128.0, 0.0, TAU, 36, Color("#ffe85c", 0.24), 1.0)
			draw_circle(pos + Vector2(0, 2), 11.0, Color(0, 0, 0, 0.28))
			draw_rect(Rect2(pos + Vector2(-9, -12), Vector2(18, 14)), base_col)
			draw_rect(Rect2(pos + Vector2(-9, -12), Vector2(18, 14)), Color("#1e1816"), false, 1.5)
			if kind == &"arrow":
				draw_rect(Rect2(pos + Vector2(-5, -18), Vector2(10, 7)), acc_col)
			elif kind == &"cannon":
				draw_circle(pos + Vector2(0, -10), 6.0, Color("#2f333a"))
				draw_rect(Rect2(pos + Vector2(-2, -17), Vector2(10, 4)), acc_col)
			elif kind == &"frost":
				draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -21), pos + Vector2(-6, -11), pos + Vector2(6, -11)]), acc_col)
			elif kind == &"ballista":
				draw_line(pos + Vector2(-10, -15), pos + Vector2(10, -15), acc_col, 2.5)
				draw_line(pos + Vector2(0, -21), pos + Vector2(0, -11), Color("#ffffff"), 2.0)
			elif kind == &"hive":
				draw_rect(Rect2(pos + Vector2(-7, -16), Vector2(14, 6)), acc_col)
				draw_rect(Rect2(pos + Vector2(-5, -21), Vector2(10, 5)), base_col.lightened(0.3))
				for bi: int in range(3):
					var bang: float = _time * 3.0 + float(bi) * TAU / 3.0
					draw_circle(pos + Vector2(cos(bang) * 12.0, -14.0 + sin(bang) * 4.0), 1.6, Color("#1b1519"))
			elif kind == &"beacon":
				draw_circle(pos + Vector2(0, -18), 6.0 + sin(_time * 5.0) * 1.0, Color("#fff5a8"))
				draw_circle(pos + Vector2(0, -18), 3.0, Color("#ffffff"))
			else:
				draw_circle(pos + Vector2(0, -17), 5.0, acc_col)
				draw_line(pos + Vector2(0, -12), pos + Vector2(0, -17), Color("#ffffff"), 2.0)
			for s: int in lvl:
				draw_rect(Rect2(pos + Vector2(-8.0 + float(s) * 3.6, 3.0), Vector2(2.6, 2.6)), Color("#ffd54f"))

	if placing_tower_kind != &"":
		var def: Dictionary = EndgameCatalog.TOWERS[placing_tower_kind]
		var r: float = def["range"]
		var pcol: Color = def["color"]
		draw_circle(_mouse_world, r, Color(0.9, 0.95, 1.0, 0.14))
		draw_arc(_mouse_world, r, 0.0, TAU, 32, Color("#ffd54f", 0.78), 1.5)
		draw_rect(Rect2(_mouse_world + Vector2(-9, -12), Vector2(18, 14)), pcol)

	for ev: EventObj in _events:
		var bob: float = sin(ev.bob) * 2.5
		if ev.kind == &"meteor":
			draw_circle(ev.pos + Vector2(0, 2), 10.0, Color("#ffaa44", 0.25 + 0.15 * sin(_time * 6.0)))
			draw_rect(Rect2(ev.pos + Vector2(-7, -9 + bob * 0.4), Vector2(14, 12)), Color("#ffd54f"))
			draw_rect(Rect2(ev.pos + Vector2(-4, -12 + bob * 0.4), Vector2(8, 5)), Color("#fff5cc"))
		elif ev.kind == &"bloom":
			draw_circle(ev.pos, 10.0, Color("#ff9ecb", 0.30 + 0.12 * sin(_time * 5.0)))
			for fi: int in range(5):
				var fang: float = float(fi) * TAU / 5.0 + _time * 0.7
				draw_circle(ev.pos + Vector2(cos(fang) * 5.0, -4.0 + bob * 0.5 + sin(fang) * 3.0), 2.6, Color("#ff77b7") if fi % 2 == 0 else Color("#ffd7ee"))
			draw_circle(ev.pos + Vector2(0, -4 + bob * 0.5), 2.2, Color("#ffe27a"))
		elif ev.kind == &"harvest":
			draw_circle(ev.pos, 10.0, Color("#e8a83c", 0.26 + 0.10 * sin(_time * 5.0)))
			for wi: int in range(5):
				var woff: float = float(wi - 2) * 4.0
				draw_rect(Rect2(ev.pos + Vector2(woff - 1.0, -10.0 + bob * 0.5), Vector2(2, 12)), Color("#e8c85a"))
				draw_circle(ev.pos + Vector2(woff, -11.0 + bob * 0.5), 1.8, Color("#f2d98c"))
		elif ev.kind == &"beetle":
			draw_circle(ev.pos, 8.0, Color("#ffe85c", 0.28))
			draw_circle(ev.pos + Vector2(0, -2 + bob * 0.5), 5.0, Color("#ffd54f"))
			draw_circle(ev.pos + Vector2(-2, -4 + bob * 0.5), 1.5, Color("#1d1610"))
		else:
			draw_circle(ev.pos, 8.0, Color("#7ef5ff", 0.26))
			draw_rect(Rect2(ev.pos + Vector2(-4, -9 + bob * 0.6), Vector2(8, 11)), Color("#7ef5ff"))
			draw_rect(Rect2(ev.pos + Vector2(-2, -12 + bob * 0.6), Vector2(4, 3)), Color("#b88342"))

	for e: EnemyObj in _enemies:
		var col: Color = Color.WHITE if e.flash > 0.0 else (Color(e.color.r, e.color.g, e.color.b, 0.55) if e.phasing else (Color("#78e8ff") if e.slow_time > 0.0 else e.color))
		draw_circle(e.pos + Vector2(0, 2), e.radius + 1.0, Color(0, 0, 0, 0.28))
		draw_circle(e.pos, e.radius, col)
		draw_arc(e.pos, e.radius, 0.0, TAU, 16, Color("#1e1816"), 1.2)
		if e.is_boss:
			draw_colored_polygon(PackedVector2Array([
				e.pos + Vector2(-6, -e.radius - 1), e.pos + Vector2(-3, -e.radius - 6), e.pos + Vector2(0, -e.radius - 2),
				e.pos + Vector2(3, -e.radius - 6), e.pos + Vector2(6, -e.radius - 1),
			]), Color("#ffd54f"))
		var pct: float = clampf(e.hp / maxf(1.0, e.max_hp), 0.0, 1.0)
		var bw: float = e.radius * 2.2
		draw_rect(Rect2(e.pos + Vector2(-bw * 0.5, -e.radius - 6.0), Vector2(bw, 3.0)), Color("#1d1610"))
		draw_rect(Rect2(e.pos + Vector2(-bw * 0.5, -e.radius - 6.0), Vector2(bw * pct, 3.0)), Color("#5ad47a") if pct > 0.45 else Color("#ff5b5b"))

	for pr: ProjObj in _projectiles:
		draw_circle(pr.pos, 3.2 if pr.kind == &"cannon" else 2.2, pr.color)
	for r: RingObj in _rings:
		var a: float = clampf(r.life / maxf(0.01, r.max_life), 0.0, 1.0)
		draw_arc(r.pos, r.radius * (1.15 - a * 0.35), 0.0, TAU, 24, Color(r.color.r, r.color.g, r.color.b, a * 0.8), 2.0)
	for ln: BoltObj in _lightning:
		var mid: Vector2 = (ln.a + ln.b) * 0.5 + Vector2(_rng.randf_range(-5, 5), _rng.randf_range(-5, 5))
		draw_line(ln.a, mid, Color("#9ef7ff"), 2.2)
		draw_line(mid, ln.b, Color("#ffffff"), 1.6)
	for p: ParticleObj in _particles:
		var a: float = clampf(p.life / maxf(0.01, p.max_life), 0.0, 1.0)
		var sz: float = p.size * a
		draw_rect(Rect2(p.pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), Color(p.color.r, p.color.g, p.color.b, a))
