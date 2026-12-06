class_name MareeGame
extends Node3D
## Root of the prototype: arena, player, HUD, round spawner, pause and death.

var arena: StationArena
## The night (rounds, spawning, drops, bonuses): see RoundDirector. The
## properties below keep the game's API for the quest, tests and tools.
var rounds: RoundDirector
## The session's events, kept locally (Telemetry); bug reports.
var telemetry := Telemetry.new()
var round_number: int:
	get: return rounds.number
	set(value): rounds.number = value
var drowned_alive: Array[Drowned]:
	get: return rounds.alive
var fog_night: bool:
	get: return rounds.fog_night
	set(value): rounds.fog_night = value
## The local player. Code that means "a player" goes through players (co-op
## prep, docs/STANDARDS.md section 5): the Drowned choose their prey in it.
## Node3D, not Player: anything with a position and "alive" (a remote peer).
var player: Player
var players: Array[Node3D] = []
## Stable entity ids (Drowned, pickups): the name a network peer would use.
var _next_id := 0
var hud: Hud
var auto_start := true
var menu: GameMenu
## Who the player is and why they are here (story: docs/STORY.md).
const INTRO := "Kerlann, 14 novembre 1974, 23 h 10.
Gendarmerie maritime : la station ne répond plus depuis la tempête du 12.
La mer monte. Quelque chose monte avec elle."
## Set by "Rejouer" so the reloaded scene starts playing without the title.
static var skip_title := false

var rng := RandomNumberGenerator.new()
var _flush_hurt := 0.0
## The last input came from a gamepad (prompts show its buttons).
var using_pad := false
## Drowned drowned by the current flush (achievement "Chasse d'eau").
var flush_kills := 0
## Succès, lifetime counters, Steam when present.
var achievements: Achievements
## The game's own sounds (bells, foghorn, sluice, gates...).
var audio: GameAudio
## Doors, racks, bench, chest, remedies, sluice, planks: every transaction.
var shop: Shop
## The lighthouse's foghorn, far out in the fog, now and then.
## Seconds before the next plank can go back on. It keeps running when [E]
## is released, so tapping [E] is never faster than holding it (playtest 7).
var repair_cooldown := 0.0
var _intro_shown := false
## The opening film (IntroFilm) while it plays; "Rejouer" skips it.
var film: IntroFilm
var _film_allowed := true
## Tests and capture tools turn saving off so they never touch the player's run.
var save_enabled := true
## The night has ended (death or giving up): no more saves, one history line.
var _run_over := false
var _ending_recorded := false
## Points earned by repairs this round (capped by Economy.REPAIR_CAP).
var repair_points_round := 0
## Seconds left of "Double prime".
var double_time := 0.0
## The secret quest ("Ce que le phare appelle"), see QuestDirector.
var quest: QuestDirector
## Side quest "Les absents": the wax crosses (docs/STORY.md).
var crosses := WaxCrosses.new()
## Side quest "Les feux de Job" (docs/STORY.md).
var job := JobQuest.new()
var relief := ReliefQuest.new()
var _cross_note := false
## Mirrors quest.stage (1 power, 2 radios, ... 7 done).
var quest_stage: int:
	get:
		return quest.stage if quest != null else 0
	set(value):
		if quest != null:
			quest.set_stage(value)
## Seconds actually played (paused time excluded), for the ending.
var play_time := 0.0
var _reading: QuestNote
var _radio_next := 1
## A plank has been nailed back at least once (the consigne moves on).
var repaired_once := false


func _ready() -> void:
	# The root keeps handling input while paused; the world itself pauses.
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputSetup.apply()
	InputSetup.apply_bindings(GameSettings.bindings)
	shop = Shop.new(self)
	rounds = RoundDirector.new(self)
	GameSettings.load_once()
	if GameSettings.language.is_empty():
		GameSettings.language = Lang.default_locale()
	Lang.apply(GameSettings.language)
	rng.randomize()
	arena = StationArena.new()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	player = Player.new()
	players.append(player)
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.global_position = arena.player_start
	achievements = Achievements.new()
	# Tests and capture tools never touch the player's own achievements.
	achievements.persist = save_enabled
	add_child(achievements)
	player.second_chance.connect(func(source: String) -> void:
		audio.foghorn.play()
		if source == "absents":
			hud.show_banner("Les absents vous relèvent")
			print("MAREE_BLESSING")
			return
		achievements.unlock("RHUM")
		hud.show_banner("Le rhum vous relève")
		print("MAREE_RHUM"))
	player.died.connect(_on_player_died)
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	menu = GameMenu.new()
	# Tests and capture tools never see (or resume) the player's own night.
	menu.offer_continue = save_enabled
	menu.visible = false
	hud.add_child(menu)
	menu.play_pressed.connect(_play)
	menu.resume_pressed.connect(_play)
	menu.restart_pressed.connect(restart)
	menu.title_pressed.connect(return_to_title)
	menu.journal_pressed.connect(func() -> void: menu.show_journal(quest.journal() + job.journal() + relief.journal()))
	menu.quit_pressed.connect(func() -> void:
		save_run()
		telemetry.close()
		get_tree().quit())
	menu.report_pressed.connect(write_bug_report)
	menu.continue_pressed.connect(continue_saved)
	menu.history_pressed.connect(func() -> void: menu.show_history(RunHistory.load_all()))
	menu.locker_pressed.connect(show_locker)
	menu.binding_chosen.connect(func(action: String, code: String) -> void:
		InputSetup.rebind(action, code)
		GameSettings.bindings = InputSetup.bindings()
		GameSettings.save()
		menu.show_keys())
	menu.bindings_reset.connect(func() -> void:
		InputSetup.reset()
		GameSettings.bindings = {}
		GameSettings.save()
		menu.show_keys())
	menu.finish_chosen.connect(func(id: String) -> void:
		# A pack's finish not owned: its store page (Steam overlay), if any.
		if not Cosmetics.owned(id, achievements) and Platform.open_store(Cosmetics.store_app(id)):
			return
		if Cosmetics.owned(id, achievements):
			GameSettings.finish = id
			GameSettings.save()
			player.viewmodel.apply_finish(Cosmetics.spec(id))
		show_locker())
	menu.achievements_pressed.connect(func() -> void:
		menu.show_achievements(achievements.describe(), achievements.done.size(), Achievements.LIST.size()))
	achievements.unlocked.connect(func(_id: String, title: String) -> void:
		hud.show_achievement(title)
		audio.play_one("page", -6.0))
	menu.settings_changed.connect(apply_settings)
	apply_settings()
	audio = GameAudio.new()
	add_child(audio)
	add_child(telemetry)
	telemetry.setup(self, save_enabled)
	quest = QuestDirector.new()
	add_child(quest)
	quest.setup(self)
	arena.add_child(crosses)
	crosses.setup(arena.enclos.crosses_shelf)
	arena.add_child(job)
	job.setup(self)
	arena.add_child(relief)
	relief.setup(self)
	quest.stage_changed.connect(func(stage: int) -> void:
		for at: int in Achievements.QUEST:
			if stage >= at:
				achievements.unlock(Achievements.QUEST[at]))
	if auto_start:
		rounds.intermission = 2.5
	_film_allowed = not skip_title
	if skip_title:
		skip_title = false
		_play()
	elif DisplayServer.get_name() != "headless":
		# The world waits on the title menu instead of running behind it.
		get_tree().paused = true
		menu.show_title()
		audio.music.play("menu", 1.0)
	print("MAREE_READY")


func show_locker() -> void:
	var rows := []
	for id: String in Cosmetics.ids():
		var owned := Cosmetics.owned(id, achievements)
		rows.append({"id": id, "title": Cosmetics.spec(id).title, "owned": owned,
			"worn": owned and id == GameSettings.finish, "how": Cosmetics.how_to_get(id),
			"buyable": Platform.steam() != null and Cosmetics.store_app(id) > 0})
	menu.show_locker(rows)


## Gives an entity its stable id and a unique node name ("Drowned_12"):
## replication addresses nodes by path, so two peers must name them alike.
func register(node: Node, kind: String) -> int:
	_next_id += 1
	node.set_meta("entity_id", _next_id)
	node.name = "%s_%d" % [kind, _next_id]
	return _next_id


func apply_settings() -> void:
	Quality.apply(GameSettings.quality, get_viewport(), arena.environment, arena.lamps)
	arena.environment.tonemap_exposure = StationArena.EXPOSURE * GameSettings.brightness
	arena.drizzle.set_quality(GameSettings.quality)
	arena.drizzle.follow = player.camera
	player.sensitivity = Player.BASE_SENSITIVITY * GameSettings.sensitivity
	player.pad_sensitivity = GameSettings.pad_sensitivity
	player.reduced_motion = GameSettings.reduced_motion
	player.hip_fov = GameSettings.fov
	player.update_fov()
	hud.fps_label.visible = GameSettings.show_fps
	Engine.max_fps = GameSettings.FPS_CAPS[GameSettings.fps_cap]
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(GameSettings.master_volume, 0.0001)))
	AudioServer.set_bus_volume_db(MusicDirector.ensure_bus(), linear_to_db(maxf(GameSettings.music_volume, 0.0001)))
	get_tree().root.content_scale_factor = GameSettings.ui_scale
	# A finish no longer owned (a pack refunded) falls back to the original.
	var worn := GameSettings.finish if Cosmetics.owned(GameSettings.finish, achievements) else Cosmetics.DEFAULT
	player.viewmodel.apply_finish(Cosmetics.spec(worn))


func _play() -> void:
	# The intro types out once, when the night actually starts (not under the title).
	var first := round_number == 0 and auto_start and not _intro_shown
	menu.close()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if first:
		_intro_shown = true
		if _film_allowed and DisplayServer.get_name() != "headless":
			_start_film()
		else:
			hud.show_intro(INTRO)


## Pause > Signaler un bug (BugReport).
func write_bug_report() -> String:
	var path := BugReport.write(self)
	menu.subtitle.text = Lang.t("Rapport copié dans le presse-papiers et enregistré dans %s") % ProjectSettings.globalize_path(BugReport.dir)
	menu.subtitle.visible = true
	return path


## A new night opens on the film; the night starts when it ends.
func _start_film() -> void:
	hud.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	film = IntroFilm.new()
	add_child(film)
	film.finished.connect(_end_film)
	film.start(arena, player.camera.global_transform)
	audio.music.play("menu", 0.5)


func _end_film() -> void:
	film = null
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.camera.make_current()
	hud.visible = true


func pause_game() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.show_pause()


func restart() -> void:
	# Starting over from the pause menu ends this night for good.
	if player.alive and round_number > 0 and save_enabled:
		record_run("abandon")
		SaveGame.erase()
	skip_title = true
	get_tree().paused = false
	# The session ends here: not "unclean" at the next start (playtest 17).
	telemetry.close()
	get_tree().reload_current_scene()


## Every interactive object stands on the ground floor. Above this height
## (on the service stair or the roof) nothing is in reach: reach is measured
## flat, so without it the rifle could be bought from the roof (playtest 8).
const REACH_MAX_HEIGHT := 0.6


## What [E] would do here: [prompt, action], or [] when nothing is in reach.
func _interaction() -> Array:
	var at := player.global_position
	if at.y > REACH_MAX_HEIGHT:
		# Up there, only what is in the lighthouse's lantern room.
		return quest.interaction(at) if Lighthouse.in_lantern(at) else []
	var cross := crosses.cross_near(at)
	if cross >= 0:
		return ["[E]  Ramasser la croix de cire", pick_cross.bind(cross)]
	if not crosses.carried.is_empty() and crosses.at_ossuary(at):
		return [Lang.t("[E]  Déposer les croix de cire (%d)") % crosses.carried.size(), lay_crosses]
	if _cross_note:
		return ["[E]  Ranger la page", close_cross_note]
	var quest_action := quest.interaction(at)
	if not quest_action.is_empty():
		return quest_action
	var job_action := job.interaction(at)
	if not job_action.is_empty():
		return job_action
	var relief_action := relief.interaction(at)
	if not relief_action.is_empty():
		return relief_action
	for door: PaidDoor in arena.doors.values():
		if door.can_reach(at):
			return [door.prompt(player.points), shop.try_open.bind(door)]
	if not arena.lab.powered and Vector2(at.x - LabZone.BREAKER.x, at.z - LabZone.BREAKER.z).length() < 2.4:
		return ["[E]  Réarmer le disjoncteur", restore_power]
	for radio in arena.radios:
		if radio.can_reach(at) and not radio.tuned and quest_stage < 2:
			# Deliberately vague: the order is the secret.
			return ["Poste radio  ·  muet" if not arena.lab.powered else "[E]  Tourner le bouton", tune_radio.bind(radio)]
	if arena.basin.is_open() and Vector2(at.x - BasinZone.SLUICE.x, at.z - BasinZone.SLUICE.z).length() < 1.8:
		return [shop.sluice_prompt(), shop.try_flush]
	if arena.cannery.is_open() and Vector2(at.x - CanneryZone.VALVE.x, at.z - CanneryZone.VALVE.z).length() < 1.8:
		return [shop.steam_prompt(), shop.try_steam]
	if arena.lab.bench.can_reach(at):
		return [arena.lab.bench.prompt(player, arena.lab.powered), shop.try_upgrade]
	var chest := arena.sea_chest
	if chest.can_reach(at):
		var text := chest.prompt(player.points)
		if not text.is_empty():
			return [text, shop.try_chest]
	var breach := _repair_target()
	if breach != null:
		return ["[E]  Réparer la barricade (maintenir)", shop.repair_once.bind(breach)]
	for rack: WallBuy in arena.wall_buys:
		if rack.can_reach(at):
			return [rack.prompt(player), shop.try_buy.bind(rack)]
	for station: RemedyStation in arena.remedies:
		if station.can_reach(at):
			var text := station.prompt(player.points, arena.lab.powered, player.remedies.has(station.id))
			if not text.is_empty():
				return [text, shop.try_drink.bind(station)]
	return []


## The basin's water: the player wades (the Drowned do not), and the
## flushing sluice drowns whatever stands in the pit, the player included.
func pick_cross(i: int) -> void:
	if crosses.pick(i):
		audio.play_one("rustle", -6.0)
		hud.show_pickup(Lang.t("CROIX DE CIRE  ·  %s  (%d/%d)") % [Lang.t(WaxCrosses.ABSENTS[i][0]), crosses.carried.size() + crosses.laid.size(), WaxCrosses.ABSENTS.size()])
		print("MAREE_CROSS %d" % i)


## At the ossuary: the crosses carried are laid, their names read out;
## all six bring the last sacrament of the sea.
func lay_crosses() -> void:
	var lines := crosses.lay()
	if lines.is_empty():
		return
	hud.show_note("Ossuaire des absents", "\n\n".join(lines), "[E] ranger")
	_cross_note = true
	print("MAREE_CROSSES_LAID %d" % crosses.laid.size())
	if crosses.is_done() and not player.blessed:
		player.blessed = true
		player.blessing_ready = true
		achievements.unlock("ABSENTS")
		hud.show_banner(Lang.t("Les absents reposent"))


func close_cross_note() -> void:
	_cross_note = false
	hud.hide_note()


## The cannery's steam: scalds the Drowned in the aisle, and the player.
func _update_steam(delta: float) -> void:
	var cannery := arena.cannery
	if cannery.steaming <= 0.0:
		return
	for drowned: Drowned in drowned_alive.duplicate():
		if cannery.in_steam(drowned.global_position):
			drowned.take_hit(Economy.STEAM_DPS * delta, false, Vector3.UP)
	if cannery.in_steam(player.global_position):
		player.take_damage(Economy.STEAM_PLAYER_DPS * delta, player.global_position + Vector3.UP)


func _update_basin(delta: float) -> void:
	var basin := arena.basin
	player.speed_scale = 0.5 if basin.depth_at(player.global_position) > 0.35 else 1.0
	if basin.flushing <= 0.0:
		return
	for drowned: Drowned in drowned_alive.duplicate():
		if basin.depth_at(drowned.global_position) > 0.3:
			drowned.take_hit(100000.0, false, Vector3.LEFT)
			flush_kills += 1
			if flush_kills >= 6:
				achievements.unlock("SLUICE_6")
	_flush_hurt -= delta
	if _flush_hurt <= 0.0 and basin.depth_at(player.global_position) > 0.3:
		_flush_hurt = 0.5
		player.take_damage(Economy.SLUICE_PLAYER_DAMAGE, player.global_position + Vector3.RIGHT)


## Quest step 1: the breaker. Lights, tanks and remedies come back on.
func restore_power() -> void:
	if arena.lab.powered:
		return
	arena.lab.set_power(true)
	quest_stage = maxi(quest_stage, 1)
	for station: RemedyStation in arena.remedies:
		station.set_powered(true)
	# A click of the breaker, then the old diesel coughs into life.
	audio.play_radio("switch")
	var engine := AudioStreamPlayer3D.new()
	engine.stream = Sfx.get_stream("generator")
	engine.unit_size = 8.0
	engine.position = LabZone.GENERATOR
	add_child(engine)
	engine.play(0.0)
	engine.finished.connect(engine.queue_free)
	hud.show_banner("Le courant revient")
	achievements.unlock("POWER")
	print("MAREE_POWER on")


func _repair_target() -> Barricade:
	if player.global_position.y > REACH_MAX_HEIGHT:
		return null
	for barricade in arena.barricades:
		if barricade.can_repair_from(player.global_position):
			return barricade
	return null


## Secret quest step 2: radios in the chalked order. A wrong one resets.
func tune_radio(radio: RadioSet) -> void:
	if not arena.lab.powered or radio.tuned or quest_stage >= 2:
		return
	if radio.order != _radio_next:
		for other in arena.radios:
			other.set_tuned(false)
		_radio_next = 1
		audio.play_radio("static")
		return
	radio.set_tuned(true)
	_radio_next += 1
	if _radio_next <= arena.radios.size():
		audio.play_radio("tone")
		return
	quest_stage = 2
	audio.play_radio("answer")
	arena.lighthouse_red()
	hud.show_banner("Le phare a répondu")
	print("MAREE_QUEST 2")


## The quest is over: ending screen, then keep playing or leave.
func show_ending() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	record_run("phare")
	save_run()
	menu.show_ending(play_time, round_number, player.kills, player.headshots)
	print("MAREE_ENDING %.0fs round=%d" % [play_time, round_number])


func read_note(note: QuestNote) -> void:
	_reading = note


## Back to the title screen: a fresh station, the title menu on top.
func return_to_title() -> void:
	save_run()
	skip_title = false
	get_tree().paused = false
	telemetry.close()
	get_tree().reload_current_scene()


## Title menu "Continuer": the saved night, then play.
func continue_saved() -> void:
	var data := SaveGame.read()
	if not data.is_empty():
		resume(data)
	_play()


func _notification(what: int) -> void:
	# Closing the window keeps the night: "Continuer" picks it up later.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and player != null:
		save_run()
		telemetry.close()


## Prompts show the button of the device in hand (Steam Deck: glyphs must
## match the input in use).
func prompt(text: String) -> String:
	var shown := Lang.t(text)
	return shown.replace("[E]", "[B]" if using_pad else "[%s]" % InputSetup.label("interact"))


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false


func _unhandled_input(event: InputEvent) -> void:
	if film != null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F8:
		# A bug report at the very moment (BugReport), without leaving the game.
		write_bug_report()
		hud.show_banner(Lang.t("Rapport de bug copié"))
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		GameSettings.show_fps = not GameSettings.show_fps
		GameSettings.save()
		apply_settings()
	if event.is_action_pressed("interact") and not get_tree().paused and player.alive:
		var action: Array = _interaction()
		if not action.is_empty():
			(action[1] as Callable).call()
			get_viewport().set_input_as_handled()
			return
	if not event.is_action_pressed("pause") or not player.alive:
		return
	# Escape toggles pause; it never quits the game by surprise.
	if menu.mode == "pause":
		_play()
	elif menu.mode == "":
		pause_game()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if get_tree().paused or not player.alive or film != null:
		return
	# Safety net (like Halo's kill barriers): never leave the player falling.
	if player.global_position.y < -6.0:
		player.global_position = arena.player_start
		player.velocity = Vector3.ZERO
		print("MAREE_RESCUE player returned to the courtyard")
	play_time += delta
	if not achievements.is_done("LANTERN") and Lighthouse.in_lantern(player.global_position):
		achievements.unlock("LANTERN")
	# A page closes by itself once the player walks away from it.
	if hud.note_panel.visible and not _cross_note and (_reading == null or not _reading.can_reach(player.global_position)):
		hud.hide_note()
	if double_time > 0.0:
		double_time -= delta
		if double_time <= 0.0:
			player.point_scale = 1
	hud.bonus_label.text = Lang.t("DOUBLE PRIME  %d") % ceili(double_time) if double_time > 0.0 else ""
	_update_basin(delta)
	_update_steam(delta)
	job.update(delta)
	relief.update(delta)
	if _cross_note and not crosses.at_ossuary(player.global_position):
		_cross_note = false
		hud.hide_note()
	var action: Array = _interaction()
	hud.interact_label.text = "" if action.is_empty() else prompt(action[0])
	_update_objective()
	# Holding [E] at a breach keeps nailing planks back.
	repair_cooldown = maxf(repair_cooldown - delta, 0.0)
	var breach := _repair_target()
	if breach != null and Input.is_action_pressed("interact"):
		shop.repair_once(breach)
	rounds.update(delta)
	telemetry.frame(delta, rounds.alive.size())
	var guardian := false
	for drowned: Drowned in rounds.alive:
		guardian = guardian or drowned.guardian
	audio.music.play(audio.music.mood(round_number, rounds.alive.size(), rounds.fog_night, guardian))


func objective_state() -> Dictionary:
	var damaged := false
	for barricade in arena.barricades:
		damaged = damaged or barricade.planks < Barricade.PLANKS
	return {"kills": player.kills, "repaired": repaired_once, "damaged": damaged, "points": player.points,
		"quay_open": arena.quay_door.is_open, "quay_cost": arena.quay_door.cost,
		"lab_open": arena.lab.door.is_open, "lab_cost": arena.lab.door.cost, "powered": arena.lab.powered,
		"basin_open": arena.basin.is_open(), "basin_cost": Economy.DOOR_BASIN,
		"dike_open": arena.dike.is_open(), "dike_cost": Economy.DOOR_DIKE}


func _update_objective() -> void:
	var goal := Objectives.current(objective_state())
	if goal.is_empty():
		hud.set_objective("")
		return
	var text := Lang.t(goal.text)
	var target := _objective_place(goal.target)
	if target != Vector3.INF:
		var to := target - player.global_position
		var metres := Vector2(to.x, to.z).length()
		if metres > 3.0:
			text += "  ·  %d m %s" % [roundi(metres), Lang.t(Objectives.bearing(-player.camera.global_basis.z, to))]
	hud.set_objective(text)


func _objective_place(id: String) -> Vector3:
	match id:
		"quay":
			return arena.quay_door.global_position
		"lab":
			return arena.lab.door.global_position
		"dike":
			return arena.dike.gate.global_position
		"basin":
			return arena.basin.quay_door.global_position if arena.quay_door.is_open else arena.basin.court_door.global_position
		"breaker":
			return LabZone.BREAKER
		"breach":
			var best := Vector3.INF
			for barricade in arena.barricades:
				if barricade.planks < Barricade.PLANKS and (best == Vector3.INF or barricade.centre.distance_to(player.global_position) < best.distance_to(player.global_position)):
					best = barricade.centre
			return best
	return Vector3.INF


## Everything a run needs to start again at the beginning of this round.
func snapshot() -> Dictionary:
	var weapons: Array = []
	for weapon in player.weapons:
		weapons.append({"id": weapon.data.id, "upgraded": weapon.data.upgraded, "ammo": weapon.ammo, "reserve": weapon.reserve})
	var doors: Array = []
	for id: String in arena.doors:
		if (arena.doors[id] as PaidDoor).is_open:
			doors.append(id)
	return {"version": SaveGame.VERSION, "saved_at": Time.get_datetime_string_from_system(false, true),
		"round": maxi(round_number, 1), "points": player.points, "kills": player.kills, "headshots": player.headshots,
		"play_time": play_time, "weapons": weapons, "current": player.current, "remedies": player.remedies.duplicate(),
		"doors": doors, "powered": arena.lab.powered, "repaired_once": repaired_once, "quest": quest.to_dict(),
		"crosses": crosses.to_dict(), "job": job.to_dict(), "relief": relief.to_dict()}


## Autosave: only a living player in a running night is worth keeping.
func save_run() -> void:
	achievements.save()
	if save_enabled and player.alive and round_number > 0 and not _run_over:
		SaveGame.write(snapshot())


## Rebuilds a saved run in this fresh station, then rings its round again.
func resume(data: Dictionary) -> void:
	# Remedies first: the Lambig gives the third hand the weapons go in.
	for remedy: Variant in data.get("remedies", []):
		player.apply_remedy(str(remedy))
	player.weapons.clear()
	player.current = 0
	for weapon: Dictionary in data.weapons:
		player.give_weapon(str(weapon.id))
		if bool(weapon.get("upgraded", false)):
			player.upgrade_current()
		var held := player.weapons[player.current]
		held.ammo = mini(int(weapon.ammo), held.data.mag)
		held.reserve = mini(int(weapon.reserve), held.data.reserve)
	player._switching = 0.0
	player.switch_to(clampi(int(data.get("current", 0)), 0, player.weapons.size() - 1))
	player.points = int(data.points)
	player.kills = int(data.get("kills", 0))
	player.headshots = int(data.get("headshots", 0))
	play_time = float(data.get("play_time", 0.0))
	repaired_once = bool(data.get("repaired_once", false))
	var doors: Array = data.get("doors", [])
	for id: Variant in doors:
		if arena.doors.has(str(id)):
			(arena.doors[str(id)] as PaidDoor).open()
	if not doors.is_empty():
		arena.rebake_navigation()
	if bool(data.get("powered", false)):
		arena.lab.set_power(true)
		for station: RemedyStation in arena.remedies:
			station.set_powered(true)
	quest.restore(data.get("quest", {}))
	crosses.restore(data.get("crosses", {}))
	job.restore(data.get("job", {}))
	relief.restore(data.get("relief", {}))
	if crosses.is_done():
		player.blessed = true
		player.blessing_ready = true
	round_number = int(data.round) - 1
	hud.round_label.text = roman(maxi(round_number, 1))
	rounds.intermission = 3.0
	_intro_shown = true
	print("MAREE_RESUME round=%d points=%d" % [int(data.round), player.points])


## Writes the night into the history once (death, ending or giving up).
func record_run(end: String) -> void:
	achievements.save()
	if not save_enabled or round_number <= 0:
		return
	if end == "phare":
		if _ending_recorded:
			return
		_ending_recorded = true
	else:
		if _run_over:
			return
		_run_over = true
	RunHistory.add(RunHistory.entry(end, round_number, player.kills, player.headshots, play_time, quest_stage))


func _on_player_died() -> void:
	record_run("englouti")
	if save_enabled:
		SaveGame.erase()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	telemetry.died(round_number)
	menu.show_death(round_number, player.kills, player.headshots)
	audio.music.play("end", 1.5)
	print("MAREE_DEAD round=%d kills=%d" % [round_number, player.kills])


static func roman(n: int) -> String:
	var values := [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
	var out := ""
	var rest := n
	for pair: Array in values:
		while rest >= pair[0]:
			out += pair[1]
			rest -= pair[0]
	return out


func start_round(number: int) -> void:
	rounds.start_round(number)


func start_final_wave(count: int) -> void:
	rounds.start_final_wave(count)


func spawn_drowned(at: Vector3) -> Drowned:
	return rounds.spawn_drowned(at)


func spawn_guardian(at: Vector3) -> Drowned:
	return rounds.spawn_guardian(at)


func drop_ammo(kind: String, at: Vector3) -> AmmoPickup:
	return rounds.drop_ammo(kind, at)


func sweep_wave() -> void:
	rounds.sweep_wave()
