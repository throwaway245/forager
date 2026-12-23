class_name UiStyle
extends RefCounted
## Colours, fonts and widget factories shared by the menus.

const BG := Color("#0f0f11")
const BG_STRIPE := Color("#0d0d0f")
const PANEL := Color("#18161b")
const PANEL_BORDER := Color("#352d3b")
const NODE_BG := Color("#19151a")
const TAN := Color("#a98d70")
const GREEN := Color("#4f8a55")
const LOCKED := Color("#3b3440")
const RED := Color("#8c3c3f")
const RED_HOVER := Color("#a1474a")
const RED_BORDER := Color("#5a3b36")
const RED_SHADE := Color("#6e2c33")
const CREAM := Color("#efe7da")
const DIM := Color("#8d8590")
const GOLD := Color("#d9b56c")

const SERIF: FontFile = preload("res://assets/fonts/merriweather/merriweather.ttf")
const SANS: FontFile = preload("res://assets/fonts/cabin/cabin.ttf")


static func heading_font() -> FontVariation:
	return _weighted(SERIF, 700)


static func body_font() -> FontVariation:
	return _weighted(SANS, 500)


static func _weighted(base: FontFile, weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = base
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return font


static func box(bg: Color, border: Color, border_width: int = 2, radius: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = false
	return style


static func panel(rect: Rect2) -> Panel:
	var node := Panel.new()
	node.position = rect.position
	node.size = rect.size
	node.add_theme_stylebox_override(&"panel", box(PANEL, PANEL_BORDER))
	return node


static func label(content: String, font_size: int, color: Color = CREAM, heading: bool = false) -> Label:
	var node := Label.new()
	node.text = content
	node.add_theme_font_override(&"font", heading_font() if heading else body_font())
	node.add_theme_font_size_override(&"font_size", font_size)
	node.add_theme_color_override(&"font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## A label centred across `rect`.
static func centered(content: String, rect: Rect2, font_size: int, color: Color = CREAM, heading: bool = false) -> Label:
	var node: Label = label(content, font_size, color, heading)
	node.position = rect.position
	node.size = rect.size
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return node


## The chunky red button with a darker lower lip.
static func red_button(content: String, rect: Rect2, font_size: int) -> Button:
	var node := Button.new()
	node.text = content
	node.position = rect.position
	node.size = rect.size
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_override(&"font", heading_font())
	node.add_theme_font_size_override(&"font_size", font_size)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		node.add_theme_color_override(color_name, CREAM)
	node.add_theme_color_override(&"font_disabled_color", DIM)
	node.add_theme_stylebox_override(&"normal", _lipped(RED, RED_SHADE, RED_BORDER))
	node.add_theme_stylebox_override(&"hover", _lipped(RED_HOVER, RED_SHADE, TAN))
	node.add_theme_stylebox_override(&"pressed", _lipped(RED_SHADE, RED_SHADE, RED_BORDER))
	node.add_theme_stylebox_override(&"disabled", _lipped(LOCKED, PANEL, PANEL_BORDER))
	return node


static func _lipped(fill: Color, lip: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = box(fill, border, 2, 4)
	style.shadow_color = lip
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 2)
	return style
