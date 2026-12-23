class_name ScreenHost
extends Node
## Owns the one active top-level screen and replaces it on request.
##
## Screens never reference each other: whoever owns the host decides what to
## show next, usually in response to a signal from the current screen.

signal screen_changed(screen: Node)

var current_screen: Node = null
## A screen shown on top of the current one, which waits underneath.
var current_overlay: Node = null


## Instantiates [param scene] as the active screen and frees the previous one.
func show_screen(scene: PackedScene) -> Node:
	close_overlay()
	var next_screen: Node = scene.instantiate()
	if current_screen != null:
		remove_child(current_screen)
		current_screen.queue_free()
	current_screen = next_screen
	add_child(next_screen)
	screen_changed.emit(next_screen)
	return next_screen


## Shows [param scene] over the current screen, which is paused but kept alive.
func show_overlay(scene: PackedScene) -> Node:
	close_overlay()
	if current_screen != null:
		current_screen.process_mode = Node.PROCESS_MODE_DISABLED
	current_overlay = scene.instantiate()
	add_child(current_overlay)
	return current_overlay


## Removes the overlay, if any, and resumes the screen underneath.
func close_overlay() -> void:
	if current_overlay == null:
		return
	remove_child(current_overlay)
	current_overlay.queue_free()
	current_overlay = null
	if current_screen != null:
		current_screen.process_mode = Node.PROCESS_MODE_INHERIT
