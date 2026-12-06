extends SceneTree
## Integration checks on the real scene and physics: navigation bake, hitscan
## head/body damage, kills, Drowned reaching and hurting the player, shots
## from inside the player's collider, pause.
## Usage: godot --headless --path . --script res://tests/scene_runner.gd

## A layer of its own for the coast rocks' temporary colliders (_aground).
const REEF_LAYER := 1 << 19

var _passed := 0
var _failed := 0
var game: MareeGame


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# The suite reads French text: same language on every machine (CI is English).
	# Never the player's own settings file.
	GameSettings.file = "user://tests_settings.cfg"
	GameSettings.load_once()
	GameSettings.language = "fr"
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	game.save_enabled = false
	root.add_child(game)
	await _frames(10)
	_expect(game.player.weapons.size() == 1 and game.player.weapons[0].data.id == "pistol", "a new game starts with the service pistol only")
	game.player.give_weapon("rifle")
	_expect(game.player.weapons.size() == 2 and game.player.weapons[game.player.current].data.id == "rifle", "a bought weapon goes in the free hand and is drawn")
	var nav := game.arena.nav_region.navigation_mesh
	_expect(nav.get_polygon_count() > 20, "navigation mesh baked (%d polygons)" % nav.get_polygon_count())
	await _test_overlay_lets_clicks_through()
	await _test_roof_reachable()
	await _test_boundaries()
	await _test_head_and_body()
	await _test_wall_from_inside()
	await _test_drowned_attacks()
	await _test_pause()
	await _test_weapon_switch()
	await _test_ammo_pickup()
	await _test_quay_door()
	await _test_lab()
	await _test_basin()
	await _test_dike()
	await _test_lighthouse()
	await _test_playtest_17()
	await _test_village()
	await _test_fog_night_and_wave()
	await _test_players_and_ids()
	await _test_wall_buys()
	await _test_sea_chest()
	await _test_double_prime()
	await _test_tide_bench()
	await _test_radios()
	await _test_quest_full()
	await _test_save_and_resume()
	await _test_achievements()
	await _test_map_area()
	await _test_sounds_music_film()
	await _test_dressing_clear()
	_test_telemetry_and_report()
	print("SCENE_TESTS passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## Playtests: the title ate every click, and the player got stuck after
## dying. Real mouse clicks on the menu buttons must start and restart.
func _test_overlay_lets_clicks_through() -> void:
	root.size = Vector2i(1600, 900)
	paused = true
	game.menu.show_title()
	await process_frame
	await process_frame
	var play: Button = game.menu.buttons.get_child(0)
	_expect(play.text == "Jouer", "title menu offers Jouer")
	var labels := func() -> PackedStringArray:
		var out: PackedStringArray = []
		for b: Node in game.menu.buttons.get_children():
			if b is Button:
				out.append((b as Button).text)
		return out
	var title_labels: PackedStringArray = labels.call()
	_expect(title_labels.size() <= 5 and title_labels.has("Options") and title_labels.has("Extras"),
		"title menu is short: Jouer, Options, Extras, Quitter (%s)" % ", ".join(title_labels))
	game.menu.show_options(game.menu.show_title)
	var option_labels: PackedStringArray = labels.call()
	_expect(option_labels.has("Image") and option_labels.has("Contrôles") and option_labels.has("Retour"),
		"Options groups the settings: Image, Contrôles (%s)" % ", ".join(option_labels))
	# Steam Deck (1280x800): every settings page fits on the screen.
	root.size = Vector2i(1280, 800)
	var fits := true
	for page: Callable in [game.menu.show_video, game.menu.show_input, game.menu.show_interface, game.menu.show_keys, game.menu.show_options, game.menu.show_extras, game.menu.show_pause]:
		page.call()
		await process_frame
		await process_frame
		var last := game.menu.buttons.get_child(game.menu.buttons.get_child_count() - 1) as Control
		if last.get_global_rect().end.y > 800.0:
			fits = false
			print("  overflows: %s (%.0f)" % [game.menu.mode, last.get_global_rect().end.y])
	_expect(fits, "every menu page fits a 1280x800 screen (Steam Deck)")
	root.size = Vector2i(1600, 900)
	await process_frame
	game.menu.show_extras()
	var has_credits := (labels.call() as PackedStringArray).has("Crédits") and (labels.call() as PackedStringArray).has("Historique")
	game.menu.show_pause()
	var pause_labels: PackedStringArray = labels.call()
	_expect(pause_labels.has("Options") and not pause_labels.has("Quitter") and pause_labels.size() <= 5,
		"pause menu is short and reaches Options (%s)" % ", ".join(pause_labels))
	game.menu.show_credits()
	var credits_text := game.menu.subtitle.text
	game.menu.show_title()
	await process_frame
	await process_frame
	play = game.menu.buttons.get_child(0)
	_expect(has_credits, "Extras holds Historique and Crédits")
	_expect(credits_text.contains("Vincent Sevedge"), "in-game credits attribute the CC-BY gunshots")
	var centre := play.get_global_rect().get_center()
	_expect(game.menu.size == Vector2(root.size) and absf(centre.x - root.size.x / 2.0) < root.size.x / 6.0,
		"menu covers the screen and its buttons are centred (%s)" % centre)
	_click(play.get_global_rect().get_center())
	await process_frame
	_expect(not paused and game.menu.mode == "", "clicking Jouer starts the game")
	_expect(not game.hud.overlay.visible and not game.menu.visible, "no dark veil stays over the game once playing")
	game.menu.show_death(3, 10, 4)
	await process_frame
	await process_frame
	var replay: Button = game.menu.buttons.get_child(0)
	var restarted := [false]
	game.menu.restart_pressed.disconnect(game.restart)
	game.menu.restart_pressed.connect(func() -> void: restarted[0] = true)
	_click(replay.get_global_rect().get_center())
	await process_frame
	_expect(replay.text == "Rejouer" and restarted[0], "clicking Rejouer after death restarts")
	game.menu.restart_pressed.connect(game.restart)
	# Owner: "il faut pouvoir revenir au menu accueil" and see the keys.
	game.menu.show_pause()
	await process_frame
	await process_frame
	var to_title: Button = null
	for b: Node in game.menu.buttons.get_children():
		if b is Button and (b as Button).text == "Menu principal":
			to_title = b
	var went := [false]
	game.menu.title_pressed.disconnect(game.return_to_title)
	game.menu.title_pressed.connect(func() -> void: went[0] = true)
	if to_title != null:
		_click(to_title.get_global_rect().get_center())
	await process_frame
	_expect(went[0], "pause menu has a working Menu principal button")
	game.menu.title_pressed.connect(game.return_to_title)
	_expect(game.menu.controls_card.visible and game.menu.controls_card.get_global_rect().intersects(game.menu.buttons.get_global_rect()) == false,
		"pause shows the key card beside the buttons, not over them")
	game.menu.close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	paused = false
	for level in GameSettings.QUALITIES.size():
		Quality.apply(level, root, game.arena.environment, game.arena.lamps)
	# 15 in the station, 14 in the village (café, street lamps, chapel,
	# ossuary, cannery, lifeboat house).
	_expect(game.arena.lamps.size() == 29, "quality presets apply to all 29 lamps (station and village)")
	# "Luminosité": the option scales the exposure, and survives a preset change.
	var brightness := GameSettings.brightness
	GameSettings.brightness = 1.5
	game.apply_settings()
	_expect(is_equal_approx(game.arena.environment.tonemap_exposure, StationArena.EXPOSURE * 1.5), "Luminosité raises the exposure")
	GameSettings.brightness = brightness
	game.apply_settings()
	var cfg_path := "user://test_settings.cfg"
	GameSettings.brightness = 1.3
	GameSettings.save(cfg_path)
	GameSettings.brightness = 1.0
	GameSettings._loaded = false
	GameSettings.load_once(cfg_path)
	_expect(is_equal_approx(GameSettings.brightness, 1.3), "Luminosité is saved and read back")
	# Gamepad: every action has a pad binding; the right stick turns the view.
	var unbound: PackedStringArray = []
	for action: String in ["move_forward", "move_left", "look_left", "look_up", "fire", "aim", "jump", "reload", "interact", "weapon_swap", "weapon_next", "pause", "sprint"]:
		var pad := false
		for ev in InputMap.action_get_events(action):
			pad = pad or ev is InputEventJoypadButton or ev is InputEventJoypadMotion
		if not pad:
			unbound.append(action)
	_expect(unbound.is_empty(), "every gameplay action works on a gamepad (%s)" % ", ".join(unbound))
	var mouse_fire := false
	for ev in InputMap.action_get_events("fire"):
		mouse_fire = mouse_fire or ev is InputEventMouseButton
	_expect(mouse_fire, "the mouse still fires")
	var player := game.player
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var yaw := player._yaw
	Input.action_press("look_right", 1.0)
	player._pad_look(0.1)
	Input.action_release("look_right")
	_expect(player._yaw < yaw - 0.1, "the right stick turns the view")
	var pad_press := InputEventJoypadButton.new()
	pad_press.button_index = JOY_BUTTON_B
	pad_press.pressed = true
	game._input(pad_press)
	_expect(game.prompt("[E]  Ouvrir") == "[B]  Ouvrir", "prompts show the gamepad's button once it is used")
	var key_press := InputEventKey.new()
	key_press.physical_keycode = KEY_W
	key_press.pressed = true
	game._input(key_press)
	_expect(game.prompt("[E]  Ouvrir") == "[E]  Ouvrir", "and the key again on the keyboard")
	# Keys: rebind, swap on a clash, saved, reset.
	var jump_before := InputSetup.current("jump")
	game.menu.show_keys()
	var key_k := InputEventKey.new()
	key_k.physical_keycode = KEY_K
	key_k.pressed = true
	game.menu._waiting = "jump"
	game.menu._input(key_k)
	_expect(InputSetup.current("jump") == "k:%d" % KEY_K and InputMap.event_is_action(key_k, "jump"), "a key can be moved to another action (jump on K)")
	var reload_key := InputSetup.current("reload")
	game.menu._waiting = "jump"
	var key_r := InputEventKey.new()
	key_r.physical_keycode = KEY_R
	key_r.pressed = true
	game.menu._input(key_r)
	_expect(InputSetup.current("jump") == reload_key and InputSetup.current("reload") == "k:%d" % KEY_K, "a key already used swaps with the old one")
	_expect(GameSettings.bindings.get("jump", "") == reload_key, "the new keys are saved")
	var pad_jump := false
	for ev in InputMap.action_get_events("jump"):
		pad_jump = pad_jump or ev is InputEventJoypadButton
	_expect(pad_jump, "the gamepad keeps its button")
	_expect(game.prompt("[E]  Ouvrir").begins_with("[%s]" % InputSetup.label("interact")), "prompts show the bound key")
	game.menu.bindings_reset.emit()
	_expect(InputSetup.current("jump") == jump_before and GameSettings.bindings.is_empty(), "Réinitialiser brings the default keys back")
	_expect(InputSetup.decode("k:abc") == null and InputSetup.decode("x:5") == null and not InputSetup.bind("pause", "k:75"), "bad saved keys and fixed actions are refused")
	# Text size scales the interface, not the 3D.
	GameSettings.ui_scale = 1.3
	game.apply_settings()
	_expect(is_equal_approx(root.content_scale_factor, 1.3), "Taille du texte scales the interface")
	GameSettings.ui_scale = 1.0
	game.apply_settings()
	# Interface: crosshair shape and colour cycle and are saved; sound cues.
	game.menu.show_interface()
	var shape_button := game.menu.buttons.get_child(0) as Button
	shape_button.pressed.emit()
	(game.menu.buttons.get_child(1) as Button).pressed.emit()
	_expect(GameSettings.crosshair == 1 and GameSettings.crosshair_colour == 1 and shape_button.text.contains("Point"), "Interface: the crosshair becomes a yellow dot")
	var reread := ConfigFile.new()
	reread.load(GameSettings.file)
	_expect(int(reread.get_value("hud", "crosshair", -1)) == 1 and int(reread.get_value("hud", "crosshair_colour", -1)) == 1, "the crosshair choice is saved")
	GameSettings.crosshair = 0
	GameSettings.crosshair_colour = 0
	var behind := player.global_position + player.global_transform.basis.z * 5.0
	var ahead := player.global_position - player.global_transform.basis.z * 5.0
	GameSettings.sound_cues = false
	call_group("sound_cues", "sound_cue", "Grognement", behind, true, Hud.GROAN_REACH)
	_expect(game.hud.crosshair.cues.is_empty(), "sound indicators are off by default")
	GameSettings.sound_cues = true
	call_group("sound_cues", "sound_cue", "Grognement", ahead, true, Hud.GROAN_REACH)
	call_group("sound_cues", "sound_cue", "Grognement", behind + player.global_transform.basis.z * 30.0, true, Hud.GROAN_REACH)
	_expect(game.hud.crosshair.cues.is_empty(), "a groan in view or far away is not shown")
	call_group("sound_cues", "sound_cue", "Grognement", behind, true, Hud.GROAN_REACH)
	call_group("sound_cues", "sound_cue", "Grognement", behind + Vector3(0.5, 0, 0), true, Hud.GROAN_REACH)
	game.hud.sound_cue("Corne de brume", game.audio.foghorn.global_position)
	_expect(game.hud.crosshair.cues.size() == 2, "a groan behind the player and the foghorn are shown, the same groan once (%d)" % game.hud.crosshair.cues.size())
	game.hud.crosshair._process(Hud.Crosshair.CUE_TIME + 0.1)
	_expect(game.hud.crosshair.cues.is_empty(), "sound indicators fade after a few seconds")
	GameSettings.sound_cues = false
	# Points move only through earn() and spend(), each one logged.
	var before := player.points
	_expect(not player.spend(before + 1, "test") and player.points == before, "a purchase the player cannot afford takes nothing")
	player.earn(250, "test")
	_expect(player.spend(250, "test") and player.points == before and player.ledger.back() == "-250 test", "earned and spent points are logged with their reason")
	_expect(not player.spend(-5, "test") and player.points == before, "a negative price is refused")
	# Field of view and reduced motion from Options.
	var fov_before := GameSettings.fov
	GameSettings.fov = 110.0
	GameSettings.reduced_motion = true
	game.apply_settings()
	_expect(is_equal_approx(player.hip_fov, 110.0) and player.camera.fov > player._vertical_fov(90.0), "the field of view setting widens the view")
	_expect(player.reduced_motion, "reduced motion reaches the camera")
	GameSettings.fov = fov_before
	GameSettings.reduced_motion = false
	game.apply_settings()
	GameSettings.brightness = brightness
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg_path))


func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		root.push_input(click)


## Playtest: the player walked out through a breach and fell into the void.
## Walk at every breach: the player must stay inside, Drowned must come in.
func _test_boundaries() -> void:
	for breach: Array in StationArena.BREACHES:
		var centre: Vector3 = breach[0]
		var inward := -Vector3(signf(centre.x) if absf(centre.x) > 15.0 else 0.0, 0, signf(centre.z) if absf(centre.z) > 15.0 else 0.0)
		_place_player(centre + inward * 3.0 + Vector3(0, 0.1, 0))
		await _frames(2)
		for i in 240:
			game.player.velocity.x = -inward.x * Player.SPRINT
			game.player.velocity.z = -inward.z * Player.SPRINT
			game.player.move_and_slide()
			await physics_frame
		var depth: float = (game.player.global_position - centre).dot(-inward)
		_expect(depth < 0.5, "player cannot leave through the breach at %s (%.2f m out)" % [centre, depth])
	var outside := game.spawn_drowned(Vector3(0, 0.1, -22))
	outside.global_position = Vector3(0, 0.1, -22)
	_place_player(Vector3(0, 0.1, 6))
	var north: Barricade = game.arena.barricades[0]
	var waited := 0
	while north.planks == Barricade.PLANKS and waited < 1200:
		await physics_frame
		waited += 1
	_expect(north.planks < Barricade.PLANKS and outside.global_position.z < -16.0, "a Drowned stops outside the north breach and tears a plank (%.1fs)" % (waited / 120.0))
	while outside.global_position.z < -14.0 and waited < 3000:
		await physics_frame
		waited += 1
	_expect(north.planks == 0 and outside.global_position.z > -14.0, "once the planks are gone it walks in (%.1fs)" % (waited / 120.0))
	# Repairs from inside: planks back, points, capped per round.
	_place_player(Vector3(0, 0.1, -14.6))
	game.player.points = 0
	game.repair_points_round = 0
	_expect(game.shop.repair_once(north) and north.planks == 1 and game.player.points == Economy.REPAIR, "holding [E] inside nails a plank back (+%d)" % Economy.REPAIR)
	# Playtest 7: tapping [E] fast nailed planks faster than holding it.
	var tapped := 0
	for k in 5:
		if game.shop.repair_once(north):
			tapped += 1
	_expect(tapped == 0 and north.planks == 1, "tapping [E] cannot beat the repair pace")
	# Playtest 14: the nailing was a 2D clip cut every 0.45 s with no hammer.
	_expect(Barricade.REPAIR_TIME >= Barricade.NAIL_DELAY + 0.9 and north.sound is AudioStreamPlayer3D, "one plank outlasts its nailing recording, heard from the breach")
	_expect(game.player.viewmodel.is_hammering() and _count_spares(game) == 4 * game.arena.barricades.size(), "the hammer is in hand and spare planks lie by every breach")
	game.repair_cooldown = 0.0
	game.repair_points_round = Economy.REPAIR_CAP
	_expect(game.shop.repair_once(north) and game.player.points == Economy.REPAIR, "repairs stop paying past the round cap")
	while north.planks < Barricade.PLANKS:
		north.repair()
	outside.take_hit(10000.0, false, Vector3.FORWARD)
	game.player.global_position = Vector3(0, -20, 0)
	game._process(0.016)
	_expect(game.player.global_position.y > -1.0, "a falling player is put back in the courtyard")


## After a door opens: the navigation is baked again in the background (a
## second or so since the village); wait for it rather than a fixed time.
func _rebaked() -> void:
	var waited := 0
	while game.arena.baking and waited < 6000:
		await process_frame
		waited += 1
	# The navigation map takes the new mesh at its next synchronisation.
	for k in 20:
		await physics_frame
	print("REBAKED after %d frames" % waited)


func _count_spares(g: MareeGame) -> int:
	return g.arena.find_children("SparePlank*", "MeshInstance3D", false, false).size()


func _aim_at(point: Vector3) -> void:
	var player := game.player
	var from := player.global_position + Vector3(0, 1.62, 0)
	var d := point - from
	player._yaw = atan2(-d.x, -d.z)
	player._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.aim_blend = 1.0
	player._update_view(0.0, false, false)


## Playtest 7: "trop plat". The central block's roof is reached by a stair,
## by the player and by the Drowned (navigation path up the stair).
func _test_roof_reachable() -> void:
	await _frames(4)
	var map := game.arena.get_world_3d().navigation_map
	var path := NavigationServer3D.map_get_path(map, Vector3(0, 0.1, 9), Vector3(0, Dressing.ROOF_Y, -6), true)
	_expect(not path.is_empty() and path[path.size() - 1].y > Dressing.ROOF_Y - 0.5, "the Drowned can path onto the roof (%d points)" % path.size())
	_place_player(Vector3(Dressing.STAIR_X, 0.3, Dressing.STAIR_FOOT_Z + 1.0))
	game.player._yaw = 0.0
	Input.action_press("move_forward")
	for k in 360:
		await physics_frame
		if game.player.global_position.y > Dressing.ROOF_Y - 0.2:
			break
	Input.action_release("move_forward")
	_expect(game.player.global_position.y > Dressing.ROOF_Y - 0.3, "walking forward climbs the stair to the roof (y=%.1f)" % game.player.global_position.y)
	# The wall walk: the Drowned path onto it, the player climbs its stair.
	var walk := Vector3(0.0, Dressing.RAMPART_Y, (Dressing.RAMPART_Z0 + Dressing.RAMPART_Z1) / 2.0)
	var to_walk := NavigationServer3D.map_get_path(map, Vector3(0, 0.1, 9), walk, true)
	_expect(not to_walk.is_empty() and to_walk[to_walk.size() - 1].distance_to(walk) < 1.0, "the Drowned can path onto the wall walk")
	_place_player(Vector3(Dressing.RAMPART_STAIR_FOOT_X + 1.0, 0.2, Dressing.RAMPART_STAIR_Z))
	game.player._yaw = PI / 2.0
	Input.action_press("move_forward")
	for k in 400:
		await physics_frame
		if game.player.global_position.y > Dressing.RAMPART_Y - 0.2:
			break
	Input.action_release("move_forward")
	_expect(game.player.global_position.y > Dressing.RAMPART_Y - 0.3, "the stair climbs to the wall walk (y=%.1f)" % game.player.global_position.y)
	# Playtest 8: the rifle on the wall below could be bought from the roof.
	_place_player(Vector3(4.4, Dressing.ROOF_Y + 0.1, -6.0))
	await _frames(6)
	var from_roof := game._interaction()
	_place_player(Vector3(4.3, 0.1, -6.0))
	await _frames(6)
	var below := game._interaction()
	_expect(from_roof.is_empty() and not below.is_empty(), "the rifle is bought from the ground, not from the roof (%s)" % str(below[0] if not below.is_empty() else ""))
	_place_player(Vector3(0, 0.1, 9))


## Playtest 7: close the game and pick the night up later; see past nights.
func _test_save_and_resume() -> void:
	var path := "user://test_run.json"
	var data := game.snapshot()
	_expect(SaveGame.write(data, path) and not SaveGame.read(path).is_empty(), "a run is written atomically and reads back valid")
	var broken := data.duplicate(true)
	broken.weapons = [{"id": "railgun", "ammo": 5, "reserve": 5}]
	_expect(SaveGame.validate(broken).is_empty(), "a save with an unknown weapon is refused, not crashed on")
	var second := (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	second.auto_start = false
	second.save_enabled = false
	root.add_child(second)
	await _frames(6)
	second.resume(SaveGame.read(path))
	var held: Array = second.player.weapons.map(func(w: WeaponState) -> String: return w.data.id)
	var had: Array = game.player.weapons.map(func(w: WeaponState) -> String: return w.data.id)
	_expect(held == had and second.player.points == game.player.points, "resume gives back weapons %s and %d points" % [str(held), second.player.points])
	_expect(second.arena.quay_door.is_open == game.arena.quay_door.is_open and second.arena.lab.powered == game.arena.lab.powered, "resume reopens doors and power")
	_expect(second.quest.stage == mini(game.quest.stage, 5) or (game.quest.stage == 7 and second.quest.stage == 7), "resume keeps the secret quest stage (%d)" % second.quest.stage)
	_expect(second.round_number == data.round - 1 and second.rounds.intermission > 0.0, "resume rings the saved round again")
	second.queue_free()
	SaveGame.erase(path)
	_expect(not SaveGame.exists(path), "the save is deleted")
	var history := "user://test_history.json"
	if FileAccess.file_exists(history):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(history))
	RunHistory.add(RunHistory.entry("englouti", 7, 120, 80, 900.0, 2), history)
	RunHistory.add(RunHistory.entry("abandon", 3, 20, 5, 200.0, 0), history)
	var runs := RunHistory.load_all(history)
	_expect(runs.size() == 2 and runs[0].end == "abandon" and RunHistory.best_round(runs) == 7, "history keeps nights newest first, record round 7")
	_expect(RunHistory.describe(runs[1]).contains("Englouti") and RunHistory.describe(runs[1]).contains("secret 2/7"), "a history line reads well")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(history))


func _place_player(at: Vector3) -> void:
	game.player.global_position = at
	game.player.velocity = Vector3.ZERO


func _test_head_and_body() -> void:
	_place_player(Vector3(0, 0.1, 9))
	await _frames(4)
	var drowned := game.spawn_drowned(Vector3(0, 0.1, 3))
	drowned.global_position = Vector3(0, 0.1, 3)
	drowned.speed = 0.0
	drowned.hold()
	await _frames(6)
	var pistol := game.player.weapons[0]
	var start := drowned.health
	var head: Vector3 = drowned._head_shape.global_position
	print("TEST head hitbox height %.2f m" % (head.y - drowned.global_position.y))
	_expect(head.y - drowned.global_position.y > 1.1 and head.y - drowned.global_position.y < 1.9, "head hitbox follows the animated (hunched) head")
	_aim_at(head)
	game.player._fire_one(pistol, false)
	_expect(is_equal_approx(start - drowned.health, pistol.data.damage * pistol.data.head), "headshot deals x%.1f (%.0f)" % [pistol.data.head, start - drowned.health])
	# Playtest: they fell over at every headshot. A hit only jolts them.
	await _frames(48)
	var after_hit: float = drowned._head_shape.global_position.y - drowned.global_position.y
	_expect(after_hit > 1.1, "a non-lethal headshot leaves the Drowned standing (head at %.2f m)" % after_hit)
	_aim_at(drowned.global_position + Vector3(0, 0.9, 0))
	var before := drowned.health
	game.player._fire_one(pistol, false)
	_expect(is_equal_approx(before - drowned.health, pistol.data.damage), "body shot deals base damage (%.0f)" % (before - drowned.health))
	_aim_at(drowned._head_shape.global_position)
	game.player._fire_one(pistol, false)
	_expect(drowned.dead and game.player.kills == 1, "round-1 Drowned dies: 2 headshots + 1 body")
	await _frames(4)
	_expect(not game.drowned_alive.has(drowned), "dead Drowned leaves the alive list")
	# Playtest: the canned death "looked frozen". The body must collapse
	# physically, stay in one piece, then sink away.
	var ground := drowned.global_position.y
	await _frames(180)
	var head_y := INF
	var spread := 0.0
	for part: PhysicalBone3D in drowned.ragdoll.get_children():
		spread = maxf(spread, part.global_position.distance_to(drowned.global_position))
		if part.bone_name == "Head":
			head_y = part.global_position.y - ground
	print("TEST ragdoll head %.2f m above ground, parts within %.2f m" % [head_y, spread])
	_expect(drowned.ragdoll != null and head_y < 0.6, "killed Drowned collapses to the ground (head at %.2f m)" % head_y)
	_expect(spread < 3.0, "ragdoll stays in one piece (%.2f m)" % spread)
	await _frames(560)
	_expect(not is_instance_valid(drowned), "the corpse sinks away and is freed")


func _test_wall_from_inside() -> void:
	# North-west wall section at z = -16; stand 1 m from it, looking at it.
	_place_player(Vector3(-8, 0.1, -14.9))
	await _frames(4)
	_aim_at(Vector3(-8, 1.6, -17))
	var cam := game.player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(cam, cam + Vector3(0, 0, -5), 1 | 4, [game.player.get_rid()])
	var hit := game.player.get_world_3d().direct_space_state.intersect_ray(query)
	_expect(not hit.is_empty() and hit["collider"] is StaticBody3D, "shot from inside the player's collider hits the wall 1 m away")
	# Playtest: the weapon went through walls up close. It must tuck back.
	_place_player(Vector3(-8, 0.1, -15.2))
	game.player._yaw = 0.0
	game.player._pitch = 0.0
	game.player._update_view(0.0, false, false)
	await _frames(60)
	_expect(game.player.wall_block() > 0.5 and game.player.viewmodel._tuck > 0.5, "against a wall the weapon tucks back (%.2f)" % game.player.viewmodel._tuck)


func _test_drowned_attacks() -> void:
	_place_player(Vector3(-4, 0.1, 6))
	game.player.health = Player.MAX_HEALTH
	await _frames(4)
	var drowned := game.spawn_drowned(Vector3(-4, 0.1, 1))
	drowned.global_position = Vector3(-4, 0.1, 1)
	var waited := 0
	while game.player.health >= Player.MAX_HEALTH and waited < 900:
		await physics_frame
		waited += 1
	_expect(game.player.health < Player.MAX_HEALTH, "a Drowned walks 5 m and hits the player (%.1fs)" % (waited / 120.0))
	_expect(is_equal_approx(Player.MAX_HEALTH - game.player.health, Drowned.DAMAGE), "one swipe deals %d" % Drowned.DAMAGE)
	_expect(game.hud.crosshair._damage.size() > 0, "the HUD shows where the hit came from")
	var held := game.player.weapons[game.player.current]
	held.ammo = 1
	game.hud._process(0.016)
	_expect(game.hud.prompt_label.text.begins_with("RECHARGER"), "low magazine prompts a reload")
	drowned.take_hit(10000.0, false, Vector3.FORWARD)


func _test_pause() -> void:
	_place_player(Vector3(6, 0.1, 8))
	var drowned := game.spawn_drowned(Vector3(6, 0.1, -4))
	drowned.global_position = Vector3(6, 0.1, -4)
	await _frames(30)
	paused = true
	var frozen := drowned.global_position
	await _frames(30)
	_expect(drowned.global_position.distance_to(frozen) < 0.001, "pause freezes the Drowned")
	paused = false
	await _frames(30)
	_expect(drowned.global_position.distance_to(frozen) > 0.05, "they move again after pause")


## Playtest: "hard to know how to change weapons". Wheel, quick-swap key and
## the HUD list (held weapon bright) must all work.
func _test_weapon_switch() -> void:
	var player := game.player
	await _frames(60)
	var start := player.current
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	player.handle_action(wheel)
	_expect(player.current != start, "mouse wheel switches weapon")
	game.hud._process(0.016)
	_expect(not game.hud.switch_hint.visible, "the switch hint hides once the player has switched")
	var slots := game.hud._slot_labels
	_expect(slots.size() == player.weapons.size() and slots[player.current].modulate.a > 0.9 and slots[start].modulate.a < 0.5,
		"HUD lists the weapons and highlights the held one")
	await _frames(60)
	var swap := InputEventKey.new()
	swap.physical_keycode = KEY_Q
	swap.pressed = true
	player.handle_action(swap)
	_expect(player.current == start, "quick-swap key returns to the previous weapon")
	_expect(GameSettings.controls_text().contains("Molette"), "pause and title screens list the switch controls")
	Input.action_press("controls")
	game.hud._process(0.016)
	_expect(game.hud.controls_card.visible, "holding Tab in game shows the key card")
	Input.action_release("controls")
	game.hud._process(0.016)
	_expect(not game.hud.controls_card.visible, "releasing Tab hides it")


func _test_ammo_pickup() -> void:
	var rifle := game.player.weapons[1]
	rifle.reserve = 0
	_place_player(Vector3(0, 0.1, 8))
	var pickup := game.drop_ammo("box", Vector3(0, 0, 5))
	await _frames(10)
	_expect(is_instance_valid(pickup) and rifle.reserve == 0, "an ammo box waits on the ground")
	_place_player(Vector3(0, 0.1, 5.3))
	await _frames(10)
	_expect(not is_instance_valid(pickup) and rifle.reserve == rifle.data.mag, "walking over it adds a magazine (%d)" % rifle.reserve)
	_expect(game.hud.pickup_label.text.contains("MUNITIONS"), "the HUD confirms the pickup")
	for weapon in game.player.weapons:
		weapon.reserve = weapon.data.reserve
	var spare := game.drop_ammo("box", Vector3(0, 0, 5))
	await _frames(10)
	_expect(is_instance_valid(spare), "a full player leaves the box for later")
	spare.queue_free()


## Zone 2: the quay gate is solid until bought, opens for its price, and the
## quay's sea edge holds the player like the breaches do.
func _test_quay_door() -> void:
	var door := game.arena.quay_door
	var player := game.player
	_place_player(Vector3(13.5, 0.1, QuayZone.GATE_Z))
	player.points = 0
	await _frames(4)
	_expect(door.can_reach(player.global_position) and game.hud.interact_label.text.contains("Le Quai"), "near the gate, the HUD shows its price")
	_expect(not game.shop.try_open(door) and not door.is_open, "without enough points the gate stays shut")
	player._yaw = -PI / 2.0
	player.input_enabled = false
	for i in 120:
		player.velocity.x = Player.SPRINT
		player.velocity.z = 0.0
		player.move_and_slide()
		await physics_frame
	_expect(player.global_position.x < StationArena.HALF, "the closed gate blocks the player (x = %.2f)" % player.global_position.x)
	player.points = Economy.DOOR_QUAY + 40
	_expect(game.shop.try_open(door) and door.is_open and player.points == 40, "paying %d points opens the gate" % Economy.DOOR_QUAY)
	await _rebaked()
	_place_player(Vector3(13.5, 0.1, QuayZone.GATE_Z))
	for i in 150:
		player.velocity.x = Player.SPRINT
		player.velocity.z = 0.0
		player.move_and_slide()
		await physics_frame
	_expect(player.global_position.x > 18.0, "through the open gate onto the quay (x = %.2f)" % player.global_position.x)
	_place_player(Vector3(29.0, 0.1, -4.0))
	for i in 180:
		player.velocity.x = Player.SPRINT
		player.velocity.z = 0.0
		player.move_and_slide()
		await physics_frame
	_expect(player.global_position.x < QuayZone.EDGE + 0.5 and player.global_position.y > -0.5, "the sea edge holds the player (x = %.2f)" % player.global_position.x)
	player.input_enabled = true
	var map := game.arena.nav_region.get_navigation_map()
	var path := NavigationServer3D.map_get_path(map, QuayZone.LADDERS[0], Vector3(0, 0, 9), true)
	_expect(path.size() > 1 and path[path.size() - 1].distance_to(Vector3(0, 0, 9)) < 1.5, "Drowned climbing out at a ladder can reach the courtyard")


## Zone 4 (docs/BASSIN_PLAN.md): doors, loops and levels, spawns that wait
## for the doors, the tide in the pit, the sluice trap, the Sel de Fosse.
func _test_basin() -> void:
	var basin := game.arena.basin
	var player := game.player
	var rng := RandomNumberGenerator.new()
	var picked_inside := false
	for k in 40:
		picked_inside = picked_inside or BasinZone.SPAWNS.has(game.arena.pick_spawn(Vector3(24, 1.6, -10), rng))
	_expect(not basin.is_open() and not picked_inside, "closed basin: no Drowned come in through it")
	_place_player(Vector3(BasinZone.COURT_DOOR_X, 0.1, -14.5))
	player.points = Economy.DOOR_BASIN
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Le Bassin"), "the courtyard's watertight door shows its price")
	_expect(game.shop.try_open(basin.court_door) and basin.is_open() and player.points == 0, "one watertight door opens the basin")
	await _rebaked()
	var map := game.arena.nav_region.get_navigation_map()
	var floor_spot := Vector3(25.0, BasinZone.FLOOR_Y, -30.5)
	for target: Vector3 in [floor_spot, Vector3(33.5, BasinZone.ROOF_TOP, -37.5), Vector3(14.0, 0.0, -38.0), Vector3(33.0, 0.0, -24.0)]:
		var path := NavigationServer3D.map_get_path(map, Vector3(0, 0, 9), target, true)
		_expect(path.size() > 1 and path[path.size() - 1].distance_to(target) < 1.0, "Drowned path from the courtyard to %s" % str(target))
	var from_channel := NavigationServer3D.map_get_path(map, BasinZone.SPAWNS[0], Vector3(0, 0, 9), true)
	_expect(from_channel.size() > 1 and from_channel[from_channel.size() - 1].distance_to(Vector3(0, 0, 9)) < 1.0, "Drowned climbing over the lock gate reach the courtyard")
	picked_inside = false
	for k in 40:
		picked_inside = picked_inside or BasinZone.SPAWNS.has(game.arena.pick_spawn(Vector3(33.5, 1.6, -37.5), rng))
	_expect(picked_inside, "open basin: its own entries feed it")
	# The player walks down the slipway into the pit and climbs out by the stair.
	basin.set_tide(false)
	basin.water_y = BasinZone.WATER_LOW
	_place_player(Vector3(21.6, 0.2, -21.6))
	player._yaw = 0.0
	player._pitch = 0.0
	Input.action_press("move_forward")
	await _frames(150)
	Input.action_release("move_forward")
	_expect(player.global_position.y < BasinZone.FLOOR_Y + 0.4, "down the slipway to the floor of the pit (y=%.1f)" % player.global_position.y)
	_place_player(Vector3(26.5, BasinZone.FLOOR_Y + 0.2, -32.3))
	player._yaw = PI / 2.0
	Input.action_press("move_forward")
	for k in 360:
		await physics_frame
		if player.global_position.x < BasinZone.PIT_X0 - 0.5:
			break
	Input.action_release("move_forward")
	_expect(player.global_position.y > -0.2, "up the stone stair back to the quay (y=%.1f)" % player.global_position.y)
	# Spring tide: the pit floods and the player wades at half speed.
	basin.set_tide(true)
	basin.water_y = BasinZone.WATER_HIGH
	_place_player(Vector3(25.0, BasinZone.FLOOR_Y + 0.1, -24.0))
	await _frames(4)
	_expect(player.speed_scale < 0.6, "in the flooded pit the player wades (x%.2f)" % player.speed_scale)
	basin.set_tide(false)
	basin.water_y = BasinZone.WATER_LOW
	_place_player(Vector3(14.0, 0.1, -30.0))
	await _frames(4)
	_expect(player.speed_scale == 1.0, "on the quays, full speed")
	# The sluice: needs the power, costs points, drowns what is in the pit.
	game.arena.lab.set_power(true)
	for station: RemedyStation in game.arena.remedies:
		station.set_powered(true)
	_place_player(Vector3(BasinZone.SLUICE.x, 0.1, BasinZone.SLUICE.z + 1.0))
	player.points = Economy.SLUICE
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("vanne"), "the sluice wheel offers the trap (%s)" % game.hud.interact_label.text)
	var victim := game.spawn_drowned(floor_spot)
	victim.global_position = floor_spot + Vector3(0, 0.2, 0)
	await _frames(10)
	_expect(game.shop.try_flush() and player.points == 0, "the flushing sluice is bought")
	await _frames(240)
	_expect(not is_instance_valid(victim) or victim.dead, "the torrent drowns a Drowned in the pit")
	_expect(not game.shop.try_flush(), "the sluice needs time to fill again")
	# Sel de Fosse in the lock-keeper's house.
	_place_player(BasinZone.SEL_AT + Vector3(-1.2, 0.1, 0))
	player.points = Economy.SEL
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Sel de Fosse"), "the Sel de Fosse is sold in the lock-keeper's house")
	_expect(game.shop.try_drink(basin.sel) and player.regen_delay < Player.REGEN_DELAY and player.sprint_speed > Player.SPRINT, "Sel de Fosse: health back sooner, faster sprint")
	var saved := game.snapshot()
	_expect((saved.doors as Array).has("basin_court"), "the save remembers the basin's door")
	_place_player(Vector3(0, 0.1, 9))
	await _frames(30)


## Zone 5: the dike's gate, the terrace loop round the lighthouse, the
## Rhum de l'Écluse that gets the player back up once.
func _test_dike() -> void:
	var dike := game.arena.dike
	var player := game.player
	var rng := RandomNumberGenerator.new()
	var picked := false
	for k in 40:
		picked = picked or DikeZone.SPAWNS.has(game.arena.pick_spawn(Vector3(30, 1.6, -38), rng))
	_expect(not picked, "closed dike: no Drowned come up from the lighthouse rocks")
	_place_player(Vector3(DikeZone.GATE_X, 0.1, -38.5))
	player.points = Economy.DOOR_DIKE
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("La Digue"), "the dike's gate shows its price")
	_expect(game.shop.try_open(dike.gate) and dike.is_open(), "the gate opens the way to the lighthouse")
	await _rebaked()
	var map := game.arena.nav_region.get_navigation_map()
	for target: Vector3 in [Vector3(34.0, 0.0, -53.0), Vector3(39.0, 0.0, -48.0), Vector3(34.0, 0.0, -43.3)]:
		var path := NavigationServer3D.map_get_path(map, Vector3(0, 0, 9), target, true)
		_expect(path.size() > 1 and path[path.size() - 1].distance_to(target) < 1.0, "Drowned path round the lighthouse to %s" % str(target))
	_place_player(DikeZone.RHUM_AT + Vector3(0, 0.1, 1.3))
	player.points = Economy.RHUM
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Rhum"), "the Rhum de l'Écluse is sold on the keeper's porch")
	_expect(game.shop.try_drink(dike.rhum), "the rum is drunk")
	player.take_damage(player.health + 50.0, player.global_position + Vector3.FORWARD)
	_expect(player.alive and player.health > 0.0 and not player.remedies.has("rhum"), "a killing blow: the rum gets the player back up, once")
	await _frames(200)
	player.health = player.max_health
	_place_player(Vector3(0, 0.1, 9))
	await _frames(30)


## Lot 6, the village (docs/BOURG_PLAN.md): the fort's gate, the spawn
## points that move from the glacis to the village, the Drowned's ways in
## (boarded garden gates, the shore, the slip), the Lambig's third weapon,
## the cannery's steam, the lifeboat house.
func _test_village() -> void:
	var arena := game.arena
	var player := game.player
	var rng := RandomNumberGenerator.new()
	var picked := false
	for k in 40:
		picked = picked or BourgZone.SPAWNS.has(arena.pick_spawn(Vector3(0, 1.6, 80), rng))
	_expect(not picked and arena.spawn_open(BourgZone.GLACIS_SPAWNS[0]), "shut village: no Drowned from its gardens, the glacis feeds the south breach")
	# Playtest 14: sky through a hole over the fort's gate, piers through the
	# wall walk, a post in the doorway, gaps round a narrow door.
	for id: String in ["quay", "lab", "fort", "cannery_shutter"]:
		var door: PaidDoor = arena.doors[id]
		if door.is_open:
			continue
		var opening := (door._shape.shape as BoxShape3D).size
		var seen := PaidDoor.bounds(door._visual).size * door._visual.scale
		_expect(seen.x >= opening.x * 0.97 and seen.y >= opening.y * 0.97, "the %s door fills its opening (%.2f x %.2f in %.2f x %.2f)" % [id, seen.x, seen.y, opening.x, opening.y])
	var space := arena.get_world_3d().direct_space_state
	var above := PhysicsRayQueryParameters3D.create(Vector3(BourgZone.GATE_X, BourgZone.GATE_HEIGHT + 0.3, StationArena.HALF - 2.0), Vector3(BourgZone.GATE_X, BourgZone.GATE_HEIGHT + 0.3, StationArena.HALF + 2.0), StationArena.LAYER_WORLD)
	_expect(not space.intersect_ray(above).is_empty(), "the wall is closed above the fort's gate")
	for y: float in [Dressing.RAMPART_Y + 0.3, Dressing.RAMPART_Y + 1.6]:
		for z: float in [Dressing.RAMPART_Z0 + 0.3, Dressing.RAMPART_Z1 - 0.1]:
			var along := PhysicsRayQueryParameters3D.create(Vector3(Dressing.RAMPART_X0 + 0.3, y, z), Vector3(Dressing.RAMPART_X1 - 0.3, y, z), StationArena.LAYER_WORLD)
			var hit := space.intersect_ray(along)
			_expect(hit.is_empty(), "nothing stands in the wall walk (y %.1f, z %.1f)%s" % [y, z, "" if hit.is_empty() else " : hit at %s" % str(hit.position)])
	_place_player(Vector3(BourgZone.GATE_X, 0.1, StationArena.HALF - 1.6))
	player.points = Economy.DOOR_FORT
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Le Bourg"), "the fort's gate shows its price")
	_expect(game.shop.try_open(arena.bourg.gate) and arena.bourg.is_open(), "the fort's gate opens the village")
	_expect(not arena.spawn_open(BourgZone.GLACIS_SPAWNS[0]) and arena.spawn_open(BourgZone.SPAWNS[0]), "the Drowned now come from the village's gardens, not the glacis")
	await _frames(100)
	for x: float in [BourgZone.GATE_X - BourgZone.GATE_WIDTH / 2.0 + 0.35, BourgZone.GATE_X, BourgZone.GATE_X + BourgZone.GATE_WIDTH / 2.0 - 0.35]:
		for y: float in [0.3, 1.2, 2.0]:
			var through := PhysicsRayQueryParameters3D.create(Vector3(x, y, StationArena.HALF - 3.0), Vector3(x, y, StationArena.HALF + 3.0), StationArena.LAYER_WORLD)
			_expect(space.intersect_ray(through).is_empty(), "the open fort gate is clear at x %.2f, y %.1f" % [x, y])
	for door: PaidDoor in [arena.enclos.arch, arena.cannery.shutter, arena.abri.glacis_gate]:
		player.points = door.cost
		_expect(game.shop.try_open(door), "%s opens (%d)" % [door.zone_name, door.cost])
	_expect(arena.enclos.is_open() and arena.cannery.is_open() and arena.abri.is_open(), "the parish close, the cannery and the lifeboat house are open")
	await _rebaked()
	var map := arena.nav_region.get_navigation_map()
	for spec: Array in [[BourgZone.SPAWNS[0], BourgZone.CALVARY + Vector3(0, 0, -4)], [EnclosZone.SPAWNS[0], Vector3(35.0, 0, 86.0)],
			[CanneryZone.SPAWNS[0], Vector3(-48.0, 0, 78.0)], [AbriZone.SPAWNS[0], Vector3(53.0, 0, 33.0)],
			[Vector3(0, 0, 9), BourgZone.CALVARY + Vector3(0, 0, -4)]]:
		var path := NavigationServer3D.map_get_path(map, spec[0], spec[1], true)
		_expect(path.size() > 1 and path[path.size() - 1].distance_to(spec[1]) < 1.0, "Drowned path from %s to %s" % [str(spec[0]), str(spec[1])])
	# Set dressing (BourgDressing): never in the way. The loop round the
	# calvary stays walkable all round, the road from the gate reaches the
	# café's door and the two boarded garden gates.
	var ring := 0
	for k in 16:
		var p := BourgZone.CALVARY + Vector3(3.7, 0, 0).rotated(Vector3.UP, TAU * k / 16.0)
		var near := NavigationServer3D.map_get_closest_point(map, p)
		if Vector2(near.x - p.x, near.z - p.z).length() < 0.3 and absf(near.y - p.y) < 0.6:
			ring += 1
	_expect(ring == 16, "the loop round the calvary is clear all round (%d/16 points on the navmesh)" % ring)
	for goal: Vector3 in [Vector3(BourgZone.CAFE_DOOR_X, 0, BourgZone.SQUARE_S - 1.2), BourgZone.GARDEN_GATES[0] + Vector3(0, 0, -1.6), BourgZone.GARDEN_GATES[1] + Vector3(0, 0, -1.6)]:
		var route := NavigationServer3D.map_get_path(map, Vector3(BourgZone.GATE_X, 0, 24.0), goal, true)
		_expect(route.size() > 1 and route[route.size() - 1].distance_to(goal) < 0.6, "from the fort's gate to %s past the dressing" % str(goal))
	var named := {}
	var fires := 0
	for node: Node in arena.find_children("*", "", true, false):
		for part: String in ["Wires", "Debris", "Notice", "PaintedAd"]:
			if String(node.name).contains(part):
				named[part] = int(named.get(part, 0)) + 1
		if node is Brazier:
			fires += 1
	_expect(named.has("Wires") and named.has("Debris") and int(named.get("Notice", 0)) >= 5 and int(named.get("PaintedAd", 0)) == 2, "the village is dressed: wires, debris, notices, painted adverts (%s)" % str(named))
	_expect(fires >= 8, "braziers and lantern flames burn in the village (%d)" % fires)
	# The Lambig: a third weapon (the inventory is put back afterwards).
	var kept := player.weapons.duplicate()
	var held := player.current
	game.restore_power()
	_place_player(BourgZone.LAMBIG_AT + Vector3(0.8, 0.1, -1.6))
	player.points = Economy.LAMBIG
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Lambig"), "the Lambig de l'Aïeul is sold at the end of the bar")
	_expect(game.shop.try_drink(arena.bourg.lambig) and player.max_weapons == 3, "the Lambig is drunk: three weapons carried")
	for id: String in ["pistol", "rifle", "shotgun"]:
		player.give_weapon(id)
	player.give_weapon("smg")
	_expect(player.weapons.size() == 3, "a third weapon goes in a third hand, a fourth replaces the one held")
	player.weapons.assign(kept)
	player.current = held
	player.max_weapons = Player.MAX_WEAPONS
	player.remedies.erase("lambig")
	# The cannery's steam: the Drowned in the aisle are scalded, so is the player.
	_place_player(CanneryZone.VALVE + Vector3(0.6, 0.1, 0.8))
	player.points = Economy.STEAM
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("autoclaves"), "the autoclaves' valve shows its price")
	var victim := game.spawn_drowned(Vector3(-48.0, 0.1, 80.0))
	victim.global_position = Vector3(-48.0, 0.1, 80.0)
	victim.hold()
	_expect(game.shop.try_steam() and arena.cannery.steaming > 0.0, "the valve lets the steam out")
	await _frames(150)
	_expect(victim.dead, "a Drowned in the aisle is scalded to death")
	var before := player.health
	_place_player(Vector3(-48.0, 0.1, 74.0))
	await _frames(30)
	_expect(player.health < before, "the steam burns the player too (%.0f -> %.0f)" % [before, player.health])
	arena.cannery.steaming = 0.0
	arena.cannery.update(0.0)
	player.health = player.max_health
	await _test_wax_crosses()
	await _test_job_quest()
	await _test_relief_quest()
	_place_player(Vector3(0, 0.1, 9))
	await _frames(30)


## "Les absents": each wax cross lies on a real surface the player can walk
## to; laid at the ossuary they give their names, all six a second chance
## every round; the state goes in the save.
func _test_wax_crosses() -> void:
	var crosses := game.crosses
	var space := game.arena.get_world_3d().direct_space_state
	var map := game.arena.nav_region.get_navigation_map()
	for i in WaxCrosses.ABSENTS.size():
		var p: Vector3 = WaxCrosses.ABSENTS[i][2]
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p - Vector3(0, 1.0, 0), StationArena.LAYER_WORLD)
		var hit := space.intersect_ray(ray)
		var near := NavigationServer3D.map_get_closest_point(map, Vector3(p.x, 0.0, p.z))
		_expect(not hit.is_empty() and absf(hit.position.y - p.y) < 0.15 and Vector2(near.x - p.x, near.z - p.z).length() < 1.5,
			"the cross of %s lies on something, within reach" % WaxCrosses.ABSENTS[i][0])
	_place_player(WaxCrosses.ABSENTS[0][2] + Vector3(0.6, 0.1, 0.6))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("croix de cire"), "a wax cross can be picked up")
	game.pick_cross(0)
	for i in range(1, WaxCrosses.ABSENTS.size()):
		crosses.pick(i)
	_expect(crosses.carried.size() == 6 and not crosses.pick(0), "six crosses carried, none twice")
	_place_player(EnclosZone.OSSUARY + Vector3(0, 0.1, 2.2))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Déposer"), "at the ossuary, the crosses are laid")
	game.lay_crosses()
	_expect(crosses.is_done() and game.hud.note_panel.visible and game.hud._note_text.text.contains("Yann Calvez"), "their names and stories are read at the ossuary")
	_expect(game.player.blessed and game.achievements.done.has("ABSENTS"), "all six: the last sacrament of the sea, and the achievement")
	game.player.take_damage(game.player.health + 50.0, game.player.global_position + Vector3.FORWARD)
	_expect(game.player.alive and not game.player.blessing_ready, "a killing blow: the absent get the player back up")
	await _frames(10)
	_expect(game.hud.note_panel.visible, "the ossuary's page stays open while the player stands there")
	var saved: Dictionary = game.snapshot()
	_expect((saved.crosses.laid as Array).size() == 6 and not SaveGame.validate(saved).is_empty(), "the crosses go in the save")
	await _frames(200)
	_place_player(Vector3(0, 0.1, 9))
	await _frames(4)
	_expect(not game.hud.note_panel.visible, "the page closes when leaving the ossuary")
	game.player.blessed = false
	game.player.blessing_ready = false
	game.player.health = game.player.max_health


## "Les feux de Job": he calls out in the village; three cold fires and
## Yves's lantern, lit with the cannery's oil; a lit fire slows the
## Drowned by it; his book at the lifeboat house; his punt rows away over
## open water; the state goes in the save and his lines in the notebook.
func _test_job_quest() -> void:
	var job := game.job
	var space := game.arena.get_world_3d().direct_space_state
	var map := game.arena.nav_region.get_navigation_map()
	_expect(job.fires.size() == 3 and not job.fires.has(null) and job.lantern != null, "Job's three fires and Yves's lantern are found")
	var cold := true
	for fire in job.fires:
		cold = cold and not fire.lit and not fire.light.visible
	_expect(cold and not job.lantern.lit, "they start cold")
	for at: Vector3 in JobQuest.FIRES + [JobQuest.CAN_AT, JobQuest.CORNER]:
		var near := NavigationServer3D.map_get_closest_point(map, at)
		_expect(Vector2(near.x - at.x, near.z - at.z).length() < 1.6, "%s is within reach of the walkable ground" % at)
	_place_player(Vector3(3.0, 0.1, 40.0))
	await _frames(4)
	_expect(job.stage >= JobQuest.MET and job.heard.has("meet"), "entering the village, Job calls out")
	_place_player(JobQuest.FIRES[1] + Vector3(1.0, 0.1, 0.8))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("pétrole"), "a cold fire asks for lamp oil")
	_place_player(JobQuest.CAN_AT + Vector3(0.9, 0.1, 0.6))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("bidon"), "the oil can is by the boiler")
	job.take_can()
	_expect(job.fuel and not job.can.visible and job.stage == JobQuest.FUEL, "the can is carried")
	for i in JobQuest.FIRES.size():
		_place_player(JobQuest.FIRES[i] + Vector3(1.0, 0.1, 0.8))
		await _frames(4)
		_expect(game.hud.interact_label.text.contains("Rallumer"), "fire %d can be lit again" % i)
		job.light_fire(i)
	var all_lit := true
	for fire in job.fires:
		all_lit = all_lit and fire.lit and fire.light.visible
	_expect(all_lit and job.stage == JobQuest.LANTERN and job.heard.has("fire3"), "the three fires burn; he speaks of Yves's lantern")
	var slow := game.spawn_drowned(JobQuest.FIRES[1] + Vector3(1.5, 0.1, 0.0))
	slow.global_position = JobQuest.FIRES[1] + Vector3(1.5, 0.1, 0.0)
	slow.hold()
	await _frames(3)
	_expect(slow.fire_slow > 0.0, "a Drowned by a lit fire hesitates")
	slow.take_hit(99999.0, false, Vector3.FORWARD)
	_place_player(BourgZone.CALVARY + Vector3(1.6, 0.1, -2.9))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Yves"), "Yves's lantern can be lit from the foot of the calvary")
	job.light_lantern()
	_expect(job.lantern.lit and job.stage == JobQuest.BOOK, "the lantern burns; his book is at the lifeboat house")
	_place_player(Vector3(JobQuest.BOOK_AT.x + 0.9, 0.1, JobQuest.BOOK_AT.z + 0.2))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Job Le Bihan"), "his book can be read in his corner")
	job.read_book()
	_expect(job.stage == JobQuest.DONE and game.hud.note_panel.visible and game.achievements.done.has("JOB"), "the book is read: the achievement")
	_expect(job.boat != null and job.boat.global_position.y < -0.5, "his punt is on the water")
	var reef := await _aground([Vector3(46.0, -1.25, -30.0), Vector3(46.0, -1.25, -31.0)])
	_expect(not reef.is_empty(), "the probe sees the reef's rocks (the old way ran over them at x = 46, z = -30)")
	var wet := await _aground(JobQuest.ROW)
	_expect(wet.is_empty(), "the punt's way to the lighthouse crosses no land nor reef %s" % ", ".join(wet.slice(0, 5)))
	var pages: Array = job.journal()
	_expect(pages.size() == 6, "his five lines and his book go in the notebook (%d)" % pages.size())
	var saved: Dictionary = game.snapshot()
	_expect(int(saved.job.stage) == JobQuest.DONE and (saved.job.lit as Array).size() == 3 and not SaveGame.validate(saved).is_empty(), "Job's quest goes in the save")
	game.hud.hide_note()


## Points along a boat's way (both gunwales, every tenth of each leg) that
## touch land: the station's colliders, or the coast's rocks, which have
## none in game (Coast): they get a temporary one here, on a layer of
## their own, freed afterwards.
func _aground(way: Array) -> Array[String]:
	var temporary: Array[Node] = []
	for node in game.arena.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var path := String(mesh.get_path()).to_lower()
		if mesh.mesh != null and (path.contains("coast_") or path.contains("rocks")):
			mesh.create_trimesh_collision()
			for child in mesh.get_children():
				if child is StaticBody3D:
					(child as StaticBody3D).collision_layer = REEF_LAYER
					temporary.append(child)
	for k in 2:
		await physics_frame
	var space := game.arena.get_world_3d().direct_space_state
	var hits: Array[String] = []
	for k in way.size() - 1:
		for step in 11:
			var p := (way[k] as Vector3).lerp(way[k + 1], step / 10.0)
			var along := ((way[k + 1] as Vector3) - (way[k] as Vector3)).normalized()
			var across := along.cross(Vector3.UP)
			for side: float in [-1.0, 1.0]:
				for end: float in [-1.0, 0.0, 1.0]:
					var q := p + across * side * 0.7 + along * end * 1.7
					var ray := PhysicsRayQueryParameters3D.create(q + Vector3(0, 6.0, 0), q + Vector3(0, -0.6, 0), StationArena.LAYER_WORLD | REEF_LAYER)
					var hit := space.intersect_ray(ray)
					if not hit.is_empty():
						hits.append("%s (%s)" % [str(q.snapped(Vector3.ONE * 0.5)), (hit.collider as Node).get_parent().name])
	for body in temporary:
		body.free()
	return hits


## "La relève": Job's voice from the reef, the Bel-Espoir's lantern carried
## to the keeper's door, a tide held, the door opened a crack, Yves's log;
## the punt home with both of them, the terrace's fires, the save.
func _test_relief_quest() -> void:
	var relief := game.relief
	var job := game.job
	var space := game.arena.get_world_3d().direct_space_state
	game.arena.dike.gate.open()
	await _rebaked()
	job.moor_now()
	_expect(job.moored and not job.rowing and job.boat.global_position.distance_to(JobQuest.ROW[JobQuest.ROW.size() - 1]) < 0.1, "Job's punt lies beached at the reef, nobody aboard")
	var clear := true
	for at: Vector3 in DikeZone.SPAWNS:
		var probe := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.35
		probe.shape = ball
		probe.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.9, 0))
		probe.collision_mask = StationArena.LAYER_WORLD
		clear = clear and space.intersect_shape(probe).is_empty()
	_expect(clear, "the Drowned climb onto the terrace in the open, not inside the keeper's house")
	_expect(relief.stage == 0 and not relief.lantern.visible and not relief.fires[0].lit and not relief.fires[1].lit, "before: no lantern on the parapet, the terrace's fires cold")
	_place_player(Vector3(26.0, 0.1, -44.5))
	await _frames(4)
	_expect(relief.stage == ReliefQuest.CALLED and relief.heard.has("call") and relief.lantern.visible, "on the terrace, Job calls from the reef; his lantern is on the parapet")
	_place_player(ReliefQuest.DOORSTEP + Vector3(0, 0.1, 0.3))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("barrée"), "the keeper's door is barred")
	_place_player(Vector3(39.4, 0.1, -45.2))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Bel-Espoir"), "the lantern can be taken from the terrace")
	relief.take_lantern()
	_expect(relief.stage == ReliefQuest.CARRIED and not relief.lantern.visible, "the lantern is carried")
	_place_player(ReliefQuest.DOORSTEP + Vector3(0, 0.1, 0.3))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Poser"), "it can be set down at the door")
	var rounds := game.rounds
	var before := [rounds.number, rounds.intermission, rounds.to_spawn]
	rounds.number = maxi(rounds.number, 3)
	rounds.intermission = 0.0
	relief.set_lantern()
	_expect(relief.stage == ReliefQuest.HOLD and relief.heard.has("door") and relief.lantern_down.visible and relief.hold_round == rounds.number, "Yves answers; the round in progress must be held")
	await _frames(4)
	_expect(relief.stage == ReliefQuest.HOLD, "the door stays barred while the round goes on")
	rounds.to_spawn = 0
	rounds.intermission = 4.0
	await _frames(4)
	_expect(relief.stage == ReliefQuest.OPEN and relief.heard.has("open") and relief.log_book.visible, "at the low tide Yves draws the bar; his log on the doorstep")
	await create_timer(1.8).timeout
	_expect(absf(relief.door_pivot.rotation.y - ReliefQuest.DOOR_OPEN) < 0.02, "the door has swung out a crack")
	var tip := relief.door_pivot.global_transform * Vector3(-Lighthouse.DOOR_W, 0, 0)
	_expect(tip.z > ReliefQuest.DOOR.z + 0.2 and tip.distance_to(Vector3(ReliefQuest.LOG_AT.x, 0, ReliefQuest.LOG_AT.z) + Vector3(0, tip.y, 0)) > 0.25, "outwards, clear of the log (tip %s)" % str(tip.snapped(Vector3.ONE * 0.01)))
	var through := PhysicsRayQueryParameters3D.create(tip + Vector3(0.3, 0, 0.6), tip + Vector3(0.3, 0, -0.6), StationArena.LAYER_WORLD)
	_expect(not space.intersect_ray(through).is_empty(), "the open door is solid")
	rounds.number = before[0]
	rounds.intermission = before[1]
	rounds.to_spawn = before[2]
	_place_player(ReliefQuest.LOG_AT + Vector3(0.3, 0.1, 0.5))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Yves Le Bihan"), "his log can be read from the doorstep")
	relief.read_log()
	_expect(relief.stage == ReliefQuest.DONE and game.hud.note_panel.visible and game.achievements.done.has("RELIEF"), "the log is read: the achievement")
	_expect(relief.fires[0].lit and relief.fires[1].lit and not relief.lantern_down.visible, "the terrace's two fires burn; the lantern has gone")
	_expect(job.boat != null and job.rowing and not job.moored and job._passenger.visible, "the punt rows home with the two of them")
	var slow := game.spawn_drowned(ReliefQuest.TERRACE_FIRES[0] + Vector3(-1.5, 0.1, 0.0))
	slow.global_position = ReliefQuest.TERRACE_FIRES[0] + Vector3(-1.5, 0.1, 0.0)
	slow.hold()
	await _frames(3)
	_expect(slow.fire_slow > 0.0, "a Drowned climbing by a terrace fire hesitates")
	slow.take_hit(99999.0, false, Vector3.FORWARD)
	var map := game.arena.nav_region.get_navigation_map()
	var round_trip := NavigationServer3D.map_get_path(map, DikeZone.SPAWNS[0], DikeZone.SPAWNS[1], true)
	_expect(round_trip.size() > 1 and round_trip[round_trip.size() - 1].distance_to(DikeZone.SPAWNS[1]) < 0.8, "the fires leave the way round the tower open")
	_expect(game.arena.find_child("YvesBlanket", true, false) != null, "Yves's blanket and cap are by his father's mattress")
	var pages: Array = relief.journal()
	_expect(pages.size() == 5, "their four lines and Yves's log go in the notebook (%d)" % pages.size())
	var saved: Dictionary = game.snapshot()
	_expect(int(saved.relief.stage) == ReliefQuest.DONE and not SaveGame.validate(saved).is_empty(), "the relief goes in the save")
	relief.restore(saved.relief)
	_expect(job.home and job.boat.global_position.distance_to(JobQuest.ROW[0]) < 0.1 and not job.rowing, "from a save, the punt lies at the slip")
	game.hud.hide_note()


## The map grew at least four-fold with lot 6 (MapArea, every door open).
func _test_map_area() -> void:
	for door: PaidDoor in game.arena.doors.values():
		door.open()
	await _frames(4)
	game.arena.nav_region.bake_navigation_mesh(false)
	await _frames(4)
	var area := MapArea.measure(game.arena)
	_expect(float(area.total) >= 4.0 * MapArea.BEFORE_LOT_6, "the walkable map is %d m2, x%.2f the map before the village" % [roundi(area.total), area.total / MapArea.BEFORE_LOT_6])


## The lighthouse: climbed from the door to the lantern by its spiral
## stair; the Drowned's paths up to the landing and the gallery; the
## lantern's page and the lens only from up there.
## Playtest 17: the player walked through the stairs' rails and jumped
## from the wall walk over the fort's wall into the shut village; the
## Drowned hit through the lighthouse's stair and walls; some got stuck.
func _test_playtest_17() -> void:
	var player := game.player
	# Jumping at the fort's wall from the wall walk, again and again.
	var escaped: Array[String] = []
	for x: float in [-14.0, -7.0, 0.0, 6.0, 9.5]:
		_place_player(Vector3(x, Dressing.RAMPART_Y + 0.1, 15.0))
		player._yaw = PI
		Input.action_press("move_forward")
		for k in 150:
			if player.is_on_floor():
				player.velocity.y = Player.JUMP
			await physics_frame
		Input.action_release("move_forward")
		if player.global_position.z > StationArena.HALF - 0.2:
			escaped.append("x=%.0f -> %s" % [x, str(player.global_position.snapped(Vector3.ONE * 0.1))])
	_expect(escaped.is_empty(), "nobody jumps from the wall walk over the fort's wall %s" % ", ".join(escaped))
	# The wall walk's hand rail and the roof stair's rails hold the player.
	_place_player(Vector3(-2.0, Dressing.RAMPART_Y + 0.1, 14.6))
	player._yaw = 0.0
	Input.action_press("move_forward")
	await _frames(60)
	Input.action_release("move_forward")
	_expect(player.global_position.z > Dressing.RAMPART_Z0 - 0.1 and player.global_position.y > Dressing.RAMPART_Y - 0.3, "the wall walk's rail holds (at z = %.2f, y = %.2f)" % [player.global_position.z, player.global_position.y])
	var mid_z := (Dressing.STAIR_FOOT_Z + Dressing.STAIR_TOP_Z) / 2.0
	_place_player(Vector3(Dressing.STAIR_X, Dressing.ROOF_Y / 2.0 + 0.3, mid_z))
	player._yaw = PI / 2.0
	Input.action_press("move_forward")
	await _frames(60)
	Input.action_release("move_forward")
	_expect(player.global_position.x > Dressing.STAIR_X - 0.75 and player.global_position.y > 1.5, "the roof stair's rail holds (at x = %.2f, y = %.2f)" % [player.global_position.x, player.global_position.y])
	# A Drowned a turn below on the lighthouse's stair, or outside its wall,
	# cannot strike; one beside the player can.
	var a := Lighthouse.STAIR_START + 40.0 * Lighthouse.TREAD
	var lane := (Lighthouse.NEWEL_R + Lighthouse.INNER_R) / 2.0
	var up := Lighthouse._p(a, lane, Lighthouse.ramp_y(a) + 0.1)
	_place_player(up)
	await _frames(2)
	var below := game.spawn_drowned(up)
	below.global_position = Lighthouse._p(a - TAU, lane, Lighthouse.ramp_y(a - TAU) + 0.1)
	below.hold()
	below.target = player
	_expect(not below.can_strike(), "a Drowned one turn below on the stair cannot strike through it")
	below.global_position = Lighthouse._p(a - 2.0 * Lighthouse.TREAD, lane, Lighthouse.ramp_y(a - 2.0 * Lighthouse.TREAD) + 0.1)
	await _frames(2)
	_expect(below.can_strike(), "a Drowned two treads below strikes")
	# Inside the plinth by the door, the Drowned outside its wall.
	var inside := Lighthouse.AT + Lighthouse._dir(Lighthouse.DOOR_ANGLE - 0.5) * (Lighthouse.INNER_R - 0.35) + Vector3(0, 0.1, 0)
	_place_player(inside)
	below.global_position = Lighthouse.AT + Lighthouse._dir(Lighthouse.DOOR_ANGLE - 0.5) * (Lighthouse.PLINTH_R + 0.35) + Vector3(0, 0.1, 0)
	await _frames(2)
	_expect(not below.can_strike(), "nor from outside the tower's wall")
	below.take_hit(99999.0, false, Vector3.FORWARD)
	# A Drowned walled in where its path goes on comes back at an entry.
	var pen := Vector3(-11.0, 0.1, 6.0)
	var walls: Array[Node] = []
	for spec: Array in [[Vector3(2.4, 2.0, 0.3), Vector3(0, 1.0, -1.05)], [Vector3(2.4, 2.0, 0.3), Vector3(0, 1.0, 1.05)],
			[Vector3(0.3, 2.0, 2.4), Vector3(-1.05, 1.0, 0)], [Vector3(0.3, 2.0, 2.4), Vector3(1.05, 1.0, 0)]]:
		walls.append(game.arena.box(spec[0], pen + spec[1], "wall"))
	_place_player(Vector3(8.0, 0.1, 9.0))
	var penned := game.spawn_drowned(pen)
	penned.global_position = pen
	penned.speed = 1.5
	await _frames(4)
	var frames := 0
	while frames < 2400 and penned.global_position.distance_to(pen) < 3.0:
		frames += 1
		await physics_frame
	_expect(penned.global_position.distance_to(pen) > 3.0, "a stuck Drowned is moved to an entry (after %d frames)" % frames)
	_expect(game.telemetry.recent.any(func(line: String) -> bool: return line.contains("\"stuck\"")), "where it stuck goes in the session journal")
	penned.take_hit(99999.0, false, Vector3.FORWARD)
	for wall in walls:
		wall.queue_free()


func _test_lighthouse() -> void:
	var player := game.player
	var quest := game.quest
	var map := game.arena.nav_region.get_navigation_map()
	var outside := Lighthouse.AT + Lighthouse._dir(Lighthouse.DOOR_ANGLE) * 6.0
	var landing := Lighthouse._p(Lighthouse.stair_end() + Lighthouse.LANDING * 0.4, 1.3, Lighthouse.GALLERY_Y)
	var gallery := Lighthouse._p(Lighthouse.lantern_door() + PI, (Lighthouse.LANTERN_R + Lighthouse.RAIL_R) / 2.0, Lighthouse.GALLERY_Y)
	for target: Vector3 in [landing, gallery]:
		var path := NavigationServer3D.map_get_path(map, outside, target, true)
		_expect(path.size() > 1 and path[path.size() - 1].distance_to(target) < 0.8, "Drowned path up the tower's stair to %s" % str(target))
	# The player climbs: in by the door, round and round up the stair.
	_place_player(Lighthouse.AT + Lighthouse._dir(Lighthouse.DOOR_ANGLE) * 1.2 + Vector3(0, 0.1, 0))
	await _frames(4)
	var frames := 0
	while frames < 2400 and player.global_position.y < Lighthouse.GALLERY_Y - 0.2:
		var rel := player.global_position - Lighthouse.AT
		var angle := atan2(rel.x, rel.z)
		var radius := Vector2(rel.x, rel.z).length()
		var lane := (Lighthouse.NEWEL_R + Lighthouse.INNER_R) / 2.0
		var dir := (Vector3(cos(angle), 0, -sin(angle)) + Lighthouse._dir(angle) * (lane - radius) * 1.5).normalized()
		player.velocity.x = dir.x * Player.SPRINT
		player.velocity.z = dir.z * Player.SPRINT
		player.move_and_slide()
		frames += 1
		await physics_frame
	_expect(player.global_position.y > Lighthouse.GALLERY_Y - 0.3, "the stair climbs from the door to the lantern (y = %.1f after %d frames)" % [player.global_position.y, frames])
	_expect(Lighthouse.in_lantern(player.global_position), "the stair ends in the lantern room")
	_place_player(Lighthouse._p(Lighthouse.stair_end() + 0.35, 1.5, Lighthouse.GALLERY_Y + 0.1))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Livre de quart"), "the keeper's log is read in the lantern")
	_place_player(Lighthouse._p(Lighthouse.stair_end() + 0.35, 1.6, 0.1))
	await _frames(4)
	_expect(not game.hud.interact_label.text.contains("Livre de quart"), "not from the foot of the tower, 21 m below")
	var stage := quest.stage
	quest.stage = 5
	await _frames(2)
	_expect(not game.hud.interact_label.text.contains("lentille"), "the lens is not mounted from the ground")
	_place_player(Lighthouse._p(Lighthouse.lantern_door(), 1.2, Lighthouse.GALLERY_Y + 0.1))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("lentille"), "the spare lens goes on its pedestal in the lantern")
	quest.stage = stage
	# During the final, some Drowned climb the tower: on the far side of
	# the gallery, on the navigation mesh, with a way to the player.
	var climb := Lighthouse.climb_spawn(player.global_position)
	var closest := NavigationServer3D.map_get_closest_point(map, climb)
	_expect(climb.y > Lighthouse.GALLERY_Y and closest.distance_to(climb) < 0.6, "climbers come over the gallery's railing (%s)" % str(closest))
	var way := NavigationServer3D.map_get_path(map, climb, player.global_position, true)
	_expect(way.size() > 1 and way[way.size() - 1].distance_to(player.global_position) < 1.0, "from the gallery to the lens, through the lantern's door")
	_place_player(Vector3(0, 0.1, 9))
	await _frames(30)


## Every fifth round a fog night (faster Drowned, full crate at the end);
## the "Lame de fond" float sweeps every Drowned standing.
## A stand-in second player (co-op prep): anything with a position and "alive".
class StandIn extends Node3D:
	var alive := true


## Co-op prep: the Drowned choose their prey among the players; every
## Drowned and pickup has a stable id and a unique name.
func _test_players_and_ids() -> void:
	var player := game.player
	_place_player(Vector3(0, 0.1, 9))
	_expect(game.players.size() == 1 and game.players[0] == player, "the game keeps a list of players (one today)")
	var a := game.spawn_drowned(Vector3(-20, 0.2, 20))
	var b := game.spawn_drowned(Vector3(-20, 0.2, 20))
	var pickup := game.drop_ammo("box", Vector3(3, 0, 9))
	var ids: Array = [a.get_meta("entity_id"), b.get_meta("entity_id"), pickup.get_meta("entity_id")]
	_expect(ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2] and a.name == "Drowned_%d" % ids[0] and pickup.name == "Pickup_%d" % ids[2],
		"every Drowned and pickup gets its own id and name (%s, %s)" % [a.name, pickup.name])
	_expect(a.target == player, "with one player, the Drowned go for the player")
	var other := StandIn.new()
	game.add_child(other)
	other.global_position = a.global_position + Vector3(3, 0, 0)
	game.players.append(other)
	a._choose_target()
	_expect(a.target == other, "a second player closer to a Drowned becomes its prey")
	other.alive = false
	a._rethink = 0.0
	await _frames(3)
	_expect(a.target == player, "when that player is down, the Drowned turns back to the one standing")
	game.players.erase(other)
	other.queue_free()
	for d: Drowned in [a, b]:
		d.take_hit(100000.0, false, Vector3.FORWARD)
	pickup.queue_free()
	await _frames(3)


func _test_fog_night_and_wave() -> void:
	var player := game.player
	_place_player(Vector3(0, 0.1, 9))
	var round_before := game.round_number
	game.start_round(5)
	_expect(game.fog_night, "round 5 is a fog night")
	var drizzle := game.arena.drizzle
	_expect(drizzle.raining and drizzle.particles.emitting and drizzle.sound.playing, "fog night: the drizzle sets in (drops and rain sound)")
	_expect(drizzle.follow == player.camera and drizzle.particles.amount == Drizzle.AMOUNTS[GameSettings.quality], "the drops follow the camera, as many as the quality allows")
	_expect(drizzle.is_covered(LabZone.BREAKER + Vector3(0, 0.5, 0)) and not drizzle.is_covered(Vector3(0, 1.0, 9)), "under the lab roof it is dry, the courtyard is open to the sky")
	drizzle._process(10.0)
	_expect((game.arena.mats["yard"] as StandardMaterial3D).roughness < 1.0 and is_equal_approx((game.arena.mats["floor"] as StandardMaterial3D).roughness, 1.0), "the courtyard soaks, the lab floor stays dry")
	var fast := game.spawn_drowned(Vector3(0, 0.2, -23))
	var other := game.spawn_drowned(Vector3(8, 0.2, -22.5))
	_expect(fast.speed > RoundRules.drowned_speed(5, 1.0) * 1.2, "fog night: the Drowned walk faster (%.2f m/s)" % fast.speed)
	var points := player.points
	game.rounds.to_spawn = 0
	game.sweep_wave()
	await _frames(5)
	_expect(fast.dead and other.dead and player.points == points + Economy.WAVE_BOUNTY, "Lame de fond: every Drowned swept away, %d points" % Economy.WAVE_BOUNTY)
	var pickup := game.drop_ammo("wave", Vector3(2, 0, 9))
	_expect(pickup != null and pickup._useful(), "the glass float can always be picked up")
	pickup.queue_free()
	# The Guardian of the Fosse: big, tough, a bounty when he falls.
	var guardian := game.spawn_guardian(Vector3(0, 0.2, -23))
	await _frames(3)
	_expect(guardian.guardian and guardian.max_health >= RoundRules.drowned_health(5) * 10.0, "the Guardian is many times tougher (%d)" % guardian.max_health)
	var bounty := player.points
	guardian.take_hit(guardian.max_health + 1.0, false, Vector3.FORWARD)
	await _frames(3)
	_expect(player.points >= bounty + Economy.GUARDIAN_BOUNTY, "the Guardian pays a bounty when he falls")
	game.fog_night = false
	game.arena.set_fog_night(false)
	drizzle._process(Drizzle.SOAK_TIME + 6.0)
	_expect(not drizzle.particles.emitting and not drizzle.sound.playing and is_equal_approx((game.arena.mats["yard"] as StandardMaterial3D).roughness, 1.0), "dawn: the drizzle stops and the ground dries")
	game.round_number = round_before
	await _frames(30)


func _sprint(direction: Vector3, frames: int) -> void:
	for i in frames:
		game.player.velocity.x = direction.x * Player.SPRINT
		game.player.velocity.z = direction.z * Player.SPRINT
		game.player.move_and_slide()
		await physics_frame


## Zone 3 and quest step 1: shutter, breaker, remedies that need the power.
func _test_lab() -> void:
	var lab := game.arena.lab
	var player := game.player
	player.input_enabled = false
	player.points = 0
	_place_player(Vector3(-13.4, 0.1, LabZone.DOOR_Z))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Le Laboratoire"), "near the shutter, the HUD shows its price")
	await _sprint(Vector3.LEFT, 120)
	_expect(player.global_position.x > -StationArena.HALF, "the closed shutter blocks the player (x = %.2f)" % player.global_position.x)
	player.points = Economy.DOOR_LAB
	_expect(game.shop.try_open(lab.door) and player.points == 0, "paying %d points opens the shutter" % Economy.DOOR_LAB)
	await _frames(220)
	_place_player(Vector3(-13.4, 0.1, LabZone.DOOR_Z))
	await _sprint(Vector3.LEFT, 150)
	_expect(player.global_position.x < -18.0, "through the shutter into the tank room (x = %.2f)" % player.global_position.x)
	player.points = 5000
	_expect(not game.shop.try_drink(lab.tonique), "no remedy without the power")
	_place_player(LabZone.BREAKER + Vector3(0, 0.1, 1.2))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("disjoncteur"), "the breaker offers to restore the power")
	game.restore_power()
	_expect(lab.powered and lab._clinic_lights[0].light_energy > 1.0, "the breaker brings the power back")
	_expect(game.shop.try_drink(lab.tonique) and is_equal_approx(player.max_health, Economy.TONIQUE_HEALTH), "Tonique du Marin raises health to %d" % Economy.TONIQUE_HEALTH)
	_expect(game.shop.try_drink(game.arena.cafe) and is_equal_approx(player.weapons[0].reload_time(), player.weapons[0].data.reload * Economy.CAFE_RELOAD), "Café de Quart speeds reloads up")
	_expect(not game.shop.try_drink(lab.tonique), "a remedy is drunk only once")
	_place_player(Vector3(-20.0, 0.1, 5.0))
	await _sprint(Vector3.LEFT, 200)
	_expect(player.global_position.x > LabZone.X0 + 0.2, "the lab's outer wall holds (x = %.2f)" % player.global_position.x)
	player.input_enabled = true
	var map := game.arena.nav_region.get_navigation_map()
	var outside := Vector3(LabZone.OUTSIDE_X, 0.2, 8)
	var path := NavigationServer3D.map_get_path(map, outside, Vector3(0, 0, 9), true)
	_expect(path.size() > 1 and path[path.size() - 1].distance_to(Vector3(0, 0, 9)) < 1.5, "Drowned from the cliff path reach the courtyard through the lab windows")
	# Playtest: spawns "between two rooms". Spawns are at the edges, hidden
	# from the player and never close, wherever the player stands.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var fair := true
	for stand: Vector3 in [Vector3(0, 0.1, 9), Vector3(24, 0.1, -2), Vector3(-24, 0.1, 6), Vector3(-24, 0.1, -8)]:
		_place_player(stand)
		await _frames(2)
		var eye := player.camera.global_position
		for i in 12:
			var at := game.arena.pick_spawn(eye, rng)
			var seen := game.arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at + Vector3(0, 1.4, 0), 1)).is_empty()
			if seen or Vector2(at.x - eye.x, at.z - eye.z).length() < StationArena.SPAWN_MIN_DISTANCE:
				fair = false
				print("TEST unfair spawn %s for player at %s" % [at, stand])
	_expect(fair, "spawns stay hidden and at least %d m away, from four places in three zones" % StationArena.SPAWN_MIN_DISTANCE)


## Lot 2: wall racks sell the weapon, then its ammunition at half price;
## with two weapons in hand a purchase replaces the one held.
func _test_wall_buys() -> void:
	var player := game.player
	var shotgun_rack: WallBuy = null
	for rack in game.arena.wall_buys:
		if rack.weapon_id == "shotgun" and shotgun_rack == null:
			shotgun_rack = rack
	_expect(game.arena.wall_buys.size() == 6 and shotgun_rack != null, "six weapon racks (three in the station, café, cannery, lifeboat house)")
	_place_player(shotgun_rack.global_position + Vector3(0, -1.35, 1.2))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Fusil de chasse"), "near a rack, the HUD shows the weapon and price")
	player.points = 0
	_expect(not game.shop.try_buy(shotgun_rack), "no weapon without the points")
	player.points = Economy.WALL_SHOTGUN
	var held_before := player.weapons[player.current].data.id
	_expect(game.shop.try_buy(shotgun_rack) and player.owns("shotgun") and not player.owns(held_before) and player.weapons.size() == 2,
		"with two weapons, the shotgun replaces the one held (%s)" % held_before)
	var shotgun := player.weapons[player.current]
	shotgun.reserve = 0
	player.points = Economy.WALL_SHOTGUN
	_expect(game.shop.try_buy(shotgun_rack) and shotgun.reserve == shotgun.data.reserve and player.points == Economy.WALL_SHOTGUN - shotgun_rack.ammo_cost(),
		"buying it again refills ammunition at half price")
	# Point blank, one shotgun blast kills a round-1 Drowned and pays once.
	_place_player(Vector3(0, 0.1, 9))
	await _frames(4)
	var drowned := game.spawn_drowned(Vector3(0, 0.1, 7.2))
	drowned.global_position = Vector3(0, 0.1, 7.2)
	drowned.speed = 0.0
	drowned.hold()
	await _frames(6)
	_aim_at(drowned.global_position + Vector3(0, 0.9, 0))
	var before := player.points
	shotgun.ammo = shotgun.data.mag
	game.player._fire_one(shotgun, false)
	var paid := player.points - before
	_expect(drowned.dead and (paid == Economy.reward(true, false) or paid == Economy.reward(true, true)), "a point-blank shotgun blast kills and pays once (+%d)" % paid)


## The sea chest: pay, it spins, offers a weapon not in hand, gives it.
func _test_sea_chest() -> void:
	var chest := game.arena.sea_chest
	var player := game.player
	_place_player(chest.global_position + Vector3(0, 0.1, 1.6))
	await _frames(4)
	player.points = Economy.SEA_CHEST
	_expect(game.hud.interact_label.text.to_lower().contains("caisse de bord"), "near the chest, the HUD shows its price")
	_expect(game.shop.try_chest() and player.points == 0 and chest.state == SeaChest.State.SPINNING, "paying %d opens the sea chest" % Economy.SEA_CHEST)
	var held: Array = []
	for weapon in player.weapons:
		held.append(weapon.data.id)
	await _frames(int((SeaChest.SPIN_TIME + 0.3) * 120))
	_expect(chest.state == SeaChest.State.OFFERING and not held.has(chest.result), "it settles on a weapon not in hand (%s)" % chest.result)
	var drawn := chest.result
	_expect(game.shop.try_chest() and player.owns(drawn) and chest.state == SeaChest.State.CLOSED, "[E] takes the weapon from the chest")
	# After its last draw it sinks and rises in another open zone.
	var origin := chest.global_position
	chest.uses = SeaChest.MOVE_AFTER - 1
	player.points = Economy.SEA_CHEST
	game.shop.try_chest()
	await _frames(int((SeaChest.SPIN_TIME + 0.3) * 120))
	game.shop.try_chest()
	_expect(chest.state == SeaChest.State.MOVING, "after %d draws the chest sinks" % SeaChest.MOVE_AFTER)
	await _frames(400)
	var spot_open := false
	for spot: Array in chest.spots:
		if Vector2(spot[0].x, spot[0].z).distance_to(Vector2(chest.position.x, chest.position.z)) < 0.1:
			spot_open = spot[2] == null or (spot[2] as PaidDoor).is_open
	_expect(chest.state == SeaChest.State.CLOSED and chest.global_position.distance_to(origin) > 1.0 and spot_open,
		"and rises elsewhere, in an open zone (%s)" % chest.global_position)


## "Double prime": the medal doubles rewards, then wears off.
func _test_double_prime() -> void:
	var player := game.player
	_place_player(Vector3(0, 0.1, 9))
	var medal := game.drop_ammo("double", Vector3(0, 0, 8.4))
	await _frames(10)
	_expect(not is_instance_valid(medal) and player.point_scale == 2 and game.hud.bonus_label.text.begins_with("DOUBLE"), "the gold medal starts a Double prime")
	var drowned := game.spawn_drowned(Vector3(0, 0.1, 6))
	drowned.global_position = Vector3(0, 0.1, 6)
	drowned.hold()
	drowned.speed = 0.0
	await _frames(6)
	_aim_at(drowned.global_position + Vector3(0, 0.9, 0))
	var before := player.points
	player._fire_one(player.weapons[0], false)
	_expect(player.points - before == Economy.HIT * 2, "hits pay double (+%d)" % (player.points - before))
	game.double_time = 0.01
	await _frames(4)
	_expect(player.point_scale == 1 and game.hud.bonus_label.text.is_empty(), "the bonus wears off")
	drowned.take_hit(10000.0, false, Vector3.FORWARD)


## Tide bench: needs the power (restored earlier), upgrades once.
func _test_tide_bench() -> void:
	var player := game.player
	var bench := game.arena.lab.bench
	_place_player(bench.global_position + Vector3(-1.4, 0.1, 0))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Améliorer") or game.hud.interact_label.text.contains("amélioré"), "near the bench, the HUD offers the upgrade")
	var weapon := player.weapons[player.current]
	var base_damage := weapon.data.damage
	var base_mag := weapon.data.mag
	player.points = Economy.UPGRADE
	_expect(game.shop.try_upgrade() and player.points == 0, "paying %d upgrades the weapon held" % Economy.UPGRADE)
	_expect(is_equal_approx(weapon.data.damage, base_damage * Economy.UPGRADE_DAMAGE) and weapon.data.mag > base_mag and weapon.ammo == weapon.data.mag,
		"more damage, a bigger magazine, full ammo (%s)" % weapon.data.display_name)
	_expect(game.hud._slot_labels[player.current].text.to_lower().contains("grande marée"), "the HUD shows the new name")
	player.points = Economy.UPGRADE
	_expect(not game.shop.try_upgrade(), "a weapon is upgraded only once")


## Secret quest step 2 (power already back): a wrong set resets the
## sequence; I, II, III in order turns the lighthouse red.
func _test_radios() -> void:
	var radios := game.arena.radios
	var by_order := {}
	for radio in radios:
		by_order[radio.order] = radio
	_expect(radios.size() == 3 and game.quest_stage == 1, "three radio sets, quest at step 1 after the power")
	_place_player(by_order[1].global_position + Vector3(0, -1.0, 0) + by_order[1].global_basis.z * 1.2)
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("bouton"), "a radio offers to turn its knob")
	game.tune_radio(by_order[1])
	game.tune_radio(by_order[3])
	_expect(not by_order[1].tuned and game.quest_stage == 1, "a set out of order brings static and resets")
	for n in [1, 2, 3]:
		game.tune_radio(by_order[n])
	_expect(game.quest_stage == 2 and game.arena.lighthouse_beam.light_color.g < 0.3, "I, II, III in order: the lighthouse answers in red")


## Owner: "the quest took 5 minutes". The long quest, end to end, with
## its hints: pages and journal, the marked Drowned (only by the sea), the
## vial (only at spring tide), three shards (shot down, the right locker,
## where the lighthouse points), the harbour light, the final wave, the end.
func _test_quest_full() -> void:
	var quest := game.quest
	var player := game.player
	_expect(quest.notes.size() == 8, "eight typed pages hidden in the station")
	# Playtest 7: a page hung in a doorway, in mid-air. Each must touch a wall.
	var space := game.arena.get_world_3d().direct_space_state
	for note in quest.notes:
		var back := -note.global_basis.z
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(note.global_position - back * 0.05, note.global_position + back * 0.3))
		_expect(not hit.is_empty() and (hit.position - note.global_position).length() < 0.1, "page '%s' is pinned to a wall" % note.id)
	_place_player(quest.notes[1].global_position + quest.notes[1].global_basis.z * 1.0 + Vector3(0, -1.4, 0))
	await _frames(4)
	_expect(game.hud.interact_label.text.contains("Lire"), "a page offers to be read")
	quest.read(quest.notes[1])
	_expect(game.hud.note_panel.visible and quest.journal().size() == 1, "reading shows the page and files it in the journal")
	_place_player(Vector3(0, 0.1, 9))
	await _frames(4)
	_expect(not game.hud.note_panel.visible, "walking away puts the page away")
	# The marked Drowned: killed away from the sea, it comes back.
	quest.on_round(4)
	var marked := quest.marked
	_expect(is_instance_valid(marked) and marked.marked and marked.max_health > RoundRules.drowned_health(1), "after the radios, a marked Drowned walks (red eyes, tougher)")
	marked.global_position = Vector3(0, 0.1, 4)
	marked.take_hit(100000.0, false, Vector3.FORWARD)
	await _frames(4)
	_expect(quest.stage == 2 and not quest.has_vial, "killed away from the sea, it gives nothing")
	await _frames(800)
	quest.on_round(5)
	marked = quest.marked
	marked.hold()
	marked.global_position = Vector3(24.0, 0.1, 0.0)
	await _frames(2)
	marked.take_hit(100000.0, false, Vector3.FORWARD)
	await _frames(4)
	_place_player(Vector3(24.0, 0.1, 0.6))
	await _frames(10)
	_expect(quest.has_vial and quest.stage == 3, "killed on the quay, it leaves a vial")
	# The vial only takes at spring tide.
	game.round_number = 4
	quest.use_vial()
	_expect(quest.stage == 3 and quest.has_vial, "at low tide the bench stays cold")
	game.round_number = 6
	_expect(quest.is_spring_tide(6), "every third round is a spring tide")
	quest.use_vial()
	_expect(quest.stage == 4 and quest.shard_nodes.size() == 2, "at spring tide the vial wakes the bench: shards appear")
	# Shard on the net store's roof: shoot it down, pick it up.
	var roof: QuestShard = quest.shard_nodes[0]
	_place_player(Vector3(21.0, 0.1, 0.0))
	await _frames(4)
	_aim_at(roof.global_position)
	player._fire_one(player.weapons[0], false)
	await _frames(150)
	_place_player(Vector3(20.5, 0.1, 7.6))
	await _frames(4)
	_expect(roof.can_pick(player.global_position), "the roof shard falls when shot and can be picked up")
	quest.pick_shard(roof)
	quest.search(1)
	_expect(quest.shards.size() == 1, "the wrong locker is empty")
	quest.search(quest.RIGHT_CASIER)
	quest.pick_shard(quest.shard_nodes[1])
	_expect(quest.stage == 5 and quest.shards.size() == 3, "the right locker and the lighthouse's spot give the last shards")
	_expect(game.arena.lighthouse_beam.get_parent().has_meta("stopped"), "the lighthouse stops and points")
	quest.light_beacon()
	_expect(quest.stage == 6 and quest.final_left == QuestDirector.FINAL_WAVE, "the lens on the harbour light starts the final wave")
	for i in QuestDirector.FINAL_WAVE:
		quest.on_final_kill()
	_expect(quest.stage == QuestDirector.STAGE_DONE and game.menu.mode == "ending", "surviving it ends the quest (ending screen)")
	game.menu.close()
	paused = false


## Succès: earned by what the suite just played, counted across nights,
## saved and read back, secret ones masked, a ticket on screen, a menu page.
func _test_achievements() -> void:
	var ach := game.achievements
	_expect(not ach.persist, "tests never write the player's own achievements")
	var earned := true
	for id: String in ["DOOR_QUAY", "POWER", "DOOR_BASIN", "DOOR_DIKE", "LANTERN", "RHUM", "GUARDIAN", "WAVE", "RADIOS", "ENDING"]:
		if not ach.is_done(id):
			earned = false
			print("  not earned: %s" % id)
	_expect(earned, "playing unlocks them: doors, power, lighthouse, rum, Guardian, wave, quest")
	_expect(game.hud.achievement_label.text.begins_with("SUCCÈS"), "an unlock shows a ticket on screen")
	var path := "user://test_achievements.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var fresh := Achievements.new()
	fresh.path = path
	root.add_child(fresh)
	var masked := 0
	for line: String in fresh.describe():
		masked += 1 if line.begins_with("Succès secret") else 0
	_expect(masked == 4 and not "
".join(PackedStringArray(fresh.describe())).contains("lentille"), "secret achievements stay masked until earned")
	fresh.add("kills", 499)
	_expect(not fresh.is_done("KILLS_500") and fresh.progress("KILLS_500") == "499 / 500", "counters show their progress")
	fresh.add("kills")
	_expect(fresh.is_done("KILLS_500"), "the 500th Drowned unlocks Cinq cents à la mer")
	fresh.unlock("ROUND_5")
	fresh.save()
	var again := Achievements.new()
	again.path = path
	root.add_child(again)
	_expect(again.is_done("KILLS_500") and again.is_done("ROUND_5") and int(again.counters.get("kills", 0)) == 500, "achievements and counters are saved and read back")
	_expect(not again.unlock("ROUND_5"), "an achievement unlocks once")
	fresh.queue_free()
	again.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.menu.show_extras()
	var has_button := false
	for child in game.menu.buttons.get_children():
		has_button = has_button or (child is Button and (child as Button).text == "Succès")
	_expect(has_button, "Extras has a Succès page")
	# Vestiaire: an earned finish is worn on the held weapons only.
	_expect(Cosmetics.owned("scaphandrier", ach) and not Cosmetics.owned("balise", ach), "the Guardian's finish is earned; a pack's needs the store")
	var finish_before := GameSettings.finish
	game.show_locker()
	_expect(game.menu.mode == "locker" and game.menu.buttons.get_child_count() == Cosmetics.ids().size() + 1, "the Vestiaire lists every finish")
	var rack_material: Material = WeaponModels.palette().blued
	game.menu.finish_chosen.emit("scaphandrier")
	var held := game.player.viewmodel._finish_materials.get(rack_material) as StandardMaterial3D
	_expect(held != null and held.albedo_color.is_equal_approx(Cosmetics.spec("scaphandrier").metal), "the held weapons wear the brass finish")
	_expect((rack_material as StandardMaterial3D).albedo_color.is_equal_approx(Color(0.07, 0.075, 0.085)), "the racks on the walls keep their own steel")
	game.menu.finish_chosen.emit("balise")
	_expect(GameSettings.finish == "scaphandrier", "a pack's finish cannot be worn without owning the pack")
	GameSettings.finish = finish_before
	game.apply_settings()
	game.menu.show_achievements(ach.describe(), ach.done.size(), Achievements.LIST.size())
	_expect(game.menu.mode == "achievements" and game.menu.subtitle.text.contains("/ %d" % Achievements.LIST.size()), "the Succès page lists them all")
	# English: menus, banners, prompts, pages and achievements switch over.
	Lang.apply("en")
	game.menu.show_title()
	var english: PackedStringArray = []
	for b in game.menu.buttons.get_children():
		if b is Button:
			english.append((b as Button).atr((b as Button).text))
	_expect(english.has("Options") and (english.has("Play") or english.has("New game")) and english.has("Quit"), "the title menu in English (%s)" % ", ".join(english))
	_expect(Lang.t("Manche %d") % 3 == "Round 3" and game.prompt("[E]  Réarmer le disjoncteur") == "[E]  Reset the breaker", "banners and prompts in English")
	var untranslated: PackedStringArray = []
	for note in game.quest.notes:
		for text: String in [note.title, note.text]:
			if Lang.t(text) == text:
				untranslated.append(text.substr(0, 30))
	for id: String in Achievements.LIST:
		for text: String in [Achievements.LIST[id][0], Achievements.LIST[id][1]]:
			if Lang.t(text) == text and text != "Ultra":
				untranslated.append(text.substr(0, 30))
	for id: String in Cosmetics.ids():
		if Lang.t(Cosmetics.spec(id).title) == Cosmetics.spec(id).title:
			untranslated.append(Cosmetics.spec(id).title)
	for weapon in game.player.arsenal.values():
		if Lang.t(weapon.base_name) == weapon.base_name:
			untranslated.append(weapon.base_name)
	_expect(untranslated.is_empty(), "every page, achievement, finish and weapon has its English text (%s)" % ", ".join(untranslated))
	Lang.apply("fr")
	_expect(Lang.t("Manche %d") % 3 == "Manche 3", "and back to French")
	game.menu.close()
	paused = false



## Playtest 15: every action has a sound that fits it, the score follows
## the night, volumes are settings, and the opening film can be skipped
## and hands the camera back to the player.
func _test_sounds_music_film() -> void:
	for sound: String in ["upgrade", "door_wood", "gulp", "page", "hurt", "cork", "rustle", "shutter", "reload", "pickup"]:
		_expect(Sfx.get_stream(sound) != null, "the sound '%s' exists" % sound)
	var arena := game.arena
	_expect(arena.bourg.gate.sound == "door_wood" and arena.cannery.shutter.sound == "shutter" and arena.quay_door.sound == "gate",
		"an oak door creaks, a shutter rattles, an iron gate scrapes")
	var music := game.audio.music
	_expect(music.mood(3, 4, false, false) == "calm" and music.mood(3, 4, true, false) == "tense" and music.mood(14, 0, false, false) == "tense"
		and music.mood(3, 2, false, true) == "tense", "the score turns tense on fog nights, late rounds and with the Guardian")
	music.play("tense", 0.01)
	_expect(music.mood(3, 8, false, false) == "tense" and music.mood(3, 3, false, false) == "calm", "once tense, the score waits for the crowd to thin")
	music.play("calm", 0.01)
	var keep := [GameSettings.master_volume, GameSettings.music_volume]
	GameSettings.master_volume = 0.5
	GameSettings.music_volume = 0.0
	game.apply_settings()
	var bus := AudioServer.get_bus_index(MusicDirector.BUS)
	_expect(bus > 0 and absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.01 and AudioServer.get_bus_volume_db(bus) < -60.0,
		"Options > Son sets the master and music volumes")
	GameSettings.master_volume = keep[0]
	GameSettings.music_volume = keep[1]
	game.apply_settings()
	# The film: the night waits while it plays; a key skips it.
	var round_before := game.round_number
	game._start_film()
	_expect(game.film != null and game.player.process_mode == Node.PROCESS_MODE_DISABLED and not game.hud.visible, "the opening film holds the player and hides the HUD")
	await _frames(30)
	var cam := get_root().get_viewport().get_camera_3d()
	_expect(cam == game.film.camera, "the film films through its own camera")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_SPACE
	game.film._unhandled_input(key)
	await create_timer(1.2).timeout
	_expect(game.film == null and get_root().get_viewport().get_camera_3d() == game.player.camera and game.hud.visible
		and game.player.process_mode == Node.PROCESS_MODE_PAUSABLE and game.round_number == round_before, "a key skips the film back to the player's eyes")


## Playtest 15: "des incohérences": no piece of set dressing reaches into
## a doorway (a shelf stood in the cannery's west door, a life jacket hung
## in the lifeboat house's side door), and the dressed zones keep their
## Drowned paths from every gap to the heart of the zone.
func _test_dressing_clear() -> void:
	var arena := game.arena
	_expect(arena.doorways.size() >= 10, "every room's doorways are known (%d)" % arena.doorways.size())
	var blocked: Array[String] = []
	for node: Node in get_root().get_tree().get_nodes_in_group("dressing"):
		var box := _world_bounds(node as Node3D)
		if box.size == Vector3.ZERO:
			continue
		# A little slack, except on thin things (a tin, a page).
		if box.size[box.get_shortest_axis_index()] > 0.05:
			box = box.grow(-0.02)
		for door: AABB in arena.doorways:
			if box.intersects(door):
				blocked.append("%s at %s" % [node.name, str(box.get_center().snapped(Vector3.ONE * 0.1))])
	_expect(blocked.is_empty(), "no dressing in a doorway%s" % ("" if blocked.is_empty() else ": " + ", ".join(blocked.slice(0, 6))))
	for door: PaidDoor in [arena.enclos.arch, arena.cannery.shutter, arena.abri.glacis_gate, arena.bourg.gate]:
		if not door.is_open:
			door.open()
	arena.rebake_navigation()
	await _rebaked()
	var map := arena.nav_region.get_navigation_map()
	for spec: Array in [
			[EnclosZone.SPAWNS[0], EnclosZone.OSSUARY + Vector3(0, 0, 3.6)], [EnclosZone.SPAWNS[1], Vector3(35.0, 0, 80.0)],
			[CanneryZone.SPAWNS[0], Vector3(-48.0, 0, 88.0)], [CanneryZone.SPAWNS[1], CanneryZone.VALVE + Vector3(-1.0, 0, 0)],
			[AbriZone.SPAWNS[0], Vector3(61.0, 0, 30.0)], [AbriZone.SPAWNS[1], Vector3(46.0, 0, 50.0)]]:
		var path := NavigationServer3D.map_get_path(map, spec[0], spec[1], true)
		_expect(path.size() > 1 and path[path.size() - 1].distance_to(spec[1]) < 1.0, "through the dressing: Drowned path from %s to %s" % [str(spec[0]), str(spec[1])])


## The session journal (local only) and the bug report: written where the
## tests say, valid JSON lines, a perf line per round, an unclean session
## noticed at the next start, a report naming the build and the place.
func _test_telemetry_and_report() -> void:
	Telemetry.dir = "user://tests_telemetry/"
	BugReport.dir = "user://tests_reports/"
	for folder: String in [Telemetry.dir, BugReport.dir]:
		if DirAccess.dir_exists_absolute(folder):
			for f: String in DirAccess.get_files_at(folder):
				DirAccess.remove_absolute(folder + f)
	var first := Telemetry.new()
	get_root().add_child(first)
	first.setup(game, true)
	first.round_started(1)
	for k in 120:
		first.frame(1.0 / 60.0 if k % 40 else 0.05, 3)
	first.round_started(2)
	first.died(2)
	var lines := FileAccess.get_file_as_string(first.path).strip_edges().split("\n")
	var kinds: Array[String] = []
	var valid := true
	for line: String in lines:
		var data: Variant = JSON.parse_string(line)
		valid = valid and data is Dictionary
		if data is Dictionary:
			kinds.append(str((data as Dictionary).get("event")))
	_expect(valid and kinds.has("session") and kinds.has("round") and kinds.has("perf") and kinds.has("death"), "the journal writes valid lines: session, rounds, frame times, death (%s)" % ", ".join(kinds))
	var perf: Dictionary = JSON.parse_string(lines[kinds.find("perf")])
	_expect(float(perf["p99_ms"]) >= 50.0 and float(perf["avg_ms"]) > 16.0, "a round's slowest frames are kept (p99 %.1f ms)" % float(perf["p99_ms"]))
	# Not closed (a crash): the next session says so; closed: it does not.
	var second := Telemetry.new()
	get_root().add_child(second)
	second.setup(game, true)
	_expect(second.recent.any(func(l: String) -> bool: return l.contains("previous_session_unclean")), "a session that did not close is noticed at the next start")
	second.close()
	var third := Telemetry.new()
	get_root().add_child(third)
	third.setup(game, true)
	_expect(not third.recent.any(func(l: String) -> bool: return l.contains("previous_session_unclean")), "a closed session is not reported as a crash")
	third.close()
	_expect(MapArea.zone_at(Vector3(0, 0, 0)) == "Cour" and MapArea.zone_at(Vector3(1, 0, 79)) == "Place et café" and MapArea.zone_at(Vector3(500, 0, 0)) == "Hors zones", "zones by position")
	var report := BugReport.write(game)
	var text := FileAccess.get_file_as_string(report)
	_expect(report.begins_with(BugReport.dir) and text.contains("Version : " + BuildInfo.VERSION) and text.contains("zone ") and text.contains("Derniers événements"), "a bug report names the build, the place and the last events")
	for node: Telemetry in [first, second, third]:
		node.queue_free()


func _world_bounds(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mesh: Node in [node] + node.find_children("*", "VisualInstance3D", true, false):
		if not mesh is VisualInstance3D or mesh is Light3D or not (mesh as VisualInstance3D).is_visible_in_tree():
			continue
		var visual := mesh as VisualInstance3D
		var box := visual.global_transform * visual.get_aabb()
		if box.size == Vector3.ZERO:
			continue
		out = box if first else out.merge(box)
		first = false
	return out

func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + message)
		print("FAIL: " + message)
