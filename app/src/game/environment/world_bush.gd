class_name WorldBush
extends StaticBody2D
## A wide, solid bush. The node origin sits at the bottom-centre so a y-sorted
## parent draws characters in front of or behind it. It turns translucent while
## the player is hidden behind it.

## Area covered by the leaves, relative to the origin.
const LEAVES: Rect2 = Rect2(-29, -29, 58, 29)
## Ground area that blocks movement, relative to the origin.
const FOOTPRINT: Rect2 = Rect2(-26, -9, 52, 9)
const HIDING_ALPHA: float = 0.45
const FADE_SECONDS: float = 0.15

@export var mirrored: bool = false

var _fade: Tween

@onready var sprite: Sprite2D = $Sprite
@onready var behind: Area2D = $Behind


func _ready() -> void:
	sprite.flip_h = mirrored
	behind.body_entered.connect(_on_behind_body_entered)
	behind.body_exited.connect(_on_behind_body_exited)


func _on_behind_body_entered(body: Node2D) -> void:
	if body is Player:
		_fade_to(HIDING_ALPHA)


func _on_behind_body_exited(body: Node2D) -> void:
	if body is Player and is_inside_tree():
		_fade_to(1.0)


func _fade_to(alpha: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(sprite, ^"modulate:a", alpha, FADE_SECONDS)
