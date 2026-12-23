class_name FogOfWar
extends Node2D
## Clicky Islands-style tile-based fog of war with 3 visibility stages:
## - Stage 0 (unexplored, mask 0.0): fully opaque dark charcoal shroud with
##   repeating pixel speckles and crisp stair-stepped dithered edges.
## - Stage 1 (explored, out of view, mask 0.5): semi-transparent cool charcoal
##   veil so terrain, stumps, and trees remain readable when out of sight.
## - Stage 2 (currently visible, mask 1.0): completely clear.

signal tiles_revealed(newly_revealed: int, total_revealed: int)

const DEFAULT_TILE_SIZE: int = 16
const MASK_UNEXPLORED: float = 0.0
const MASK_EXPLORED: float = 0.5
const MASK_VISIBLE: float = 1.0

const SHADER_CODE: String = """
shader_type canvas_item;

uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(84.0, 54.0);
uniform float tile_size = 16.0;
uniform float explored_alpha = 0.54;

const vec3 FOG_BASE = vec3(0.078, 0.075, 0.094);      // #141318
const vec3 FOG_SPEC_A = vec3(0.122, 0.114, 0.153);    // #1f1d27
const vec3 FOG_SPEC_B = vec3(0.098, 0.094, 0.125);    // #191820
const vec3 FOG_FRINGE = vec3(0.141, 0.133, 0.173);    // #24222c
const vec3 SHROUD_BASE = vec3(0.075, 0.078, 0.110);   // #13141c (cool explored veil)
const vec3 SHROUD_EDGE = vec3(0.118, 0.122, 0.165);   // #1e1f2a

float tile_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453123);
}

float sample_mask(vec2 cell) {
	if (cell.x < 0.0 || cell.y < 0.0 || cell.x >= map_size.x || cell.y >= map_size.y) {
		return 0.0;
	}
	vec2 uv = (cell + vec2(0.5)) / map_size;
	return texture(mask_tex, uv).r;
}

void fragment() {
	vec2 world_px = UV * map_size * tile_size;
	vec2 cell = floor(world_px / tile_size);
	vec2 local_px = floor(mod(world_px, tile_size));

	float m = sample_mask(cell);
	if (m >= 0.99) {
		discard;
	}

	int px = int(local_px.x);
	int py = int(local_px.y);
	int ts = int(tile_size);

	// Stage 0 -> Stage 1 (0.0 .. 0.5): blend opaque speckled fog into translucent shroud.
	// Stage 1 -> Stage 2 (0.5 .. 1.0): blend translucent shroud into clear terrain.
	float t_exp = clamp(m * 2.0, 0.0, 1.0);
	float t_vis = clamp((m - 0.5) * 2.0, 0.0, 1.0);

	vec3 fog_col = FOG_BASE;
	float h = tile_hash(cell);
	vec2 dot_a = floor(vec2(mod(h * 113.0, tile_size), mod(h * 71.0, tile_size)));
	vec2 dot_b = floor(vec2(mod(h * 59.0 + 7.0, tile_size), mod(h * 97.0 + 5.0, tile_size)));
	if (local_px == dot_a) {
		fog_col = FOG_SPEC_A;
	} else if (local_px == dot_b) {
		fog_col = FOG_SPEC_B;
	}

	float fog_alpha = 1.0;

	// Crisp 1-2px stair-stepped dithered fringe on unexplored tiles facing any revealed tile.
	if (m < 0.02) {
		bool open_n = sample_mask(cell + vec2(0.0, -1.0)) > 0.25;
		bool open_s = sample_mask(cell + vec2(0.0, 1.0)) > 0.25;
		bool open_w = sample_mask(cell + vec2(-1.0, 0.0)) > 0.25;
		bool open_e = sample_mask(cell + vec2(1.0, 0.0)) > 0.25;

		bool outer = false;
		bool rim = false;
		if (open_n) {
			if (py == 0 && (px % 2 == 0)) { outer = true; }
			else if (py <= 1) { rim = true; }
		}
		if (open_s) {
			if (py == ts - 1 && (px % 2 == 1)) { outer = true; }
			else if (py >= ts - 2) { rim = true; }
		}
		if (open_w) {
			if (px == 0 && (py % 2 == 0)) { outer = true; }
			else if (px <= 1) { rim = true; }
		}
		if (open_e) {
			if (px == ts - 1 && (py % 2 == 1)) { outer = true; }
			else if (px >= ts - 2) { rim = true; }
		}

		if (outer) {
			fog_col = FOG_BASE;
			fog_alpha = 0.35;
		} else if (rim) {
			fog_col = FOG_FRINGE;
		}
	}

	vec3 shroud_col = SHROUD_BASE;
	float shroud_alpha = explored_alpha;

	// Subtle 1px edge on explored (stage 1) tiles bordering live visible (stage 2) tiles.
	if (m >= 0.45 && m <= 0.55) {
		bool vis_n = sample_mask(cell + vec2(0.0, -1.0)) > 0.85;
		bool vis_s = sample_mask(cell + vec2(0.0, 1.0)) > 0.85;
		bool vis_w = sample_mask(cell + vec2(-1.0, 0.0)) > 0.85;
		bool vis_e = sample_mask(cell + vec2(1.0, 0.0)) > 0.85;
		bool edge = (vis_n && py == 0) || (vis_s && py == ts - 1) || (vis_w && px == 0) || (vis_e && px == ts - 1);
		if (edge) {
			shroud_col = SHROUD_EDGE;
			shroud_alpha = explored_alpha * 0.55;
		}
	}

	vec3 col;
	float alpha;
	if (m <= 0.5) {
		col = mix(fog_col, shroud_col, t_exp);
		alpha = mix(fog_alpha, shroud_alpha, t_exp);
	} else {
		col = shroud_col;
		alpha = mix(shroud_alpha, 0.0, t_vis);
	}

	COLOR = vec4(col, alpha);
}
"""

var map_size: Vector2i = Vector2i.ZERO
var tile_size: int = DEFAULT_TILE_SIZE

static var _shared_shader: Shader = null

var _rect: ColorRect
var _mat: ShaderMaterial
var _mask_img: Image
var _mask_tex: ImageTexture
var _revealed: Dictionary = {}      # Vector2i -> true (stage 1 or 2)
var _visible_tiles: Dictionary = {} # Vector2i -> true (stage 2 only)
var _current: Dictionary = {}       # Vector2i -> float current mask (0..1)
var _target: Dictionary = {}        # Vector2i -> float target mask (0.0, 0.5, 1.0)
var _fading: Dictionary = {}        # Vector2i -> true (keys currently moving toward target)
var _ready_done: bool = false


func _ready() -> void:
	z_index = 12
	if _shared_shader == null:
		_shared_shader = Shader.new()
		_shared_shader.code = SHADER_CODE

	_rect = ColorRect.new()
	_rect.name = "FogOverlay"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mat = ShaderMaterial.new()
	_mat.shader = _shared_shader
	_rect.material = _mat
	add_child(_rect)
	_ready_done = true
	if map_size != Vector2i.ZERO:
		_allocate_mask()


func _process(delta: float) -> void:
	if _fading.is_empty():
		return
	var step: float = delta * 4.5
	var done: Array[Vector2i] = []
	for tile_var: Variant in _fading.keys():
		var tile: Vector2i = tile_var
		var cur: float = _current.get(tile, MASK_UNEXPLORED)
		var tgt: float = _target.get(tile, MASK_UNEXPLORED)
		var nxt: float = move_toward(cur, tgt, step)
		_current[tile] = nxt
		if _mask_img != null:
			_mask_img.set_pixel(tile.x, tile.y, Color(nxt, 0.0, 0.0, 1.0))
		if is_equal_approx(nxt, tgt):
			done.append(tile)
	for tile: Vector2i in done:
		_fading.erase(tile)
	if _mask_tex != null:
		_mask_tex.update(_mask_img)


func setup(p_map_size: Vector2i, p_tile_size: int = DEFAULT_TILE_SIZE) -> void:
	map_size = p_map_size
	tile_size = p_tile_size
	_clear_state()
	if _ready_done:
		_allocate_mask()


func reset(initial_center: Vector2i, initial_radius: float = 8.5) -> void:
	_clear_state()
	if _ready_done and _mask_img == null and map_size != Vector2i.ZERO:
		_allocate_mask()
	if _mask_img != null:
		_mask_img.fill(Color(MASK_UNEXPLORED, 0.0, 0.0, 1.0))
	update_vision([Vector3(float(initial_center.x), float(initial_center.y), initial_radius)], false)


## Updates live Stage 2 (visible) tiles from the given vision circles
## (each Vector3 is (tile_x, tile_y, radius_tiles)).
## Previously visible tiles outside all circles transition to Stage 1
## (explored, semi-transparent shroud).
func update_vision(sources: Array[Vector3], animate: bool = true) -> int:
	var new_visible: Dictionary = {}
	var newly_revealed: int = 0

	for src: Vector3 in sources:
		var cx: int = roundi(src.x)
		var cy: int = roundi(src.y)
		var radius: float = src.z
		var r_ceil: int = ceili(radius)
		var r_sq: float = radius * radius
		for dy: int in range(-r_ceil, r_ceil + 1):
			for dx: int in range(-r_ceil, r_ceil + 1):
				if float(dx * dx + dy * dy) > r_sq:
					continue
				var tile := Vector2i(cx + dx, cy + dy)
				if not _in_bounds(tile):
					continue
				new_visible[tile] = true
				if not _revealed.has(tile):
					_revealed[tile] = true
					newly_revealed += 1

	var dirty: bool = false

	# Tiles leaving view transition down to Stage 1 (MASK_EXPLORED = 0.5).
	for old_var: Variant in _visible_tiles.keys():
		var old_tile: Vector2i = old_var
		if not new_visible.has(old_tile):
			_set_tile_target(old_tile, MASK_EXPLORED, animate)
			dirty = true

	# Tiles entering view transition up to Stage 2 (MASK_VISIBLE = 1.0).
	for vis_var: Variant in new_visible.keys():
		var vis_tile: Vector2i = vis_var
		if not _visible_tiles.has(vis_tile):
			_set_tile_target(vis_tile, MASK_VISIBLE, animate)
			dirty = true

	_visible_tiles = new_visible

	if dirty and _mask_tex != null:
		_mask_tex.update(_mask_img)
	if newly_revealed > 0:
		tiles_revealed.emit(newly_revealed, _revealed.size())
	return newly_revealed


func is_revealed(tile: Vector2i) -> bool:
	return _revealed.has(tile)


func is_visible_tile(tile: Vector2i) -> bool:
	return _visible_tiles.has(tile)


func is_explored_only(tile: Vector2i) -> bool:
	return _revealed.has(tile) and not _visible_tiles.has(tile)


func get_revealed_count() -> int:
	return _revealed.size()


func get_visible_count() -> int:
	return _visible_tiles.size()


func get_explored_only_count() -> int:
	return maxi(0, _revealed.size() - _visible_tiles.size())


func get_total_tiles() -> int:
	return map_size.x * map_size.y


func get_tile_mask_target(tile: Vector2i) -> float:
	return _target.get(tile, MASK_UNEXPLORED)


func reveal_world_circle(world_pos: Vector2, radius_tiles: float, animate: bool = true) -> int:
	var local_pos: Vector2 = to_local(world_pos)
	var center := Vector2i(
		floori(local_pos.x / float(tile_size)),
		floori(local_pos.y / float(tile_size))
	)
	return reveal_circle(center, radius_tiles, animate)


func reveal_circle(center_tile: Vector2i, radius_tiles: float, animate: bool = true) -> int:
	var r_ceil: int = ceili(radius_tiles)
	var r_sq: float = radius_tiles * radius_tiles
	var newly: int = 0

	for dy: int in range(-r_ceil, r_ceil + 1):
		for dx: int in range(-r_ceil, r_ceil + 1):
			if float(dx * dx + dy * dy) > r_sq:
				continue
			var tile := Vector2i(center_tile.x + dx, center_tile.y + dy)
			if not _in_bounds(tile):
				continue
			_visible_tiles[tile] = true
			if not _revealed.has(tile):
				_revealed[tile] = true
				newly += 1
				_set_tile_target(tile, MASK_VISIBLE, animate)

	if newly == 0:
		return 0
	if _mask_tex != null:
		_mask_tex.update(_mask_img)
	tiles_revealed.emit(newly, _revealed.size())
	return newly


func reveal_all() -> void:
	var added: int = 0
	for y: int in range(map_size.y):
		for x: int in range(map_size.x):
			var tile := Vector2i(x, y)
			_visible_tiles[tile] = true
			_current[tile] = MASK_VISIBLE
			_target[tile] = MASK_VISIBLE
			if not _revealed.has(tile):
				_revealed[tile] = true
				added += 1
	_fading.clear()
	if _mask_img != null:
		_mask_img.fill(Color(MASK_VISIBLE, 0.0, 0.0, 1.0))
		_mask_tex.update(_mask_img)
	if added > 0:
		tiles_revealed.emit(added, _revealed.size())


func _clear_state() -> void:
	_revealed.clear()
	_visible_tiles.clear()
	_current.clear()
	_target.clear()
	_fading.clear()


func _set_tile_target(tile: Vector2i, target_val: float, animate: bool) -> void:
	_target[tile] = target_val
	if animate:
		var cur: float = _current.get(tile, MASK_UNEXPLORED)
		if not is_equal_approx(cur, target_val):
			_fading[tile] = true
	else:
		_fading.erase(tile)
		_current[tile] = target_val
		if _mask_img != null:
			_mask_img.set_pixel(tile.x, tile.y, Color(target_val, 0.0, 0.0, 1.0))


func _allocate_mask() -> void:
	_mask_img = Image.create(map_size.x, map_size.y, false, Image.FORMAT_R8)
	_mask_img.fill(Color(MASK_UNEXPLORED, 0.0, 0.0, 1.0))
	_mask_tex = ImageTexture.create_from_image(_mask_img)
	_rect.size = Vector2(float(map_size.x * tile_size), float(map_size.y * tile_size))
	_mat.set_shader_parameter(&"mask_tex", _mask_tex)
	_mat.set_shader_parameter(&"map_size", Vector2(float(map_size.x), float(map_size.y)))
	_mat.set_shader_parameter(&"tile_size", float(tile_size))


func _in_bounds(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < map_size.x and tile.y < map_size.y
