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
## Ore sites per type spread over the island (tier 2+ cap), on top of the one beside the camp.
const SCATTERED_ORES_PER_TYPE: int = 5


static func birch_target_for_tier(size_tier: int) -> int:
	return mini(72 + maxi(0, size_tier) * 38, 180)


static func scattered_ores_per_type_for_tier(size_tier: int) -> int:
	return mini(7 + maxi(0, size_tier) * 2, 12)
const ORE_MIN_SPACING: float = 34.0
## Preferred gap between scattered sites. Shrinks when an island is too crowded.
const ORE_SCATTER_SPACING: float = 200.0
const ORE_TREE_CLEARANCE: float = 34.0
## Camp ores stay inside the starting view; scattered ores stay outside it.
const CAMP_COPPER_OFFSET: Vector2 = Vector2(-48, -86)
const CAMP_IRON_OFFSET: Vector2 = Vector2(16, -86)
## Birch trunks stay out of this area around a camp ore.
const CAMP_ORE_TREE_CLEARANCE: Rect2 = Rect2(-47, -40, 94, 168)
const CAMP_ORE_MIN_DISTANCE: float = 56.0
const CAMP_ORE_MAX_DISTANCE: float = 128.0
const SCATTERED_ORE_MIN_CAMP_DISTANCE: float = 136.0
## Workshop layout arranged behind/beside the coastal camp tent on dry land.
const STATION_OFFSETS: Dictionary[WorkStation.Kind, Vector2] = {
	WorkStation.Kind.SMITHY: Vector2(-60, -4),
	WorkStation.Kind.STOVE: Vector2(-100, -4),
	WorkStation.Kind.CARPENTRY: Vector2(-60, -48),
	WorkStation.Kind.LOOM: Vector2(-100, -48),
	WorkStation.Kind.STILL: Vector2(60, -4),
	WorkStation.Kind.TAILOR: Vector2(100, -4),
	WorkStation.Kind.ALCHEMY: Vector2(60, -48),
	WorkStation.Kind.JEWELER: Vector2(100, -48),
	WorkStation.Kind.BUTCHER: Vector2(-60, -92),
}
## Birch trunks stay out of this area around a station, so no treetop covers it.
const STATION_TREE_CLEARANCE: Rect2 = Rect2(-52, -24, 104, 144)
const TENT_FOOTPRINT: Rect2 = Rect2(-23, -20, 46, 18)
## Gatherable materials: one of each in sight of the coastal camp, the rest spread out.
const DEPOSIT_SEED: int = 2718
const SCATTERED_DEPOSITS_PER_KIND: int = 3
const DEPOSIT_SPACING: float = 160.0
const DEPOSIT_MIN_SPACING: float = 28.0
const CAMP_DEPOSIT_OFFSETS: Dictionary[StringName, Vector2] = {
	&"stone": Vector2(-104, -56),
	&"berries": Vector2(100, -56),
	&"wood": Vector2(-36, -40),
}
const WATCHTOWER_VISION_RADIUS: float = 10.0
const CHEST_OFFSET: Vector2 = Vector2(36, 4)
## Birch trunks stay out of this area around the chest, so no treetop covers it.
const CHEST_TREE_CLEARANCE: Rect2 = Rect2(-34, -28, 68, 96)
const BUSH_COUNT: int = 10
## One bush always grows in sight of the camp, in front of the northern cliff wall.
const CAMP_BUSH_OFFSET: Vector2 = Vector2(-16, -72)
## Preferred gap between bushes. Shrinks when an island is too crowded.
const BUSH_SPACING: float = 224.0
const BUSH_MIN_SPACING: float = 48.0
## Ores and stations stay out of this area around a bush, so neither hides the other.
const BUSH_CLEARANCE: Rect2 = Rect2(-32, -28, 64, 56)
## Tree trunks stay out of this area, which leaves room to stand and chop.
const BUSH_TREE_CLEARANCE: Rect2 = Rect2(-40, -26, 80, 38)
## Share of a bush that treetops in front of it may cover.
const BUSH_MAX_COVERED: float = 0.35
const PLAYER_CLEARING_RADIUS: float = 84.0
const START_VISION_RADIUS: float = 8.5
const PLAYER_VISION_RADIUS: float = 6.5
const VILLAGER_VISION_RADIUS: float = 4.5

@export var fog_enabled: bool = true
@export var cloud_shadows_enabled: bool = true
## Bushes are switched off for now.
@export var bushes_enabled: bool = false
## Newly generated islands start with only untouched nature and your base tent.
@export var starter_work_stations_enabled: bool = false
@export var starter_camp_belt_enabled: bool = false
@export var starter_chest_enabled: bool = false
@export var starter_villager_enabled: bool = false

var _fast_forward: bool = false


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
var world_hud: WorldHud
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
var ruins: Node2D
var coastal_ship: ClickyShip
var defense: DefenseController
var atmosphere: SeasonAtmosphere
var ecosystem: CreatureEcosystem
var chest: WorldChest
var town_builder: TownBuilder
var tile_highlight: TileHighlight
var resource_nodes_root: Node2D
var buildings_root: Node2D
var workers_root: Node2D
var fx_root: Node2D

var _town_signature: int = -1
var _worker_nodes: Dictionary[int, ClickyWorker] = {}
var _worker_signature: String = ""
var _wood_icon: Texture2D
var _last_base_tile: Vector2i = Vector2i(-999, -999)
var _last_player_tile: Vector2i = Vector2i(-999, -999)
var _last_villager_tile: Vector2i = Vector2i(-999, -999)
var _last_player_biome: int = -1
var _ambient_muted: bool = false


func _ready() -> void:
	Engine.time_scale = 1.0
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
	# Workers are visible and assignable here: right-click deposits, ruins and
	# buildings. Production buildings auto-staff with an idle worker when placed.
	clicky.buildings_need_workers = true
	clicky.auto_assign_workers = true
	clicky.floating_text.connect(_spawn_floating_text)
	clicky.state_changed.connect(_sync_town)
	clicky.ship_arrived.connect(func(_earned: int) -> void: _play_sfx(&"coin"))
	clicky.stage_upgraded.connect(func(_lvl: int) -> void: _play_sfx(&"levelup"))
	clicky.mastery_leveled_up.connect(func(_lvl: int) -> void: _play_sfx(&"levelup"))
	clicky.gear_upgraded.connect(func(_tier: int) -> void: _play_sfx(&"levelup"))
	clicky.achievement_unlocked.connect(func(_aid: StringName, _title: String, _gems: int) -> void: _play_sfx(&"sparkle"))
	clicky.wave_cleared.connect(func(_wave: int, _g: int, _gem: int) -> void: _play_sfx(&"horn"))
	clicky.trader_trade.connect(func(_desc: String) -> void: _play_sfx(&"trade"))
	clicky.weather_changed.connect(func(wid: StringName) -> void:
		if wid == &"storm":
			_play_sfx(&"thunder")
	)
	clicky.island_regenerated.connect(_on_island_regenerated)

	world_hud = WorldHud.new()
	world_hud.name = "WorldHud"
	add_child(world_hud)

	conveyors = ConveyorNetwork.new()
	conveyors.name = "Conveyors"
	conveyors.is_open = _is_tile_open
	conveyors.is_delivery_tile = _is_tent_tile
	conveyors.deliver = _on_belt_delivery
	add_child(conveyors)

	_place_coastal_base_and_player()
	_place_work_stations()
	_place_camp_belt()
	if starter_chest_enabled and WorldChest.sheet != null:
		chest = WorldChest.new()
		chest.name = "Chest"
		chest.position = starter_base.position + CHEST_OFFSET
		add_child(chest)
	_populate_birch_trees(BIRCH_SPAWN_SEED)
	_populate_ores(ORE_SPAWN_SEED)
	_populate_bushes(BUSH_SPAWN_SEED)
	deposits = Node2D.new()
	deposits.name = "Deposits"
	deposits.y_sort_enabled = true
	add_child(deposits)
	_populate_deposits(clicky.run_seed + DEPOSIT_SEED)

	ruins = Node2D.new()
	ruins.name = "Ruins"
	ruins.y_sort_enabled = true
	add_child(ruins)
	_populate_ruins(clicky.run_seed + 9137)

	coastal_ship = ClickyShip.new()
	coastal_ship.name = "CoastalShip"
	add_child(coastal_ship)
	coastal_ship.setup(clicky, _find_coast_dock_pos())
	coastal_ship.clicked.connect(open_ship_menu)
	defense = DefenseController.new()
	defense.name = "DefenseController"
	add_child(defense)
	defense.setup(clicky, starter_base.position)
	defense.floating_text_requested.connect(_spawn_floating_text)
	defense.tower_clicked.connect(_on_tower_clicked)

	atmosphere = SeasonAtmosphere.new()
	atmosphere.name = "SeasonAtmosphere"
	add_child(atmosphere)
	atmosphere.setup(clicky)
	atmosphere.shrine_clicked.connect(func(shrine_id: StringName, pos: Vector2) -> void:
		var sdef: Dictionary = GrandCatalog.get_shrine(shrine_id)
		var scol: Color = sdef["color"]
		_spawn_floating_text(pos + Vector2(0, -28), str(sdef["name"]) + "!", scol)
		if defense != null:
			defense.spawn_burst(pos, scol, 16)
	)
	_place_island_shrines(clicky.run_seed)

	clicky.biome_lookup = func(world_pos: Vector2) -> StringName:
		var b: int = ground.get_biome_at_tile(ground.world_to_tile(world_pos))
		if b == IslandMap.Biome.PLAINS:
			return &"plains"
		if b == IslandMap.Biome.ROCK:
			return &"rock"
		return &"autumn"
	clicky.synergy_triggered.connect(func(world_pos: Vector2, bonus_pct: int, label: String) -> void:
		_spawn_floating_text(world_pos + Vector2(0, -28), "SYNERGY +%d%% (%s)" % [bonus_pct, label], Color("#7ef5ff"))
		if defense != null:
			defense.spawn_burst(world_pos, Color("#7ef5ff"), 12)
	)

	ecosystem = CreatureEcosystem.new()
	ecosystem.name = "CreatureEcosystem"
	add_child(ecosystem)
	ecosystem.setup(clicky, ground, player, starter_base, buildings_root, defense, atmosphere, villager)
	ecosystem.floating_text_requested.connect(_spawn_floating_text)
	if defense != null:
		defense.ecosystem = ecosystem

	world_hud.setup(clicky, defense, ecosystem, null, player)
	_ambient_muted = clicky.sound_muted
	SfxBank.set_ambient_muted(self, clicky.sound_muted)
	_record_player_biome()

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

	if starter_villager_enabled:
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
		if ecosystem != null:
			ecosystem.villager = villager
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
		return belt_builder.is_laying() or inventory_hud.is_inventory_open() or world_hud.is_open()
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
	if world_hud != null:
		world_hud.inventory = inventory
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
	_sync_object_menu()
	_record_player_biome()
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
		Vector3(float(_last_base_tile.x), float(_last_base_tile.y), float(START_VISION_RADIUS)),
		Vector3(float(_last_player_tile.x), float(_last_player_tile.y), float(PLAYER_VISION_RADIUS)),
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
	var next_tier: int = clicky.get_island_size_tier()
	var ores_per: int = scattered_ores_per_type_for_tier(next_tier) + 1
	return {
		&"trees": birch_target_for_tier(next_tier),
		&"stone": SCATTERED_DEPOSITS_PER_KIND + 1,
		&"berries": SCATTERED_DEPOSITS_PER_KIND + 1,
		&"honey": SCATTERED_DEPOSITS_PER_KIND + 1,
		&"copper": ores_per,
		&"iron": ores_per,
	}


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_M and clicky != null:
			clicky.toggle_sound()
			get_viewport().set_input_as_handled()
		elif ke.pressed and not ke.echo and ke.keycode == KEY_F:
			_toggle_fast_forward()
			get_viewport().set_input_as_handled()
		elif ke.pressed and not ke.echo and ke.keycode == KEY_H:
			_call_rally()
			get_viewport().set_input_as_handled()


func _toggle_fast_forward() -> void:
	_fast_forward = not _fast_forward
	Engine.time_scale = 2.0 if _fast_forward else 1.0
	if clicky != null:
		clicky.notice.emit("Fast-forward ON (F)" if _fast_forward else "Fast-forward OFF (F)")


func _place_island_shrines(seed_val: int) -> void:
	if atmosphere == null or ground == null:
		return
	var playable: Rect2i = ground.get_playable_bounds()
	var center: Vector2 = ground.tile_to_world_center(playable.get_center())
	var offsets: Array[Vector2] = [
		Vector2(-155, -88),
		Vector2(165, -72),
		Vector2(-120, 72),
		Vector2(138, 86),
		Vector2(-12, -152),
	]
	var spots: Array[Vector2] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 4242
	for off: Vector2 in offsets:
		var jitter := Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-18.0, 18.0))
		spots.append(_snap_to_land(center + off + jitter))
	atmosphere.place_shrines(spots)


func load_saved_game() -> bool:
	if not clicky.load_from_disk():
		return false
	clicky.claim_offline_progress()
	_on_island_regenerated(clicky.run_seed, clicky.run_size_tier)
	return true


## Generates a fresh, small starter island (tier 0) on first launch and begins gameplay immediately.
func start_first_island() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var fresh_seed: int = rng.randi_range(1000, 999999)
	clicky.run_seed = fresh_seed
	clicky.run_size_tier = 0
	_on_island_regenerated(fresh_seed, 0)
	var island_name: String = ClickyCatalog.generate_island_name(fresh_seed)
	_spawn_floating_text(player.position + Vector2(0, -34), island_name, Color("#ffe89c"))
	return fresh_seed


func _generate_clouds(seed_val: int) -> void:
	cloud_shadows.setup(Vector2(IslandMap.MAP_SIZE * IslandMap.TILE_SIZE), seed_val)


func _place_camp_belt() -> void:
	conveyors.clear()
	if not starter_camp_belt_enabled:
		return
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
	if not starter_work_stations_enabled:
		return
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
	if chest != null and CHEST_TREE_CLEARANCE.has_point(tree_pos - chest.position):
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
	if ruins != null:
		for ruin: WorldRuin in ruins.get_children():
			obstacles.append(Rect2(WorldRuin.FOOTPRINT.position + ruin.position, WorldRuin.FOOTPRINT.size))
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
	var target_count: int = birch_target_for_tier(ground.current_size_tier)
	var spawn_pos: Vector2 = ground.get_south_coast_world_pos()
	var spacing: float = lerpf(52.0, BIRCH_MIN_SPACING, clampf(float(ground.current_size_tier) / 2.0, 0.0, 1.0))
	for pos: Vector2 in candidates:
		if spawned >= target_count:
			break
		if pos.distance_to(starter_base.position) < PLAYER_CLEARING_RADIUS:
			continue
		if pos.distance_to(spawn_pos) < 48.0:
			continue
		if _would_crowd_camp(pos):
			continue
		# Keep the lane directly in front of the coastal base tent clear of tall canopies.
		if absf(pos.x - starter_base.position.x) < 56.0 and pos.y >= starter_base.position.y - 16.0 and pos.y < starter_base.position.y + 96.0:
			continue
		var too_close: bool = false
		for existing: Vector2 in placed:
			if existing.distance_to(pos) < spacing:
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
	_play_sfx(&"chop")
	var is_crit: bool = clicky.register_hit(true)
	var extra: int = maxi(1, damage) if is_crit else 0
	clicky.add_resource(&"wood", damage + extra)
	clicky.add_xp(5 + (6 if is_crit else 0))
	if inventory != null and damage > 0:
		inventory.add_item(&"wood", "Birch Wood", _wood_icon, damage, "Resource", "Freshly harvested birch timber.")
	if is_crit:
		_play_sfx(&"sparkle")
		_spawn_floating_text(tree.global_position + Vector2(0, -28), "CRIT! +%d Wood" % (damage + extra), Color("#ffe85c"))
		if defense != null:
			defense.spawn_burst(tree.global_position + Vector2(0, -14), Color("#ffe85c"), 9)
	else:
		_spawn_floating_text(tree.global_position + Vector2(0, -28), "+%d Wood" % damage, Color("#d49b57"))
		if defense != null:
			defense.spawn_burst(tree.global_position + Vector2(0, -14), Color("#d49b57"), 4)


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

	var scattered_per: int = scattered_ores_per_type_for_tier(ground.current_size_tier)
	var scattered: Array[Vector2] = _pick_scattered_ore_positions(
		scattered_per * 2, candidates, placed, tree_positions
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
	# Seed one clear spot per quadrant first so ores always appear across every side of the island.
	var picked: Array[Vector2] = []
	var seen_quads: Dictionary[Vector2, bool] = {}
	for pos: Vector2 in clear:
		var q: Vector2 = (pos - starter_base.position).sign()
		if seen_quads.has(q):
			continue
		var too_close: bool = false
		for existing: Vector2 in picked:
			if existing.distance_to(pos) < ORE_MIN_SPACING:
				too_close = true
				break
		if too_close:
			continue
		seen_quads[q] = true
		picked.append(pos)
		if picked.size() == count:
			return picked
	var remaining: Array[Vector2] = clear.filter(func(p: Vector2) -> bool: return not picked.has(p))
	var spread: Array[Vector2] = _pick_spread_positions(count - picked.size(), remaining, ORE_SCATTER_SPACING, ORE_MIN_SPACING)
	for pos: Vector2 in spread:
		var ok: bool = true
		for existing: Vector2 in picked:
			if existing.distance_to(pos) < ORE_MIN_SPACING:
				ok = false
				break
		if ok:
			picked.append(pos)
		if picked.size() == count:
			break
	if picked.size() < count:
		for pos: Vector2 in remaining:
			if picked.has(pos):
				continue
			var ok: bool = true
			for existing: Vector2 in picked:
				if existing.distance_to(pos) < ORE_MIN_SPACING:
					ok = false
					break
			if ok:
				picked.append(pos)
			if picked.size() == count:
				break
	return picked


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
	if pos.distance_to(ground.get_south_coast_world_pos()) < 48.0:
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
	for pos: Vector2 in ground.get_interior_land_positions(1):
		if _is_bush_position_clear(pos):
			clear.append(pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i: int in range(clear.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2 = clear[i]
		clear[i] = clear[j]
		clear[j] = tmp
	var camp_bush: Vector2 = starter_base.position + CAMP_BUSH_OFFSET
	var camp_tile: Vector2i = ground.world_to_tile(starter_base.position)
	if _is_bush_position_clear(camp_bush) and Vector2(ground.world_to_tile(camp_bush) - camp_tile).length() <= START_VISION_RADIUS - 0.5:
		clear.push_front(camp_bush)
	else:
		# Find the clear spot inside camp vision (preferring closest to camp_bush).
		var best: Vector2 = Vector2.ZERO
		var best_score: float = INF
		for c: Vector2 in clear:
			var d: float = c.distance_to(starter_base.position)
			var in_camp_sight: bool = Vector2(ground.world_to_tile(c) - camp_tile).length() <= START_VISION_RADIUS - 0.5
			var score: float = d if in_camp_sight else d + 1000.0
			if score < best_score:
				best_score = score
				best = c
		if best_score < INF:
			clear.erase(best)
			clear.push_front(best)
		# Still nothing in sight of camp? Try a gentler check around the camp clearing (never overlapping ores/trees/water).
		if best_score >= 1000.0:
			var camp_only: Array[Vector2] = []
			for dy: int in range(-6, 7):
				for dx: int in range(-6, 7):
					var t: Vector2i = camp_tile + Vector2i(dx, dy)
					if Vector2(t - camp_tile).length() > START_VISION_RADIUS - 0.5:
						continue
					var p: Vector2 = ground.tile_to_world_center(t)
					if _is_bush_position_clear(p, true):
						camp_only.append(p)
			if not camp_only.is_empty():
				camp_only.sort_custom(func(a: Vector2, b: Vector2) -> bool:
					return a.distance_to(starter_base.position) < b.distance_to(starter_base.position)
				)
				clear.push_front(camp_only[0])

	for pos: Vector2 in _pick_spread_positions(BUSH_COUNT, clear, BUSH_SPACING, BUSH_MIN_SPACING):
		var bush: WorldBush = BUSH_SCENE.instantiate() as WorldBush
		bush.name = "Bush_%d" % (bushes.get_child_count() + 1)
		bush.position = pos
		bush.mirrored = rng.randf() < 0.5
		bushes.add_child(bush)


func _is_bush_position_clear(pos: Vector2, allow_near_camp: bool = false) -> bool:
	var leaves := Rect2(WorldBush.LEAVES.position + pos, WorldBush.LEAVES.size)
	if leaves.grow(8.0).intersects(ground.get_pond_rect(1)):
		return false
	# Keep the tent and the ground in front of it open.
	var camp := Rect2(starter_base.position + Vector2(-40, -70), Vector2(80, 130))
	if not allow_near_camp and leaves.intersects(camp):
		return false
	var tent := Rect2(TENT_FOOTPRINT.position + starter_base.position, TENT_FOOTPRINT.size)
	if leaves.grow(6.0).intersects(tent):
		return false
	for solid: Node2D in work_stations.get_children() + ores.get_children():
		var pad: float = 13.0 if allow_near_camp else 14.0
		if leaves.grow(pad).has_point(solid.position) or (not allow_near_camp and BUSH_CLEARANCE.has_point(solid.position - pos)):
			return false
	for corner: Vector2 in [leaves.position, leaves.end, Vector2(leaves.position.x, pos.y), Vector2(leaves.end.x, leaves.position.y)]:
		if not ground.is_land(corner):
			return false
	var covered: float = 0.0
	for tree: WorldTree in trees.get_children():
		if allow_near_camp:
			if leaves.has_point(tree.position):
				return false
		elif BUSH_TREE_CLEARANCE.has_point(tree.position - pos):
			return false
		if tree.position.y > pos.y:
			var canopy: Rect2 = WorldTree.CANOPIES[tree.species]
			canopy.position += tree.position
			covered += canopy.intersection(leaves).get_area()
	return allow_near_camp or covered <= BUSH_MAX_COVERED * leaves.get_area()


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
	_play_sfx(&"mine")
	_collect_ore(ore.ore_type, damage, ore.global_position + Vector2(0, -24))


func _on_villager_ore_delivered(ore_type: WorldOre.OreType, amount: int) -> void:
	_collect_ore(ore_type, amount, villager.home_position + Vector2(0, -24))


func _collect_ore(ore_type: WorldOre.OreType, amount: int, text_position: Vector2) -> void:
	var display_name: String = WorldOre.DISPLAY_NAMES[ore_type]
	var is_crit: bool = clicky.register_hit(true)
	clicky.add_xp(6 + (6 if is_crit else 0))
	if ore_type == WorldOre.OreType.IRON:
		clicky.add_resource(&"iron_ore", amount + (amount if is_crit else 0))
	if inventory != null and amount > 0:
		inventory.add_item(
			WorldOre.ITEM_IDS[ore_type],
			display_name,
			WorldOre.get_icon_texture(ore_type),
			amount,
			WorldOre.ITEM_CATEGORY,
			WorldOre.DESCRIPTIONS[ore_type]
		)
	if is_crit:
		_spawn_floating_text(text_position, "CRIT! +%d %s" % [amount * 2, display_name], Color("#ffe85c"))
		if defense != null:
			defense.spawn_burst(text_position + Vector2(0, 12), Color("#ffe85c"), 9)
	else:
		_spawn_floating_text(text_position, "+%d %s" % [amount, display_name], WorldOre.TEXT_COLORS[ore_type])


func _place_coastal_base_and_player() -> void:
	var coast: Vector2 = ground.get_south_coast_world_pos()
	starter_base.position = coast + Vector2(0, -18)
	player.position = coast + Vector2(0, 8)


func _on_island_regenerated(seed_val: int, size_tier: int) -> void:
	town_builder.cancel()
	ground.regenerate(seed_val, size_tier)
	_place_coastal_base_and_player()
	_place_work_stations()
	_place_camp_belt()
	_populate_birch_trees(seed_val)
	_populate_ores(seed_val + 5707)
	_populate_bushes(seed_val + 8221)
	if chest != null:
		chest.position = starter_base.position + CHEST_OFFSET
		chest.reset()
	_spawn_buildings()
	_town_signature = clicky.buildings.size() * 100
	_populate_deposits(seed_val + DEPOSIT_SEED)
	_populate_ruins(seed_val + 9137)
	_worker_signature = "__regen__"
	_sync_workers()
	if coastal_ship != null:
		coastal_ship.position = _find_coast_dock_pos()
	if defense != null:
		defense.set_camp_center(starter_base.position)
	_place_island_shrines(seed_val)
	if starter_base is StarterTent:
		(starter_base as StarterTent).set_level(clicky.stage, str(ClickyCatalog.get_stage(clicky.stage)["name"]), false)
	_last_player_biome = -1
	_record_player_biome()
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
	if ecosystem != null:
		ecosystem.villager = villager
		ecosystem.populate_wildlife(CreatureCatalog.MAX_WILDLIFE - 2)
	_refresh_vision(false)


## The sound toggle lives in the camp menu now, so the ambience follows the state.
func _sync_ambient() -> void:
	if clicky == null or clicky.sound_muted == _ambient_muted:
		return
	_ambient_muted = clicky.sound_muted
	SfxBank.set_ambient_muted(self, _ambient_muted)


## Puts a node on the island for every building that has been paid for.
func _sync_town() -> void:
	_sync_ambient()
	if buildings_root == null:
		return
	var sig: int = clicky.buildings.size() * 100
	for bld: Dictionary in clicky.buildings:
		sig += clicky.get_building_level(bld)
	if sig != _town_signature or buildings_root.get_child_count() != clicky.buildings.size():
		_town_signature = sig
		_spawn_buildings()
		if villager != null:
			villager.set_obstacles(_get_walking_obstacles())
		_refresh_vision(true)
	_sync_workers()


## Spawns/moves the visible villager/golem nodes for ClickyState workers.
func _sync_workers() -> void:
	if workers_root == null or clicky == null:
		return
	var sig: String = ""
	for rec: Dictionary in clicky.workers:
		var rec_id: int = rec["id"]
		var rec_tid: int = rec.get("target_id", -1)
		sig += "%d:%s:%d;" % [rec_id, str(rec.get("target_kind", "")), rec_tid]
	if sig == _worker_signature and _worker_nodes.size() == clicky.workers.size():
		return
	_worker_signature = sig
	var live_ids: Dictionary[int, bool] = {}
	for rec: Dictionary in clicky.workers:
		var live_id: int = rec["id"]
		live_ids[live_id] = true
	for wid: int in _worker_nodes.keys():
		if not live_ids.has(wid):
			_worker_nodes[wid].queue_free()
			_worker_nodes.erase(wid)
	var idx: int = 0
	for rec: Dictionary in clicky.workers:
		var wid2: int = rec["id"]
		var node: ClickyWorker = _worker_nodes[wid2] if _worker_nodes.has(wid2) else null
		if node == null:
			node = ClickyWorker.new()
			var rec_golem: bool = rec.get("is_golem", false)
			node.setup(wid2, rec_golem, _worker_home(idx))
			workers_root.add_child(node)
			_worker_nodes[wid2] = node
		node.set_destination(_worker_destination(rec, idx))
		idx += 1


func _worker_home(idx: int) -> Vector2:
	var home: Vector2 = starter_base.position if starter_base != null else Vector2.ZERO
	var angle: float = float(idx) * 2.39996
	return home + Vector2(cos(angle) * 30.0, 16.0 + sin(angle) * 14.0)


func _worker_destination(rec: Dictionary, idx: int) -> Vector2:
	var target_kind: String = str(rec.get("target_kind", ""))
	var target_id: int = rec.get("target_id", -1)
	if target_kind == "building":
		for bld: Dictionary in clicky.buildings:
			var bld_id: int = bld["id"]
			if bld_id == target_id:
				var side: float = 16.0 if idx % 2 == 0 else -16.0
				var bx: float = bld["pos_x"]
				var by: float = bld["pos_y"]
				return Vector2(bx + side, by + 8.0)
	elif target_kind == "node":
		if deposits != null:
			for child: Node in deposits.get_children():
				var dep: WorldDeposit = child as WorldDeposit
				if dep != null and dep.node_id == target_id:
					return dep.position + Vector2(14, 6)
		if ruins != null:
			for rchild: Node in ruins.get_children():
				var ruin: WorldRuin = rchild as WorldRuin
				if ruin != null and ruin.node_id == target_id:
					return ruin.position + Vector2(14, 6)
	return _worker_home(idx)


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
		building.state = clicky
		var lvl: int = clicky.get_building_level(record) if clicky != null else 1
		var sc: float = 1.0 + 0.10 * float(lvl - 1)
		building.scale = Vector2(sc, sc)
		building.left_clicked.connect(_on_building_clicked)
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
			deposit.state = clicky
			deposit.node_id = WorldDeposit.make_node_id(kind, spot)
			deposit.gathered.connect(_on_deposit_gathered)
			deposits.add_child(deposit)


func _is_deposit_position_clear(spot: Vector2, placed: Array[Vector2], tree_positions: Array[Vector2]) -> bool:
	if spot.distance_to(starter_base.position) < SCATTERED_ORE_MIN_CAMP_DISTANCE:
		return false
	if spot.distance_to(ground.get_south_coast_world_pos()) < 48.0:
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


func _play_sfx(id: StringName) -> void:
	if clicky != null:
		SfxBank.play(get_tree(), id, clicky.sound_muted)


func _on_deposit_gathered(deposit: WorldDeposit) -> void:
	if deposit.kind in [&"stone", &"iron_ore", &"amber", &"pearls"]:
		_play_sfx(&"mine")
	elif deposit.kind == &"wood":
		_play_sfx(&"chop")
	else:
		_play_sfx(&"click")
	var is_crit: bool = clicky.register_hit(true)
	clicky.manual_gather(deposit.kind, deposit.global_position + Vector2(0, -16))
	clicky.add_xp(4 + (6 if is_crit else 0))
	if is_crit:
		var bonus: int = maxi(1, roundi(float(clicky.get_click_power()) * clicky.get_fever_multiplier() * 1.5))
		clicky.add_resource(deposit.kind, bonus)
		_spawn_floating_text(deposit.global_position + Vector2(0, -30), "CRIT! +%d" % bonus, Color("#ffe85c"))
		if defense != null:
			defense.spawn_burst(deposit.global_position + Vector2(0, -8), Color("#ffe85c"), 10)
	elif defense != null:
		defense.spawn_burst(deposit.global_position + Vector2(0, -8), Color("#e8d4a2"), 4)


func _on_stage_upgraded(new_stage: int) -> void:
	_populate_deposits(clicky.run_seed + DEPOSIT_SEED)
	if starter_base is StarterTent:
		var stage_name: String = ClickyCatalog.get_stage(new_stage)["name"]
		(starter_base as StarterTent).set_level(new_stage, stage_name, true)
		_spawn_floating_text(starter_base.position + Vector2(0, -86), "BASE LV.%d: %s!" % [new_stage, stage_name], Color("#ffd54f"))
	if villager != null:
		villager.set_obstacles(_get_walking_obstacles())


func _populate_ruins(seed_val: int) -> void:
	if ruins == null:
		return
	for child: Node in ruins.get_children():
		ruins.remove_child(child)
		child.queue_free()
	var count: int = clicky.get_ruin_spawn_count()
	var placed: Array[Vector2] = []
	for solid: Node2D in work_stations.get_children() + ores.get_children():
		placed.append(solid.position)
	if chest != null:
		placed.append(chest.position)
	var tree_positions: Array[Vector2] = []
	for tree: Node2D in trees.get_children():
		tree_positions.append(tree.position)
	var candidates: Array[Vector2] = ground.get_interior_land_positions(2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2 = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	# Guarantee one visible ancient ruin near camp so the Fossil -> Artifact loop is obvious immediately.
	var spots: Array[Vector2] = []
	var near_camp: Vector2 = _find_camp_ore_position(
		starter_base.position + Vector2(-78, -32), candidates, placed, tree_positions
	)
	spots.append(near_camp)
	placed.append(near_camp)
	if count > 1:
		var more: Array[Vector2] = _pick_spread_positions(
			count - 1,
			candidates.filter(_is_deposit_position_clear.bind(placed, tree_positions)),
			160.0,
			56.0
		)
		spots.append_array(more)
	for i: int in spots.size():
		var ruin := WorldRuin.new()
		ruin.name = "AncientRuin_%d" % (i + 1)
		ruin.position = spots[i]
		ruin.state = clicky
		ruin.node_id = WorldRuin.make_node_id(spots[i])
		ruin.fossil_dug.connect(_on_ruin_dug)
		ruins.add_child(ruin)


func _on_ruin_dug(ruin: WorldRuin) -> void:
	clicky.register_hit(false)
	clicky.add_resource(&"fossils", 1)
	clicky.add_xp(22)
	if defense != null:
		defense.spawn_burst(ruin.global_position + Vector2(0, -10), Color("#8ef6ff"), 14)
	_spawn_floating_text(ruin.global_position + Vector2(0, -24), "+1 Fossil! (trade it on the ship)", Color("#8ef6ff"))


func _find_coast_dock_pos() -> Vector2:
	return ground.get_coastal_dock_world_pos()


func _record_player_biome() -> void:
	if ground == null or player == null or clicky == null:
		return
	var b: IslandMap.Biome = ground.get_biome_at_world(player.position)
	if int(b) == _last_player_biome:
		return
	_last_player_biome = int(b)
	var biome_id: StringName = &"autumn"
	if b == IslandMap.Biome.PLAINS:
		biome_id = &"plains"
	elif b == IslandMap.Biome.ROCK:
		biome_id = &"rock"
	clicky.discover_biome(biome_id)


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
		if walker != null and area.grow(6.0).has_point(walker.position):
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
	town_builder.finished.connect(func() -> void:
		belt_builder.is_suspended = false
		_play_sfx(&"place")
	)
	world_hud.build_requested.connect(town_builder.start)
	world_hud.tower_place_requested.connect(_start_tower_placement)
	world_hud.wave_requested.connect(_call_wave)
	world_hud.voyage_requested.connect(func() -> void: voyage_requested.emit())
	world_hud.menu_closed.connect(_on_menu_closed)
	if starter_base != null and not starter_base.clicked.is_connected(open_tent_menu):
		starter_base.clicked.connect(open_tent_menu)
	for station: WorkStation in work_stations.get_children():
		station.clicked.connect(_on_station_clicked)
	clicky.stage_upgraded.connect(_on_stage_upgraded)
	if starter_base is StarterTent:
		(starter_base as StarterTent).set_level(clicky.stage, str(ClickyCatalog.get_stage(clicky.stage)["name"]), false)


## The camp menu asked for a tower: close it and let the defense controller place one.
func _start_tower_placement(kind: StringName) -> void:
	if defense == null:
		return
	close_object_menu()
	defense.start_placing_tower(kind)


func _call_wave() -> void:
	close_object_menu()
	if defense != null:
		defense.start_next_wave()


func _call_rally() -> void:
	if clicky != null and clicky.trigger_rally() and defense != null:
		defense.trigger_rally_effect()


func _on_menu_closed() -> void:
	if town_builder != null:
		town_builder.cancel()


# === Physical world objects and their menus ===

## The camp tent is the one place to upgrade, build, hire and rally.
func open_tent_menu() -> void:
	if world_hud == null:
		return
	town_builder.cancel()
	if chest != null:
		chest.close()
	world_hud.open_camp()


## The moored ship is the only way to trade and to sail on.
func open_ship_menu() -> void:
	if world_hud == null:
		return
	town_builder.cancel()
	if chest != null:
		chest.close()
	world_hud.open_ship()


func open_chest_menu() -> void:
	if world_hud == null or chest == null:
		return
	town_builder.cancel()
	world_hud.open_chest(chest)


## Opens whatever menu `obj` carries; anything else closes the menu.
func open_menu_for_object(obj: Object) -> void:
	if world_hud == null:
		return
	town_builder.cancel()
	world_hud.open_for(obj)


func close_object_menu() -> void:
	if world_hud != null:
		world_hud.close()


func is_object_menu_open() -> bool:
	return world_hud != null and world_hud.is_open()


func _on_building_clicked(building: TownBuilding) -> void:
	open_menu_for_object(building)


func _on_station_clicked(station: WorkStation) -> void:
	open_menu_for_object(station)


func _on_tower_clicked(tower_id: int) -> void:
	if world_hud == null:
		return
	town_builder.cancel()
	world_hud.open_tower(tower_id)


## Sells `amount` of a resource for gold straight from the ship's crew.
func sell_resource(res_id: StringName, amount: int = -1) -> int:
	if clicky == null:
		return 0
	return clicky.sell_resource(res_id, amount)


## Keeps the chest menu in step with the lid, drops menus for objects the player
## walked away from, and shows the placement hint while something is being placed.
func _sync_object_menu() -> void:
	if world_hud == null:
		return
	var placing: bool = false
	if town_builder != null and town_builder.is_active():
		placing = true
		world_hud.placement_text = "Placing %s — click a spot, right-click or Esc to cancel" % _building_name(town_builder.kind)
	elif defense != null and defense.is_placing_tower():
		placing = true
		world_hud.placement_text = "Placing %s — click a spot, right-click or Esc to cancel" % _tower_name(defense.placing_tower_kind)
	if not placing:
		world_hud.placement_text = ""
	if chest != null:
		if chest.is_open and not world_hud.is_open():
			world_hud.open_chest(chest)
		elif not chest.is_open and world_hud.kind == WorldHud.Kind.CHEST:
			world_hud.close()
	var open_pos: Vector2 = _open_menu_position()
	if open_pos != Vector2.INF and player.position.distance_to(open_pos) > 190.0:
		world_hud.close()


## Where the object behind the open menu stands, or `Vector2.INF` when the menu
## has no spot in the world (the ship at sea, or nothing at all).
func _open_menu_position() -> Vector2:
	if world_hud == null:
		return Vector2.INF
	match world_hud.kind:
		WorldHud.Kind.CAMP:
			return starter_base.position
		WorldHud.Kind.CHEST:
			return chest.position if chest != null else Vector2.INF
		WorldHud.Kind.BUILDING:
			return world_hud.building.position if world_hud.building != null else Vector2.INF
		WorldHud.Kind.STATION:
			return world_hud.station.position if world_hud.station != null else Vector2.INF
		WorldHud.Kind.SHIP:
			return coastal_ship.position if coastal_ship != null else Vector2.INF
		_:
			return Vector2.INF


func _building_name(kind: StringName) -> String:
	var def: Dictionary = ClickyCatalog.BUILDINGS.get(kind, {})
	return str(def.get("name", String(kind)))


func _tower_name(kind: StringName) -> String:
	var def: Dictionary = EndgameCatalog.TOWERS.get(kind, {})
	return str(def.get("name", String(kind)))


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
