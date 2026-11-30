class_name RushPalette
extends RefCounted
## Art direction "Archipel en effervescence": warm sunlit islands on a deep
## lagoon, saturated mail colours, each doubled by a shape for colour-blind play.

const FONT: FontFile = preload("res://assets/fonts/NunitoSans-Variable.ttf")

const SEA_DEEP := Color("0f4c68")
const SEA_LIGHT := Color("1f7f98")
const SEA_WAVE := Color(1, 1, 1, 0.10)
const SHALLOW := Color("5cc7c0")
const SAND := Color("f4dfb0")
const SAND_DARK := Color("d9b97f")
const GRASS := Color("7cc276")
const GRASS_DARK := Color("4f9a5b")
const DECK := Color("c08a58")
const DECK_DARK := Color("8b5a35")
const RAIL := Color("4a4f5c")
const RAIL_SHINE := Color("c9ced8")
const SHADOW := Color(0.02, 0.12, 0.18, 0.28)
const INK := Color("1f2b44")
const CREAM := Color("fff4df")
const PAPER := Color("fffaf0")
const KRAFT := Color("d8a16a")
const KRAFT_DARK := Color("a8723f")
const GOOD := Color("2fbf71")
const BAD := Color("ff4d4d")
const GOLD := Color("ffc93c")
# Chapter 2 "Le Port": stone quays, harbour water, steel bridges.
const PORT_SEA_DEEP := Color("123f55")
const PORT_SEA_LIGHT := Color("24697d")
const QUAY := Color("d6ccb8")
const QUAY_DARK := Color("9d927d")
const QUAY_SEAM := Color(0.25, 0.2, 0.12, 0.12)
const BOLLARD := Color("3a3f4b")
const STEEL := Color("5b6b7a")
const STEEL_LIGHT := Color("8fa2b3")
const SIGNAL_RED := Color("ff4d4d")
const SIGNAL_GREEN := Color("37d67a")

const MAIL := {
	"coral": Color("ff6b57"),
	"teal": Color("14b8a6"),
	"sun": Color("ffb020"),
	"plum": Color("9b6bf2"),
	"sky": Color("3b9cff"),
}
const MAIL_NAMES := {
	"coral": "corail",
	"teal": "lagon",
	"sun": "soleil",
	"plum": "prune",
	"sky": "azur",
}
## Shape doubling each colour: circle, triangle, square, diamond, star.
const SHAPES := {"coral": 0, "teal": 1, "sun": 2, "plum": 3, "sky": 4}

static var _fonts: Dictionary = {}


static func mail(color: String) -> Color:
	return MAIL.get(color, Color.WHITE)


static func font(weight: int = 800) -> FontVariation:
	if _fonts.has(weight):
		return _fonts[weight]
	var result := FontVariation.new()
	result.base_font = FONT
	result.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	_fonts[weight] = result
	return result


static func shape_points(shape: int, center: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		0:
			for i in 20:
				pts.append(center + Vector2.from_angle(TAU * i / 20.0) * radius)
		1:
			for i in 3:
				pts.append(center + Vector2.from_angle(-PI / 2 + TAU * i / 3.0) * radius * 1.15 + Vector2(0, radius * 0.15))
		2:
			var r := radius * 0.82
			pts = PackedVector2Array([center + Vector2(-r, -r), center + Vector2(r, -r), center + Vector2(r, r), center + Vector2(-r, r)])
		3:
			for i in 4:
				pts.append(center + Vector2.from_angle(-PI / 2 + TAU * i / 4.0) * radius * 1.1)
		_:
			for i in 10:
				var rr := radius * (1.15 if i % 2 == 0 else 0.5)
				pts.append(center + Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * rr)
	return pts


## Lightning bolt marking express trains.
static func bolt_points(center: Vector2, size: float) -> PackedVector2Array:
	var pts: Array[Vector2] = [Vector2(0.15, -1.0), Vector2(-0.55, 0.12), Vector2(-0.05, 0.12),
		Vector2(-0.2, 1.0), Vector2(0.55, -0.18), Vector2(0.05, -0.18)]
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(center + p * size)
	return out


static func rounded_rect(center: Vector2, size: Vector2, radius: float, rotation: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var half := size / 2.0
	radius = minf(radius, minf(half.x, half.y))
	var corners := [Vector2(half.x - radius, half.y - radius), Vector2(-half.x + radius, half.y - radius),
		Vector2(-half.x + radius, -half.y + radius), Vector2(half.x - radius, -half.y + radius)]
	for c in 4:
		for i in 5:
			var angle := PI / 2.0 * c + PI / 2.0 * i / 4.0
			pts.append(center + (corners[c] + Vector2.from_angle(angle) * radius).rotated(rotation))
	return pts


static func panel(color: Color = CREAM, radius: int = 22, shadow: int = 8) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0.0, 0.08, 0.15, 0.30)
	box.shadow_size = shadow
	box.shadow_offset = Vector2(0, 4)
	box.set_content_margin_all(14)
	box.anti_aliasing = true
	return box


static func button_box(color: Color, radius: int = 18, depth: int = 5) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.border_color = color.darkened(0.28)
	box.border_width_bottom = depth
	box.set_content_margin_all(10)
	box.content_margin_bottom = 10 + depth
	box.anti_aliasing = true
	return box


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = font(800)
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", INK)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", INK)
	theme.set_color("font_disabled_color", "Button", Color(INK, 0.4))
	theme.set_stylebox("normal", "Button", button_box(PAPER))
	var hover := button_box(Color("fff1cf"))
	hover.border_color = GOLD.darkened(0.2)
	theme.set_stylebox("hover", "Button", hover)
	var pressed := button_box(Color("f1e6cf"), 18, 2)
	pressed.content_margin_top = 13
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", button_box(Color("d9d4c7")))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = GOLD
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(20)
	focus.set_expand_margin_all(3)
	theme.set_stylebox("focus", "Button", focus)
	theme.set_font_size("font_size", "Button", 20)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(INK, 0.06) if state.begins_with("hover") else Color.TRANSPARENT
		flat.set_corner_radius_all(14)
		flat.set_content_margin_all(8)
		theme.set_stylebox(state, "CheckButton", flat)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, "CheckButton", INK)
	theme.set_icon("checked", "CheckButton", toggle_icon(true))
	theme.set_icon("unchecked", "CheckButton", toggle_icon(false))
	theme.set_icon("checked_mirrored", "CheckButton", toggle_icon(true))
	theme.set_icon("unchecked_mirrored", "CheckButton", toggle_icon(false))
	theme.set_font_size("font_size", "CheckButton", 18)
	return theme


## Pill switch rendered from SVG at 2x for crisp edges on high-density screens.
static func toggle_icon(on: bool) -> Texture2D:
	var track := GOOD.to_html(false) if on else "c9c0ae"
	var knob_x := 31 if on else 13
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="44" height="26">
<rect x="1" y="2" width="42" height="22" rx="11" fill="#%s"/>
<circle cx="%d" cy="14" r="9" fill="#000" fill-opacity="0.15"/>
<circle cx="%d" cy="13" r="9" fill="#fffaf0"/>
</svg>""" % [track, knob_x, knob_x]
	var image := Image.new()
	image.load_svg_from_string(svg, 2.0)
	var texture := ImageTexture.create_from_image(image)
	texture.set_size_override(Vector2i(44, 26))
	return texture
