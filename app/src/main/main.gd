class_name Main
extends Node
## Composition root: wires the application together and shows the first screen.
## Keep game rules out of this file.

@export var initial_screen: PackedScene
@export var voyage_screen: PackedScene

@onready var screen_host: ScreenHost = $ScreenHost


func _ready() -> void:
	var shown: Node = screen_host.show_screen(initial_screen)
	var world: WorldScreen = shown as WorldScreen
	if world == null:
		return
	world.voyage_requested.connect(_open_voyage.bind(world))
	if FileAccess.file_exists(ClickyState.DEFAULT_SAVE_PATH):
		world.load_saved_game()
	else:
		world.start_first_island()


func _open_voyage(world: WorldScreen) -> void:
	if screen_host.current_overlay != null:
		return
	var voyage: VoyageScreen = screen_host.show_overlay(voyage_screen) as VoyageScreen
	voyage.setup(world.clicky, world.get_next_island_resources())
	voyage.closed.connect(_close_voyage.bind(world))
	voyage.set_sail_requested.connect(_set_sail.bind(world))


## Keeps what was bought on the voyage screen, even without sailing.
func _close_voyage(world: WorldScreen) -> void:
	screen_host.close_overlay()
	world.clicky.save_to_disk()


func _set_sail(seed_value: int, world: WorldScreen) -> void:
	screen_host.close_overlay()
	world.clicky.set_sail_to_new_island(seed_value)
