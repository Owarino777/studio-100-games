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
	halo(label)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Legibility without boxes (playtest 7: the dark corner rectangles "broke"
## the picture). Each glyph gets a thin dark outline plus a wide, faint
## shadow outline: a soft halo that hugs the letters, like film subtitles.
static func halo(label: Label, strength: float = 1.0) -> void:
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5 * strength))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.28 * strength))
	label.add_theme_constant_override("shadow_outline_size", 14)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)


## Paper or ink on paper: no halo at all.
static func no_halo(label: Label) -> void:
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	label.add_theme_constant_override("shadow_outline_size", 0)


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
	no_halo(label)

