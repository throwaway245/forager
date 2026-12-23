class_name WorldScreen
extends Node2D
## The playable world: modular h4rd3r island archipelago, player, props, machines,
## and the full Clicky Islands gameplay loop (clicking, hover-click, workers,
## city-builder placement, production chains, shipping boat, markets, ruins,
## fossils/artifacts, cauldron blessings, 10 stages, reputation meta tree,
## challenges, save/load, and procedural Set Sail island resets).

const MARKET_GOODS: Array[StringName] = [
	&"wood", &"stone", &"berries", &"wheat", &"fish", &"planks",
	&"bricks", &"bread", &"berry_pie", &"cider", &"iron_ingots", &"amber", &"tools", &"pearls",
]

@onready var ground: IslandMap = $Ground
@onready var player: Player = $Player
@onready var trees: Node2D = $Trees
@onready var blossom_trees: Node2D = $BlossomTrees
@onready var machines: Node2D = $Machines
@onready var floor_tiles: Node2D = $FloorTiles
@onready var rocks: Node2D = $Rocks
@onready var grass_tufts: Node2D = $GrassTufts

var clicky: ClickyState
var hud: ClickyHUD
var ship: ClickyShip
var resource_nodes_root: Node2D
var buildings_root: Node2D
var workers_root: Node2D
var fx_root: Node2D

var _build_ghost: Sprite2D
var _placing_kind: StringName = &""
var _next_node_id: int = 1
var _worker_views: Dictionary = {}  # worker_id -> ClickyWorker
var _node_views: Dictionary = {}    # node_id -> ClickyNode
var _building_views: Dictionary = {} # building_id -> ClickyBuilding
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()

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
	clicky.chest_spawned.connect(_spawn_treasure_chest)
	clicky.stage_upgraded.connect(_on_stage_upgraded)
	clicky.island_regenerated.connect(_on_island_regenerated)

	ship = ClickyShip.new()
	ship.name = "ExportShip"
	ship.setup(clicky, Vector2(688, 312))
	ship.clicked.connect(_on_ship_clicked)
	add_child(ship)

	_build_ghost = Sprite2D.new()
	_build_ghost.modulate = Color(1.0, 1.0, 1.0, 0.72)
	_build_ghost.visible = false
	_build_ghost.z_index = 15
	add_child(_build_ghost)

	hud = ClickyHUD.new()
	hud.name = "ClickyHUD"
	add_child(hud)
	hud.setup(clicky)
	hud.build_selected.connect(_start_build_placement)
	hud.build_cancelled.connect(_cancel_build_placement)
	hud.ship_sail_requested.connect(func() -> void: clicky.launch_ship())
	hud.ship_fill_requested.connect(func() -> void: clicky.auto_fill_ship())
	hud.voyage_set_sail_requested.connect(func(seed_val: int) -> void: clicky.set_sail_to_new_island(seed_val))
	hud.save_requested.connect(_on_save_requested)
	hud.market_cycle_requested.connect(_cycle_market_good)

	# Connect existing WorldTrees so chopping with the axe feeds Clicky Wood too!
	for t: Node in trees.get_children():
		var wt: WorldTree = t as WorldTree
		if wt != null:
			wt.chopped.connect(_on_tree_chopped)

	# Spawn starter resource nodes (berries, wheat, fish, iron, amber, pearls, ancient ruins!)
	_populate_clicky_nodes(clicky.run_seed, false)
	_sync_workers()


func _process(_delta: float) -> void:
	if _placing_kind != &"":
		var cell_pos: Vector2 = _snapped_mouse_pos()
		_build_ghost.global_position = cell_pos + Vector2(0, -10)
		var valid: bool = _can_place_at(cell_pos)
		_build_ghost.modulate = Color(0.55, 1.0, 0.65, 0.80) if valid else Color(1.0, 0.45, 0.45, 0.80)


func _unhandled_input(event: InputEvent) -> void:
	if _placing_kind == &"":
		return
	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and ke.physical_keycode == KEY_ESCAPE:
			_cancel_build_placement()
			hud.set_selected_build(&"")
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if not mb.pressed:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_build_placement()
			hud.set_selected_build(&"")
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			var cell_pos: Vector2 = _snapped_mouse_pos()
			if _can_place_at(cell_pos):
				var kind: StringName = _placing_kind
				var rec: Dictionary = clicky.place_building(kind, cell_pos)
				if not rec.is_empty():
					_spawn_building_view(rec)
					if kind == &"watchtower":
						_spawn_extra_ruin()
				if not clicky.can_build(kind):
					_cancel_build_placement()
					hud.set_selected_build(&"")
			else:
				clicky.notice.emit("Place buildings on open land tiles!")
			get_viewport().set_input_as_handled()


func load_saved_game() -> bool:
	if not clicky.load_from_disk():
		return false
	ground.regenerate(clicky.run_seed, clicky.get_island_size_tier())
	_rebuild_world_from_state()
	clicky.notice.emit("Loaded saved island (Seed #%d)!" % clicky.run_seed)
	return true


func _rebuild_world_from_state() -> void:
	for c: Node in buildings_root.get_children():
		c.queue_free()
	_building_views.clear()
	for rec: Dictionary in clicky.buildings:
		_spawn_building_view(rec)
	_populate_clicky_nodes(clicky.run_seed, true)
	_sync_workers()


func _populate_clicky_nodes(seed_val: int, is_procedural: bool) -> void:
	for c: Node in resource_nodes_root.get_children():
		c.queue_free()
	_node_views.clear()
	_next_node_id = 1

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	if not is_procedural:
		# Hand-placed scenic spots around our default modular h4rd3r island!
		_spawn_node(&"berries", Vector2(456, 264))
		_spawn_node(&"berries", Vector2(408, 248))
		_spawn_node(&"wheat", Vector2(520, 248))
		_spawn_node(&"wheat", Vector2(536, 232))
		_spawn_node(&"fish", Vector2(672, 240))
		_spawn_node(&"fish", Vector2(296, 280))
		_spawn_node(&"iron_ore", Vector2(360, 328))
		_spawn_node(&"amber", Vector2(600, 296))
		_spawn_node(&"pearls", Vector2(664, 376))
		var ruin_spots: Array[Vector2] = [
			Vector2(456, 216),
			Vector2(360, 216),
			Vector2(584, 384),
			Vector2(392, 384),
			Vector2(472, 168),
		]
		var rcount: int = mini(clicky.get_ruin_spawn_count(), ruin_spots.size())
		for i: int in rcount:
			_spawn_node(&"ruin", ruin_spots[i])
	else:
		# Procedural resource placement across newly generated island tiles
		var interior: Array[Vector2] = ground.get_interior_land_positions()
		interior.shuffle()
		var idx: int = 0
		var spawn_seq: Array[StringName] = [
			&"berries", &"berries", &"berries",
			&"wheat", &"wheat", &"wheat",
			&"iron_ore", &"iron_ore",
			&"amber", &"amber",
		]
		for _i: int in clicky.get_ruin_spawn_count():
			spawn_seq.append(&"ruin")
		for k: StringName in spawn_seq:
			var p: Vector2 = interior[idx % interior.size()] if not interior.is_empty() else Vector2(488, 296)
			idx += 1
			_spawn_node(k, p)
		_spawn_node(&"fish", Vector2(672, 240))
		_spawn_node(&"pearls", Vector2(280, 344))


func _spawn_node(kind: StringName, pos: Vector2) -> ClickyNode:
	var n := ClickyNode.new()
	n.setup(_next_node_id, kind, clicky, pos)
	_next_node_id += 1
	n.right_clicked.connect(_on_node_right_clicked)
	resource_nodes_root.add_child(n)
	_node_views[n.node_id] = n
	return n


func _spawn_building_view(rec: Dictionary) -> ClickyBuilding:
	var b := ClickyBuilding.new()
	b.setup(rec, clicky)
	b.right_clicked.connect(_on_building_right_clicked)
	b.cauldron_clicked.connect(func(_cb: ClickyBuilding) -> void: clicky.brew_blessing())
	b.market_clicked.connect(func(_mb: ClickyBuilding) -> void: _cycle_market_good())
	buildings_root.add_child(b)
	_building_views[b.building_id] = b
	return b


func _spawn_extra_ruin() -> void:
	var interior: Array[Vector2] = ground.get_interior_land_positions()
	if interior.is_empty():
		return
	var pos: Vector2 = interior[_rng.randi_range(0, interior.size() - 1)]
	_spawn_node(&"ruin", pos)
	clicky.notice.emit("Watchtower discovered an Ancient Ruin!")


func _spawn_treasure_chest() -> void:
	var interior: Array[Vector2] = ground.get_interior_land_positions()
	if interior.is_empty():
		return
	var pos: Vector2 = interior[_rng.randi_range(0, interior.size() - 1)]
	_spawn_node(&"chest", pos)


func _sync_workers() -> void:
	var alive_ids: Dictionary = {}
	for w: Dictionary in clicky.workers:
		var wid: int = w["id"]
		alive_ids[wid] = true
		var view: ClickyWorker = _worker_views.get(wid, null)
		if view == null:
			view = ClickyWorker.new()
			var golem_flag: bool = w["is_golem"] == true
			view.setup(wid, golem_flag, Vector2(488, 296))
			workers_root.add_child(view)
			_worker_views[wid] = view
		var t_kind: String = w["target_kind"]
		var t_id: int = w["target_id"]
		if t_kind == "node" and _node_views.has(t_id):
			var n: ClickyNode = _node_views[t_id]
			view.set_destination(n.position + Vector2(0, 6))
		elif t_kind == "building" and _building_views.has(t_id):
			var b: ClickyBuilding = _building_views[t_id]
			view.set_destination(b.position + Vector2(0, 8))
		else:
			view.reset_home()
	for wid_var: Variant in _worker_views.keys():
		var stale_id: int = wid_var
		if not alive_ids.has(stale_id):
			var stale: ClickyWorker = _worker_views[stale_id]
			stale.queue_free()
			_worker_views.erase(stale_id)


func _on_node_right_clicked(node: ClickyNode) -> void:
	if node.is_chest:
		node.trigger_manual_click()
		return
	var res: String = clicky.toggle_assign_worker(&"node", node.node_id)
	if res == "assigned":
		_spawn_floating_text(node.global_position + Vector2(0, -18), "Worker assigned", Color("#90f5c8"))
	elif res == "unassigned":
		_spawn_floating_text(node.global_position + Vector2(0, -18), "Worker unassigned", Color("#f2d0a0"))


func _on_building_right_clicked(building: ClickyBuilding) -> void:
	var res: String = clicky.toggle_assign_worker(&"building", building.building_id)
	if res == "assigned":
		_spawn_floating_text(building.global_position + Vector2(0, -24), "Worker assigned", Color("#90f5c8"))
	elif res == "unassigned":
		_spawn_floating_text(building.global_position + Vector2(0, -24), "Worker unassigned", Color("#f2d0a0"))


func _on_tree_chopped(tree: WorldTree, damage: int) -> void:
	clicky.add_resource(&"wood", damage)
	_spawn_floating_text(tree.global_position + Vector2(0, -28), "+%d Wood" % damage, Color("#d49b57"))


func _on_ship_clicked() -> void:
	if clicky.ship_in_transit:
		return
	if clicky.get_ship_cargo_total() <= 0:
		clicky.auto_fill_ship()
	clicky.launch_ship()


func _on_stage_upgraded(new_stage: int) -> void:
	if new_stage == 4:
		clicky.notice.emit("Village II unlocked: Build a Market to auto-sell goods!")
	if new_stage == 8:
		_spawn_extra_ruin()


func _on_island_regenerated(seed_val: int, size_tier: int) -> void:
	ground.regenerate(seed_val, size_tier)
	player.position = Vector2(488, 256)
	_rebuild_world_from_state()


func _cycle_market_good() -> void:
	var idx: int = MARKET_GOODS.find(clicky.market_sell_resource)
	clicky.market_sell_resource = MARKET_GOODS[(idx + 1) % MARKET_GOODS.size()]
	clicky.notice.emit("Market now sells: %s" % ClickyCatalog.RESOURCES[clicky.market_sell_resource]["name"])
	clicky.state_changed.emit()


func _start_build_placement(kind: StringName) -> void:
	_placing_kind = kind
	_build_ghost.texture = ClickySpriteFactory.get_building_texture(kind)
	_build_ghost.visible = true


func _cancel_build_placement() -> void:
	_placing_kind = &""
	_build_ghost.visible = false


func _snapped_mouse_pos() -> Vector2:
	var cell: Vector2i = ground.world_to_tile(get_global_mouse_position())
	return ground.tile_to_world_center(cell)


func _can_place_at(world_pos: Vector2) -> bool:
	if not ground.is_land(world_pos):
		return false
	for b: Dictionary in clicky.buildings:
		var bx: float = b["pos_x"]
		var by: float = b["pos_y"]
		if Vector2(bx, by).distance_to(world_pos) < 14.0:
			return false
	return true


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
