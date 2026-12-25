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
## Clicking this box opens the station's crafting menu.
const CLICK_BOX: Rect2 = Rect2(-19, -44, 38, 48)

## The player clicked the station, which opens its menu.
signal clicked(station: WorkStation)

const KIND_NAMES: Dictionary[Kind, String] = {
	Kind.SMITHY: "Smithy",
	Kind.STOVE: "Cook Stove",
	Kind.TAILOR: "Tailor's Bench",
	Kind.STILL: "Ale Still",
	Kind.CARPENTRY: "Carpenter's Bench",
	Kind.LOOM: "Weaving Loom",
	Kind.ALCHEMY: "Alchemy Table",
	Kind.JEWELER: "Jeweller's Bench",
	Kind.BUTCHER: "Butcher Block",
}

@export var kind: Kind = Kind.SMITHY

var _elapsed: float = 0.0

@onready var sprite: Sprite2D = $Sprite


## A readable name for the menu title.
static func kind_name(which: Kind) -> String:
	return KIND_NAMES.get(which, "Work Station")


func _ready() -> void:
	_show_frame(0)


func _process(delta: float) -> void:
	_elapsed += delta
	_show_frame(floori(_elapsed / FRAME_SECONDS[kind]) % FRAME_COUNT)


## A station is a physical object: clicking it opens its crafting menu.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if not CLICK_BOX.has_point(get_local_mouse_position()):
		return
	clicked.emit(self)
	get_viewport().set_input_as_handled()


func _show_frame(index: int) -> void:
	sprite.frame_coords = Vector2i(index, int(kind))
