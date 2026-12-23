class_name Villager
extends Node2D
## Autonomous woodcutter villager using the smaller/original player model.
## Spawns in front of the starter tent, walks to the nearest standing birch
## tree, harvests wood from it one trip at a time until it falls, carries
## each load back to the tent, and repeats until the island is cleared.

signal wood_delivered(amount: int)

enum State { IDLE, WALK_TO_TREE, CHOP, RETURN_HOME, DROP_OFF }

const IDLE_ANIMATION: StringName = &"idle"
const RUN_ANIMATION: StringName = &"run"
const WOOD_PER_TRIP: int = 1
const CHOP_DAMAGE: int = 1
const DROP_OFF_PAUSE: float = 0.45
const ARRIVE_DISTANCE: float = 4.0

@export var speed: float = 48.0
@export var look: PlayerLook

var state: State = State.IDLE
var home_position: Vector2 = Vector2.ZERO
var target_tree: WorldTree = null
var carrying_wood: int = 0
var total_wood_delivered: int = 0

var _trees_root: Node2D = null
var _fog: FogOfWar = null
var _ground: IslandMap = null
var _clicky: ClickyState = null
var _preferred_tree: WorldTree = null
var _stand_point: Vector2 = Vector2.ZERO
var _pause_timer: float = 0.0
var _chop_cooldown: float = 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var axe: HeldTool = $Axe
@onready var carry_sprite: Sprite2D = $CarrySprite


func _ready() -> void:
	if look != null:
		apply_look(look)
	axe.struck.connect(_on_axe_struck)
	carry_sprite.texture = _make_wood_log_texture()
	carry_sprite.visible = false
	carry_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Slight warm tint so the villager reads distinctly from the player at a glance.
	sprite.modulate = Color(0.95, 0.90, 0.80)


func setup(
		spawn_pos: Vector2,
		p_home_pos: Vector2,
		trees_root: Node2D,
		fog: FogOfWar = null,
		ground: IslandMap = null,
		clicky: ClickyState = null
) -> void:
	global_position = spawn_pos
	home_position = p_home_pos
	_trees_root = trees_root
	_fog = fog
	_ground = ground
	_clicky = clicky
	target_tree = null
	_preferred_tree = null
	carrying_wood = 0
	if carry_sprite != null:
		carry_sprite.visible = false
	if axe != null:
		axe.visible = true
	state = State.IDLE
	_pause_timer = 0.25


func apply_look(new_look: PlayerLook) -> void:
	look = new_look
	sprite.sprite_frames = look.frames
	sprite.position = look.sprite_position
	axe.pivot.position = look.grip_position
	sprite.play(IDLE_ANIMATION)


func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			_play_anim(IDLE_ANIMATION)
			_pause_timer -= delta
			if _pause_timer <= 0.0:
				_pick_next_tree()
		State.WALK_TO_TREE:
			_step_walk_to_tree(delta)
		State.CHOP:
			_step_chop(delta)
		State.RETURN_HOME:
			_step_return_home(delta)
		State.DROP_OFF:
			_play_anim(IDLE_ANIMATION)
			_pause_timer -= delta
			if _pause_timer <= 0.0:
				_pick_next_tree()


func _pick_next_tree() -> void:
	if _trees_root == null:
		state = State.IDLE
		_pause_timer = 0.5
		return

	# Keep harvesting the same standing tree until it finally falls.
	if _preferred_tree != null and is_instance_valid(_preferred_tree) and not _preferred_tree.is_felled and not _preferred_tree.is_queued_for_deletion():
		target_tree = _preferred_tree
	else:
		_preferred_tree = null
		var best_revealed: WorldTree = null
		var best_revealed_dist: float = INF
		var best_any: WorldTree = null
		var best_any_dist: float = INF

		for child: Node in _trees_root.get_children():
			var wt: WorldTree = child as WorldTree
			if wt == null or wt.is_felled or wt.is_queued_for_deletion():
				continue
			var d: float = global_position.distance_squared_to(wt.global_position)
			if d < best_any_dist:
				best_any = wt
				best_any_dist = d
			if _fog != null and _ground != null:
				if _fog.is_revealed(_ground.world_to_tile(wt.global_position)) and d < best_revealed_dist:
					best_revealed = wt
					best_revealed_dist = d

		target_tree = best_revealed if best_revealed != null else best_any
	if target_tree == null:
		state = State.IDLE
		_pause_timer = 1.0
		return

	var side: float = -1.0 if global_position.x <= target_tree.global_position.x else 1.0
	_stand_point = target_tree.global_position + Vector2(side * 16.0, 2.0)
	state = State.WALK_TO_TREE


func _step_walk_to_tree(delta: float) -> void:
	if target_tree == null or not is_instance_valid(target_tree) or target_tree.is_felled:
		_pick_next_tree()
		return
	if _move_toward(_stand_point, delta):
		_face(target_tree.global_position.x - global_position.x)
		_play_anim(IDLE_ANIMATION)
		_chop_cooldown = 0.05
		state = State.CHOP


func _step_chop(delta: float) -> void:
	if target_tree == null or not is_instance_valid(target_tree):
		_pick_next_tree()
		return
	if target_tree.is_felled:
		_start_returning_with_wood()
		return

	_face(target_tree.global_position.x - global_position.x)
	_play_anim(IDLE_ANIMATION)
	if axe.is_swinging():
		return
	_chop_cooldown -= delta
	if _chop_cooldown <= 0.0:
		axe.swing()
		_chop_cooldown = 0.14


func _on_axe_struck() -> void:
	if state != State.CHOP:
		return
	if target_tree == null or not is_instance_valid(target_tree) or target_tree.is_felled:
		_preferred_tree = null
		_pick_next_tree()
		return
	target_tree.chop(CHOP_DAMAGE, global_position)
	_preferred_tree = null if target_tree.is_felled else target_tree
	_start_returning_with_wood()


func _start_returning_with_wood() -> void:
	carrying_wood = WOOD_PER_TRIP
	carry_sprite.visible = true
	axe.visible = false
	target_tree = null
	state = State.RETURN_HOME


func _step_return_home(delta: float) -> void:
	if _move_toward(home_position, delta):
		_deliver_wood()


func _deliver_wood() -> void:
	var delivered: int = carrying_wood
	carrying_wood = 0
	carry_sprite.visible = false
	axe.visible = true
	if delivered > 0:
		total_wood_delivered += delivered
		if _clicky != null:
			_clicky.add_resource(&"wood", delivered)
			_clicky.floating_text.emit(
				home_position + Vector2(0, -24),
				"+%d Wood" % delivered,
				Color("#d49b57")
			)
		wood_delivered.emit(delivered)
	_pause_timer = DROP_OFF_PAUSE
	state = State.DROP_OFF


func _move_toward(dest: Vector2, delta: float) -> bool:
	var offset: Vector2 = dest - global_position
	var dist: float = offset.length()
	if dist <= ARRIVE_DISTANCE:
		global_position = dest
		return true
	var step: float = minf(speed * delta, dist)
	var dir: Vector2 = offset / dist
	global_position += dir * step
	_face(dir.x)
	_play_anim(RUN_ANIMATION)
	return false


func _face(horizontal: float) -> void:
	if is_zero_approx(horizontal):
		return
	sprite.flip_h = horizontal < 0.0
	axe.scale.x = -1.0 if sprite.flip_h else 1.0


func _play_anim(anim: StringName) -> void:
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)


static func _make_wood_log_texture() -> ImageTexture:
	var img: Image = Image.create(12, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline := Color("#231919")
	var bark := Color("#d4cab8")       # birch bark!
	var bark_shade := Color("#9e9484")
	var mark := Color("#463f3a")
	var cut := Color("#e0b878")
	var cut_ring := Color("#b0834a")
	# Outline box
	for y: int in range(1, 7):
		for x: int in range(1, 11):
			img.set_pixel(x, y, outline)
	# Birch log body
	for x: int in range(2, 9):
		img.set_pixel(x, 2, bark)
		img.set_pixel(x, 3, bark)
		img.set_pixel(x, 4, bark_shade)
		img.set_pixel(x, 5, bark_shade)
	# Characteristic dark birch dashes
	img.set_pixel(3, 2, mark)
	img.set_pixel(6, 3, mark)
	img.set_pixel(5, 5, mark)
	# Cut end ring on the right
	for y: int in range(2, 6):
		img.set_pixel(9, y, cut)
	img.set_pixel(9, 3, cut_ring)
	img.set_pixel(9, 4, cut)
	return ImageTexture.create_from_image(img)
