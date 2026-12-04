class_name ControlsCard
extends PanelContainer
## Key reference card in the game's style: keycaps on the left, actions on
## the right. Shown beside the pause menu and while Tab is held in game.

const SODIUM := Color(1.0, 0.68, 0.35)
const PAPER := Color(0.92, 0.9, 0.84)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.04, 0.05, 0.86)
	bg.border_color = Color(SODIUM, 0.35)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(4)
	bg.set_content_margin_all(18)
	add_theme_stylebox_override("panel", bg)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var heading := Label.new()
	heading.text = "COMMANDES"
	heading.add_theme_font_override("font", UiTheme.STENCIL)
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", SODIUM)
	column.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 7)
	column.add_child(grid)
	for row: Array in GameSettings.controls():
		grid.add_child(_keycap(row[0]))
		grid.add_child(_keycap(row[2]))
		var action := Label.new()
		action.text = row[1]
		action.add_theme_font_override("font", UiTheme.TYPE)
		action.add_theme_font_size_override("font_size", 17)
		action.add_theme_color_override("font_color", PAPER)
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(action)


func _keycap(text: String) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size_flags_horizontal = Control.SIZE_SHRINK_END
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.13, 0.12, 0.11, 0.95)
	box.border_color = Color(PAPER, 0.45)
	box.set_border_width_all(1)
	box.border_width_bottom = 3
	box.set_corner_radius_all(3)
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	cap.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", UiTheme.TYPE)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", PAPER)
	cap.add_child(label)
	return cap
