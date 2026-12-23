class_name CloudShadows
extends Node2D
## Drifting top-down shadows of procedural clouds (see CloudVolume). They fall on
## everything in the world, but stay below the fog of war.

const SHADER_CODE: String = """
shader_type canvas_item;

uniform sampler2D shadow_map : filter_nearest, repeat_enable;
uniform vec2 area_size;
uniform vec2 repeat_size;
uniform vec2 drift;
uniform vec4 shadow_color : source_color;

void fragment() {
	// Moving in whole world pixels keeps the shadows crisp.
	vec2 pixel = floor(UV * area_size) + 0.5 - floor(drift);
	float shade = texture(shadow_map, pixel / repeat_size).r;
	COLOR = vec4(shadow_color.rgb, shadow_color.a * shade);
}
"""

## World pixels per cloud cell.
const CELL_PIXELS: float = 2.0
## Starting drift that lets a cloud pass over the default camp from the start.
const START_DRIFT: Vector2 = Vector2(345, 150)

## Drift in world pixels per second.
@export var wind: Vector2 = Vector2(5.0, 1.5)
## Colour of the deepest shadow. Alpha sets its strength.
@export var shadow_color: Color = Color(0.09, 0.07, 0.2, 0.3)

var drift: Vector2 = Vector2.ZERO

static var _shader: Shader = null

var _rect: ColorRect
var _material: ShaderMaterial
var _repeat_size: Vector2 = Vector2(CloudVolume.SIZE) * CELL_PIXELS


func _init() -> void:
	z_index = 11
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _material
	add_child(_rect)


## Covers `area_size` world pixels with the shadows of newly generated clouds.
func setup(area_size: Vector2, seed_value: int) -> void:
	_rect.size = area_size
	drift = START_DRIFT
	var shadow: Image = CloudVolume.new(seed_value).bake_shadow()
	_material.set_shader_parameter(&"shadow_map", ImageTexture.create_from_image(shadow))
	_material.set_shader_parameter(&"area_size", area_size)
	_material.set_shader_parameter(&"repeat_size", _repeat_size)
	_material.set_shader_parameter(&"shadow_color", shadow_color)
	_material.set_shader_parameter(&"drift", drift)


func _process(delta: float) -> void:
	# The clouds repeat, so wrapping is invisible and keeps the numbers small.
	drift = (drift + wind * delta).posmodv(_repeat_size)
	_material.set_shader_parameter(&"drift", drift)
