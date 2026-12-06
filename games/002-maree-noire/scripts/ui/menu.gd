class_name GameMenu
extends Control
## Title, pause and death menus with real buttons (no "click anywhere").
## Kept short, as shooters do (playtest 8: "moins chargé"): the title has
## Continue / New game / Options / Extras / Quit; settings and the key card
## live under Options (reached from the title or the pause), history and
## credits under Extras.

signal play_pressed
signal resume_pressed
signal restart_pressed
signal quit_pressed
signal title_pressed
signal journal_pressed
signal continue_pressed
signal history_pressed
signal achievements_pressed
signal locker_pressed
signal report_pressed
## A key or mouse button chosen for an action (InputSetup code).
signal binding_chosen(action: String, code: String)
signal bindings_reset
## A finish chosen in the Vestiaire (id).
signal finish_chosen(id: String)
signal settings_changed

const SODIUM := Color(1.0, 0.68, 0.35)
const PAPER := Color(0.92, 0.9, 0.84)

var title := Label.new()
var subtitle := Label.new()
var buttons := VBoxContainer.new()
var controls_card := ControlsCard.new()
var mode := ""
## Off in tests and tools: the title ignores the player's saved night.
var offer_continue := true
## Where Options' Retour goes: the title or the pause menu.
var _options_back: Callable


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.03, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 14)
	column.custom_minimum_size = Vector2(520, 0)
	center.add_child(column)
	_style(title, 76, SODIUM)
	column.add_child(title)
	_style(subtitle, 20, Color(PAPER, 0.85))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(subtitle)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.add_theme_constant_override("separation", 10)
	buttons.custom_minimum_size = Vector2(520, 0)
	# Buttons on the left, key card on the right (pause, Commandes screen).
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	column.add_child(row)
	row.add_child(buttons)
	controls_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	controls_card.visible = false
	row.add_child(controls_card)


func show_title() -> void:
	_open("title", "MARÉE NOIRE", Lang.t("Kerlann, 1974. À chaque marée, les Noyés remontent.") + "\n" + BuildInfo.label())
	var saved := SaveGame.read() if offer_continue else {}
	if not saved.is_empty():
		_button(Lang.t("Continuer  ·  manche %d") % int(saved.round), continue_pressed.emit, true)
	_button("Nouvelle partie" if not saved.is_empty() else "Jouer", play_pressed.emit, saved.is_empty())
	_button("Options", show_options.bind(show_title))
	_button("Extras", show_extras)
	_button("Quitter", quit_pressed.emit)


## Settings and the key card, from the title or the pause menu.
func show_options(back: Callable = Callable()) -> void:
	if back.is_valid():
		_options_back = back
	back = _options_back
	_open("options", "OPTIONS", "")
	_button("Image", show_video, true)
	_button("Contrôles", show_input)
	_button("Interface", show_interface)
	_button("Son", show_sound)
	var language := _button(Lang.t("Langue : %s") % Lang.NAMES[GameSettings.language], func() -> void: pass)
	language.pressed.connect(func() -> void:
		GameSettings.language = Lang.LOCALES[(Lang.LOCALES.find(GameSettings.language) + 1) % Lang.LOCALES.size()]
		Lang.apply(GameSettings.language)
		_changed()
		show_options())
	_button("Retour", back)


## Past nights and credits.
func show_extras() -> void:
	_open("extras", "EXTRAS", "")
	_button("Succès", achievements_pressed.emit, true)
	_button("Vestiaire", locker_pressed.emit)
	_button("Historique", history_pressed.emit)
	_button("Signaler un bug", report_pressed.emit)
	_button("Crédits", show_credits)
	_button("Retour", show_title)


## Required by CC-BY assets; CC0 sources are credited out of courtesy.
func show_credits() -> void:
	_open("credits", "CRÉDITS", "MARÉE NOIRE — studio 100 Games

Coups de feu : Vincent Sevedge (CC-BY 3.0, OpenGameArt)
Corps des Noyés : MakeHuman (CC0) ; pulls et bonnet tricotés : Mindfront ; combinaison et casquette : Elvaerwyn (CC BY 4.0, MakeHuman) ; pull de pêcheur, pantalon, bottines : MRT (CC0)
Animations, bras : Quaternius (CC0)
Textures et accessoires : Poly Haven (CC0)
Voix des Noyés : OpenGameArt « Zombies sound pack » (CC0)
Pas : Fantozzi, OpenGameArt (CC0)
Cloche de bord, corne de brume, diesel : Work With Sounds — Museum of Municipal Engineering, Torsten Nilsson (CC BY 4.0, Wikimedia Commons)
Interrupteur : Antti Makkonen ; parasites radio : Fredrik Johansson (CC BY 3.0, Wikimedia Commons)
Ressac : earthcalling (domaine public, Wikimedia Commons)
Torrent : Gideon Fiadowu Norkplim (CC BY 4.0) ; gouttes : ZooFari (CC BY-SA 3.0), Wikimedia Commons
Marteau : Antti Luode (CC BY 3.0) ; culasse : Mike Koenig (CC BY-SA 4.0) ; loquet : stephan (domaine public), Wikimedia Commons
Télégraphe de machine : Work With Sounds (CC BY 4.0) ; gorgée, grognement : gregoryweir ; page : planish ; grincement : stephan ; cris : stilgar (domaine public), Wikimedia Commons
Musique : Kevin MacLeod (incompetech.com), « Myst on the Moor », « Dark Fog », « Gathering Darkness », « Lightless Dawn » (CC BY 4.0)
Polices : Special Elite, Astigmatic (Apache 2.0) ; Stardos Stencil, Vernon Adams (OFL)
Moteur : Godot Engine (MIT)")
	_button("Retour", show_extras, true)


func show_pause() -> void:
	_open("pause", "PAUSE", "")
	_button("Reprendre", resume_pressed.emit, true)
	_button("Carnet", journal_pressed.emit)
	_button("Options", show_options.bind(show_pause))
	_button("Recommencer", restart_pressed.emit)
	_button("Menu principal", title_pressed.emit)
	controls_card.visible = true


## The pages found so far (quest hints), newest last.
func show_journal(pages: Array) -> void:
	var text := "Aucune page pour l'instant. Les documents de la station se lisent avec [E]."
	if not pages.is_empty():
		var parts: PackedStringArray = []
		for page: Array in pages:
			parts.append("%s\n%s" % [Lang.t(str(page[0])).to_upper(), Lang.t(page[1])])
		text = "\n\n".join(parts)
	_open("journal", "CARNET", text)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_button("Retour", show_pause, true)


## End of the secret quest.
func show_ending(seconds: float, round_number: int, kills: int, headshots: int) -> void:
	_open("ending", "LE PHARE S'ÉTEINT", Lang.t("La lentille brille, puis se tait. La mer se retire de Kerlann, pour cette nuit.\n\nTemps : %d min %02d s  ·  Manche %d  ·  %d Noyés  ·  %d à la tête") % [int(seconds) / 60, int(seconds) % 60, round_number, kills, headshots])
	_button("Continuer la nuit", resume_pressed.emit, true)
	_button("Menu principal", title_pressed.emit)


## The last nights, newest first, with the record round.
func show_history(runs: Array) -> void:
	var text := "Aucune nuit terminée pour l'instant."
	if not runs.is_empty():
		var lines: PackedStringArray = [Lang.t("Record : manche %d  ·  %d nuits") % [RunHistory.best_round(runs), runs.size()], ""]
		for run: Dictionary in runs.slice(0, 12):
			lines.append(RunHistory.describe(run))
		text = "\n".join(lines)
	_open("history", "HISTORIQUE", text)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	subtitle.add_theme_font_size_override("font_size", 17)
	_button("Retour", show_extras, true)


## Every achievement, done or not, secret ones masked until earned.
func show_achievements(lines: Array, got: int, total: int) -> void:
	_open("achievements", "SUCCÈS", "%d / %d\n\n%s" % [got, total, "\n".join(PackedStringArray(lines))])
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	subtitle.add_theme_font_size_override("font_size", 15)
	_button("Retour", show_extras, true)


## Vestiaire: every weapon finish, worn / to wear / how to get it. A pack's
## finish says where it is sold; nothing here takes payment.
func show_locker(rows: Array) -> void:
	_open("locker", "VESTIAIRE", "Finitions d'armes : purement cosmétiques.")
	for row: Dictionary in rows:
		var label := Lang.t(row.title)
		if row.worn:
			label += Lang.t("   ·   portée")
		elif not row.owned:
			label += "   ·   " + String(row.how)
		var b := _button(label, finish_chosen.emit.bind(String(row.id)))
		# A pack on sale stays clickable (it opens its store page).
		b.disabled = row.worn or (not row.owned and not row.get("buyable", false))
	_button("Retour", show_extras, true)


func show_controls() -> void:
	_open("controls", "COMMANDES", "")
	controls_card.visible = true
	_button("Retour", show_input, true)


func show_death(round_number: int, kills: int, headshots: int) -> void:
	_open("death", "ENGLOUTI", Lang.t("Manche %d  ·  %d Noyés  ·  %d à la tête") % [round_number, kills, headshots])
	_button("Rejouer", restart_pressed.emit, true)
	_button("Menu principal", title_pressed.emit)
	_button("Quitter", quit_pressed.emit)


func close() -> void:
	mode = ""
	visible = false


func _open(new_mode: String, heading: String, text: String) -> void:
	mode = new_mode
	visible = true
	title.text = heading
	subtitle.text = text
	subtitle.visible = not text.is_empty()
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 20)
	controls_card.visible = false
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()


## Picture and comfort: quality, brightness, field of view, motion.
func show_video() -> void:
	_open("video", "IMAGE", "")
	var quality := _button(Lang.t("Qualité : %s") % Lang.t(GameSettings.QUALITIES[GameSettings.quality]), func() -> void: pass, true)
	quality.pressed.connect(func() -> void:
		GameSettings.quality = (GameSettings.quality + 1) % GameSettings.QUALITIES.size()
		quality.text = Lang.t("Qualité : %s") % Lang.t(GameSettings.QUALITIES[GameSettings.quality])
		_changed())
	_stepper(func() -> String: return Lang.t("Luminosité : %d %%") % roundi(GameSettings.brightness * 100.0),
		func(step: float) -> void:
			GameSettings.brightness = clampf(snappedf(GameSettings.brightness + step, 0.1), GameSettings.BRIGHTNESS_MIN, GameSettings.BRIGHTNESS_MAX))
	_stepper(func() -> String: return Lang.t("Champ de vision : %d°") % roundi(GameSettings.fov),
		func(step: float) -> void:
			GameSettings.fov = clampf(GameSettings.fov + step * 50.0, GameSettings.FOV_MIN, GameSettings.FOV_MAX))
	var text_size := _button(Lang.t("Taille du texte : %d %%") % roundi(GameSettings.ui_scale * 100.0), func() -> void: pass)
	text_size.pressed.connect(func() -> void:
		var i := GameSettings.UI_SCALES.find(GameSettings.ui_scale)
		GameSettings.ui_scale = GameSettings.UI_SCALES[(i + 1) % GameSettings.UI_SCALES.size()]
		_changed()
		show_video())
	var motion := _button(Lang.t("Mouvements réduits : %s") % Lang.t("oui" if GameSettings.reduced_motion else "non"), func() -> void: pass)
	motion.pressed.connect(func() -> void:
		GameSettings.reduced_motion = not GameSettings.reduced_motion
		motion.text = Lang.t("Mouvements réduits : %s") % Lang.t("oui" if GameSettings.reduced_motion else "non")
		_changed())
	var cap := _button(Lang.t("Limite d'images/s : %s") % GameSettings.fps_cap_label(), func() -> void: pass)
	cap.pressed.connect(func() -> void:
		GameSettings.fps_cap = (GameSettings.fps_cap + 1) % GameSettings.FPS_CAPS.size()
		cap.text = Lang.t("Limite d'images/s : %s") % GameSettings.fps_cap_label()
		_changed())
	var fps := _button(Lang.t("Compteur d'images/s : %s") % Lang.t("oui" if GameSettings.show_fps else "non"), func() -> void: pass)
	fps.pressed.connect(func() -> void:
		GameSettings.show_fps = not GameSettings.show_fps
		fps.text = Lang.t("Compteur d'images/s : %s") % Lang.t("oui" if GameSettings.show_fps else "non")
		_changed())
	_button("Retour", show_options)


## Volumes: everything, and the music alone.
func show_sound() -> void:
	_open("sound", "SON", "")
	_stepper(func() -> String: return Lang.t("Volume général : %d %%") % roundi(GameSettings.master_volume * 100.0),
		func(step: float) -> void:
			GameSettings.master_volume = clampf(snappedf(GameSettings.master_volume + step, 0.1), 0.0, 1.0))
	_stepper(func() -> String: return Lang.t("Musique : %d %%") % roundi(GameSettings.music_volume * 100.0),
		func(step: float) -> void:
			GameSettings.music_volume = clampf(snappedf(GameSettings.music_volume + step, 0.1), 0.0, 1.0))
	_button("Retour", show_options)


## The crosshair and the on-screen sounds.
func show_interface() -> void:
	_open("interface", "INTERFACE", "")
	var shape := _button(Lang.t("Réticule : %s") % Lang.t(GameSettings.CROSSHAIRS[GameSettings.crosshair]), func() -> void: pass, true)
	shape.pressed.connect(func() -> void:
		GameSettings.crosshair = (GameSettings.crosshair + 1) % GameSettings.CROSSHAIRS.size()
		shape.text = Lang.t("Réticule : %s") % Lang.t(GameSettings.CROSSHAIRS[GameSettings.crosshair])
		_changed())
	var colour := _button(Lang.t("Couleur du réticule : %s") % Lang.t(GameSettings.CROSSHAIR_COLOURS[GameSettings.crosshair_colour]), func() -> void: pass)
	colour.pressed.connect(func() -> void:
		GameSettings.crosshair_colour = (GameSettings.crosshair_colour + 1) % GameSettings.CROSSHAIR_COLOURS.size()
		colour.text = Lang.t("Couleur du réticule : %s") % Lang.t(GameSettings.CROSSHAIR_COLOURS[GameSettings.crosshair_colour])
		_changed())
	var cues := _button(Lang.t("Indicateurs sonores : %s") % Lang.t("oui" if GameSettings.sound_cues else "non"), func() -> void: pass)
	cues.pressed.connect(func() -> void:
		GameSettings.sound_cues = not GameSettings.sound_cues
		cues.text = Lang.t("Indicateurs sonores : %s") % Lang.t("oui" if GameSettings.sound_cues else "non")
		_changed())
	_button("Retour", show_options)


## Mouse and gamepad, and the key card.
func show_input() -> void:
	_open("input", "CONTRÔLES", "")
	_button("Voir les commandes", show_controls, true)
	_button("Touches", show_keys)
	_stepper(func() -> String: return Lang.t("Sensibilité souris : %.1f") % GameSettings.sensitivity,
		func(step: float) -> void:
			GameSettings.sensitivity = clampf(snappedf(GameSettings.sensitivity + step, 0.1), 0.2, 3.0))
	_stepper(func() -> String: return Lang.t("Visée manette : %.1f") % GameSettings.pad_sensitivity,
		func(step: float) -> void:
			GameSettings.pad_sensitivity = clampf(snappedf(GameSettings.pad_sensitivity + step, 0.1), 0.3, 3.0))
	_button("Retour", show_options)


## Touches: every rebindable action, in two columns; click, then press.
var _waiting := ""


func show_keys() -> void:
	_open("keys", "TOUCHES", "")
	_waiting = ""
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	buttons.add_child(grid)
	var first := true
	for action: String in InputSetup.REBINDABLE:
		var b := Button.new()
		b.text = Lang.t("%s : %s") % [Lang.t(InputSetup.NAMES[action]), InputSetup.label(action)]
		b.custom_minimum_size = Vector2(300, 44)
		_skin(b)
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void:
			_waiting = action
			b.text = Lang.t("Appuyez sur une touche…"))
		grid.add_child(b)
		if first:
			_focus_later(b)
			first = false
	_button("Réinitialiser les touches", bindings_reset.emit)
	_button("Retour", show_input)


func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or mode != "keys" or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_waiting = ""
		show_keys()
		get_viewport().set_input_as_handled()
		return
	var code := InputSetup.encode(event)
	if code.is_empty():
		return
	var action := _waiting
	_waiting = ""
	get_viewport().set_input_as_handled()
	binding_chosen.emit(action, code)


## A "label  −  +" row: `text` reads the value, `apply` steps it by ±0.1.
func _stepper(text: Callable, apply: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.add_child(row)
	var label := Label.new()
	_style(label, 20, PAPER)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = text.call()
	for step: float in [-0.1, 0.1]:
		var b := Button.new()
		b.text = "−" if step < 0.0 else "+"
		b.custom_minimum_size = Vector2(56, 48)
		_skin(b)
		b.pressed.connect(func() -> void:
			apply.call(step)
			label.text = text.call()
			_changed())
		row.add_child(b)
		if step < 0.0:
			row.add_child(label)


func _changed() -> void:
	GameSettings.save()
	settings_changed.emit()


func _button(text: String, action: Callable, focus: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	_skin(b)
	b.pressed.connect(action)
	buttons.add_child(b)
	if focus:
		_focus_later(b)
	return b


## Focus once the page is shown, unless it was replaced in the meantime
## (two pages built in one frame: the first one's buttons are gone).
func _focus_later(b: Button) -> void:
	(func() -> void:
		if is_instance_valid(b) and b.is_inside_tree():
			b.grab_focus()).call_deferred()


func _skin(b: Button) -> void:
	b.add_theme_font_override("font", UiTheme.TYPE)
	b.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.08, 0.1, 0.12, 0.92) if state == "normal" else Color(0.2, 0.14, 0.08, 0.95)
		box.border_color = SODIUM if state != "normal" else Color(SODIUM, 0.35)
		box.set_border_width_all(2)
		box.set_corner_radius_all(4)
		box.set_content_margin_all(10)
		b.add_theme_stylebox_override(state, box)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(state, PAPER if state == "font_color" else SODIUM)


func _style(label: Label, font_size: int, color: Color) -> void:
	label.add_theme_font_override("font", UiTheme.STENCIL if font_size >= 60 else UiTheme.TYPE)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
