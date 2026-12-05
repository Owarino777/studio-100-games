class_name GameSettings
extends RefCounted
## Player settings saved in user://settings.cfg (quality preset, sensitivity,
## FPS counter). Values are validated and clamped on load.

const PATH := "user://settings.cfg"
## Where load_once() and save() read and write by default; tests and tools
## point it elsewhere so the player's own settings are never touched.
static var file := PATH
const QUALITIES: PackedStringArray = ["Basse", "Moyenne", "Haute", "Ultra"]
## Frame cap: rendering far above the screen rate only burns battery and heat.
const FPS_CAPS: Array[int] = [60, 120, 0]

static var quality := 2
static var fps_cap := 0
static var sensitivity := 1.0
static var show_fps := false
## Screen brightness (tone-mapping exposure factor), "Luminosité" in Options.
static var brightness := 1.0
const BRIGHTNESS_MIN := 0.6
const BRIGHTNESS_MAX := 2.0
## Horizontal field of view (shooters let players widen it; motion sickness).
static var fov := 90.0
const FOV_MIN := 70.0
const FOV_MAX := 110.0
## Less camera motion: head bob, shake and the sprint FOV kick toned down.
static var reduced_motion := false
## Gamepad look speed factor.
static var pad_sensitivity := 1.0
## Weapon finish worn (Cosmetics), "Vestiaire" in Extras.
static var finish := "origine"
## Keys moved by the player (InputSetup.bindings()), and the interface size.
static var bindings := {}
static var ui_scale := 1.0
const UI_SCALES: Array[float] = [1.0, 1.15, 1.3]
## Language (Lang): French or English; the system's on first launch.
static var language := ""
## Crosshair shape and colour ("Interface" in Options).
const CROSSHAIRS: PackedStringArray = ["Croix", "Point", "Cercle", "Croix et point"]
const CROSSHAIR_COLOURS: PackedStringArray = ["Blanc", "Jaune", "Cyan", "Vert", "Magenta"]
const CROSSHAIR_RGB: Array[Color] = [Color(1, 1, 1), Color(1.0, 0.9, 0.2), Color(0.3, 0.95, 1.0), Color(0.45, 1.0, 0.35), Color(1.0, 0.4, 0.9)]
static var crosshair := 0
static var crosshair_colour := 0
## Sounds shown on screen with their direction (accessibility).
static var sound_cues := false
## Volumes (0 to 1): everything, and the music on its own bus.
static var master_volume := 1.0
static var music_volume := 0.7
static var _loaded := false


static func load_once(path: String = "") -> void:
	if path.is_empty():
		path = file
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	quality = clampi(int(cfg.get_value("video", "quality", 2)), 0, QUALITIES.size() - 1)
	fps_cap = clampi(int(cfg.get_value("video", "fps_cap", 0)), 0, FPS_CAPS.size() - 1)
	sensitivity = clampf(float(cfg.get_value("controls", "sensitivity", 1.0)), 0.2, 3.0)
	show_fps = bool(cfg.get_value("video", "show_fps", false))
	brightness = clampf(float(cfg.get_value("video", "brightness", 1.0)), BRIGHTNESS_MIN, BRIGHTNESS_MAX)
	finish = str(cfg.get_value("profile", "finish", "origine"))
	language = str(cfg.get_value("profile", "language", ""))
	ui_scale = float(cfg.get_value("video", "ui_scale", 1.0))
	if not UI_SCALES.has(ui_scale):
		ui_scale = 1.0
	bindings.clear()
	if cfg.has_section("keys"):
		for action: String in cfg.get_section_keys("keys"):
			var code: Variant = cfg.get_value("keys", action)
			if code is String and InputSetup.decode(code) != null:
				bindings[action] = code
	crosshair = clampi(int(cfg.get_value("hud", "crosshair", 0)), 0, CROSSHAIRS.size() - 1)
	crosshair_colour = clampi(int(cfg.get_value("hud", "crosshair_colour", 0)), 0, CROSSHAIR_COLOURS.size() - 1)
	sound_cues = bool(cfg.get_value("hud", "sound_cues", false))
	fov = clampf(float(cfg.get_value("video", "fov", 90.0)), FOV_MIN, FOV_MAX)
	reduced_motion = bool(cfg.get_value("video", "reduced_motion", false))
	pad_sensitivity = clampf(float(cfg.get_value("controls", "pad_sensitivity", 1.0)), 0.3, 3.0)
	master_volume = clampf(float(cfg.get_value("audio", "master", 1.0)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music", 0.7)), 0.0, 1.0)


static func fps_cap_label() -> String:
	var cap: int = FPS_CAPS[fps_cap]
	return Lang.t("illimité") if cap == 0 else str(cap)


## Label printed on the player's own keyboard for a physical key
## (the physical Q shows "A" on AZERTY), so hints match the keycaps.
static func key_label(physical: Key) -> String:
	var shown := KEY_NONE
	if DisplayServer.get_name() != "headless":
		shown = DisplayServer.keyboard_get_label_from_physical(physical)
	return OS.get_keycode_string(shown if shown != KEY_NONE else physical)


## Every control as [keys, action, gamepad], labelled for the player's keyboard.
static func controls() -> Array:
	var keys := func(action: String) -> String: return InputSetup.label(action)
	var move := "%s %s %s %s" % [keys.call("move_forward"), keys.call("move_left"), keys.call("move_back"), keys.call("move_right")]
	return [
		[move, "Se déplacer", "Stick G"], [keys.call("sprint"), "Sprinter", "L3"], [keys.call("jump"), "Sauter", "A"],
		[keys.call("fire"), "Tirer", "RT"], [keys.call("aim"), "Viser", "LT"], [keys.call("reload"), "Recharger", "X"],
		[keys.call("interact"), "Utiliser, acheter", "B"], ["%s · %s · %s" % [Lang.t("Molette"), keys.call("weapon_1"), keys.call("weapon_2")], "Changer d'arme", "LB · RB"],
		[keys.call("weapon_swap"), "Arme précédente", "Y"], [keys.call("controls"), "Voir les commandes", "Select"],
		["Échap", "Pause", "Start"], ["F3", "Images par seconde", "—"], ["F8", "Signaler un bug", "—"],
	]


## The same list on one line, for logs and tests.
static func controls_text() -> String:
	var parts: PackedStringArray = []
	for row: Array in controls():
		parts.append("%s : %s" % [row[0], row[1]])
	return " · ".join(parts)


static func save(path: String = "") -> void:
	if path.is_empty():
		path = file
	var cfg := ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "show_fps", show_fps)
	cfg.set_value("video", "fps_cap", fps_cap)
	cfg.set_value("video", "brightness", brightness)
	cfg.set_value("profile", "finish", finish)
	cfg.set_value("profile", "language", language)
	cfg.set_value("video", "ui_scale", ui_scale)
	for action: String in bindings:
		cfg.set_value("keys", action, bindings[action])
	cfg.set_value("hud", "crosshair", crosshair)
	cfg.set_value("hud", "crosshair_colour", crosshair_colour)
	cfg.set_value("hud", "sound_cues", sound_cues)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("video", "reduced_motion", reduced_motion)
	cfg.set_value("controls", "pad_sensitivity", pad_sensitivity)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("controls", "sensitivity", sensitivity)
	cfg.save(path)
