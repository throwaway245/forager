class_name VoyagePerkNode
extends Control
## One square on the perk tree.

signal hovered(node: VoyagePerkNode)
signal unhovered(node: VoyagePerkNode)
signal chosen(perk_id: StringName)
signal refund_requested(perk_id: StringName)

enum Status { LOCKED, TOO_EXPENSIVE, AVAILABLE, OWNED }

var perk_id: StringName
var status: Status = Status.LOCKED
## Tier shown in the corner, or 0 for perks without tiers.
var tier: int = 0
var _hover: bool = false


func setup(id: StringName, side: float, perk_tier: int) -> void:
	perk_id = id
	name = String(id)
	tier = perk_tier
	size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw()
		hovered.emit(self)
	)
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw()
		unhovered.emit(self)
	)


func set_status(value: Status) -> void:
	status = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.pressed or not Rect2(Vector2.ZERO, size).has_point(click.position):
		return
	# Act on release, and let the press through so that the tree can still be dragged.
	if click.button_index == MOUSE_BUTTON_LEFT:
		chosen.emit(perk_id)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		refund_requested.emit(perk_id)


func _draw() -> void:
	var border: Color = UiStyle.LOCKED
	match status:
		Status.OWNED:
			border = UiStyle.TAN
		Status.AVAILABLE:
			border = UiStyle.GREEN
		Status.TOO_EXPENSIVE:
			border = UiStyle.RED_BORDER
	if _hover:
		border = border.lightened(0.3)
	var area := Rect2(Vector2.ZERO, size)
	draw_style_box(UiStyle.box(UiStyle.NODE_BG, border, 2, 5), area)
	draw_style_box(UiStyle.box(Color.TRANSPARENT, border.darkened(0.6), 1, 3), area.grow(-3))
	var art: ImageTexture = PixelIcons.texture(perk_id)
	var zoom: float = floorf((size.x - 8.0) / art.get_width())
	var art_size: Vector2 = art.get_size() * zoom
	var tint: Color = Color.WHITE
	if status == Status.LOCKED:
		tint = Color(0.35, 0.33, 0.38)
	elif status == Status.TOO_EXPENSIVE:
		tint = Color(0.65, 0.62, 0.65)
	draw_texture_rect(art, Rect2(((size - art_size) * 0.5).floor(), art_size), false, tint)
	if tier > 0:
		draw_string(UiStyle.body_font(), size - Vector2(10, 4), str(tier), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiStyle.CREAM)
