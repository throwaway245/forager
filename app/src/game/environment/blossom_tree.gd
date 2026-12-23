class_name BlossomTree
extends StaticBody2D
## Standalone white blossom tree extracted from the h4rd3r island artwork.
## The node origin sits at the base of the trunk for y-sorting. The canopy
## turns translucent when the player walks behind it.

const HIDING_ALPHA: float = 0.45
const FADE_SECONDS: float = 0.15

var _fade: Tween

@onready var sprite: Sprite2D = $Sprite
@onready var canopy: Area2D = $Canopy


func _ready() -> void:
	canopy.body_entered.connect(_on_canopy_body_entered)
	canopy.body_exited.connect(_on_canopy_body_exited)


func _on_canopy_body_entered(body: Node2D) -> void:
	if body is Player:
		_fade_to(HIDING_ALPHA)


func _on_canopy_body_exited(body: Node2D) -> void:
	if body is Player and is_inside_tree():
		_fade_to(1.0)


func _fade_to(alpha: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(sprite, ^"modulate:a", alpha, FADE_SECONDS)
