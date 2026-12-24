class_name Player
extends CharacterBody2D
## Top-down playable character. The node origin is at the character's feet.
## The player stands still while swinging the axe.

const IDLE_ANIMATION: StringName = &"idle"
const RUN_ANIMATION: StringName = &"run"
const CHOP_DAMAGE: int = 1
const MINE_DAMAGE: int = 1
const MAX_HEALTH: int = 10

## Movement speed in world pixels per second.
@export var speed: float = 70.0
@export var look: PlayerLook

var health: Health = Health.new(MAX_HEALTH)

## Tile direction the player last walked in.
var facing: Vector2i = Vector2i.RIGHT

var _is_tool_enabled: bool = true
var _chop_target: WorldTree = null
var _mine_target: WorldOre = null
var _gather_target: WorldDeposit = null
var _ruin_target: WorldRuin = null

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var axe: HeldTool = $Axe
@onready var reach: Area2D = $Reach


func _ready() -> void:
	apply_look(look)
	axe.struck.connect(_on_axe_struck)


## Updates the texture shown on the player's held tool (falls back to axe icon if null).
func set_held_icon(icon: Texture2D) -> void:
	if axe == null or axe.sprite == null:
		return
	axe.sprite.texture = icon if icon != null else axe.item.icon


## Puts the tool away, for example while the player is building.
func set_tool_enabled(enabled: bool) -> void:
	_is_tool_enabled = enabled
	axe.visible = enabled


## Switches the player's visual style. Safe to call while the game is running.
func apply_look(new_look: PlayerLook) -> void:
	look = new_look
	sprite.sprite_frames = look.frames
	sprite.position = look.sprite_position
	axe.pivot.position = look.grip_position
	sprite.play(IDLE_ANIMATION)


func _physics_process(_delta: float) -> void:
	if _is_tool_enabled and Input.is_action_pressed(&"use_tool") and not axe.is_swinging() and not _is_clicking_ui():
		var target: Node2D = _find_nearest_harvestable()
		if target is WorldChest:
			# Once per press, and by hand: holding the button must not flap the lid.
			if Input.is_action_just_pressed(&"use_tool"):
				_face(target.global_position.x - global_position.x)
				(target as WorldChest).toggle(self)
		else:
			_start_action(target)
	var direction: Vector2 = Vector2.ZERO
	if not axe.is_swinging():
		direction = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if not direction.is_zero_approx():
		facing = Vector2i(signi(roundi(direction.x * 2.0)), 0)
		if absf(direction.y) > absf(direction.x):
			facing = Vector2i(0, signi(roundi(direction.y * 2.0)))
	velocity = direction * speed
	move_and_slide()
	_face(direction.x)
	sprite.play(IDLE_ANIMATION if direction.is_zero_approx() else RUN_ANIMATION)


func _start_action(nearest_node: Node2D) -> void:
	_chop_target = null
	_mine_target = null
	_gather_target = null
	_ruin_target = null
	if nearest_node is WorldTree:
		_chop_target = nearest_node as WorldTree
	elif nearest_node is WorldOre:
		_mine_target = nearest_node as WorldOre
	elif nearest_node is WorldDeposit:
		_gather_target = nearest_node as WorldDeposit
	elif nearest_node is WorldRuin:
		_ruin_target = nearest_node as WorldRuin
	if nearest_node != null:
		_face(nearest_node.global_position.x - global_position.x)
	axe.swing()


func _on_axe_struck() -> void:
	if _chop_target != null:
		_chop_target.chop(CHOP_DAMAGE, global_position)
		_chop_target = null
	elif _mine_target != null:
		_mine_target.mine(MINE_DAMAGE, global_position, self)
		_mine_target = null
	elif _gather_target != null:
		_gather_target.gather()
		_gather_target = null
	elif _ruin_target != null:
		_ruin_target.dig()
		_ruin_target = null


## A click on a button must not also swing the tool. Keys and gamepad still do.
func _is_clicking_ui() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_viewport().gui_get_hovered_control() != null


func _find_nearest_harvestable() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance: float = INF
	for body: Node2D in reach.get_overlapping_bodies():
		var valid: bool = false
		if body is WorldTree:
			valid = not (body as WorldTree).is_felled
		elif body is WorldOre:
			valid = not (body as WorldOre).is_depleted
		elif body is WorldDeposit or body is WorldChest:
			valid = true
		elif body is WorldRuin:
			valid = not (body as WorldRuin).is_dug
		if not valid:
			continue
		var distance: float = global_position.distance_squared_to(body.global_position)
		if distance < nearest_distance:
			nearest = body
			nearest_distance = distance
	return nearest


## The art faces right. Without horizontal movement the last facing is kept.
func _face(horizontal: float) -> void:
	if is_zero_approx(horizontal):
		return
	sprite.flip_h = horizontal < 0.0
	axe.scale.x = -1.0 if sprite.flip_h else 1.0
