class_name CreatureEcosystem
extends Node2D
## Living island ecosystem:
## - Day/Night cycle with warm lantern light-pool cutouts (shader) around base, player,
##   buildings, watchtowers, towers, Sun Beacons, and shrines
## - Neutral roaming wildlife (bunnies, deer, ducks, foxes) with procedural pixel art
## - Hostile mobs/monsters (slime, goblin, wolf, golem, wraith) spawning ONLY in unlit
##   parts of the world far from the player during dusk/night, attacking player,
##   villagers, and town infrastructure/buildings!

signal monster_slain(kind: StringName, pos: Vector2)
signal wildlife_tapped(kind: StringName, pos: Vector2)
signal floating_text_requested(pos: Vector2, text: String, color: Color)
signal building_damaged(building_id: int, hp: float, pos: Vector2)
signal villager_hurt(pos: Vector2)

const MAX_SHADER_LIGHTS: int = 24
const NIGHT_SHADER_CODE: String = """
shader_type canvas_item;
uniform float night_alpha : hint_range(0.0, 1.0) = 0.0;
uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform int light_count = 0;
uniform vec3 lights[24];
void fragment() {
	vec2 px = UV * viewport_size;
	float lit = 0.0;
	for (int i = 0; i < 24; i++) {
		if (i >= light_count) { break; }
		float d = distance(px, lights[i].xy);
		float r = max(lights[i].z, 1.0);
		float falloff = smoothstep(r, r * 0.22, d);
		lit = max(lit, falloff);
	}
	vec3 night_col = vec3(0.04, 0.07, 0.17);
	vec3 glow_col = vec3(1.0, 0.80, 0.45);
	float alpha = night_alpha * (1.0 - lit * 0.88);
	vec3 out_col = mix(night_col, glow_col, lit * 0.18 * night_alpha);
	COLOR = vec4(out_col, alpha);
}
"""


class WildlifeObj:
	var id: int
	var kind: StringName
	var pos: Vector2
	var dir: Vector2
	var wait_timer: float = 0.0
	var hop_phase: float = 0.0
	var facing: float = 1.0
	var tap_cooldown: float = 0.0


class MonsterObj:
	var id: int
	var kind: StringName
	var pos: Vector2
	var hp: float
	var max_hp: float
	var speed: float
	var damage: int
	var struct_dmg: float
	var armor: float
	var slow_time: float = 0.0
	var stun_time: float = 0.0
	var flash: float = 0.0
	var attack_cd: float = 0.0
	var facing: float = 1.0
	var bob: float = 0.0


var state: ClickyState
var ground: IslandMap
var player: Player
var villager: Villager
var starter_base: Node2D
var buildings_root: Node2D
var defense: DefenseController
var atmosphere: SeasonAtmosphere

var time_of_day: float = 0.18  # Start in bright cheerful morning!
var day_number: int = 1
var building_hp: Dictionary = {}  # building_id -> float (0..100)
var villager_stun_timer: float = 0.0
var player_hit_invuln: float = 0.0
var monsters_spawned_tonight: int = 0

var _wildlife: Array[WildlifeObj] = []
var _monsters: Array[MonsterObj] = []
var _next_id: int = 1
var _spawn_timer: float = 4.0
var _wildlife_respawn_timer: float = 12.0
var _was_night: bool = false
var _alert_cd: float = 0.0
var _rng := RandomNumberGenerator.new()
var _night_layer: CanvasLayer
var _night_rect: ColorRect
var _night_mat: ShaderMaterial
var _time: float = 0.0


func _ready() -> void:
	z_index = 10
	_rng.randomize()
	_night_layer = CanvasLayer.new()
	_night_layer.layer = 4
	add_child(_night_layer)
	_night_rect = ColorRect.new()
	_night_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_night_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = NIGHT_SHADER_CODE
	_night_mat = ShaderMaterial.new()
	_night_mat.shader = shader
	_night_rect.material = _night_mat
	_night_layer.add_child(_night_rect)


func setup(
	p_state: ClickyState,
	p_ground: IslandMap,
	p_player: Player,
	p_starter_base: Node2D,
	p_buildings_root: Node2D,
	p_defense: DefenseController,
	p_atmosphere: SeasonAtmosphere = null,
	p_villager: Villager = null
) -> void:
	state = p_state
	ground = p_ground
	player = p_player
	starter_base = p_starter_base
	buildings_root = p_buildings_root
	defense = p_defense
	atmosphere = p_atmosphere
	villager = p_villager
	populate_wildlife(CreatureCatalog.MAX_WILDLIFE - 2)


func set_time_of_day(t: float) -> void:
	time_of_day = fposmod(t, 1.0)
	_update_night_shader()


func get_wildlife_count() -> int:
	return _wildlife.size()


func get_monster_count() -> int:
	return _monsters.size()


func get_damaged_building_count() -> int:
	var n: int = 0
	for k: Variant in building_hp.keys():
		var hp_val: float = building_hp[k]
		if hp_val < CreatureCatalog.BUILDING_MAX_HP:
			n += 1
	return n


func get_building_hp(building_id: int) -> float:
	if not building_hp.has(building_id):
		return CreatureCatalog.BUILDING_MAX_HP
	var v: float = building_hp[building_id]
	return v


func repair_all_buildings() -> int:
	var fixed: int = 0
	for k: Variant in building_hp.keys():
		var hp_val: float = building_hp[k]
		if hp_val < CreatureCatalog.BUILDING_MAX_HP:
			building_hp[k] = CreatureCatalog.BUILDING_MAX_HP
			fixed += 1
	if fixed > 0 and state != null:
		state.notice.emit("Repaired %d damaged structure(s)!" % fixed)
	queue_redraw()
	return fixed


func is_night() -> bool:
	return CreatureCatalog.is_night_time(time_of_day)


func is_dusk_or_night() -> bool:
	return CreatureCatalog.is_dusk_or_night(time_of_day)


func get_active_lights() -> Array[Vector3]:
	var lights: Array[Vector3] = []
	if starter_base != null:
		lights.append(Vector3(starter_base.position.x, starter_base.position.y - 8.0, CreatureCatalog.BASE_CAMP_LIGHT_RADIUS))
	if player != null:
		lights.append(Vector3(player.position.x, player.position.y - 6.0, CreatureCatalog.PLAYER_LIGHT_RADIUS))
	if state != null:
		for t: Dictionary in state.towers:
			var tx: float = t["pos_x"]
			var ty: float = t["pos_y"]
			var r: float = CreatureCatalog.BEACON_LIGHT_RADIUS if t["kind"] == &"beacon" else CreatureCatalog.TOWER_LIGHT_RADIUS
			lights.append(Vector3(tx, ty - 6.0, r))
		for b: Dictionary in state.buildings:
			var bx: float = b["pos_x"]
			var by: float = b["pos_y"]
			var r_b: float = CreatureCatalog.WATCHTOWER_LIGHT_RADIUS if b["kind"] == &"watchtower" else CreatureCatalog.BUILDING_LIGHT_RADIUS
			lights.append(Vector3(bx, by - 6.0, r_b))
	if atmosphere != null:
		for sh_pos: Vector2 in atmosphere.get_shrine_positions():
			lights.append(Vector3(sh_pos.x, sh_pos.y - 10.0, CreatureCatalog.SHRINE_LIGHT_RADIUS))
	return lights


func is_position_lit(world_pos: Vector2) -> bool:
	for l: Vector3 in get_active_lights():
		if world_pos.distance_to(Vector2(l.x, l.y)) <= l.z:
			return true
	return false


func populate_wildlife(count: int = 8) -> void:
	_wildlife.clear()
	if ground == null:
		return
	var spots: Array[Vector2] = ground.get_interior_land_positions(2)
	if spots.is_empty():
		return
	for _i: int in count:
		_spawn_wildlife_at(spots[_rng.randi_range(0, spots.size() - 1)])
	queue_redraw()


func _spawn_wildlife_at(pos: Vector2) -> void:
	var kind: StringName = CreatureCatalog.WILDLIFE_ORDER[_rng.randi_range(0, CreatureCatalog.WILDLIFE_ORDER.size() - 1)]
	var w := WildlifeObj.new()
	w.id = _next_id
	_next_id += 1
	w.kind = kind
	w.pos = pos
	w.dir = Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU))
	w.wait_timer = _rng.randf_range(0.5, 2.5)
	w.hop_phase = _rng.randf_range(0.0, TAU)
	_wildlife.append(w)


func try_spawn_night_monster(force_kind: StringName = &"") -> bool:
	if ground == null or _monsters.size() >= CreatureCatalog.MAX_MONSTERS:
		return false
	if not is_dusk_or_night() and force_kind == &"":
		return false
	var spots: Array[Vector2] = ground.get_interior_land_positions(2)
	if spots.is_empty():
		return false
	var chosen := Vector2.ZERO
	var found: bool = false
	for _attempt: int in 40:
		var cand: Vector2 = spots[_rng.randi_range(0, spots.size() - 1)]
		if is_position_lit(cand):
			continue
		if player != null and cand.distance_to(player.position) < CreatureCatalog.SAFE_SPAWN_MIN_PLAYER_DIST:
			continue
		chosen = cand
		found = true
		break
	if not found:
		return false
	var kind: StringName = force_kind
	if kind == &"":
		var roll: float = _rng.randf()
		if roll < 0.26:
			kind = &"slime"
		elif roll < 0.48:
			kind = &"goblin"
		elif roll < 0.66:
			kind = &"wolf"
		elif roll < 0.80:
			kind = &"imp"
		elif roll < 0.92:
			kind = &"golem"
		else:
			kind = &"wraith"
	spawn_monster_at(kind, chosen)
	return true


func spawn_monster_at(kind: StringName, pos: Vector2) -> int:
	var def: Dictionary = CreatureCatalog.get_monster(kind)
	var m := MonsterObj.new()
	m.id = _next_id
	_next_id += 1
	m.kind = kind
	m.pos = pos
	var day_scale: float = 1.0 + float(maxi(0, day_number - 1)) * 0.14
	var base_hp: float = def["hp"]
	var spd: float = def["speed"]
	var dmg: int = def["damage"]
	var sdmg: float = def["struct_dmg"]
	var arm: float = def["armor"]
	m.max_hp = base_hp * day_scale
	m.hp = m.max_hp
	m.speed = spd
	m.damage = dmg
	m.struct_dmg = sdmg
	m.armor = arm
	m.bob = _rng.randf_range(0.0, TAU)
	_monsters.append(m)
	monsters_spawned_tonight += 1
	if defense != null:
		defense.spawn_burst(pos, Color("#9b72cf"), 8)
	queue_redraw()
	return m.id


func get_tower_targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: MonsterObj in _monsters:
		out.append({
			"id": m.id,
			"pos": m.pos,
			"hp": m.hp,
			"max_hp": m.max_hp,
			"armor": m.armor,
		})
	return out


func damage_monster_by_id(mid: int, raw_dmg: float, armor_pierce: bool = false, slow_time: float = 0.0) -> bool:
	for i: int in range(_monsters.size() - 1, -1, -1):
		var m: MonsterObj = _monsters[i]
		if m.id != mid:
			continue
		if slow_time > 0.0:
			m.slow_time = maxf(m.slow_time, slow_time)
		var eff_armor: float = 0.0 if armor_pierce else m.armor
		m.hp -= raw_dmg * (1.0 - eff_armor)
		m.flash = 0.10
		if m.hp <= 0.0:
			_kill_monster_index(i)
			return true
		return false
	return false


func try_player_interact(world_pos: Vector2, radius: float = 34.0) -> bool:
	# 1. Strike nearby monster first!
	var player_dmg: float = 12.0 + float(state.gear_tier if state != null else 0) * 9.0
	for i: int in range(_monsters.size() - 1, -1, -1):
		var m: MonsterObj = _monsters[i]
		if m.pos.distance_to(world_pos) <= radius:
			var is_crit: bool = state != null and state.register_hit(true)
			var dmg: float = player_dmg * (2.0 if is_crit else 1.0)
			var push_dir: Vector2 = (m.pos - world_pos).normalized()
			m.pos += push_dir * 9.0
			m.stun_time = maxf(m.stun_time, 0.25)
			m.flash = 0.12
			if defense != null:
				defense.spawn_burst(m.pos, Color("#ffe85c") if is_crit else Color("#ff8866"), 9 if is_crit else 6)
			floating_text_requested.emit(m.pos + Vector2(0, -14), "-%.0f%s" % [dmg, "!" if is_crit else ""], Color("#ffe85c") if is_crit else Color("#ffffff"))
			damage_monster_by_id(m.id, dmg, false, 0.0)
			return true
	# 2. Tap neutral wildlife for cozy foraging gift!
	for w: WildlifeObj in _wildlife:
		if w.tap_cooldown <= 0.0 and w.pos.distance_to(world_pos) <= radius:
			_interact_wildlife(w)
			return true
	return false


func _interact_wildlife(w: WildlifeObj) -> void:
	var def: Dictionary = CreatureCatalog.get_wildlife(w.kind)
	var drop_res: StringName = def["drop_res"]
	var drop_amt: int = def["drop_amt"]
	var g_amt: int = def["gold"]
	var xp_amt: int = def["xp"]
	var lore_amt: int = def["lore"]
	if state != null:
		state.add_resource(drop_res, drop_amt)
		state.add_gold(g_amt)
		state.add_xp(xp_amt)
		if lore_amt > 0:
			state.add_lore(lore_amt)
		state.wildlife_befriended += 1
	w.tap_cooldown = 18.0
	if player != null:
		w.dir = (w.pos - player.position).normalized()
	w.wait_timer = 0.0
	if defense != null:
		defense.spawn_burst(w.pos, Color("#ffe85c"), 8)
	var rdef: Dictionary = ClickyCatalog.RESOURCES.get(drop_res, {})
	var res_name: String = str(rdef.get("name", "Loot"))
	floating_text_requested.emit(w.pos + Vector2(0, -16), "+%d %s +%dg" % [drop_amt, res_name, g_amt], Color("#aef5b2"))
	wildlife_tapped.emit(w.kind, w.pos)


func _kill_monster_index(idx: int) -> void:
	var m: MonsterObj = _monsters[idx]
	var pos: Vector2 = m.pos
	var kind: StringName = m.kind
	_monsters.remove_at(idx)
	var def: Dictionary = CreatureCatalog.get_monster(kind)
	var g_amt: int = def["gold"]
	var xp_amt: int = def["xp"]
	var gems: int = def["gems"]
	var lore_amt: int = def["lore"]
	var drop_res: StringName = def["drop_res"]
	var drop_amt: int = def["drop_amt"]
	var col: Color = def["color"]
	if state != null:
		state.record_kill(kind == &"golem" or kind == &"wraith", g_amt, xp_amt, gems)
		state.monsters_slain += 1
		state.add_resource(drop_res, drop_amt)
		if lore_amt > 0:
			state.add_lore(lore_amt)
	if defense != null:
		defense.spawn_burst(pos, col, 12)
	var msg: String = "+%dg" % g_amt + (" +%d★" % gems if gems > 0 else "")
	floating_text_requested.emit(pos + Vector2(0, -14), msg, Color("#ffe85c"))
	monster_slain.emit(kind, pos)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if defense != null and defense.is_placing_tower():
				return
			if try_player_interact(get_global_mouse_position(), 26.0):
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	if player_hit_invuln > 0.0:
		player_hit_invuln = maxf(0.0, player_hit_invuln - delta)
	if villager_stun_timer > 0.0:
		villager_stun_timer = maxf(0.0, villager_stun_timer - delta)
	if _alert_cd > 0.0:
		_alert_cd = maxf(0.0, _alert_cd - delta)

	# 1. Advance Day / Night Cycle
	time_of_day += delta / CreatureCatalog.DAY_CYCLE_SECONDS
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		day_number += 1
		if state != null:
			state.day_number = day_number
			state.notice.emit("Dawn of Day %d! Unlit mobs scatter into the fog." % day_number)
	var now_night: bool = is_dusk_or_night()
	if now_night and not _was_night:
		monsters_spawned_tonight = 0
		if state != null:
			state.notice.emit("Night falls! Monsters prowl unlit edges of the island.")
	if not now_night and _was_night:
		_on_dawn_retreat()
	_was_night = now_night

	# 2. Spawn nocturnal mobs in unlit areas far from the player!
	if now_night:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			var interval: float = maxf(3.8, 8.5 - float(day_number) * 0.35)
			try_spawn_night_monster()
			_spawn_timer = interval

	# 3. Replenish neutral wildlife gently during daytime
	if not now_night and _wildlife.size() < CreatureCatalog.MAX_WILDLIFE:
		_wildlife_respawn_timer -= delta
		if _wildlife_respawn_timer <= 0.0:
			_wildlife_respawn_timer = 18.0
			if ground != null:
				var spots: Array[Vector2] = ground.get_interior_land_positions(2)
				if not spots.is_empty():
					_spawn_wildlife_at(spots[_rng.randi_range(0, spots.size() - 1)])

	_update_wildlife(delta)
	_update_monsters(delta)
	_update_night_shader()
	queue_redraw()


func _on_dawn_retreat() -> void:
	for i: int in range(_monsters.size() - 1, -1, -1):
		var m: MonsterObj = _monsters[i]
		if defense != null:
			defense.spawn_burst(m.pos, Color("#ffe89e"), 6)
		_monsters.remove_at(i)
	# Gentle dawn auto-repair (+25% HP) so surviving bases bounce back
	for k: Variant in building_hp.keys():
		var cur: float = building_hp[k]
		if cur < CreatureCatalog.BUILDING_MAX_HP:
			building_hp[k] = minf(CreatureCatalog.BUILDING_MAX_HP, cur + 25.0)


func _update_wildlife(delta: float) -> void:
	for w: WildlifeObj in _wildlife:
		if w.tap_cooldown > 0.0:
			w.tap_cooldown = maxf(0.0, w.tap_cooldown - delta)
		w.hop_phase += delta * 5.2
		if w.wait_timer > 0.0:
			w.wait_timer -= delta
			if w.wait_timer <= 0.0:
				w.dir = Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU))
			continue
		var spd: float = CreatureCatalog.get_wildlife(w.kind)["speed"]
		if w.tap_cooldown > 14.0:
			spd *= 1.85  # Quick playful dash after tapping
		var next_pos: Vector2 = w.pos + w.dir * spd * delta
		if ground != null and ground.is_land(next_pos):
			w.pos = next_pos
			if absf(w.dir.x) > 0.05:
				w.facing = 1.0 if w.dir.x >= 0.0 else -1.0
		else:
			w.dir = -w.dir
			w.wait_timer = _rng.randf_range(0.8, 2.0)
		if _rng.randf() < delta * 0.45:
			w.wait_timer = _rng.randf_range(1.2, 3.2)


func _update_monsters(delta: float) -> void:
	var winter_active: bool = state != null and state.get_current_season() == &"winter"
	for m: MonsterObj in _monsters:
		if m.slow_time > 0.0:
			m.slow_time = maxf(0.0, m.slow_time - delta)
		if m.stun_time > 0.0:
			m.stun_time = maxf(0.0, m.stun_time - delta)
		if m.flash > 0.0:
			m.flash = maxf(0.0, m.flash - delta)
		if m.attack_cd > 0.0:
			m.attack_cd = maxf(0.0, m.attack_cd - delta)
		m.bob += delta * 6.0
		if m.stun_time > 0.0:
			continue

		var target_info: Dictionary = _pick_monster_target(m)
		var t_pos: Vector2 = target_info["pos"]
		var t_kind: StringName = target_info["kind"]
		var diff: Vector2 = t_pos - m.pos
		var dist: float = diff.length()
		var atk_range: float = 22.0 if t_kind == &"building" else 18.0
		if dist <= atk_range:
			if m.attack_cd <= 0.0:
				_execute_monster_attack(m, target_info)
				m.attack_cd = 1.35
		else:
			var slow_mult: float = (0.42 if winter_active else 0.54) if m.slow_time > 0.0 else 1.0
			var step_v: Vector2 = diff.normalized() * m.speed * slow_mult * delta
			var next_pos: Vector2 = m.pos + step_v
			if ground == null or ground.is_land(next_pos) or m.kind == &"wraith":
				m.pos = next_pos
			if absf(diff.x) > 0.1:
				m.facing = 1.0 if diff.x >= 0.0 else -1.0


func _pick_monster_target(m: MonsterObj) -> Dictionary:
	var pref: StringName = CreatureCatalog.get_monster(m.kind)["target"]
	var best_pos: Vector2 = starter_base.position if starter_base != null else m.pos
	var best_kind: StringName = &"base"
	var best_id: int = -1
	var best_score: float = 99999.0

	if player != null:
		var pd: float = m.pos.distance_to(player.position)
		var ps: float = pd * (0.65 if pref == &"player" else 1.0)
		if ps < best_score:
			best_score = ps
			best_pos = player.position
			best_kind = &"player"

	if villager != null and villager.visible:
		var vd: float = m.pos.distance_to(villager.position)
		var vs: float = vd * (0.58 if pref == &"villager" else 1.15)
		if vs < best_score:
			best_score = vs
			best_pos = villager.position
			best_kind = &"villager"

	if state != null:
		for b: Dictionary in state.buildings:
			var bid: int = b["id"]
			var bx: float = b["pos_x"]
			var by: float = b["pos_y"]
			var bpos := Vector2(bx, by)
			var bd: float = m.pos.distance_to(bpos)
			var bs: float = bd * (0.52 if pref == &"building" else 1.08)
			if bs < best_score:
				best_score = bs
				best_pos = bpos
				best_kind = &"building"
				best_id = bid

	return {"kind": best_kind, "pos": best_pos, "id": best_id}


func _execute_monster_attack(m: MonsterObj, target_info: Dictionary) -> void:
	var t_kind: StringName = target_info["kind"]
	var t_pos: Vector2 = target_info["pos"]
	if t_kind == &"player" and player != null:
		if player_hit_invuln <= 0.0:
			player.health.take_damage(m.damage)
			player_hit_invuln = 0.85
			if defense != null:
				defense.spawn_burst(player.position, Color("#ff5b5b"), 8)
			floating_text_requested.emit(player.position + Vector2(0, -24), "-%d HP" % m.damage, Color("#ff5b5b"))
	elif t_kind == &"villager" and villager != null:
		villager_stun_timer = 1.6
		villager_hurt.emit(villager.position)
		if defense != null:
			defense.spawn_burst(villager.position, Color("#ff9966"), 6)
		floating_text_requested.emit(villager.position + Vector2(0, -20), "Villager attacked!", Color("#ff9966"))
	elif t_kind == &"building":
		var bid: int = target_info["id"]
		var cur: float = get_building_hp(bid)
		var next_hp: float = maxf(0.0, cur - m.struct_dmg)
		building_hp[bid] = next_hp
		building_damaged.emit(bid, next_hp, t_pos)
		if defense != null:
			defense.spawn_burst(t_pos, Color("#ffaa44"), 7)
		if _alert_cd <= 0.0 and state != null:
			_alert_cd = 6.0
			state.notice.emit("Structure under attack! Raise towers or repair at the camp tent.")


func _update_night_shader() -> void:
	if _night_mat == null:
		return
	var alpha: float = CreatureCatalog.night_alpha(time_of_day)
	_night_mat.set_shader_parameter(&"night_alpha", alpha)
	if alpha <= 0.01:
		_night_rect.visible = false
		return
	_night_rect.visible = true
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	_night_mat.set_shader_parameter(&"viewport_size", vp_size)
	var xform: Transform2D = vp.get_canvas_transform()
	var world_lights: Array[Vector3] = get_active_lights()
	var shader_lights: PackedVector3Array = PackedVector3Array()
	shader_lights.resize(MAX_SHADER_LIGHTS)
	var zoom_scale: float = xform.get_scale().length() / sqrt(2.0)
	var count: int = mini(world_lights.size(), MAX_SHADER_LIGHTS)
	for i: int in count:
		var wl: Vector3 = world_lights[i]
		var sp: Vector2 = xform * Vector2(wl.x, wl.y)
		shader_lights[i] = Vector3(sp.x, sp.y, wl.z * zoom_scale)
	_night_mat.set_shader_parameter(&"light_count", count)
	_night_mat.set_shader_parameter(&"lights", shader_lights)


func _draw() -> void:
	# 1. Neutral Wildlife (procedural cozy pixel art!)
	for w: WildlifeObj in _wildlife:
		var def: Dictionary = CreatureCatalog.get_wildlife(w.kind)
		var col: Color = def["color"]
		var acc: Color = def["accent"]
		var hop: float = absf(sin(w.hop_phase)) * (2.6 if w.wait_timer <= 0.0 else 0.4)
		var p: Vector2 = w.pos + Vector2(0, -hop)
		var f: float = w.facing
		draw_circle(w.pos + Vector2(0, 2), 4.5, Color(0, 0, 0, 0.24))
		if w.kind == &"bunny":
			draw_rect(Rect2(p + Vector2(-4, -5), Vector2(8, 6)), col)
			draw_rect(Rect2(p + Vector2(f * 1.5 - 1.5, -10), Vector2(2.2, 5)), col)
			draw_rect(Rect2(p + Vector2(f * 1.5 + 1.0, -9.5), Vector2(2.2, 4.5)), acc)
			draw_rect(Rect2(p + Vector2(-f * 5, -3), Vector2(2.5, 2.5)), Color.WHITE)
		elif w.kind == &"deer":
			draw_rect(Rect2(p + Vector2(-6, -8), Vector2(12, 7)), col)
			draw_rect(Rect2(p + Vector2(-5, -2), Vector2(2, 4)), col.darkened(0.2))
			draw_rect(Rect2(p + Vector2(3, -2), Vector2(2, 4)), col.darkened(0.2))
			draw_rect(Rect2(p + Vector2(f * 4 - 2, -13), Vector2(5, 6)), col)
			draw_line(p + Vector2(f * 4, -13), p + Vector2(f * 6, -18), acc, 1.5)
			draw_line(p + Vector2(f * 4, -13), p + Vector2(f * 2, -17), acc, 1.5)
		elif w.kind == &"duck":
			draw_rect(Rect2(p + Vector2(-4, -4), Vector2(8, 5)), col)
			draw_rect(Rect2(p + Vector2(f * 2 - 2, -8), Vector2(4.5, 4.5)), acc)
			draw_rect(Rect2(p + Vector2(f * 5 - 1, -6.5), Vector2(3, 1.8)), Color("#f59e0b"))
		elif w.kind == &"pond_turtle":
			draw_rect(Rect2(p + Vector2(-6, -5), Vector2(12, 6)), col)
			draw_rect(Rect2(p + Vector2(-4, -7), Vector2(8, 3)), acc)
			draw_rect(Rect2(p + Vector2(f * 5 - 1.5, -4), Vector2(4, 3.5)), col.lightened(0.25))
			draw_rect(Rect2(p + Vector2(-5, 0), Vector2(2.5, 2)), col.darkened(0.25))
			draw_rect(Rect2(p + Vector2(3, 0), Vector2(2.5, 2)), col.darkened(0.25))
		else:
			draw_rect(Rect2(p + Vector2(-5, -5), Vector2(10, 6)), col)
			draw_rect(Rect2(p + Vector2(-f * 8, -5), Vector2(4, 3)), acc)
			draw_rect(Rect2(p + Vector2(f * 3 - 2, -9), Vector2(5, 5)), col)
			draw_rect(Rect2(p + Vector2(f * 3 - 1, -11), Vector2(2, 2)), col.darkened(0.2))

	# 2. Hostile Mobs & Monsters (procedural pixel art with glowing night eyes!)
	for m: MonsterObj in _monsters:
		var def: Dictionary = CreatureCatalog.get_monster(m.kind)
		var base_col: Color = Color.WHITE if m.flash > 0.0 else (Color("#78e8ff") if m.slow_time > 0.0 else def["color"])
		var eye_col: Color = def["eye"]
		var bob: float = sin(m.bob) * 1.8
		var p: Vector2 = m.pos + Vector2(0, -absf(bob) if m.kind != &"wraith" else bob * 1.8 - 4.0)
		var f: float = m.facing
		var rad: float = def["radius"]
		draw_circle(m.pos + Vector2(0, 2), rad, Color(0, 0, 0, 0.30))
		if m.kind == &"slime":
			draw_circle(p + Vector2(0, -3), rad, base_col)
			draw_rect(Rect2(p + Vector2(-rad, -3), Vector2(rad * 2.0, 5.0)), base_col)
			draw_rect(Rect2(p + Vector2(-3, -6), Vector2(2, 2)), eye_col)
			draw_rect(Rect2(p + Vector2(1, -6), Vector2(2, 2)), eye_col)
		elif m.kind == &"goblin":
			draw_rect(Rect2(p + Vector2(-5, -9), Vector2(10, 9)), base_col)
			draw_rect(Rect2(p + Vector2(-6, -13), Vector2(12, 6)), base_col.lightened(0.1))
			draw_rect(Rect2(p + Vector2(f * 2 - 2, -11), Vector2(2, 2)), eye_col)
			draw_rect(Rect2(p + Vector2(f * 5 - 1, -7), Vector2(3, 6)), Color("#cbd5e1"))
		elif m.kind == &"wolf":
			draw_rect(Rect2(p + Vector2(-7, -7), Vector2(14, 7)), base_col)
			draw_rect(Rect2(p + Vector2(f * 5 - 2, -11), Vector2(6, 6)), base_col.darkened(0.1))
			draw_rect(Rect2(p + Vector2(f * 7, -9), Vector2(2, 2)), eye_col)
		elif m.kind == &"golem":
			draw_rect(Rect2(p + Vector2(-8, -14), Vector2(16, 14)), base_col)
			draw_rect(Rect2(p + Vector2(-8, -14), Vector2(16, 14)), Color("#1e1816"), false, 1.5)
			draw_rect(Rect2(p + Vector2(-4, -10), Vector2(3, 2.5)), eye_col)
			draw_rect(Rect2(p + Vector2(1, -10), Vector2(3, 2.5)), eye_col)
		elif m.kind == &"imp":
			draw_rect(Rect2(p + Vector2(-4, -7), Vector2(8, 9)), base_col)
			draw_line(p + Vector2(-4, -7), p + Vector2(-8, -13), eye_col, 1.6)
			draw_line(p + Vector2(4, -7), p + Vector2(8, -13), eye_col, 1.6)
			draw_rect(Rect2(p + Vector2(-3, -3), Vector2(2, 2)), eye_col)
			draw_rect(Rect2(p + Vector2(1, -3), Vector2(2, 2)), eye_col)
			draw_circle(p + Vector2(-f * 5, -1), 2.0, Color("#ffd54f", 0.7))
		else:
			draw_circle(p + Vector2(0, -8), rad + 3.0, Color(eye_col.r, eye_col.g, eye_col.b, 0.16))
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(0, -18), p + Vector2(-7, -6), p + Vector2(-4, 0), p + Vector2(0, -3), p + Vector2(4, 0), p + Vector2(7, -6),
			]), base_col)
			draw_rect(Rect2(p + Vector2(-3, -11), Vector2(2, 2)), eye_col)
			draw_rect(Rect2(p + Vector2(1, -11), Vector2(2, 2)), eye_col)
		# Crisp HP bar
		var pct: float = clampf(m.hp / maxf(1.0, m.max_hp), 0.0, 1.0)
		var bw: float = rad * 2.2
		draw_rect(Rect2(m.pos + Vector2(-bw * 0.5, -rad - 11.0), Vector2(bw, 3.0)), Color("#1d1610"))
		draw_rect(Rect2(m.pos + Vector2(-bw * 0.5, -rad - 11.0), Vector2(bw * pct, 3.0)), Color("#ff5b5b"))

	# 3. Damaged Building Integrity Bars
	if state != null:
		for b: Dictionary in state.buildings:
			var bid: int = b["id"]
			var hp_val: float = get_building_hp(bid)
			if hp_val < CreatureCatalog.BUILDING_MAX_HP:
				var bx: float = b["pos_x"]
				var by: float = b["pos_y"]
				var pct_b: float = clampf(hp_val / CreatureCatalog.BUILDING_MAX_HP, 0.0, 1.0)
				draw_rect(Rect2(bx - 12.0, by - 26.0, 24.0, 4.0), Color("#1d1610"))
				draw_rect(Rect2(bx - 12.0, by - 26.0, 24.0 * pct_b, 4.0), Color("#f59e0b") if pct_b > 0.35 else Color("#ff4d4d"))
