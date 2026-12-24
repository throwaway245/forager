class_name WorldScreen
extends Node2D
## The playable world: a clean, spacious modular h4rd3r island populated with
## a natural grove of choppable birch trees. The Clicky Islands simulation
## remains wired up on `clicky` for later re-enablement, while island props,
## resource nodes, HUD, and export ship are cleared for now.

## The player wants to leave for the next island.
signal voyage_requested

const TREE_SCENE: PackedScene = preload("res://src/game/environment/world_tree.tscn")
const ORE_SCENE: PackedScene = preload("res://src/game/environment/world_ore.tscn")
const STATION_SCENE: PackedScene = preload("res://src/game/environment/work_station.tscn")
const BUSH_SCENE: PackedScene = preload("res://src/game/environment/world_bush.tscn")
const VILLAGER_SCENE: PackedScene = preload("res://src/game/villager/villager.tscn")
## Ready-made belt from the camp's iron ore into the tent, in tiles relative to it.
const CAMP_BELT: Dictionary[Vector2i, Vector2i] = {
	Vector2i(2, -5): Vector2i.DOWN,
	Vector2i(2, -4): Vector2i.DOWN,
	Vector2i(2, -3): Vector2i.DOWN,
	Vector2i(2, -2): Vector2i.DOWN,
	Vector2i(2, -1): Vector2i.DOWN,
	Vector2i(2, 0): Vector2i.DOWN,
	Vector2i(2, 1): Vector2i.LEFT,
	Vector2i(1, 1): Vector2i.LEFT,
	Vector2i(0, 1): Vector2i.UP,
}
const STARTING_BELTS: int = 20
const BIRCH_SPAWN_SEED: int = 4207
const BIRCH_TARGET_COUNT: int = 38
const BIRCH_MIN_SPACING: float = 68.0
const CLOUD_SEED: int = 3
const ORE_SPAWN_SEED: int = 9914
const BUSH_SPAWN_SEED: int = 616
## Ore sites per type spread over the island, on top of the one beside the camp.
const SCATTERED_ORES_PER_TYPE: int = 5
const ORE_MIN_SPACING: float = 52.0
## Preferred gap between scattered sites. Shrinks when an island is too crowded.
const ORE_SCATTER_SPACING: float = 224.0
const ORE_TREE_CLEARANCE: float = 34.0
## Camp ores stay inside the starting view; scattered ores stay outside it.
const CAMP_COPPER_OFFSET: Vector2 = Vector2(-48, -86)
const CAMP_IRON_OFFSET: Vector2 = Vector2(16, -86)
## Birch trunks stay out of this area around a camp ore.
const CAMP_ORE_TREE_CLEARANCE: Rect2 = Rect2(-47, -40, 94, 168)
const CAMP_ORE_MIN_DISTANCE: float = 56.0
const CAMP_ORE_MAX_DISTANCE: float = 128.0
const SCATTERED_ORE_MIN_CAMP_DISTANCE: float = 160.0
## Workshop layout on both sides of the camp, relative to the tent.
const STATION_OFFSETS: Dictionary[WorkStation.Kind, Vector2] = {
	WorkStation.Kind.SMITHY: Vector2(-60, -4),
	WorkStation.Kind.STOVE: Vector2(-100, -4),
	WorkStation.Kind.CARPENTRY: Vector2(-60, 44),
	WorkStation.Kind.LOOM: Vector2(-100, 44),
	WorkStation.Kind.STILL: Vector2(60, -4),
	WorkStation.Kind.TAILOR: Vector2(100, -4),
	WorkStation.Kind.ALCHEMY: Vector2(60, 44),
	WorkStation.Kind.JEWELER: Vector2(100, 44),
	WorkStation.Kind.BUTCHER: Vector2(-60, 88),
}
## Birch trunks stay out of this area around a station, so no treetop covers it.
const STATION_TREE_CLEARANCE: Rect2 = Rect2(-52, -24, 104, 144)
const TENT_FOOTPRINT: Rect2 = Rect2(-23, -20, 46, 18)
## Gatherable materials: one of each in sight of the camp, the rest spread out.
const DEPOSIT_SEED: int = 2718
const SCATTERED_DEPOSITS_PER_KIND: int = 3
const DEPOSIT_SPACING: float = 160.0
const DEPOSIT_MIN_SPACING: float = 28.0
const CAMP_DEPOSIT_OFFSETS: Dictionary[StringName, Vector2] = {
	&"stone": Vector2(-104, -56),
	&"berries": Vector2(100, -56),
	&"wood": Vector2(-20, 64),
}
const WATCHTOWER_VISION_RADIUS: float = 10.0
const CHEST_OFFSET: Vector2 = Vector2(8, 84)
const BUSH_COUNT: int = 10
## One bush always grows in sight of the camp, behind the two camp ores.
const CAMP_BUSH_OFFSET: Vector2 = Vector2(-16, -112)
## Preferred gap between bushes. Shrinks when an island is too crowded.
const BUSH_SPACING: float = 224.0
const BUSH_MIN_SPACING: float = 72.0
## Ores and stations stay out of this area around a bush, so neither hides the other.
const BUSH_CLEARANCE: Rect2 = Rect2(-54, -48, 108, 104)
## Tree trunks stay out of this area, which leaves room to stand and chop.
const BUSH_TREE_CLEARANCE: Rect2 = Rect2(-52, -34, 104, 48)
## Share of a bush that treetops in front of it may cover.
const BUSH_MAX_COVERED: float = 0.35
const PLAYER_CLEARING_RADIUS: float = 84.0
const START_VISION_RADIUS: float = 8.5
const PLAYER_VISION_RADIUS: float = 6.5
const VILLAGER_VISION_RADIUS: float = 4.5

@export var show_clicky_overlay: bool = false
@export var fog_enabled: bool = true
@export var cloud_shadows_enabled: bool = true
## Bushes are switched off for now.
@export var bushes_enabled: bool = false

@onready var ground: IslandMap = $Ground
@onready var player: Player = $Player
@onready var camera: WorldCamera = $Player/Camera
@onready var trees: Node2D = $Trees
@onready var ores: Node2D = $Ores
@onready var work_stations: Node2D = $WorkStations
@onready var bushes: Node2D = $Bushes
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
var cloud_shadows: CloudShadows
var villager: Villager
var inventory: InventoryModel
var inventory_hud: InventoryHUD
var health_bar: HealthBar
var conveyors: ConveyorNetwork
var belt_builder: BeltBuilder
var deposits: Node2D
var chest: WorldChest
var town_panel: TownPanel
var town_builder: TownBuilder
var tile_highlight: TileHighlight
var resource_nodes_root: Node2D
var buildings_root: Node2D
var workers_root: Node2D
var fx_root: Node2D

var _build_ghost: Sprite2D
var _wood_icon: Texture2D
var _last_base_tile: Vector2i = Vector2i(-999, -999)
var _last_player_tile: Vector2i = Vector2i(-999, -999)
var _last_villager_tile: Vector2i = Vector2i(-999, -999)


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
	# There is no way to assign workers in this world yet.
	clicky.buildings_need_workers = false
	clicky.floating_text.connect(_spawn_floating_text)
	clicky.state_changed.connect(_sync_town)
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
	hud.voyage_requested.connect(func() -> void: voyage_requested.emit())
	hud.save_requested.connect(_on_save_requested)

	conveyors = ConveyorNetwork.new()
	conveyors.name = "Conveyors"
	conveyors.is_open = _is_tile_open
	conveyors.is_delivery_tile = _is_tent_tile
	conveyors.deliver = _on_belt_delivery
	add_child(conveyors)

	var center: Vector2 = ground.get_center_world_pos()
	starter_base.position = center + Vector2(0, -10)
	player.position = center + Vector2(18, 16)
	_place_work_stations()
	_place_camp_belt()
	_populate_birch_trees(BIRCH_SPAWN_SEED)
	_populate_ores(ORE_SPAWN_SEED)
	_populate_bushes(BUSH_SPAWN_SEED)
	if WorldChest.sheet != null:
		chest = WorldChest.new()
		chest.name = "Chest"
		chest.position = starter_base.position + CHEST_OFFSET
		add_child(chest)
	deposits = Node2D.new()
	deposits.name = "Deposits"
	deposits.y_sort_enabled = true
	add_child(deposits)
	_populate_deposits(clicky.run_seed + DEPOSIT_SEED)

	cloud_shadows = CloudShadows.new()
	cloud_shadows.name = "CloudShadows"
	cloud_shadows.visible = cloud_shadows_enabled
	add_child(cloud_shadows)
	_generate_clouds(CLOUD_SEED)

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
	villager.conveyors = conveyors
	villager.setup(
		starter_base.position + Vector2(-18, 16),
		starter_base.position + Vector2(0, 14),
		trees,
		fog,
		ground,
		clicky,
		ores,
		_get_walking_obstacles()
	)
	villager.wood_delivered.connect(_on_villager_wood_delivered)
	villager.ore_delivered.connect(_on_villager_ore_delivered)
	_setup_inventory()
	health_bar = HealthBar.new()
	health_bar.name = "HealthBar"
	add_child(health_bar)
	health_bar.setup(player.health)
	belt_builder = BeltBuilder.new()
	belt_builder.name = "BeltBuilder"
	add_child(belt_builder)
	belt_builder.setup(conveyors, player, inventory, inventory_hud)
	belt_builder.notice.connect(func(text: String) -> void:
		_spawn_floating_text(player.position + Vector2(0, -34), text, Color("#efeae0"))
	)
	tile_highlight = TileHighlight.new()
	tile_highlight.name = "TileHighlight"
	add_child(tile_highlight)
	tile_highlight.setup(ground)
	camera.is_lean_paused = func() -> bool:
		return belt_builder.is_laying() or inventory_hud.is_inventory_open()
	_setup_town()
	_refresh_vision(false)


func _setup_inventory() -> void:
	_wood_icon = Villager._make_wood_log_texture()
	inventory = InventoryModel.new()

	var iron_axe: ItemData = load("res://data/items/iron_axe.tres") as ItemData
	var iron_pickaxe: ItemData = load("res://data/items/iron_pickaxe.tres") as ItemData
	var iron_shovel: ItemData = load("res://data/items/iron_shovel.tres") as ItemData
	var iron_ingot: ItemData = load("res://data/items/iron_ingot.tres") as ItemData
	var silver_nugget: ItemData = load("res://data/items/silver_nugget.tres") as ItemData
	var steel_sword: ItemData = load("res://data/items/steel_sword.tres") as ItemData

	if iron_axe != null:
		inventory.set_slot(0, iron_axe.id, iron_axe.display_name, iron_axe.icon, 1, "Tool", "Reliable axe for felling birch trees.")
	if iron_pickaxe != null:
		inventory.set_slot(1, iron_pickaxe.id, iron_pickaxe.display_name, iron_pickaxe.icon, 1, "Tool", "Sturdy pickaxe for stone and ore.")
	if iron_shovel != null:
		inventory.set_slot(2, iron_shovel.id, iron_shovel.display_name, iron_shovel.icon, 1, "Tool", "Handy shovel for clearing soil.")
	var belt: ItemData = load("res://data/items/conveyor_belt.tres") as ItemData
	inventory.set_slot(3, belt.id, belt.display_name, belt.icon, STARTING_BELTS, belt.category, belt.description)
	if steel_sword != null:
		inventory.set_slot(9, steel_sword.id, steel_sword.display_name, steel_sword.icon, 1, "Weapon", "Forged blade kept in reserve.")
	if iron_ingot != null:
		inventory.set_slot(10, iron_ingot.id, iron_ingot.display_name, iron_ingot.icon, 4, "Material", "Refined iron bar for crafting.")
	if silver_nugget != null:
		inventory.set_slot(11, silver_nugget.id, silver_nugget.display_name, silver_nugget.icon, 7, "Material", "Raw silver ore nugget.")

	inventory_hud = InventoryHUD.new()
	inventory_hud.name = "InventoryHUD"
	add_child(inventory_hud)
	inventory_hud.setup(inventory)
	inventory.hotbar_selection_changed.connect(_on_hotbar_selection_changed)
	inventory.changed.connect(_sync_player_held_tool)
	_sync_player_held_tool()


func _on_hotbar_selection_changed(_index: int) -> void:
	_sync_player_held_tool()


func _sync_player_held_tool() -> void:
	if player == null or inventory == null:
		return
	var selected: InventoryModel.Slot = inventory.get_selected_slot()
	if selected != null and not selected.is_empty() and (selected.category == "Tool" or selected.category == "Weapon"):
		player.set_held_icon(selected.icon)
	else:
		player.set_held_icon(null)


func _on_villager_wood_delivered(amount: int) -> void:
	if inventory != null and amount > 0:
		inventory.add_item(&"wood", "Birch Wood", _wood_icon, amount, "Resource", "Freshly harvested birch timber.")


func _process(_delta: float) -> void:
	if fog == null or not fog_enabled:
		return
	var base_tile: Vector2i = ground.world_to_tile(starter_base.position)
	var player_tile: Vector2i = ground.world_to_tile(player.position)
	var villager_tile: Vector2i = ground.world_to_tile(villager.position) if villager != null else Vector2i(-999, -999)
	if base_tile != _last_base_tile or player_tile != _last_player_tile or villager_tile != _last_villager_tile:
		_refresh_vision(true)


func _refresh_vision(animate: bool) -> void:
	if fog == null or not fog_enabled:
		return
	_last_base_tile = ground.world_to_tile(starter_base.position)
	_last_player_tile = ground.world_to_tile(player.position)
	var sources: Array[Vector3] = [
		Vector3(float(_last_base_tile.x), float(_last_base_tile.y), START_VISION_RADIUS),
		Vector3(float(_last_player_tile.x), float(_last_player_tile.y), PLAYER_VISION_RADIUS),
	]
	if villager != null:
		_last_villager_tile = ground.world_to_tile(villager.position)
		sources.append(Vector3(float(_last_villager_tile.x), float(_last_villager_tile.y), VILLAGER_VISION_RADIUS))
	for building: TownBuilding in buildings_root.get_children():
		if building.kind == &"watchtower":
			var tile: Vector2i = ground.world_to_tile(building.position)
			sources.append(Vector3(float(tile.x), float(tile.y), WATCHTOWER_VISION_RADIUS))
	fog.update_vision(sources, animate)


## Resource sites a new island is populated with, for the voyage screen.
func get_next_island_resources() -> Dictionary[StringName, int]:
	return {
		&"trees": BIRCH_TARGET_COUNT,
		&"stone": SCATTERED_DEPOSITS_PER_KIND + 1,
		&"berries": SCATTERED_DEPOSITS_PER_KIND + 1,
		&"copper": SCATTERED_ORES_PER_TYPE + 1,
		&"iron": SCATTERED_ORES_PER_TYPE + 1,
	}


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"open_voyage"):
		get_viewport().set_input_as_handled()
		town_builder.cancel()
		voyage_requested.emit()


func load_saved_game() -> bool:
	if not clicky.load_from_disk():
		return false
	_on_island_regenerated(clicky.run_seed, clicky.run_size_tier)
	return true


func _generate_clouds(seed_val: int) -> void:
	cloud_shadows.setup(Vector2(IslandMap.MAP_SIZE * IslandMap.TILE_SIZE), seed_val)


func _place_camp_belt() -> void:
	conveyors.clear()
	var tent: Vector2i = ground.world_to_tile(starter_base.position)
	for offset: Vector2i in CAMP_BELT:
		conveyors.set_belt(tent + offset, CAMP_BELT[offset])


## Whether a belt or an item can lie on this tile.
func _is_tile_open(tile: Vector2i) -> bool:
	var center: Vector2 = ground.tile_to_world_center(tile)
	if not ground.is_land(center) or _is_under_building(center + Vector2(0, IslandMap.TILE_SIZE * 0.5)) or _is_tent_tile(tile):
		return false
	var area := Rect2(Vector2(tile * IslandMap.TILE_SIZE), Vector2.ONE * IslandMap.TILE_SIZE)
	for station: WorkStation in work_stations.get_children():
		if area.intersects(Rect2(WorkStation.FOOTPRINT.position + station.position, WorkStation.FOOTPRINT.size)):
			return false
	for bush: WorldBush in bushes.get_children():
		if area.intersects(Rect2(WorldBush.FOOTPRINT.position + bush.position, WorldBush.FOOTPRINT.size)):
			return false
	if chest != null and area.intersects(Rect2(WorldChest.FOOTPRINT.position + chest.position, WorldChest.FOOTPRINT.size)):
		return false
	for tree: Node2D in trees.get_children():
		if area.intersects(Rect2(tree.position + Vector2(-8, -7), Vector2(16, 8))):
			return false
	for ore: WorldOre in ores.get_children():
		if not ore.is_depleted and area.has_point(ore.position + Vector2(0, -4)):
			return false
	return true


func _is_tent_tile(tile: Vector2i) -> bool:
	var area := Rect2(Vector2(tile * IslandMap.TILE_SIZE), Vector2.ONE * IslandMap.TILE_SIZE)
	return area.intersects(Rect2(TENT_FOOTPRINT.position + starter_base.position, TENT_FOOTPRINT.size))


## Unloads a belt that ends at the tent into the inventory.
func _on_belt_delivery(item: ItemData) -> bool:
	if not belt_builder.add_to_inventory(item):
		return false
	_spawn_floating_text(starter_base.position + Vector2(0, -24), "+1 %s" % item.display_name, Color("#efeae0"))
	return true


func _place_work_stations() -> void:
	for child: Node in work_stations.get_children():
		work_stations.remove_child(child)
		child.queue_free()
	for kind: WorkStation.Kind in STATION_OFFSETS:
		var station: WorkStation = STATION_SCENE.instantiate() as WorkStation
		var key: String = WorkStation.Kind.find_key(kind)
		station.name = key.to_pascal_case()
		station.kind = kind
		station.position = starter_base.position + STATION_OFFSETS[kind]
		work_stations.add_child(station)


## Whether a birch here would hide or touch a station, a camp ore, the camp bush
## or the pond.
func _would_crowd_camp(tree_pos: Vector2) -> bool:
	if ground.get_pond_rect(2).has_point(tree_pos):
		return true
	for canopy: Rect2 in WorldTree.CANOPIES.values():
		if Rect2(canopy.position + tree_pos, canopy.size).intersects(ground.get_pond_rect()):
			return true
	if bushes_enabled and BUSH_TREE_CLEARANCE.has_point(tree_pos - starter_base.position - CAMP_BUSH_OFFSET):
		return true
	for offset: Vector2 in [CAMP_COPPER_OFFSET, CAMP_IRON_OFFSET]:
		if CAMP_ORE_TREE_CLEARANCE.has_point(tree_pos - starter_base.position - offset):
			return true
	for station: WorkStation in work_stations.get_children():
		if STATION_TREE_CLEARANCE.has_point(tree_pos - station.position):
			return true
	return false


## Solid camp objects, the pond and the bushes, which the villager has to walk around.
func _get_walking_obstacles() -> Array[Rect2]:
	var obstacles: Array[Rect2] = [Rect2(TENT_FOOTPRINT.position + starter_base.position, TENT_FOOTPRINT.size)]
	obstacles.append(ground.get_pond_rect(1))
	for station: WorkStation in work_stations.get_children():
		obstacles.append(Rect2(WorkStation.FOOTPRINT.position + station.position, WorkStation.FOOTPRINT.size))
	for bush: WorldBush in bushes.get_children():
		obstacles.append(Rect2(WorldBush.FOOTPRINT.position + bush.position, WorldBush.FOOTPRINT.size))
	if chest != null:
		obstacles.append(Rect2(WorldChest.FOOTPRINT.position + chest.position, WorldChest.FOOTPRINT.size))
	if deposits != null:
		for deposit: WorldDeposit in deposits.get_children():
			obstacles.append(Rect2(WorldDeposit.FOOTPRINT.position + deposit.position, WorldDeposit.FOOTPRINT.size))
	for building: TownBuilding in buildings_root.get_children():
		obstacles.append(Rect2(TownBuilding.FOOTPRINT.position + building.position, TownBuilding.FOOTPRINT.size))
	return obstacles


func _populate_birch_trees(seed_val: int) -> void:
	for child: Node in trees.get_children():
		trees.remove_child(child)
		child.queue_free()

	var placed: Array[Vector2] = []

	# Guaranteed showcase birches near the center clearing for easy chopping & visual framing.
	var center: Vector2 = ground.get_center_world_pos()
	var anchor_green: Vector2 = _snap_to_land(center + Vector2(160, 0))
	var anchor_bare: Vector2 = _snap_to_land(center + Vector2(-92, -52))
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
		if _would_crowd_camp(pos):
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
	if inventory != null and damage > 0:
		inventory.add_item(&"wood", "Birch Wood", _wood_icon, damage, "Resource", "Freshly harvested birch timber.")
	_spawn_floating_text(tree.global_position + Vector2(0, -28), "+%d Wood" % damage, Color("#d49b57"))


func _populate_ores(seed_val: int) -> void:
	for child: Node in ores.get_children():
		ores.remove_child(child)
		child.queue_free()

	var tree_positions: Array[Vector2] = []
	for tree: Node in trees.get_children():
		var t2d: Node2D = tree as Node2D
		if t2d != null:
			tree_positions.append(t2d.position)
	var candidates: Array[Vector2] = ground.get_interior_land_positions(2)
	var placed: Array[Vector2] = []
	for station: WorkStation in work_stations.get_children():
		placed.append(station.position)

	# One copper and one iron site in sight of the camp.
	var camp: Vector2 = starter_base.position
	var copper_pos: Vector2 = _find_camp_ore_position(camp + CAMP_COPPER_OFFSET, candidates, placed, tree_positions)
	_spawn_ore(&"CampCopper", copper_pos, WorldOre.OreType.COPPER)
	placed.append(copper_pos)
	var iron_pos: Vector2 = _find_camp_ore_position(camp + CAMP_IRON_OFFSET, candidates, placed, tree_positions)
	_spawn_ore(&"CampIron", iron_pos, WorldOre.OreType.IRON)
	placed.append(iron_pos)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2 = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var scattered: Array[Vector2] = _pick_scattered_ore_positions(
		SCATTERED_ORES_PER_TYPE * 2, candidates, placed, tree_positions
	)
	# Alternate the types while going around the camp, so both appear on every side.
	scattered.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return (a - camp).angle() < (b - camp).angle()
	)
	for idx: int in range(scattered.size()):
		var is_copper: bool = idx % 2 == 0
		_spawn_ore(
			&"%s_%d" % ["Copper" if is_copper else "Iron", floori(idx / 2.0) + 1],
			scattered[idx],
			WorldOre.OreType.COPPER if is_copper else WorldOre.OreType.IRON
		)


## Returns the clear land tile closest to `target` that is visible from the tent
## at the start, or `target` itself when trees cover all of them.
func _find_camp_ore_position(
		target: Vector2,
		candidates: Array[Vector2],
		placed: Array[Vector2],
		tree_positions: Array[Vector2]
) -> Vector2:
	var best: Vector2 = _snap_to_land(target)
	var best_distance: float = INF
	for pos: Vector2 in candidates:
		var distance: float = pos.distance_to(target)
		var camp_distance: float = pos.distance_to(starter_base.position)
		if distance >= best_distance:
			continue
		if camp_distance < CAMP_ORE_MIN_DISTANCE or camp_distance > CAMP_ORE_MAX_DISTANCE:
			continue
		if _is_ore_position_clear(pos, placed, tree_positions):
			best = pos
			best_distance = distance
	return best


## Picks up to `count` clear positions, as evenly spread as the island allows.
func _pick_scattered_ore_positions(
		count: int,
		candidates: Array[Vector2],
		placed: Array[Vector2],
		tree_positions: Array[Vector2]
) -> Array[Vector2]:
	var clear: Array[Vector2] = []
	for pos: Vector2 in candidates:
		if pos.distance_to(starter_base.position) < SCATTERED_ORE_MIN_CAMP_DISTANCE:
			continue
		if _is_ore_position_clear(pos, placed, tree_positions):
			clear.append(pos)
	return _pick_spread_positions(count, clear, ORE_SCATTER_SPACING, ORE_MIN_SPACING)


## Picks up to `count` positions, preferring those listed first, with the widest
## gap that still fits them all.
func _pick_spread_positions(
		count: int,
		clear: Array[Vector2],
		max_spacing: float,
		min_spacing: float
) -> Array[Vector2]:
	var picked: Array[Vector2] = []
	var spacing: float = max_spacing
	while spacing >= min_spacing:
		picked.clear()
		for pos: Vector2 in clear:
			var too_close: bool = false
			for existing: Vector2 in picked:
				if existing.distance_to(pos) < spacing:
					too_close = true
					break
			if too_close:
				continue
			picked.append(pos)
			if picked.size() == count:
				return picked
		spacing -= 8.0
	return picked


func _is_ore_position_clear(pos: Vector2, placed: Array[Vector2], tree_positions: Array[Vector2]) -> bool:
	if ground.get_pond_rect(2).has_point(pos) or conveyors.has_belt(ground.world_to_tile(pos)):
		return false
	for existing: Vector2 in placed:
		if existing.distance_to(pos) < ORE_MIN_SPACING:
			return false
	for tpos: Vector2 in tree_positions:
		if tpos.distance_to(pos) < ORE_TREE_CLEARANCE:
			return false
		# Keep ores out from underneath birch canopies (canopy extends upward from trunk).
		if absf(pos.x - tpos.x) < 40.0 and pos.y < tpos.y + 8.0 and pos.y > tpos.y - 120.0:
			return false
	return true


func _populate_bushes(seed_val: int) -> void:
	for child: Node in bushes.get_children():
		bushes.remove_child(child)
		child.queue_free()
	if not bushes_enabled:
		return

	var clear: Array[Vector2] = []
	for pos: Vector2 in ground.get_interior_land_positions(2):
		if _is_bush_position_clear(pos):
			clear.append(pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i: int in range(clear.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2 = clear[i]
		clear[i] = clear[j]
		clear[j] = tmp
	clear.push_front(starter_base.position + CAMP_BUSH_OFFSET)

	for pos: Vector2 in _pick_spread_positions(BUSH_COUNT, clear, BUSH_SPACING, BUSH_MIN_SPACING):
		var bush: WorldBush = BUSH_SCENE.instantiate() as WorldBush
		bush.name = "Bush_%d" % (bushes.get_child_count() + 1)
		bush.position = pos
		bush.mirrored = rng.randf() < 0.5
		bushes.add_child(bush)


func _is_bush_position_clear(pos: Vector2) -> bool:
	var leaves := Rect2(WorldBush.LEAVES.position + pos, WorldBush.LEAVES.size)
	if leaves.grow(8.0).intersects(ground.get_pond_rect(1)):
		return false
	# Keep the tent and the ground in front of it open.
	var camp := Rect2(starter_base.position + Vector2(-40, -70), Vector2(80, 130))
	if leaves.intersects(camp):
		return false
	for solid: Node2D in work_stations.get_children() + ores.get_children():
		if BUSH_CLEARANCE.has_point(solid.position - pos):
			return false
	for corner: Vector2 in [leaves.position, leaves.end, Vector2(leaves.position.x, pos.y), Vector2(leaves.end.x, leaves.position.y)]:
		if not ground.is_land(corner):
			return false
	var covered: float = 0.0
	for tree: WorldTree in trees.get_children():
		if BUSH_TREE_CLEARANCE.has_point(tree.position - pos):
			return false
		if tree.position.y > pos.y:
			var canopy: Rect2 = WorldTree.CANOPIES[tree.species]
			canopy.position += tree.position
			covered += canopy.intersection(leaves).get_area()
	return covered <= BUSH_MAX_COVERED * leaves.get_area()


func _spawn_ore(node_name: StringName, pos: Vector2, ore_type: WorldOre.OreType) -> WorldOre:
	var ore: WorldOre = ORE_SCENE.instantiate() as WorldOre
	ore.name = node_name
	ore.position = pos
	ore.ore_type = ore_type
	ore.mined.connect(_on_ore_mined)
	ores.add_child(ore)
	return ore


func _on_ore_mined(ore: WorldOre, damage: int, miner: Node2D) -> void:
	# The villager's ore only counts once it has reached the tent.
	if miner is Villager:
		return
	_collect_ore(ore.ore_type, damage, ore.global_position + Vector2(0, -24))


func _on_villager_ore_delivered(ore_type: WorldOre.OreType, amount: int) -> void:
	_collect_ore(ore_type, amount, villager.home_position + Vector2(0, -24))


func _collect_ore(ore_type: WorldOre.OreType, amount: int, text_position: Vector2) -> void:
	var display_name: String = WorldOre.DISPLAY_NAMES[ore_type]
	if ore_type == WorldOre.OreType.IRON:
		clicky.add_resource(&"iron_ore", amount)
	if inventory != null and amount > 0:
		inventory.add_item(
			WorldOre.ITEM_IDS[ore_type],
			display_name,
			WorldOre.get_icon_texture(ore_type),
			amount,
			WorldOre.ITEM_CATEGORY,
			WorldOre.DESCRIPTIONS[ore_type]
		)
	_spawn_floating_text(text_position, "+%d %s" % [amount, display_name], WorldOre.TEXT_COLORS[ore_type])


func _on_island_regenerated(seed_val: int, size_tier: int) -> void:
	town_builder.cancel()
	ground.regenerate(seed_val, size_tier)
	var center: Vector2 = ground.get_center_world_pos()
	starter_base.position = center + Vector2(0, -10)
	player.position = center + Vector2(0, 14)
	_place_work_stations()
	_place_camp_belt()
	_populate_birch_trees(seed_val)
	_populate_ores(seed_val + 5707)
	_populate_bushes(seed_val + 8221)
	if chest != null:
		chest.position = starter_base.position + CHEST_OFFSET
		chest.reset()
	_spawn_buildings()
	_populate_deposits(seed_val + DEPOSIT_SEED)
	_generate_clouds(seed_val)
	if fog != null and fog_enabled:
		fog.reset(ground.world_to_tile(starter_base.position), START_VISION_RADIUS)
	if villager != null:
		villager.setup(
			starter_base.position + Vector2(-18, 16),
			starter_base.position + Vector2(0, 14),
			trees,
			fog,
			ground,
			clicky,
			ores,
			_get_walking_obstacles()
		)
	_refresh_vision(false)


## Puts a node on the island for every building that has been paid for.
func _sync_town() -> void:
	if villager == null or buildings_root.get_child_count() == clicky.buildings.size():
		return
	_spawn_buildings()
	villager.set_obstacles(_get_walking_obstacles())
	_refresh_vision(true)


func _spawn_buildings() -> void:
	for child: Node in buildings_root.get_children():
		buildings_root.remove_child(child)
		child.queue_free()
	for record: Dictionary in clicky.buildings:
		var kind: StringName = record["kind"]
		var id: int = record["id"]
		var building := TownBuilding.new(kind, id)
		var x: float = record["pos_x"]
		var y: float = record["pos_y"]
		building.position = Vector2(x, y)
		buildings_root.add_child(building)


## Spreads the materials the island's stage has unlocked.
func _populate_deposits(seed_val: int) -> void:
	for child: Node in deposits.get_children():
		deposits.remove_child(child)
		child.queue_free()

	var tree_positions: Array[Vector2] = []
	for tree: Node2D in trees.get_children():
		tree_positions.append(tree.position)
	var placed: Array[Vector2] = []
	for solid: Node2D in work_stations.get_children() + ores.get_children():
		placed.append(solid.position)
	if chest != null:
		placed.append(chest.position)
	var candidates: Array[Vector2] = ground.get_interior_land_positions(2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2 = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	# Every kind gets its spots, locked or not, so that none move when one unlocks.
	for kind: StringName in WorldDeposit.UNLOCK_STAGES:
		var spots: Array[Vector2] = []
		if CAMP_DEPOSIT_OFFSETS.has(kind):
			var near_camp: Vector2 = _find_camp_ore_position(
				starter_base.position + CAMP_DEPOSIT_OFFSETS[kind], candidates, placed, tree_positions
			)
			spots.append(near_camp)
			placed.append(near_camp)
		var scattered: Array[Vector2] = _pick_spread_positions(
			SCATTERED_DEPOSITS_PER_KIND,
			candidates.filter(_is_deposit_position_clear.bind(placed, tree_positions)),
			DEPOSIT_SPACING,
			DEPOSIT_MIN_SPACING
		)
		spots.append_array(scattered)
		placed.append_array(scattered)
		if clicky.stage < WorldDeposit.UNLOCK_STAGES[kind]:
			continue
		for spot: Vector2 in spots:
			if _is_under_building(spot):
				continue
			var deposit := WorldDeposit.new(kind)
			deposit.name = "%s_%d" % [String(kind).capitalize(), deposits.get_child_count() + 1]
			deposit.position = spot
			deposit.gathered.connect(_on_deposit_gathered)
			deposits.add_child(deposit)


func _is_deposit_position_clear(spot: Vector2, placed: Array[Vector2], tree_positions: Array[Vector2]) -> bool:
	if spot.distance_to(starter_base.position) < SCATTERED_ORE_MIN_CAMP_DISTANCE:
		return false
	if ground.get_pond_rect(2).has_point(spot) or conveyors.has_belt(ground.world_to_tile(spot)):
		return false
	for other: Vector2 in placed:
		if other.distance_to(spot) < DEPOSIT_MIN_SPACING:
			return false
	for tree: Vector2 in tree_positions:
		if tree.distance_to(spot) < 24.0:
			return false
	return true


func _is_under_building(spot: Vector2) -> bool:
	for building: TownBuilding in buildings_root.get_children():
		if building.position.distance_to(spot) < 24.0:
			return true
	return false


func _on_deposit_gathered(deposit: WorldDeposit) -> void:
	clicky.manual_gather(deposit.kind, deposit.global_position + Vector2(0, -16))


func _on_stage_upgraded(_new_stage: int) -> void:
	_populate_deposits(clicky.run_seed + DEPOSIT_SEED)
	villager.set_obstacles(_get_walking_obstacles())


## The spot a building near `world_position` would stand on: the bottom of a tile.
func snap_building(world_position: Vector2) -> Vector2:
	var tile: Vector2i = ground.world_to_tile(world_position)
	return ground.tile_to_world_center(tile) + Vector2(0, IslandMap.TILE_SIZE * 0.5)


func is_building_spot_free(spot: Vector2) -> bool:
	var area := Rect2(TownBuilding.FOOTPRINT.position + spot, TownBuilding.FOOTPRINT.size)
	if fog != null and fog_enabled and not fog.is_revealed(ground.world_to_tile(area.get_center())):
		return false
	for corner: Vector2 in [area.position, area.end, Vector2(area.position.x, area.end.y - 1.0), Vector2(area.end.x, area.position.y)]:
		if not ground.is_land(corner) or conveyors.has_belt(ground.world_to_tile(corner - Vector2(0, 1))):
			return false
	if area.intersects(ground.get_pond_rect(1)):
		return false
	for solid: Rect2 in _get_walking_obstacles():
		if area.grow(3.0).intersects(solid):
			return false
	for harvest: Node2D in trees.get_children() + ores.get_children():
		if harvest.position.distance_to(spot) < 24.0:
			return false
	for walker: Node2D in [player, villager]:
		if area.grow(6.0).has_point(walker.position):
			return false
	return true


func _build(kind: StringName, spot: Vector2) -> bool:
	return not clicky.place_building(kind, spot).is_empty()


func _setup_town() -> void:
	town_builder = TownBuilder.new()
	town_builder.name = "TownBuilder"
	town_builder.snap = snap_building
	town_builder.is_free = is_building_spot_free
	town_builder.build = _build
	add_child(town_builder)
	town_builder.started.connect(func() -> void:
		belt_builder.is_suspended = true
		player.set_tool_enabled(false)
	)
	town_builder.finished.connect(func() -> void: belt_builder.is_suspended = false)
	town_panel = TownPanel.new()
	town_panel.name = "TownPanel"
	add_child(town_panel)
	town_panel.setup(clicky)
	town_panel.build_requested.connect(town_builder.start)
	clicky.stage_upgraded.connect(_on_stage_upgraded)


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
