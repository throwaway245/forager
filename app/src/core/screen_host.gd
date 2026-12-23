class_name ScreenHost
extends Node
## Owns the one active top-level screen and replaces it on request.
##
## Screens never reference each other: whoever owns the host decides what to
## show next, usually in response to a signal from the current screen.

signal screen_changed(screen: Node)

var current_screen: Node = null


## Instantiates [param scene] as the active screen and frees the previous one.
func show_screen(scene: PackedScene) -> Node:
	var next_screen: Node = scene.instantiate()
	if current_screen != null:
		remove_child(current_screen)
		current_screen.queue_free()
	current_screen = next_screen
	add_child(next_screen)
	screen_changed.emit(next_screen)
	return next_screen
