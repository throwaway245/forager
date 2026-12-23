class_name ItemData
extends Resource
## Describes one kind of item. Instances live in res://data/items/.

@export var id: StringName
@export var display_name: String
@export var icon: Texture2D
## Shown in the inventory. Tools and weapons are held by the player when selected.
@export var category: String = "Item"
@export var description: String = ""
