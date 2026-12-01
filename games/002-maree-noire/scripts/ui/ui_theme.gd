class_name UiTheme
extends RefCounted
## Visual language of the HUD and menus: a 1974 research station's paper
## and paint. Typewriter text (Special Elite, Apache 2.0) for words, military
## stencil (Stardos Stencil, OFL) for the big numbers, sodium orange for what
## matters, paper and ink for the points ticket. See docs/ART_BIBLE.md.

const TYPE := preload("res://assets/fonts/SpecialElite-Regular.ttf")
const STENCIL := preload("res://assets/fonts/StardosStencil-Bold.ttf")
const PAPER := Color(0.92, 0.89, 0.8)
const INK := Color(0.12, 0.1, 0.09)
const RED_INK := Color(0.55, 0.1, 0.07)
const SODIUM := Color(1.0, 0.68, 0.35)


static func style(label: Label, font_size: int, color: Color, stencil: bool = false) -> void:
	label.add_theme_font_override("font", STENCIL if stencil else TYPE)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Dark translucent plate behind a prompt, so it reads on any background.
static func plate(label: Label) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.025, 0.03, 0.62)
	box.set_corner_radius_all(3)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	label.add_theme_stylebox_override("normal", box)


## The points "bon de prime": an off-white paper slip, ink stencil digits.
static func ticket(label: Label) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = Color(0.55, 0.5, 0.42)
	box.set_border_width_all(1)
	box.border_width_bottom = 3
	box.content_margin_left = 12
	box.content_margin_right = 14
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 4
	box.shadow_offset = Vector2(2, 3)
	label.add_theme_stylebox_override("normal", box)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))


## Soft dark gradient in a screen corner: keeps the HUD readable on bright
## scenes without boxes around everything.
static func corner_shade(corner: Control.LayoutPreset, size: Vector2) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0.55))
	gradient.set_color(1, Color(0, 0, 0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.width = 256
	texture.height = 128
	var from := Vector2(0.0, 1.0)
	match corner:
		Control.PRESET_BOTTOM_RIGHT:
			from = Vector2(1.0, 1.0)
		Control.PRESET_TOP_LEFT:
			from = Vector2(0.0, 0.0)
	texture.fill_from = from
	texture.fill_to = from + (Vector2(0.5, 0.5) - from) * 2.0
	var rect := TextureRect.new()
	rect.texture = texture
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(corner)
	match corner:
		Control.PRESET_BOTTOM_LEFT:
			rect.offset_top = -size.y
			rect.offset_right = size.x
		Control.PRESET_BOTTOM_RIGHT:
			rect.offset_top = -size.y
			rect.offset_left = -size.x
		Control.PRESET_TOP_LEFT:
			rect.offset_bottom = size.y
			rect.offset_right = size.x
	return rect
