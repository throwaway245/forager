class_name Player
extends CharacterBody2D
## Top-down playable character. The node origin is at the character's feet.
## The player stands still while swinging the axe.

const IDLE_ANIMATION: StringName = &"idle"
const RUN_ANIMATION: StringName = &"run"
const CHOP_DAMAGE: int = 1

## Movement speed in world pixels per second.
@export var speed: float = 70.0
@export var look: PlayerLook

var _chop_target: WorldTree = null

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var axe: HeldTool = $Axe
@onready var reach: Area2D = $Reach


func _ready() -> void:
	apply_look(look)
	axe.struck.connect(_on_axe_struck)


## Switches the player's visual style. Safe to call while the game is running.
func apply_look(new_look: PlayerLook) -> void:
	look = new_look
	sprite.sprite_frames = look.frames
	sprite.position = look.sprite_position
	axe.pivot.position = look.grip_position
	sprite.play(IDLE_ANIMATION)


func _physics_process(_delta: float) -> void:
	if Input.is_action_pressed(&"use_tool") and not axe.is_swinging():
		_start_chop()
	var direction: Vector2 = Vector2.ZERO
	if not axe.is_swinging():
		direction = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = direction * speed
	move_and_slide()
	_face(direction.x)
	sprite.play(IDLE_ANIMATION if direction.is_zero_approx() else RUN_ANIMATION)


func _start_chop() -> void:
	_chop_target = _find_nearest_tree()
	if _chop_target != null:
		_face(_chop_target.global_position.x - global_position.x)
	axe.swing()


func _on_axe_struck() -> void:
	if _chop_target != null:
		_chop_target.chop(CHOP_DAMAGE, global_position)
		_chop_target = null


func _find_nearest_tree() -> WorldTree:
	var nearest: WorldTree = null
	var nearest_distance: float = INF
	for body: Node2D in reach.get_overlapping_bodies():
		var tree: WorldTree = body as WorldTree
		if tree == null or tree.is_felled:
			continue
		var distance: float = global_position.distance_squared_to(tree.global_position)
		if distance < nearest_distance:
			nearest = tree
			nearest_distance = distance
	return nearest


## The art faces right. Without horizontal movement the last facing is kept.
func _face(horizontal: float) -> void:
	if is_zero_approx(horizontal):
		return
	sprite.flip_h = horizontal < 0.0
	axe.scale.x = -1.0 if sprite.flip_h else 1.0
