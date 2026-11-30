class_name Hud
extends CanvasLayer
## Dynamic crosshair, hitmarker, ammo, round, damage vignette and overlays.

const FONT_COLOR := Color(0.92, 0.9, 0.84)
const SODIUM := Color(1.0, 0.68, 0.35)

var player: Player
var round_label := Label.new()
var ammo_label := Label.new()
var weapon_label := Label.new()
var kills_label := Label.new()
var banner := Label.new()
var overlay := PanelContainer.new()
var overlay_title := Label.new()
var overlay_text := Label.new()
var crosshair := Crosshair.new()
var vignette := ColorRect.new()
var fps_label := Label.new()

var _hurt := 0.0


func _ready() -> void:
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float strength = 0.0;
uniform float low_health = 0.0;
void fragment() {
	float d = distance(UV, vec2(0.5));
	float edge = smoothstep(0.35, 0.75, d);
	COLOR = vec4(0.45, 0.02, 0.02, edge * clamp(strength + low_health * 0.6, 0.0, 0.9));
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	vignette.material = mat
	add_child(vignette)
	crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)
	var caption := Label.new()
	_style(caption, 14, Color(SODIUM, 0.8))
	caption.text = "MANCHE"
	caption.position = Vector2(40, 22)
	add_child(caption)
	_style(round_label, 46, SODIUM)
	round_label.position = Vector2(36, 36)
	add_child(round_label)
	_style(kills_label, 18, Color(FONT_COLOR, 0.7))
	kills_label.position = Vector2(40, 100)
	add_child(kills_label)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_right = -40
	bottom.offset_bottom = -30
	bottom.alignment = BoxContainer.ALIGNMENT_END
	add_child(bottom)
	_style(weapon_label, 18, Color(FONT_COLOR, 0.75))
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bottom.add_child(weapon_label)
	_style(ammo_label, 40, FONT_COLOR)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bottom.add_child(ammo_label)
	_style(banner, 64, SODIUM)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_top = 140
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.modulate.a = 0.0
	add_child(banner)
	_build_overlay()
	_style(fps_label, 16, Color(0.6, 1.0, 0.7))
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -220
	fps_label.offset_top = 16
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.visible = false
	add_child(fps_label)


func bind(p: Player) -> void:
	player = p
	crosshair.player = p
	p.shot_hit.connect(func(headshot: bool, killed: bool) -> void: crosshair.hitmarker(headshot, killed))
	p.hurt.connect(func(amount: float, _from: Vector3) -> void: _hurt = minf(_hurt + amount / 60.0, 0.9))


func show_banner(text: String) -> void:
	banner.text = text
	var tween := create_tween()
	banner.modulate.a = 0.0
	tween.tween_property(banner, "modulate:a", 1.0, 0.6)
	tween.tween_interval(1.8)
	tween.tween_property(banner, "modulate:a", 0.0, 1.0)


func show_overlay(title: String, text: String) -> void:
	overlay_title.text = title
	overlay_text.text = text
	overlay.visible = true


func hide_overlay() -> void:
	overlay.visible = false


func _process(delta: float) -> void:
	if player == null:
		return
	var weapon := player.weapons[player.current]
	ammo_label.text = "RECHARGE" if weapon.reloading else "%d  /  %d" % [weapon.ammo, weapon.reserve]
	ammo_label.add_theme_color_override("font_color", Color(1, 0.4, 0.3) if weapon.ammo <= weapon.data.mag / 4 and not weapon.reloading else FONT_COLOR)
	weapon_label.text = weapon.data.display_name.to_upper()
	kills_label.text = "%d Noyés · %d à la tête" % [player.kills, player.headshots]
	if fps_label.visible:
		fps_label.text = "%d i/s · %.1f ms" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0)]
	_hurt = move_toward(_hurt, 0.0, delta * 0.8)
	var mat := vignette.material as ShaderMaterial
	mat.set_shader_parameter("strength", _hurt)
	mat.set_shader_parameter("low_health", clampf(1.0 - player.health / 60.0, 0.0, 1.0))


func _build_overlay() -> void:
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.03, 0.04, 0.78)
	overlay.add_theme_stylebox_override("panel", bg)
	# The overlay must never swallow the click that starts or resumes the game.
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Hidden by default: menus live in GameMenu; a forgotten visible overlay
	# would darken the whole game.
	overlay.visible = false
	add_child(overlay)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	_style(overlay_title, 72, SODIUM)
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(overlay_title)
	_style(overlay_text, 22, FONT_COLOR)
	overlay_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(overlay_text)


func _style(label: Label, font_size: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Crosshair whose gap follows the real spread; hitmarker on hits.
class Crosshair extends Control:
	var player: Player
	var _marker := 0.0
	var _marker_color := Color.WHITE

	func hitmarker(headshot: bool, killed: bool) -> void:
		_marker = 0.22 if killed else 0.14
		_marker_color = Color(1.0, 0.35, 0.25) if killed else (Color(1.0, 0.8, 0.3) if headshot else Color.WHITE)

	func _process(delta: float) -> void:
		_marker = maxf(_marker - delta, 0.0)
		queue_redraw()

	func _draw() -> void:
		if player == null or not player.alive:
			return
		var c := size / 2.0
		var weapon := player.weapons[player.current]
		var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.5
		var spread := weapon.spread(player.aim_blend > 0.5, moving)
		var fov := deg_to_rad(player.camera.fov)
		var gap := tan(deg_to_rad(spread)) / tan(fov / 2.0) * size.y / 2.0 + 4.0
		var alpha := 1.0 - player.aim_blend
		if alpha > 0.05:
			var col := Color(1, 1, 1, 0.85 * alpha)
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + d * gap, c + d * (gap + 10.0), Color(0, 0, 0, 0.5 * alpha), 4.0)
				draw_line(c + d * gap, c + d * (gap + 10.0), col, 2.0)
		draw_circle(c, 1.5, Color(1, 1, 1, 0.8))
		if _marker > 0.0:
			var a := minf(_marker * 8.0, 1.0)
			var col := Color(_marker_color, a)
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(c + d.normalized() * 8.0, c + d.normalized() * 17.0, col, 2.5)
