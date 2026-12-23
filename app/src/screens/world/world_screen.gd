class_name WorldScreen
extends Node2D
## The playable world: a clean, spacious modular h4rd3r island populated with
## a natural grove of choppable birch trees. The Clicky Islands simulation
## remains wired up on `clicky` for later re-enablement, while island props,
## resource nodes, HUD, and export ship are cleared for now.

const TREE_SCENE: PackedScene = preload("res://src/game/environment/world_tree.tscn")
const VILLAGER_SCENE: PackedScene = preload("res://src/game/villager/villager.tscn")
const BIRCH_SPAWN_SEED: int = 4207
const BIRCH_TARGET_COUNT: int = 38
const BIRCH_MIN_SPACING: float = 68.0
const PLAYER_CLEARING_RADIUS: float = 84.0
const START_VISION_RADIUS: float = 8.5
const PLAYER_VISION_RADIUS: float = 6.5

@export var show_clicky_overlay: bool = false
@export var fog_enabled: bool = true

@onready var ground: IslandMap = $Ground
@onready var player: Player = $Player
@onready var trees: Node2D = $Trees
@onready var blossom_trees: Node2D = $BlossomTrees
@onready var machines: Node2D = $Machines
@onready var floor_tiles: Node2D = $FloorTiles
@onready var rocks: Node2D = $Rocks
@onready var grass_tufts: Node2D = $GrassTufts
@onready var starter_base: StarterTent = $StarterBase

var clicky: ClickyState
var hud: ClickyHUD
var ship: ClickyShip
var fog: FogOfWar
var villager: Villager
var resource_nodes_root: Node2D
var buildings_root: Node2D
var workers_root: Node2D
var fx_root: Node2D

var _build_ghost: Sprite2D
var _last_player_tile: Vector2i = Vector2i(-999, -999)


func _ready() -> void:
	resource_nodes_root = Node2D.new()
	resource_nodes_root.name = "ClickyNodes"
	resource_nodes_root.y_sort_enabled = true
	add_child(resource_nodes_root)

	buildings_root = Node2D.new()
	buildings_root.name = "ClickyBuildings"
	buildings_root.y_sort_enabled = true
	add_child(buildings_root)

	workers_root = Node2D.new()
	workers_root.name = "ClickyWorkers"
	workers_root.y_sort_enabled = true
	add_child(workers_root)

	fx_root = Node2D.new()
	fx_root.name = "ClickyFX"
	fx_root.z_index = 20
	add_child(fx_root)

	clicky = ClickyState.new()
	clicky.name = "ClickyState"
	add_child(clicky)
	clicky.floating_text.connect(_spawn_floating_text)
	clicky.state_changed.connect(_sync_workers)
	clicky.island_regenerated.connect(_on_island_regenerated)

	_build_ghost = Sprite2D.new()
	_build_ghost.modulate = Color(1.0, 1.0, 1.0, 0.72)
	_build_ghost.visible = false
	_build_ghost.z_index = 15
	add_child(_build_ghost)

	hud = ClickyHUD.new()
	hud.name = "ClickyHUD"
	add_child(hud)
	hud.setup(clicky)
	hud.visible = show_clicky_overlay
	hud.build_selected.connect(_start_build_placement)
	hud.build_cancelled.connect(_cancel_build_placement)
	hud.ship_sail_requested.connect(func() -> void: clicky.launch_ship())
	hud.ship_fill_requested.connect(func() -> void: clicky.auto_fill_ship())
	hud.voyage_set_sail_requested.connect(func(seed_val: int) -> void: clicky.set_sail_to_new_island(seed_val))
	hud.save_requested.connect(_on_save_requested)

	var center: Vector2 = ground.get_center_world_pos()
	starter_base.position = center + Vector2(0, -10)
	player.position = center + Vector2(18, 16)
	_populate_birch_trees(BIRCH_SPAWN_SEED)

	fog = FogOfWar.new()
	fog.name = "FogOfWar"
	add_child(fog)
	fog.setup(IslandMap.MAP_SIZE, IslandMap.TILE_SIZE)
	fog.visible = fog_enabled
	if fog_enabled:
		fog.reset(ground.world_to_tile(starter_base.position), START_VISION_RADIUS)
	_last_player_tile = ground.world_to_tile(player.position)

	villager = VILLAGER_SCENE.instantiate() as Villager
	villager.name = "StarterVillager"
	add_child(villager)
	villager.setup(
		starter_base.position + Vector2(-18, 16),
		starter_base.position + Vector2(0, 14),
		trees,
		fog,
		ground,
		clicky
	)


func _process(_delta: float) -> void:
	if fog == null or not fog_enabled:
		return
	var current_tile: Vector2i = ground.world_to_tile(player.position)
	if current_tile != _last_player_tile:
		_last_player_tile = current_tile
		fog.reveal_circle(current_tile, PLAYER_VISION_RADIUS, true)


func load_saved_game() -> bool:
	if not clicky.load_from_disk():
		return false
	ground.regenerate(clicky.run_seed, clicky.get_island_size_tier())
	var center: Vector2 = ground.get_center_world_pos()
	starter_base.position = center + Vector2(0, -10)
	player.position = center + Vector2(0, 14)
	_populate_birch_trees(clicky.run_seed)
	if fog != null and fog_enabled:
		fog.reset(ground.world_to_tile(starter_base.position), START_VISION_RADIUS)
	return true


func _populate_birch_trees(seed_val: int) -> void:
	for child: Node in trees.get_children():
		trees.remove_child(child)
		child.queue_free()

	var placed: Array[Vector2] = []

	# Guaranteed showcase birches near the center clearing for easy chopping & visual framing.
	var center: Vector2 = ground.get_center_world_pos()
	var anchor_green: Vector2 = _snap_to_land(center + Vector2(88, 8))
	var anchor_bare: Vector2 = _snap_to_land(center + Vector2(-92, -36))
	_spawn_birch(&"TallBirchGreen", anchor_green, WorldTree.Species.TALL_BIRCH, WorldTree.Foliage.GREEN)
	placed.append(anchor_green)
	_spawn_birch(&"TallBirchBare", anchor_bare, WorldTree.Species.TALL_BIRCH, WorldTree.Foliage.BARE)
	placed.append(anchor_bare)

	var candidates: Array[Vector2] = ground.get_interior_land_positions(2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# Deterministic Fisher-Yates shuffle so the grove looks identical every boot.
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2 = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var spawned: int = placed.size()
	for pos: Vector2 in candidates:
		if spawned >= BIRCH_TARGET_COUNT:
			break
		if pos.distance_to(center) < PLAYER_CLEARING_RADIUS:
			continue
		# Keep the south lane below spawn clear so tall birch canopies never cover the player on boot.
		if absf(pos.x - center.x) < 56.0 and pos.y >= center.y and pos.y < center.y + 132.0:
			continue
		var too_close: bool = false
		for existing: Vector2 in placed:
			if existing.distance_to(pos) < BIRCH_MIN_SPACING:
				too_close = true
				break
		if too_close:
			continue

		var species: WorldTree.Species = (
			WorldTree.Species.TALL_BIRCH
			if rng.randf() < 0.58
			else WorldTree.Species.ROUND_BIRCH
		)
		var roll: float = rng.randf()
		var foliage: WorldTree.Foliage = WorldTree.Foliage.GREEN
		if roll < 0.50:
			foliage = WorldTree.Foliage.GREEN
		elif roll < 0.74:
			foliage = WorldTree.Foliage.OLIVE
		elif roll < 0.90:
			foliage = WorldTree.Foliage.AUTUMN
		else:
			foliage = WorldTree.Foliage.BARE

		_spawn_birch(&"Birch_%d" % spawned, pos, species, foliage)
		placed.append(pos)
		spawned += 1


func _snap_to_land(world_pos: Vector2) -> Vector2:
	var cell: Vector2i = ground.world_to_tile(world_pos)
	var snapped_pos: Vector2 = ground.tile_to_world_center(cell)
	if ground.is_land(snapped_pos):
		return snapped_pos
	return ground.get_center_world_pos()


func _spawn_birch(
		node_name: StringName,
		pos: Vector2,
		species: WorldTree.Species,
		foliage: WorldTree.Foliage
) -> WorldTree:
	var tree: WorldTree = TREE_SCENE.instantiate() as WorldTree
	tree.name = node_name
	tree.position = pos
	tree.species = species
	tree.foliage = foliage
	tree.chopped.connect(_on_tree_chopped)
	trees.add_child(tree)
	return tree


func _on_tree_chopped(tree: WorldTree, damage: int) -> void:
	clicky.add_resource(&"wood", damage)
	_spawn_floating_text(tree.global_position + Vector2(0, -28), "+%d Wood" % damage, Color("#d49b57"))


func _on_island_regenerated(seed_val: int, size_tier: int) -> void:
	ground.regenerate(seed_val, size_tier)
	var center: Vector2 = ground.get_center_world_pos()
	starter_base.position = center + Vector2(0, -10)
	player.position = center + Vector2(0, 14)
	_populate_birch_trees(seed_val)
	if fog != null and fog_enabled:
		fog.reset(ground.world_to_tile(starter_base.position), START_VISION_RADIUS)
	_last_player_tile = ground.world_to_tile(player.position)
	if villager != null:
		villager.setup(
			starter_base.position + Vector2(-18, 16),
			starter_base.position + Vector2(0, 14),
			trees,
			fog,
			ground,
			clicky
		)


func _sync_workers() -> void:
	pass


func _start_build_placement(kind: StringName) -> void:
	_build_ghost.texture = ClickySpriteFactory.get_building_texture(kind)
	_build_ghost.visible = true


func _cancel_build_placement() -> void:
	_build_ghost.visible = false


func _on_save_requested() -> void:
	if clicky.save_to_disk():
		clicky.notice.emit("Game saved!")
	else:
		clicky.notice.emit("Save failed!")


func _spawn_floating_text(world_pos: Vector2, text: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = world_pos - Vector2(24, 0)
	lbl.add_theme_font_size_override(&"font_size", 9)
	lbl.add_theme_color_override(&"font_color", color)
	lbl.add_theme_color_override(&"font_outline_color", Color("#141214"))
	lbl.add_theme_constant_override(&"outline_size", 2)
	fx_root.add_child(lbl)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, ^"position:y", lbl.position.y - 22.0, 0.85)
	tw.tween_property(lbl, ^"modulate:a", 0.0, 0.85)
	tw.chain().tween_callback(lbl.queue_free)
