class_name FogOfWar
extends Node2D
## Clicky Islands-style tile-based fog of war.
## Covers unexplored 16x16 map tiles with a dark charcoal pixel-textured shroud
## rendered via a single lightweight mask texture + CanvasItem shader (zero
## TileMapLayer overhead, instant boot, crisp stair-stepped dithered edges).

signal tiles_revealed(newly_revealed: int, total_revealed: int)

const DEFAULT_TILE_SIZE: int = 16

const SHADER_CODE: String = """
shader_type canvas_item;

uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(84.0, 54.0);
uniform float tile_size = 16.0;

const vec3 FOG_BASE = vec3(0.078, 0.075, 0.094);     // #141318
const vec3 FOG_SPEC_A = vec3(0.122, 0.114, 0.153);   // #1f1d27
const vec3 FOG_SPEC_B = vec3(0.098, 0.094, 0.125);   // #191820
const vec3 FOG_FRINGE = vec3(0.141, 0.133, 0.173);   // #24222c

float tile_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453123);
}

float is_rev(vec2 cell) {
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

	float revealed = is_rev(cell);
	if (revealed >= 0.99) {
		discard;
	}

	// Base charcoal shroud with subtle repeating pixel speckles.
	vec3 col = FOG_BASE;
	float h = tile_hash(cell);
	vec2 dot_a = floor(vec2(mod(h * 113.0, tile_size), mod(h * 71.0, tile_size)));
	vec2 dot_b = floor(vec2(mod(h * 59.0 + 7.0, tile_size), mod(h * 97.0 + 5.0, tile_size)));
	if (local_px == dot_a) {
		col = FOG_SPEC_A;
	} else if (local_px == dot_b) {
		col = FOG_SPEC_B;
	}

	// Crisp 1-2px stair-stepped dithered fringe facing revealed neighbor tiles.
	float alpha = 1.0 - revealed;
	if (revealed < 0.01) {
		bool open_n = is_rev(cell + vec2(0.0, -1.0)) > 0.5;
		bool open_s = is_rev(cell + vec2(0.0, 1.0)) > 0.5;
		bool open_w = is_rev(cell + vec2(-1.0, 0.0)) > 0.5;
		bool open_e = is_rev(cell + vec2(1.0, 0.0)) > 0.5;

		bool outer = false;
		bool rim = false;
		int px = int(local_px.x);
		int py = int(local_px.y);
		int ts = int(tile_size);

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
			col = FOG_BASE;
			alpha = 0.35;
		} else if (rim) {
			col = FOG_FRINGE;
		}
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
var _revealed: Dictionary = {}  # Vector2i -> true
var _fading: Dictionary = {}    # Vector2i -> float progress (0..1)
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
	var done: Array[Vector2i] = []
	for tile_var: Variant in _fading.keys():
		var tile: Vector2i = tile_var
		var cur_p: float = _fading[tile]
		var p: float = cur_p + delta * 4.5
		if p >= 1.0:
			_mask_img.set_pixel(tile.x, tile.y, Color(1.0, 0.0, 0.0, 1.0))
			done.append(tile)
		else:
			_fading[tile] = p
			_mask_img.set_pixel(tile.x, tile.y, Color(p, 0.0, 0.0, 1.0))
	for tile: Vector2i in done:
		_fading.erase(tile)
	_mask_tex.update(_mask_img)


func setup(p_map_size: Vector2i, p_tile_size: int = DEFAULT_TILE_SIZE) -> void:
	map_size = p_map_size
	tile_size = p_tile_size
	_revealed.clear()
	_fading.clear()
	if _ready_done:
		_allocate_mask()


func reset(initial_center: Vector2i, initial_radius: float = 8.5) -> void:
	_revealed.clear()
	_fading.clear()
	if _ready_done and _mask_img == null and map_size != Vector2i.ZERO:
		_allocate_mask()
	if _mask_img != null:
		_mask_img.fill(Color(0.0, 0.0, 0.0, 1.0))
	_mark_circle_revealed(initial_center, initial_radius, false)
	if _mask_tex != null:
		_mask_tex.update(_mask_img)


func is_revealed(tile: Vector2i) -> bool:
	return _revealed.has(tile)


func get_revealed_count() -> int:
	return _revealed.size()


func get_total_tiles() -> int:
	return map_size.x * map_size.y


func reveal_world_circle(world_pos: Vector2, radius_tiles: float, animate: bool = true) -> int:
	var local_pos: Vector2 = to_local(world_pos)
	var center := Vector2i(
		floori(local_pos.x / float(tile_size)),
		floori(local_pos.y / float(tile_size))
	)
	return reveal_circle(center, radius_tiles, animate)


func reveal_circle(center_tile: Vector2i, radius_tiles: float, animate: bool = true) -> int:
	var newly: Array[Vector2i] = _mark_circle_revealed(center_tile, radius_tiles, animate)
	if newly.is_empty():
		return 0
	if _mask_tex != null:
		_mask_tex.update(_mask_img)
	tiles_revealed.emit(newly.size(), _revealed.size())
	return newly.size()


func reveal_all() -> void:
	var added: int = 0
	for y: int in range(map_size.y):
		for x: int in range(map_size.x):
			var tile := Vector2i(x, y)
			if not _revealed.has(tile):
				_revealed[tile] = true
				added += 1
	_fading.clear()
	if _mask_img != null:
		_mask_img.fill(Color(1.0, 0.0, 0.0, 1.0))
		_mask_tex.update(_mask_img)
	if added > 0:
		tiles_revealed.emit(added, _revealed.size())


func _allocate_mask() -> void:
	_mask_img = Image.create(map_size.x, map_size.y, false, Image.FORMAT_R8)
	_mask_img.fill(Color(0.0, 0.0, 0.0, 1.0))
	_mask_tex = ImageTexture.create_from_image(_mask_img)
	_rect.size = Vector2(float(map_size.x * tile_size), float(map_size.y * tile_size))
	_mat.set_shader_parameter(&"mask_tex", _mask_tex)
	_mat.set_shader_parameter(&"map_size", Vector2(float(map_size.x), float(map_size.y)))
	_mat.set_shader_parameter(&"tile_size", float(tile_size))


func _mark_circle_revealed(center_tile: Vector2i, radius_tiles: float, animate: bool) -> Array[Vector2i]:
	var r_ceil: int = ceili(radius_tiles)
	var r_sq: float = radius_tiles * radius_tiles
	var newly: Array[Vector2i] = []

	for dy: int in range(-r_ceil, r_ceil + 1):
		for dx: int in range(-r_ceil, r_ceil + 1):
			if float(dx * dx + dy * dy) > r_sq:
				continue
			var tile := Vector2i(center_tile.x + dx, center_tile.y + dy)
			if not _in_bounds(tile) or _revealed.has(tile):
				continue
			_revealed[tile] = true
			newly.append(tile)
			if _mask_img != null:
				if animate:
					_fading[tile] = 0.02
					_mask_img.set_pixel(tile.x, tile.y, Color(0.02, 0.0, 0.0, 1.0))
				else:
					_fading.erase(tile)
					_mask_img.set_pixel(tile.x, tile.y, Color(1.0, 0.0, 0.0, 1.0))
	return newly


func _in_bounds(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < map_size.x and tile.y < map_size.y
