class_name HeldTool
extends Node2D
## The tool in the player's hand. The node origin is the grip, and flipping
## scale.x mirrors the tool together with its swing.
##
## Item icons have the blade on the upper left. The scene mirrors the sprite along
## its handle (flip_h plus a quarter turn), so the blade leads the swing.

## Emitted at the moment the swing connects.
signal struck

const REST_ANGLE: float = -0.35
const RAISED_ANGLE: float = -1.3
const IMPACT_ANGLE: float = 0.8
const RAISE_SECONDS: float = 0.12
const STRIKE_SECONDS: float = 0.08
const RECOVER_SECONDS: float = 0.18

@export var item: ItemData

var _swing: Tween

@onready var pivot: Node2D = $Pivot
@onready var sprite: Sprite2D = $Pivot/Sprite


func _ready() -> void:
	sprite.texture = item.icon
	pivot.rotation = REST_ANGLE


func is_swinging() -> bool:
	return _swing != null and _swing.is_running()


func swing() -> void:
	if is_swinging():
		return
	_swing = create_tween()
	_swing.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_swing.tween_property(pivot, ^"rotation", RAISED_ANGLE, RAISE_SECONDS)
	_swing.tween_property(pivot, ^"rotation", IMPACT_ANGLE, STRIKE_SECONDS)
	_swing.tween_callback(struck.emit)
	_swing.tween_property(pivot, ^"rotation", REST_ANGLE, RECOVER_SECONDS)
