class_name Villager
extends Node2D
## Autonomous gatherer villager using the smaller/original player model.
## Spawns in front of the starter tent and alternates between mining ore with a
## pickaxe and chopping birch trees with an axe. Each trip brings one load back
## to the tent, or puts ore on a conveyor belt that leads there when that is a
## shorter walk. It keeps using the same ore site or tree until that is used up,
## and does only the remaining job when the island runs out of the other.

signal wood_delivered(amount: int)
signal ore_delivered(ore_type: WorldOre.OreType, amount: int)
## The ore is on a belt and still has to reach the tent.
signal ore_loaded(ore_type: WorldOre.OreType)

enum State { IDLE, WALK_TO_TREE, CHOP, WALK_TO_ORE, MINE, RETURN_HOME, DROP_OFF, WALK_TO_BELT }

const IDLE_ANIMATION: StringName = &"idle"
const RUN_ANIMATION: StringName = &"run"
## Swings needed to break one load of ore or wood loose.
const HITS_PER_LOAD: int = 3
const WOOD_PER_TRIP: int = 1
const CHOP_DAMAGE: int = 1
const MINE_DAMAGE: int = 1
const DROP_OFF_PAUSE: float = 0.45
const ARRIVE_DISTANCE: float = 4.0
## Distance to the middle of a belt while putting something on it.
const BELT_STAND_DISTANCE: float = 13.0
## How long to wait for a gap on a full belt before walking to the tent instead.
const BELT_PATIENCE: float = 4.0

@export var speed: float = 48.0
@export var look: PlayerLook
@export var pickaxe: ItemData

var state: State = State.IDLE
var home_position: Vector2 = Vector2.ZERO
var target_tree: WorldTree = null
var carrying_wood: int = 0
var total_wood_delivered: int = 0
var target_ore: WorldOre = null
var carrying_ore: int = 0
var carrying_ore_type: WorldOre.OreType = WorldOre.OreType.COPPER
var total_ore_delivered: int = 0
var total_ore_loaded: int = 0
## Belts to put ore on; without them all ore is carried to the tent.
var conveyors: ConveyorNetwork = null

var _trees_root: Node2D = null
var _ores_root: Node2D = null
var _fog: FogOfWar = null
var _ground: IslandMap = null
var _clicky: ClickyState = null
var _preferred_tree: WorldTree = null
var _preferred_ore: WorldOre = null
var _ore_is_next: bool = true
var _wood_texture: Texture2D = null
var _stand_point: Vector2 = Vector2.ZERO
var _belt_tile: Vector2i = Vector2i.ZERO
var _belt_wait: float = 0.0
var _pause_timer: float = 0.0
var _swing_cooldown: float = 0.0
var _hits_done: int = 0
var _pathfinder: CampPathfinder = CampPathfinder.new()
var _route: Array[Vector2] = []

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var axe: HeldTool = $Axe
@onready var carry_sprite: Sprite2D = $CarrySprite


func _ready() -> void:
	if look != null:
		apply_look(look)
	axe.struck.connect(_on_axe_struck)
	_wood_texture = _make_wood_log_texture()
	carry_sprite.texture = _wood_texture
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
		clicky: ClickyState = null,
		ores_root: Node2D = null,
		obstacles: Array[Rect2] = []
) -> void:
	global_position = spawn_pos
	home_position = p_home_pos
	_trees_root = trees_root
	_ores_root = ores_root
	_pathfinder = CampPathfinder.new(obstacles)
	_route.clear()
	_fog = fog
	_ground = ground
	_clicky = clicky
	target_tree = null
	_preferred_tree = null
	target_ore = null
	_preferred_ore = null
	_ore_is_next = true
	carrying_wood = 0
	carrying_ore = 0
	if carry_sprite != null:
		carry_sprite.visible = false
	if axe != null:
		axe.visible = true
	state = State.IDLE
	_pause_timer = 0.25


## Replaces the solid areas to walk around, for example after something was built.
func set_obstacles(obstacles: Array[Rect2]) -> void:
	_pathfinder = CampPathfinder.new(obstacles)
	_route.clear()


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
				_pick_next_job()
		State.WALK_TO_TREE:
			_step_walk_to_tree(delta)
		State.CHOP:
			_step_chop(delta)
		State.WALK_TO_ORE:
			_step_walk_to_ore(delta)
		State.MINE:
			_step_mine(delta)
		State.RETURN_HOME:
			_step_return_home(delta)
		State.WALK_TO_BELT:
			_step_walk_to_belt(delta)
		State.DROP_OFF:
			_play_anim(IDLE_ANIMATION)
			_pause_timer -= delta
			if _pause_timer <= 0.0:
				_pick_next_job()


func _pick_next_job() -> void:
	_hits_done = 0
	var found: bool = false
	if _ore_is_next:
		found = _start_ore_job() or _start_tree_job()
	else:
		found = _start_tree_job() or _start_ore_job()
	if not found:
		state = State.IDLE
		_pause_timer = 1.0


func _start_tree_job() -> bool:
	# Keep harvesting the same standing tree until it finally falls.
	if not _is_harvestable(_preferred_tree):
		_preferred_tree = null
	target_tree = _preferred_tree if _preferred_tree != null else _find_nearest_harvestable(_trees_root) as WorldTree
	if target_tree == null:
		return false
	axe.sprite.texture = axe.item.icon
	_stand_point = _get_stand_point(target_tree)
	state = State.WALK_TO_TREE
	return true


func _start_ore_job() -> bool:
	# Keep mining the same site until it is depleted.
	if not _is_harvestable(_preferred_ore):
		_preferred_ore = null
	target_ore = _preferred_ore if _preferred_ore != null else _find_nearest_harvestable(_ores_root) as WorldOre
	if target_ore == null:
		return false
	axe.sprite.texture = pickaxe.icon
	_stand_point = _get_stand_point(target_ore)
	state = State.WALK_TO_ORE
	return true


## Untyped because the node may already have been freed.
func _is_harvestable(node: Variant) -> bool:
	if not is_instance_valid(node):
		return false
	if node is WorldTree:
		var tree: WorldTree = node
		return not tree.is_felled and not tree.is_queued_for_deletion()
	if node is WorldOre:
		var ore: WorldOre = node
		return not ore.is_depleted and not ore.is_queued_for_deletion()
	return false


## Prefers targets on explored land and only then heads into the fog.
func _find_nearest_harvestable(container: Node2D) -> Node2D:
	if container == null:
		return null
	var best_revealed: Node2D = null
	var best_revealed_dist: float = INF
	var best_any: Node2D = null
	var best_any_dist: float = INF
	for child: Node in container.get_children():
		if not _is_harvestable(child):
			continue
		var node: Node2D = child as Node2D
		var d: float = global_position.distance_squared_to(node.global_position)
		if d < best_any_dist:
			best_any = node
			best_any_dist = d
		if _fog != null and _ground != null:
			if _fog.is_revealed(_ground.world_to_tile(node.global_position)) and d < best_revealed_dist:
				best_revealed = node
				best_revealed_dist = d
	return best_revealed if best_revealed != null else best_any


func _get_stand_point(target: Node2D) -> Vector2:
	var side: float = -1.0 if global_position.x <= target.global_position.x else 1.0
	return target.global_position + Vector2(side * 16.0, 2.0)


func _step_walk_to_tree(delta: float) -> void:
	if target_tree == null or not is_instance_valid(target_tree) or target_tree.is_felled:
		_pick_next_job()
		return
	if _move_toward(_stand_point, delta):
		_face(target_tree.global_position.x - global_position.x)
		_play_anim(IDLE_ANIMATION)
		_swing_cooldown = 0.05
		state = State.CHOP


func _step_chop(delta: float) -> void:
	# The player may have felled the tree first.
	if not _is_harvestable(target_tree):
		_pick_next_job()
		return

	_face(target_tree.global_position.x - global_position.x)
	_play_anim(IDLE_ANIMATION)
	if axe.is_swinging():
		return
	_swing_cooldown -= delta
	if _swing_cooldown <= 0.0:
		axe.swing()
		_swing_cooldown = 0.14


func _step_walk_to_ore(delta: float) -> void:
	if not _is_harvestable(target_ore):
		_pick_next_job()
		return
	if _move_toward(_stand_point, delta):
		_swing_cooldown = 0.05
		state = State.MINE


func _step_mine(delta: float) -> void:
	# The player may have used up the site first.
	if not _is_harvestable(target_ore):
		_pick_next_job()
		return
	_face(target_ore.global_position.x - global_position.x)
	_play_anim(IDLE_ANIMATION)
	if axe.is_swinging():
		return
	_swing_cooldown -= delta
	if _swing_cooldown <= 0.0:
		axe.swing()
		_swing_cooldown = 0.14


func _strike_ore() -> void:
	if not _is_harvestable(target_ore):
		_pick_next_job()
		return
	_hits_done += 1
	if _hits_done < HITS_PER_LOAD:
		target_ore.hit(global_position)
		return
	target_ore.mine(MINE_DAMAGE, global_position, self)
	_preferred_ore = null if target_ore.is_depleted else target_ore
	carrying_ore = MINE_DAMAGE
	carrying_ore_type = target_ore.ore_type
	target_ore = null
	carry_sprite.texture = _make_ore_chunk_texture(carrying_ore_type)
	carry_sprite.visible = true
	axe.visible = false
	state = State.WALK_TO_BELT if _choose_belt() else State.RETURN_HOME


func _on_axe_struck() -> void:
	if state == State.MINE:
		_strike_ore()
		return
	if state != State.CHOP:
		return
	if target_tree == null or not is_instance_valid(target_tree) or target_tree.is_felled:
		_preferred_tree = null
		_pick_next_job()
		return
	_hits_done += 1
	if _hits_done < HITS_PER_LOAD:
		target_tree.hit(global_position)
		return
	target_tree.chop(CHOP_DAMAGE, global_position)
	_preferred_tree = null if target_tree.is_felled else target_tree
	_start_returning_with_wood()


func _start_returning_with_wood() -> void:
	carrying_wood = WOOD_PER_TRIP
	carry_sprite.texture = _wood_texture
	carry_sprite.visible = true
	axe.visible = false
	target_tree = null
	state = State.RETURN_HOME


## Picks the belt with the shortest walk. Returns false when none leads to the
## tent or when walking to the tent is just as quick.
func _choose_belt() -> bool:
	if conveyors == null:
		return false
	var tiles: Array[Vector2i] = []
	for tile: Vector2i in conveyors.get_belt_tiles():
		if conveyors.leads_to_delivery(tile):
			tiles.append(tile)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _get_belt_distance(a) < _get_belt_distance(b)
	)
	var best_length: float = _pathfinder.get_route_length(global_position, home_position)
	var found: bool = false
	for tile: Vector2i in tiles:
		# The straight line is the least it can take, so the rest is further away.
		if _get_belt_distance(tile) - BELT_STAND_DISTANCE >= best_length:
			break
		var stand: Vector2 = _get_belt_stand_point(tile)
		var length: float = _pathfinder.get_route_length(global_position, stand)
		if length < best_length:
			best_length = length
			_belt_tile = tile
			_stand_point = stand
			found = true
	_belt_wait = 0.0
	return found


func _get_belt_distance(tile: Vector2i) -> float:
	return global_position.distance_to(ConveyorNetwork.to_center(tile))


## Nearest free spot beside the belt, or on it when there is none.
func _get_belt_stand_point(tile: Vector2i) -> Vector2:
	var center: Vector2 = ConveyorNetwork.to_center(tile)
	var best: Vector2 = center
	var best_distance: float = INF
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var point: Vector2 = center + side * BELT_STAND_DISTANCE
		var distance: float = global_position.distance_to(point)
		if distance >= best_distance or _pathfinder.is_blocked(point):
			continue
		if _ground != null and not _ground.is_land(point):
			continue
		best = point
		best_distance = distance
	return best


func _step_walk_to_belt(delta: float) -> void:
	# The player may have removed or turned a belt on the way to the tent.
	if not conveyors.leads_to_delivery(_belt_tile):
		if not _choose_belt():
			state = State.RETURN_HOME
		return
	if global_position != _stand_point and not _move_toward(_stand_point, delta):
		return
	var center: Vector2 = ConveyorNetwork.to_center(_belt_tile)
	_face(center.x - global_position.x)
	_play_anim(IDLE_ANIMATION)
	if conveyors.has_room(center):
		_load_belt(center)
		return
	_belt_wait += delta
	if _belt_wait >= BELT_PATIENCE:
		state = State.RETURN_HOME


func _load_belt(pos: Vector2) -> void:
	conveyors.add_item(WorldOre.make_item(carrying_ore_type), pos)
	carrying_ore -= 1
	total_ore_loaded += 1
	_belt_wait = 0.0
	ore_loaded.emit(carrying_ore_type)
	if carrying_ore > 0:
		return
	carry_sprite.visible = false
	axe.visible = true
	_ore_is_next = false
	_pause_timer = DROP_OFF_PAUSE
	state = State.DROP_OFF


func _step_return_home(delta: float) -> void:
	if _move_toward(home_position, delta):
		if carrying_ore > 0:
			_deliver_ore()
		else:
			_deliver_wood()


func _deliver_ore() -> void:
	var delivered: int = carrying_ore
	carrying_ore = 0
	total_ore_delivered += delivered
	carry_sprite.visible = false
	axe.visible = true
	_ore_is_next = false
	ore_delivered.emit(carrying_ore_type, delivered)
	_pause_timer = DROP_OFF_PAUSE
	state = State.DROP_OFF


func _deliver_wood() -> void:
	var delivered: int = carrying_wood
	_ore_is_next = true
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
	if _route.is_empty() or _route.back() != dest:
		_route = _pathfinder.find_route(global_position, dest)
	var offset: Vector2 = _route[0] - global_position
	var dist: float = offset.length()
	if _route.size() > 1 and dist <= speed * delta:
		global_position = _route[0]
		_route.remove_at(0)
		return false
	if _route.size() == 1 and dist <= ARRIVE_DISTANCE:
		global_position = dest
		_route.clear()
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


static func _make_ore_chunk_texture(ore_type: WorldOre.OreType) -> ImageTexture:
	var rows: Array[String] = [
		"...oooo...",
		"..obblbo..",
		".oblbbbso.",
		"obbbblbsso",
		"oblbbbbsso",
		"obbbsbssso",
		".osssssso.",
		"..oooooo..",
	]
	var base: Color = WorldOre.CHIP_COLORS[ore_type]
	var colors: Dictionary[String, Color] = {
		"o": Color("#231919"),
		"b": base,
		"l": WorldOre.TEXT_COLORS[ore_type].lightened(0.25),
		"s": base.darkened(0.3),
	}
	var img: Image = Image.create(10, 8, false, Image.FORMAT_RGBA8)
	for y: int in rows.size():
		for x: int in rows[y].length():
			if colors.has(rows[y][x]):
				img.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(img)
