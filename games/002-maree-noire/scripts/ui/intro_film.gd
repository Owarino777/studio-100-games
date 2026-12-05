class_name IntroFilm
extends CanvasLayer
## The opening film of a new night (playtest 15: "il manque de la
## cinématique"). Four camera moves through the real level, letterboxed,
## with typewritten captions over the title music: the point and its
## lighthouse from the sea, the evacuated street, the calvary's lanterns,
## then down over the fort's wall into the player's own eyes. About 27 s;
## any key, click or button skips it. The world keeps running (fires,
## sea, lighthouse) but the night does not start until it ends.

signal finished

## [from, look at, to, look at, seconds, caption]
const SHOTS := [
	[Vector3(62, 24, -98), Vector3(34, 14, -48), Vector3(44, 17, -74), Vector3(8, 4, 0), 7.0,
		"Pointe de Kerlann, Finistère.\n14 novembre 1974, 23 h 10."],
	[Vector3(3, 8.5, 25), Vector3(3, 2.5, 60), Vector3(3, 4.2, 52), Vector3(1, 3, 79), 7.0,
		"Hier soir, le car de la préfecture a évacué le bourg.\nUn seul homme a refusé de partir."],
	[Vector3(-13, 1.3, 89), Vector3(1, 1.4, 79), Vector3(-5.5, 1.5, 84.5), Vector3(1, 1.8, 79), 6.0,
		"Depuis, la mer remonte les rues.\nEt elle ne remonte pas seule."],
	[Vector3(3, 15, 34), Vector3(0, 1, 2), Vector3(0, 6, 16), Vector3(0, 1.5, 0), 7.0,
		"Gendarmerie maritime, indicatif « Kerlann Un ».\nLa station ne répond plus."],
]
const BAR := 0.12

var camera := Camera3D.new()
var _caption := Label.new()
var _skip := Label.new()
var _fade := ColorRect.new()
var _shot := -1
var _time := 0.0
var _done := false
var _end_pose: Transform3D


## `world` holds the camera; `end_pose` is where the player's eyes are.
func start(world: Node3D, end_pose: Transform3D) -> void:
	_end_pose = end_pose
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	camera.fov = 62.0
	camera.far = 900.0
	world.add_child(camera)
	camera.make_current()
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - BAR
		bar.anchor_bottom = BAR if top else 1.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
	_caption.add_theme_font_override("font", UiTheme.TYPE)
	_caption.add_theme_font_size_override("font_size", 26)
	_caption.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78))
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.anchor_left = 0.1
	_caption.anchor_right = 0.9
	_caption.anchor_top = 1.0 - BAR
	_caption.anchor_bottom = 1.0
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_caption)
	_skip.text = Lang.t("Une touche pour passer")
	_skip.add_theme_font_override("font", UiTheme.TYPE)
	_skip.add_theme_font_size_override("font_size", 16)
	_skip.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
	_skip.anchor_left = 0.75
	_skip.anchor_right = 0.98
	_skip.anchor_top = 0.02
	_skip.anchor_bottom = BAR - 0.02
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_skip)
	_fade.color = Color.BLACK
	_fade.anchor_right = 1.0
	_fade.anchor_bottom = 1.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 1.6)
	_next()


func _process(delta: float) -> void:
	if _done or _shot < 0:
		return
	_time += delta
	var spec: Array = SHOTS[_shot]
	var t := clampf(_time / float(spec[4]), 0.0, 1.0)
	var s := t * t * (3.0 - 2.0 * t)
	var from: Vector3 = spec[0]
	var to: Vector3 = spec[2]
	if _shot == SHOTS.size() - 1:
		to = _end_pose.origin
	var at := from.lerp(to, s)
	var look_from: Vector3 = spec[1]
	var look_to: Vector3 = spec[3]
	if _shot == SHOTS.size() - 1:
		look_to = _end_pose.origin - _end_pose.basis.z * 10.0
	camera.global_position = at
	camera.look_at(look_from.lerp(look_to, s), Vector3.UP)
	if t >= 1.0:
		_next()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		get_viewport().set_input_as_handled()
		skip()


func skip() -> void:
	if _done:
		return
	print("MAREE_FILM skipped at shot %d" % _shot)
	_end()


func _next() -> void:
	_shot += 1
	_time = 0.0
	if _shot >= SHOTS.size():
		_end()
		return
	var spec: Array = SHOTS[_shot]
	_caption.text = Lang.t(spec[5])
	_caption.visible_ratio = 0.0
	_caption.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(0.6)
	tween.tween_property(_caption, "visible_ratio", 1.0, _caption.text.length() * 0.035)
	tween.tween_interval(maxf(float(spec[4]) - 1.4 - _caption.text.length() * 0.035, 0.3))
	tween.tween_property(_caption, "modulate:a", 0.0, 0.6)


func _end() -> void:
	_done = true
	_caption.text = ""
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.35)
	tween.tween_callback(func() -> void:
		finished.emit()
		camera.queue_free())
	tween.tween_property(_fade, "color:a", 0.0, 0.6)
	tween.tween_callback(queue_free)
	print("MAREE_FILM done")
