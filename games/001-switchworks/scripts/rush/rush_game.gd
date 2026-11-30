class_name RushGame
extends Control
## SWITCHWORKS Rush: menu with live demo, level flow, HUD, pause and results.

const P := preload("res://scripts/rush/rush_palette.gd")
const LEVELS_PATH := "res://data/rush_levels.json"
const DEMO_LEVEL := 2
const MAX_STEP := 0.05

var levels: Array[RushLevel] = []
var save := RushSave.new()
var mode := "menu"
var current := 0
var sim: RushSim
var paused := false

var board := RushBoard.new()
var audio := RushAudio.new()
var _hud: Control
var _hearts: HeartRow
var _progress: ProgressBar
var _progress_label: Label
var _score_label: Label
var _level_label: Label
var _menu: Control
var _level_list: GridContainer
var _endless_button: Button
var _daily_button: Button
var _level_info: Label
## Menu tab currently shown ("archipel" or "port").
var _chapter := "archipel"
var _chapter_tabs: Dictionary = {}
var _toggles: Dictionary = {"sound": [], "music": [], "motion": []}
var _pause_layer: Control
var _results_layer: Control
var _results_title: Label
var _results_stars: StarRow
var _results_detail: Label
var _next_button: Button
var _banner: Label
var _end_timer := -1.0
var _banner_tween: Tween
var _safe_top := 0.0


func _ready() -> void:
	theme = P.make_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	levels = RushLevel.load_all(LEVELS_PATH)
	var daily := RushLevel.daily(LEVELS_PATH, Time.get_date_string_from_system())
	if daily.is_valid() and not levels.is_empty():
		levels.insert(levels.size() - 1, daily)
	save.load_file()
	add_child(audio)
	audio.enabled = save.sound
	audio.music_enabled = save.music
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.reduced_motion = save.reduced_motion
	board.switch_tapped.connect(_on_switch_tapped)
	add_child(board)
	_safe_top = _compute_safe_top()
	_build_hud()
	_build_menu()
	_build_pause()
	_build_results()
	_banner = _label("", 30, P.PAPER)
	_banner.add_theme_color_override("font_outline_color", P.INK)
	_banner.add_theme_constant_override("outline_size", 10)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	add_child(_banner)
	show_menu()
	print("RUSH_READY levels=%d" % levels.size())


func _process(delta: float) -> void:
	delta = minf(delta, MAX_STEP)
	if sim == null:
		return
	if mode == "menu":
		sim.autopilot()
		sim.step(delta)
		if sim.state != "playing":
			_start_demo()
		return
	if mode != "play" or paused:
		return
	var events := sim.step(delta)
	board.handle_events(events)
	for event: Dictionary in events:
		match event["type"]:
			"spawn":
				audio.play("spawn")
			"delivered":
				if event["ok"]:
					audio.play_good(event["combo"])
					if event["combo"] >= 5 and event["combo"] % 5 == 0:
						audio.play("combo")
						_show_banner(("Parfait ! x%d" if event["combo"] % 10 == 0 else "Série x%d !") % event["combo"], 0.6)
				else:
					audio.play("bad")
					_vibrate(60)
			"won", "lost":
				_end_timer = 1.0
	_update_hud()
	audio.set_music_intensity(sim.speed_factor())
	if _end_timer > 0.0:
		_end_timer -= delta
		if _end_timer <= 0.0:
			_show_results()


func _unhandled_input(event: InputEvent) -> void:
	if mode != "play":
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_P):
		_set_paused(not paused)
		accept_event()
		return
	if event is InputEventKey and event.pressed and not event.echo and not paused:
		var index: int = event.keycode - KEY_1
		var ids := levels[current].switch_ids()
		if index >= 0 and index < ids.size():
			_on_switch_tapped(ids[index])
			accept_event()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if mode == "play" and not paused and sim != null and sim.state == "playing":
			_set_paused(true)


# ---------------------------------------------------------------- flow

func show_menu() -> void:
	mode = "menu"
	paused = false
	_hud.visible = false
	_pause_layer.visible = false
	_results_layer.visible = false
	_menu.visible = true
	# Reopen on the chapter of the last level played.
	if not levels.is_empty() and not levels[current].endless:
		_chapter = levels[current].chapter
	_refresh_level_list()
	_start_demo()


func start_level(index: int) -> void:
	current = index
	mode = "play"
	paused = false
	_end_timer = -1.0
	sim = RushSim.new(levels[index])
	board.interactive = true
	board.inset_top = _safe_top + 92.0
	board.inset_bottom = 12.0
	board.setup(levels[index], sim)
	_menu.visible = false
	_pause_layer.visible = false
	_results_layer.visible = false
	_hud.visible = true
	_level_label.text = _level_name(index)
	_update_hud()
	_show_banner(levels[index].title)
	print("RUSH_START level=%s" % levels[index].id)


func _start_demo() -> void:
	var level := levels[mini(DEMO_LEVEL, levels.size() - 1)]
	sim = RushSim.new(level)
	board.interactive = false
	board.inset_top = _safe_top + 150.0
	board.inset_bottom = 20.0
	board.setup(level, sim)


func _show_results() -> void:
	mode = "results"
	var won := sim.state == "won"
	var level := levels[current]
	var earned := sim.stars()
	var previous_best := int(save.best.get(level.id, 0))
	if won or level.endless:
		save.record(level.id, earned, sim.score)
		save.save_file()
	audio.play("won" if won or (level.endless and sim.score > previous_best) else "lost")
	if level.endless:
		_results_title.text = "Nouveau record !" if sim.score > previous_best else "Fin du service"
		_results_detail.text = "Score  %d\nRecord  %d\nMeilleure série  x%d\nColis livrés  %d" % [
			sim.score, maxi(previous_best, sim.score), sim.best_combo, sim.delivered_ok]
	else:
		_results_title.text = "Tournée bouclée !" if won else "Tournée interrompue"
		_results_detail.text = "Score  %d\nMeilleure série  x%d\nColis livrés  %d / %d" % [
			sim.score, sim.best_combo, sim.delivered_ok, level.trains_total]
	if not won and not sim.last_mistake.is_empty():
		_results_detail.text += "\n\n" + mistake_text(sim.last_mistake)
	_results_stars.visible = not level.endless
	_next_button.visible = won and current + 1 < levels.size() and not levels[current + 1].endless \
		and save.is_unlocked(levels, current + 1)
	_results_layer.visible = true
	_results_stars.animate_to(earned, save.reduced_motion)
	var panel := _results_layer.get_child(1) as Control
	_pop_in(panel)
	(_next_button if _next_button.visible else _results_layer.find_child("Replay", true, false) as Button).grab_focus()
	print("RUSH_END level=%s state=%s score=%d stars=%d" % [level.id, sim.state, sim.score, earned])


## Explains the decisive error in plain words.
static func mistake_text(mistake: Dictionary) -> String:
	return "Dernière erreur : le colis %s est parti vers l'île %s." % [
		P.MAIL_NAMES.get(mistake["color"], mistake["color"]), P.MAIL_NAMES.get(mistake["station_color"], mistake["station_color"])]


func _set_paused(value: bool) -> void:
	paused = value
	_pause_layer.visible = value
	if value:
		_pop_in(_pause_layer.get_child(1) as Control)
		(_pause_layer.find_child("Resume", true, false) as Button).grab_focus()


func _on_switch_tapped(switch_id: String) -> void:
	if mode != "play" or paused or sim == null:
		return
	if sim.toggle_switch(switch_id):
		board.bump_switch(switch_id)
		audio.play("click", randf_range(0.95, 1.08))
		_vibrate(12)


# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	_hud = MarginContainer.new()
	_hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		_hud.add_theme_constant_override("margin_" + side, 10)
	_hud.add_theme_constant_override("margin_top", int(_safe_top) + 10)
	add_child(_hud)
	var panel := PanelContainer.new()
	var style := P.panel(Color(P.PAPER, 0.96), 22, 10)
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	_hud.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	_hearts = HeartRow.new()
	_hearts.custom_minimum_size = Vector2(70, 40)
	row.add_child(_hearts)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 3)
	row.add_child(middle)
	_level_label = _label("", 13, Color(P.INK, 0.7))
	_level_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	middle.add_child(_level_label)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0, 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("eadfca")
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = P.GOOD
	fill.set_corner_radius_all(6)
	_progress.add_theme_stylebox_override("background", bg)
	_progress.add_theme_stylebox_override("fill", fill)
	middle.add_child(_progress)
	_progress_label = _label("", 12, Color(P.INK, 0.7))
	middle.add_child(_progress_label)
	_score_label = _label("0", 26, P.INK)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_score_label.custom_minimum_size = Vector2(64, 0)
	row.add_child(_score_label)
	var pause := Button.new()
	pause.text = "II"
	pause.custom_minimum_size = Vector2(48, 48)
	pause.focus_mode = Control.FOCUS_NONE
	pause.pressed.connect(func() -> void: _set_paused(true))
	row.add_child(pause)


func _update_hud() -> void:
	_hearts.hearts = sim.hearts
	_hearts.queue_redraw()
	var handled := sim.delivered_ok + sim.delivered_bad
	if sim.level.endless:
		_progress.max_value = 1.9
		_progress.value = sim.speed_factor()
		_progress_label.text = "%d colis · vitesse x%.1f" % [handled, sim.speed_factor()]
	else:
		_progress.max_value = sim.level.trains_total
		_progress.value = handled
		_progress_label.text = "%d / %d colis" % [handled, sim.level.trains_total]
	_score_label.text = str(sim.score)


func _show_banner(text: String, hold: float = 0.9) -> void:
	_banner.text = text
	_banner.reset_size()
	_banner.position = (size - _banner.size) / 2.0
	_banner.pivot_offset = _banner.size / 2.0
	if _banner_tween:
		_banner_tween.kill()
	var tween := create_tween()
	_banner_tween = tween
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(0.7, 0.7)
	tween.tween_property(_banner, "modulate:a", 1.0, 0.2)
	tween.parallel().tween_property(_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(hold)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.3)


# ---------------------------------------------------------------- menu

func _build_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)
	var logo := VBoxContainer.new()
	logo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	logo.offset_top = _safe_top + 26
	logo.add_theme_constant_override("separation", -4)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(logo)
	var title := _label("SWITCHWORKS", 40, P.PAPER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", P.font(950))
	title.add_theme_color_override("font_outline_color", P.INK)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	title.add_theme_constant_override("shadow_offset_y", 5)
	logo.add_child(title)
	var ribbon_row := CenterContainer.new()
	ribbon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.add_child(ribbon_row)
	var ribbon := PanelContainer.new()
	var ribbon_style := P.panel(P.mail("coral"), 10, 4)
	ribbon_style.content_margin_top = 2
	ribbon_style.content_margin_bottom = 2
	ribbon_style.content_margin_left = 16
	ribbon_style.content_margin_right = 16
	ribbon.add_theme_stylebox_override("panel", ribbon_style)
	ribbon.rotation_degrees = -3.0
	ribbon_row.add_child(ribbon)
	ribbon.add_child(_label("RUSH POSTAL", 18, P.PAPER))
	var sheet := PanelContainer.new()
	sheet.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sheet.offset_left = 10
	sheet.offset_right = -10
	sheet.offset_bottom = -10
	sheet.add_theme_stylebox_override("panel", P.panel(Color(P.PAPER, 0.97), 26, 14))
	_menu.add_child(sheet)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	sheet.add_child(column)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	column.add_child(tabs)
	for chapter: String in RushLevel.CHAPTERS:
		var tab := Button.new()
		tab.name = "Tab_" + chapter
		tab.custom_minimum_size = Vector2(0, 36)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 17)
		var key := chapter
		tab.pressed.connect(func() -> void:
			_chapter = key
			_refresh_level_list())
		_bind_info(tab, func() -> String: return _chapter_info(key))
		tabs.add_child(tab)
		_chapter_tabs[chapter] = tab
	# Replaces tooltips: readable on touch screens, follows hover and focus.
	_level_info = _label("", 16, P.INK)
	_level_info.name = "LevelInfo"
	_level_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_level_info)
	_level_list = GridContainer.new()
	_level_list.columns = 5
	_level_list.add_theme_constant_override("h_separation", 6)
	_level_list.add_theme_constant_override("v_separation", 6)
	column.add_child(_level_list)
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 6)
	column.add_child(modes)
	_daily_button = Button.new()
	_daily_button.custom_minimum_size = Vector2(0, 42)
	_daily_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_daily_button.name = "Daily"
	_daily_button.clip_text = true
	_daily_button.add_theme_font_size_override("font_size", 16)
	_bind_info(_daily_button, func() -> String:
		var index := _daily_index()
		if index < 0 or _daily_button.disabled:
			return "Défi du jour : gagnez la tournée 5 pour l'ouvrir."
		return "Défi du jour : un nouveau réseau chaque jour, trains éclair compris. Record du jour : %d." % int(save.best.get(levels[index].id, 0)))
	_daily_button.pressed.connect(func() -> void: start_level(_daily_index()))
	modes.add_child(_daily_button)
	_endless_button = Button.new()
	_endless_button.custom_minimum_size = Vector2(0, 42)
	_endless_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_endless_button.name = "Endless"
	_endless_button.clip_text = true
	_endless_button.add_theme_font_size_override("font_size", 16)
	_bind_info(_endless_button, func() -> String:
		return "Service continu : les colis ne s'arrêtent jamais et accélèrent. Battez votre record !" \
			if not _endless_button.disabled else "Service continu : gagnez la tournée 5 pour l'ouvrir.")
	_endless_button.pressed.connect(func() -> void: start_level(levels.size() - 1))
	modes.add_child(_endless_button)
	column.add_child(_settings_row(false))


func _refresh_level_list() -> void:
	for child in _level_list.get_children():
		_level_list.remove_child(child)
		child.queue_free()
	var first_focus: Button = null
	for i in levels.size():
		var level := levels[i]
		if level.endless or level.chapter != _chapter:
			continue
		var unlocked := save.is_unlocked(levels, i)
		var number := _chapter_number(i)
		var earned := int(save.stars.get(level.id, 0))
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(0, 48)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.disabled = not unlocked
		tile.name = "Level%d" % (i + 1)
		var info := "%d · %s : %s" % [number, level.title, level.subtitle]
		if not unlocked:
			info = "%d · Verrouillée : gagnez la tournée %d pour l'ouvrir." % [number, number - 1]
			if level.unlock_stars > 0:
				info = "%d · Verrouillée : %d étoiles nécessaires (%d/%d)." % [number, level.unlock_stars, save.total_stars(), level.unlock_stars]
		_bind_info(tile, func() -> String: return info)
		var idx := i
		tile.pressed.connect(func() -> void: start_level(idx))
		var accent := P.mail(level.colors[i % level.colors.size()])
		if unlocked and earned == 0:
			tile.add_theme_stylebox_override("normal", P.button_box(accent))
			tile.add_theme_stylebox_override("hover", P.button_box(accent.lightened(0.08)))
		var column := VBoxContainer.new()
		column.set_anchors_preset(Control.PRESET_FULL_RECT)
		column.offset_bottom = -5
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", 0)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(column)
		var number_label := _label(str(number) if unlocked else "", 22, P.PAPER if unlocked and earned == 0 else P.INK)
		number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(number_label)
		if not unlocked:
			var lock := LockIcon.new()
			lock.custom_minimum_size = Vector2(0, 24)
			lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_child(lock)
			number_label.visible = false
		var stars := StarRow.new()
		stars.custom_minimum_size = Vector2(0, 14)
		stars.shown = earned
		stars.visible = unlocked and earned > 0
		stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(stars)
		_level_list.add_child(tile)
		if unlocked and earned == 0 and first_focus == null:
			first_focus = tile
	for chapter: String in _chapter_tabs:
		var tab: Button = _chapter_tabs[chapter]
		var first := _first_of_chapter(chapter)
		var open := first >= 0 and save.is_unlocked(levels, first)
		tab.disabled = not open and chapter != _chapter
		tab.text = _chapter_title(chapter) if open else "%s · %d/%d" % [_chapter_title(chapter), save.total_stars(), levels[first].unlock_stars]
		var active := chapter == _chapter
		tab.add_theme_stylebox_override("normal", P.button_box(P.INK if active else P.PAPER, 16, 3))
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			tab.add_theme_color_override(state, P.PAPER if active else P.INK)
	var endless_index := levels.size() - 1
	var endless_open := levels[endless_index].endless and save.is_unlocked(levels, endless_index)
	_endless_button.disabled = not endless_open
	_endless_button.text = ("∞ Continu · %d" % int(save.best.get(levels[endless_index].id, 0))) if endless_open else "∞ Continu"
	var daily_index := _daily_index()
	_daily_button.disabled = daily_index < 0 or not save.is_unlocked(levels, daily_index)
	_daily_button.text = "Défi du jour" if daily_index < 0 or _daily_button.disabled \
		else "Défi du jour · %d" % int(save.best.get(levels[daily_index].id, 0))
	for pair: Array in [[_endless_button, P.INK], [_daily_button, P.mail("coral").darkened(0.1)]]:
		var button: Button = pair[0]
		if button.disabled:
			continue
		button.add_theme_stylebox_override("normal", P.button_box(pair[1]))
		button.add_theme_stylebox_override("hover", P.button_box((pair[1] as Color).lightened(0.1)))
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			button.add_theme_color_override(state, P.PAPER)
	if first_focus == null:
		first_focus = _endless_button if endless_open else _level_list.get_child(0) as Button
	first_focus.call_deferred("grab_focus")


func _chapter_title(chapter: String) -> String:
	return "Le Port" if chapter == "port" else "Archipel"


func _chapter_info(chapter: String) -> String:
	var first := _first_of_chapter(chapter)
	if first < 0 or save.is_unlocked(levels, first):
		return "%s : %s" % [_chapter_title(chapter), "ponts-levis et trains éclair." if chapter == "port" else "apprenez les aiguillages."]
	return "%s : gagnez %d étoiles pour l'ouvrir (%d/%d)." % [_chapter_title(chapter), levels[first].unlock_stars,
		save.total_stars(), levels[first].unlock_stars]


func _first_of_chapter(chapter: String) -> int:
	for i in levels.size():
		if levels[i].chapter == chapter and not levels[i].endless:
			return i
	return -1


## 1-based position of a level inside its chapter.
func _chapter_number(index: int) -> int:
	return index - _first_of_chapter(levels[index].chapter) + 1


func _daily_index() -> int:
	for i in levels.size():
		if levels[i].id.begins_with("daily-"):
			return i
	return -1


func _level_name(index: int) -> String:
	if levels[index].id.begins_with("daily-"):
		return "Défi du jour"
	if levels[index].endless:
		return "Service continu"
	return "%s %d" % ["Port" if levels[index].chapter == "port" else "Tournée", _chapter_number(index)]


## Shows a button's description in the menu info line on hover or focus.
func _bind_info(button: Button, text: Callable) -> void:
	var show := func() -> void:
		if _level_info != null:
			_level_info.text = text.call()
	button.mouse_entered.connect(show)
	button.focus_entered.connect(show)


const MOTION_HINT := "Animations réduites : sans tremblement, fumée ni vibration."


## In the menu the info line explains each setting (no room for a hint line);
## the pause overlay shows the hint permanently.
func _settings_row(with_hint: bool = true) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 4)
	var sound := _setting_toggle("sound", "Sons", save.sound)
	var music := _setting_toggle("music", "Musique", save.music)
	var motion := _setting_toggle("motion", "Animations réduites", save.reduced_motion)
	for toggle: CheckButton in [sound, music, motion]:
		row.add_child(toggle)
	if not with_hint:
		_bind_info(sound, func() -> String: return "Sons : bruitages des leviers et des livraisons.")
		_bind_info(music, func() -> String: return "Musique : boucle d'ambiance.")
		_bind_info(motion, func() -> String: return MOTION_HINT)
	box.add_child(row)
	if not with_hint:
		return box
	var hint := _label(MOTION_HINT, 12, Color(P.INK, 0.6))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	return box


func _setting_toggle(key: String, text: String, value: bool) -> CheckButton:
	var toggle := _toggle(text, value, func(on: bool) -> void: _apply_setting(key, on))
	(_toggles[key] as Array).append(toggle)
	return toggle


func _apply_setting(key: String, on: bool) -> void:
	match key:
		"sound":
			save.sound = on
			audio.enabled = on
		"music":
			save.music = on
			audio.music_enabled = on
		"motion":
			save.reduced_motion = on
			board.reduced_motion = on
	for toggle: CheckButton in _toggles[key]:
		toggle.set_pressed_no_signal(on)
	save.save_file()


# ---------------------------------------------------------------- overlays

func _build_pause() -> void:
	_pause_layer = _overlay()
	var column := _overlay_column(_pause_layer)
	column.add_child(_center_label("Pause", 30))
	column.add_child(_big_button("Reprendre", P.GOOD, func() -> void: _set_paused(false), "Resume"))
	column.add_child(_big_button("Recommencer", P.PAPER, func() -> void: start_level(current)))
	column.add_child(_big_button("Menu", P.PAPER, show_menu))
	column.add_child(_settings_row())


func _build_results() -> void:
	_results_layer = _overlay()
	var column := _overlay_column(_results_layer)
	_results_title = _center_label("", 26)
	column.add_child(_results_title)
	_results_stars = StarRow.new()
	_results_stars.custom_minimum_size = Vector2(0, 70)
	column.add_child(_results_stars)
	_results_detail = _center_label("", 17)
	_results_detail.add_theme_color_override("font_color", Color(P.INK, 0.8))
	# Wrap long lines (defeat explanation) inside the fixed-width panel.
	_results_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_results_detail.custom_minimum_size = Vector2(250, 0)
	column.add_child(_results_detail)
	_next_button = _big_button("Tournée suivante", P.GOOD, func() -> void: start_level(current + 1), "Next")
	column.add_child(_next_button)
	column.add_child(_big_button("Rejouer", P.PAPER, func() -> void: start_level(current), "Replay"))
	column.add_child(_big_button("Menu", P.PAPER, show_menu))


func _overlay() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.visible = false
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.08, 0.14, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	return layer


func _overlay_column(layer: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(290, 0)
	var style := P.panel(P.PAPER, 28, 18)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	(layer.get_child(1) as CenterContainer).add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	return column


func _pop_in(target: Control) -> void:
	if target == null or save.reduced_motion:
		return
	target.pivot_offset = target.size / 2.0
	target.scale = Vector2(0.85, 0.85)
	target.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(target, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "modulate:a", 1.0, 0.15)


# ---------------------------------------------------------------- widgets

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _center_label(text: String, font_size: int) -> Label:
	var label := _label(text, font_size, P.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _big_button(text: String, color: Color, action: Callable, node_name: String = "") -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 54)
	if not node_name.is_empty():
		button.name = node_name
	if color != P.PAPER:
		button.add_theme_stylebox_override("normal", P.button_box(color))
		button.add_theme_stylebox_override("hover", P.button_box(color.lightened(0.08)))
		var pressed := P.button_box(color.darkened(0.05), 18, 2)
		pressed.content_margin_top = 13
		button.add_theme_stylebox_override("pressed", pressed)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, P.PAPER)
	button.pressed.connect(action)
	return button


func _toggle(text: String, value: bool, action: Callable) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = text
	toggle.button_pressed = value
	toggle.toggled.connect(action)
	toggle.add_theme_font_size_override("font_size", 15)
	return toggle


func _vibrate(ms: int) -> void:
	if not save.reduced_motion and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _compute_safe_top() -> float:
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return 0.0
	var safe := DisplayServer.get_display_safe_area()
	var window := DisplayServer.window_get_size()
	if window.y <= 0:
		return 0.0
	return safe.position.y * get_viewport_rect().size.y / window.y


# ---------------------------------------------------------------- small drawn widgets

class HeartRow extends Control:
	var hearts := 3

	func _draw() -> void:
		for i in RushSim.MAX_HEARTS:
			var center := Vector2(12 + i * 23, size.y / 2.0)
			var full := i < hearts
			var pts := PackedVector2Array()
			for k in 32:
				var t := TAU * k / 32.0
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
				pts.append(center + Vector2(x, y) * 0.62)
			draw_colored_polygon(pts, RushPalette.BAD if full else Color("d9cfbd"))
			if full:
				draw_circle(center + Vector2(-4, -3), 2.6, Color(1, 1, 1, 0.6), true, -1.0, true)


class StarRow extends Control:
	var shown := 0.0
	var _tween: Tween

	func animate_to(count: int, instant: bool) -> void:
		if _tween:
			_tween.kill()
		if instant:
			shown = count
			queue_redraw()
			return
		shown = 0.0
		_tween = create_tween()
		_tween.tween_interval(0.2)
		_tween.tween_method(func(v: float) -> void:
			shown = v
			queue_redraw(), 0.0, float(count), 0.45 * maxi(count, 1))

	func _draw() -> void:
		var r := minf(size.y * 0.42, size.x / 7.0)
		for i in 3:
			var center := Vector2(size.x / 2.0 + (i - 1) * r * 2.3, size.y / 2.0 + (0.0 if i == 1 else r * 0.2))
			var fill := clampf(shown - i, 0.0, 1.0)
			var scale := 1.0 + 0.3 * sin(fill * PI) if fill > 0.0 and fill < 1.0 else 1.0
			var pts := RushPalette.shape_points(4, center, r * scale * 0.85)
			draw_colored_polygon(pts, Color("e3d8c3"))
			if fill >= 1.0 or (fill > 0.0 and scale > 1.0):
				draw_colored_polygon(pts, RushPalette.GOLD)
				draw_colored_polygon(RushPalette.shape_points(4, center + Vector2(-r * 0.1, -r * 0.12), r * 0.35), Color(1, 1, 1, 0.45))


class LockIcon extends Control:
	func _draw() -> void:
		var c := Vector2(size.x / 2.0, size.y / 2.0 + 2)
		draw_arc(c + Vector2(0, -5), 5.5, PI, TAU, 12, Color(RushPalette.INK, 0.45), 2.5, true)
		draw_colored_polygon(RushPalette.rounded_rect(c + Vector2(0, 1), Vector2(16, 12), 3), Color(RushPalette.INK, 0.45))
