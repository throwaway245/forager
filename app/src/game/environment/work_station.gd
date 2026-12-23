class_name WorkStation
extends StaticBody2D
## An animated, solid crafting station beside the camp. The node origin sits at
## the bottom-centre so a y-sorted parent draws characters in front of or behind it.

## The order matches the rows of the sprite sheet.
enum Kind { SMITHY, STOVE, TAILOR, STILL, CARPENTRY, LOOM, ALCHEMY, JEWELER, BUTCHER }

const FRAME_COUNT: int = 3
const FRAME_SECONDS: Dictionary[Kind, float] = {
	Kind.SMITHY: 0.2,
	Kind.STOVE: 0.16,
	Kind.TAILOR: 0.2,
	Kind.STILL: 0.18,
	Kind.CARPENTRY: 0.45,
	Kind.LOOM: 0.3,
	Kind.ALCHEMY: 0.4,
	Kind.JEWELER: 0.35,
	Kind.BUTCHER: 0.4,
}
## Ground area that blocks movement, relative to the origin.
const FOOTPRINT: Rect2 = Rect2(-13, -12, 26, 12)

@export var kind: Kind = Kind.SMITHY

var _elapsed: float = 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	_show_frame(0)


func _process(delta: float) -> void:
	_elapsed += delta
	_show_frame(floori(_elapsed / FRAME_SECONDS[kind]) % FRAME_COUNT)


func _show_frame(index: int) -> void:
	sprite.frame_coords = Vector2i(index, int(kind))
