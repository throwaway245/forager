class_name Main
extends Node
## Composition root: wires the application together and shows the first screen.
## Keep game rules out of this file.

@export var initial_screen: PackedScene

@onready var screen_host: ScreenHost = $ScreenHost


func _ready() -> void:
	var shown: Node = screen_host.show_screen(initial_screen)
	var world: WorldScreen = shown as WorldScreen
	if world != null and FileAccess.file_exists(ClickyState.DEFAULT_SAVE_PATH):
		world.load_saved_game()
