class_name Main
extends Node
## Composition root: wires the application together and shows the first screen.
## Keep game rules out of this file.

@export var initial_screen: PackedScene

@onready var screen_host: ScreenHost = $ScreenHost


func _ready() -> void:
	screen_host.show_screen(initial_screen)
