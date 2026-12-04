class_name MareeGame
extends Node3D
## Root of the prototype: arena, player, HUD, round spawner, pause and death.

var arena: StationArena
var player: Player
var hud: Hud
var round_number := 0
var drowned_alive: Array[Drowned] = []
var auto_start := true
var menu: GameMenu
## Who the player is and why they are here (story: docs/STORY.md).
const INTRO := "Kerlann, 14 novembre 1974, 23 h 10.
Gendarmerie maritime : la station ne répond plus depuis la tempête du 12.
La mer monte. Quelque chose monte avec elle."
## Set by "Rejouer" so the reloaded scene starts playing without the title.
static var skip_title := false

var _to_spawn := 0
var _spawn_timer := 0.0
var _intermission := 0.0
var _rng := RandomNumberGenerator.new()
var _ambience := AudioStreamPlayer.new()
var _bell := AudioStreamPlayer.new()
var _spring_bell := AudioStreamPlayer.new()
var _sluice_sound := AudioStreamPlayer3D.new()
var _wave_sound := AudioStreamPlayer.new()
var _flush_hurt := 0.0
## The last input came from a gamepad (prompts show its buttons).
var using_pad := false
## Drowned drowned by the current flush (achievement "Chasse d'eau").
var _flush_kills := 0
## Succès, lifetime counters, Steam when present.
var achievements: Achievements
## The lighthouse's foghorn, far out in the fog, now and then.
var _foghorn := AudioStreamPlayer3D.new()
var _foghorn_timer := 40.0
var _pickup_sound := AudioStreamPlayer.new()
var _gate_sound := AudioStreamPlayer.new()
var _board_sound := AudioStreamPlayer.new()
var _chest_sound := AudioStreamPlayer.new()
## Seconds before the next plank can go back on. It keeps running when [E]
## is released, so tapping [E] is never faster than holding it (playtest 7).
var _repair_cooldown := 0.0
var _intro_shown := false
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
## Mirrors quest.stage (1 power, 2 radios, ... 7 done).
var quest_stage: int:
	get:
		return quest.stage if quest != null else 0
	set(value):
		if quest != null:
			quest.set_stage(value)
## Seconds actually played (paused time excluded), for the ending.
var play_time := 0.0
var _final_pending := 0
var _reading: QuestNote
var _radio_next := 1
var _radio_sound := AudioStreamPlayer.new()
## A plank has been nailed back at least once (the consigne moves on).
var repaired_once := false
## At most one full-refill crate per round.
var _crate_available := true
## One "Lame de fond" per round at most.
var _wave_available := true
## This round is a fog night (every fifth).
var fog_night := false
## The Guardian of the Fosse is due this round (every tenth).
var _guardian_pending := false


func _ready() -> void:
	# The root keeps handling input while paused; the world itself pauses.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	GameSettings.load_once()
	_rng.randomize()
	arena = StationArena.new()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.global_position = arena.player_start
	achievements = Achievements.new()
	# Tests and capture tools never touch the player's own achievements.
	achievements.persist = save_enabled
	add_child(achievements)
	player.second_chance.connect(func() -> void:
		achievements.unlock("RHUM")
		hud.show_banner("Le rhum vous relève")
		_foghorn.play()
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
	menu.journal_pressed.connect(func() -> void: menu.show_journal(quest.journal()))
	menu.quit_pressed.connect(func() -> void:
		save_run()
		get_tree().quit())
	menu.continue_pressed.connect(continue_saved)
	menu.history_pressed.connect(func() -> void: menu.show_history(RunHistory.load_all()))
	menu.locker_pressed.connect(show_locker)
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
		_chest_sound.play())
	menu.settings_changed.connect(apply_settings)
	apply_settings()
	_ambience.stream = Sfx.get_stream("ambience")
	_ambience.volume_db = -14.0
	add_child(_ambience)
	_ambience.play()
	_foghorn.stream = Sfx.get_stream("foghorn")
	_foghorn.unit_size = 60.0
	_foghorn.max_db = -2.0
	_foghorn.position = Vector3(40, 12, -40)
	add_child(_foghorn)
	_bell.stream = Sfx.get_stream("round")
	_bell.volume_db = -4.0
	add_child(_bell)
	_sluice_sound.stream = Sfx.get_stream("sluice")
	_sluice_sound.unit_size = 10.0
	_sluice_sound.max_distance = 60.0
	_sluice_sound.position = Vector3(BasinZone.SEA_GATE_X, -1.0, (BasinZone.CHANNEL_S + BasinZone.CHANNEL_N) / 2.0)
	add_child(_sluice_sound)
	_wave_sound.stream = Sfx.get_stream("sluice")
	_wave_sound.volume_db = -3.0
	add_child(_wave_sound)
	_spring_bell.stream = Sfx.get_stream("spring_tide")
	_spring_bell.volume_db = -4.0
	add_child(_spring_bell)
	_pickup_sound.stream = Sfx.get_stream("pickup")
	_pickup_sound.volume_db = -4.0
	add_child(_pickup_sound)
	_gate_sound.stream = Sfx.get_stream("gate")
	_gate_sound.volume_db = -2.0
	add_child(_gate_sound)
	_board_sound.stream = Sfx.get_stream("board")
	add_child(_board_sound)
	_chest_sound.stream = Sfx.get_stream("chest")
	_chest_sound.volume_db = -4.0
	add_child(_chest_sound)
	_radio_sound.volume_db = -4.0
	add_child(_radio_sound)
	quest = QuestDirector.new()
	add_child(quest)
	quest.setup(self)
	quest.stage_changed.connect(func(stage: int) -> void:
		for at: int in Achievements.QUEST:
			if stage >= at:
				achievements.unlock(Achievements.QUEST[at]))
	if auto_start:
		_intermission = 2.5
	if skip_title:
		skip_title = false
		_play()
	elif DisplayServer.get_name() != "headless":
		# The world waits on the title menu instead of running behind it.
		get_tree().paused = true
		menu.show_title()
	print("MAREE_READY")


func show_locker() -> void:
	var rows := []
	for id: String in Cosmetics.ids():
		var owned := Cosmetics.owned(id, achievements)
		rows.append({"id": id, "title": Cosmetics.spec(id).title, "owned": owned,
			"worn": owned and id == GameSettings.finish, "how": Cosmetics.how_to_get(id),
			"buyable": Platform.steam() != null and Cosmetics.store_app(id) > 0})
	menu.show_locker(rows)


func apply_settings() -> void:
	Quality.apply(GameSettings.quality, get_viewport(), arena.environment, arena.lamps)
	arena.environment.tonemap_exposure = StationArena.EXPOSURE * GameSettings.brightness
	player.sensitivity = Player.BASE_SENSITIVITY * GameSettings.sensitivity
	player.pad_sensitivity = GameSettings.pad_sensitivity
	player.reduced_motion = GameSettings.reduced_motion
	player.hip_fov = GameSettings.fov
	player.update_fov()
	hud.fps_label.visible = GameSettings.show_fps
	Engine.max_fps = GameSettings.FPS_CAPS[GameSettings.fps_cap]
	# A finish no longer owned (a pack refunded) falls back to the original.
	var worn := GameSettings.finish if Cosmetics.owned(GameSettings.finish, achievements) else Cosmetics.DEFAULT
	player.viewmodel.apply_finish(Cosmetics.spec(worn))


func _play() -> void:
	# The intro types out once, when the night actually starts (not under the title).
	if round_number == 0 and auto_start and not _intro_shown:
		_intro_shown = true
		hud.show_intro(INTRO)
	menu.close()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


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
	get_tree().reload_current_scene()


## Buys a door with points: opens it, rebakes navigation, announces the zone.
func try_open(door: PaidDoor) -> bool:
	if door.is_open:
		return false
	if not player.spend(door.cost, "door " + door.zone_name):
		hud.show_pickup("Pas assez de points")
		return false
	door.open()
	arena.rebake_navigation()
	_gate_sound.play()
	hud.show_banner(door.zone_name)
	print("MAREE_DOOR %s opened" % door.zone_name)
	if door == arena.quay_door:
		achievements.unlock("DOOR_QUAY")
	elif door == arena.basin.quay_door or door == arena.basin.court_door:
		achievements.unlock("DOOR_BASIN")
	elif door == arena.dike.gate:
		achievements.unlock("DOOR_DIKE")
	return true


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
	var quest_action := quest.interaction(at)
	if not quest_action.is_empty():
		return quest_action
	for door: PaidDoor in arena.doors.values():
		if door.can_reach(at):
			return [door.prompt(player.points), try_open.bind(door)]
	if not arena.lab.powered and Vector2(at.x - LabZone.BREAKER.x, at.z - LabZone.BREAKER.z).length() < 2.4:
		return ["[E]  Réarmer le disjoncteur", restore_power]
	for radio in arena.radios:
		if radio.can_reach(at) and not radio.tuned and quest_stage < 2:
			# Deliberately vague: the order is the secret.
			return ["Poste radio  ·  muet" if not arena.lab.powered else "[E]  Tourner le bouton", tune_radio.bind(radio)]
	if arena.basin.is_open() and Vector2(at.x - BasinZone.SLUICE.x, at.z - BasinZone.SLUICE.z).length() < 1.8:
		return [_sluice_prompt(), try_flush]
	if arena.lab.bench.can_reach(at):
		return [arena.lab.bench.prompt(player, arena.lab.powered), try_upgrade]
	var chest := arena.sea_chest
	if chest.can_reach(at):
		var text := chest.prompt(player.points)
		if not text.is_empty():
			return [text, try_chest]
	var breach := _repair_target()
	if breach != null:
		return ["[E]  Réparer la barricade (maintenir)", repair_once.bind(breach)]
	for rack: WallBuy in arena.wall_buys:
		if rack.can_reach(at):
			return [rack.prompt(player), try_buy.bind(rack)]
	for station: RemedyStation in arena.remedies:
		if station.can_reach(at):
			var text := station.prompt(player.points, arena.lab.powered, player.remedies.has(station.id))
			if not text.is_empty():
				return [text, try_drink.bind(station)]
	return []


## The basin's water: the player wades (the Drowned do not), and the
## flushing sluice drowns whatever stands in the pit, the player included.
func _update_basin(delta: float) -> void:
	var basin := arena.basin
	player.speed_scale = 0.5 if basin.depth_at(player.global_position) > 0.35 else 1.0
	if basin.flushing <= 0.0:
		return
	for drowned: Drowned in drowned_alive.duplicate():
		if basin.depth_at(drowned.global_position) > 0.3:
			drowned.take_hit(100000.0, false, Vector3.LEFT)
			_flush_kills += 1
			if _flush_kills >= 6:
				achievements.unlock("SLUICE_6")
	_flush_hurt -= delta
	if _flush_hurt <= 0.0 and basin.depth_at(player.global_position) > 0.3:
		_flush_hurt = 0.5
		player.take_damage(Economy.SLUICE_PLAYER_DAMAGE, player.global_position + Vector3.RIGHT)


func _sluice_prompt() -> String:
	var basin := arena.basin
	if not arena.lab.powered:
		return "Vanne de chasse  ·  il faut le courant"
	if basin.flushing > 0.0 or basin.flush_ready_in > 0.0:
		return "Vanne de chasse  ·  le bassin se remplit (%d s)" % ceili(basin.flush_ready_in)
	if player.points < Economy.SLUICE:
		return "Vanne de chasse  ·  %d points (il vous en manque %d)" % [Economy.SLUICE, Economy.SLUICE - player.points]
	return "[E]  Ouvrir la vanne de chasse  ·  %d points" % Economy.SLUICE


## Trap: the sea through the pit for a few seconds.
func try_flush() -> bool:
	if not arena.lab.powered or not player.can_afford(Economy.SLUICE) or not arena.basin.flush():
		return false
	player.spend(Economy.SLUICE, "sluice")
	_sluice_sound.play()
	_flush_kills = 0
	hud.show_pickup("VANNE DE CHASSE")
	print("MAREE_SLUICE")
	return true


## Quest step 1: the breaker. Lights, tanks and remedies come back on.
func restore_power() -> void:
	if arena.lab.powered:
		return
	arena.lab.set_power(true)
	quest_stage = maxi(quest_stage, 1)
	for station: RemedyStation in arena.remedies:
		station.set_powered(true)
	# A click of the breaker, then the old diesel coughs into life.
	_play_radio("switch")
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


## One plank back on; pays until the round's repair cap.
func repair_once(barricade: Barricade) -> bool:
	if _repair_cooldown > 0.0 or not barricade.repair():
		return false
	_repair_cooldown = Barricade.REPAIR_TIME
	repaired_once = true
	achievements.add("planks")
	_board_sound.stream = Sfx.get_stream("board")
	_board_sound.play()
	var paid := mini(Economy.REPAIR * player.point_scale, Economy.REPAIR_CAP - repair_points_round)
	if paid > 0:
		player.earn(paid, "repair")
		repair_points_round += paid
	return true


## Secret quest step 2: radios in the chalked order. A wrong one resets.
func tune_radio(radio: RadioSet) -> void:
	if not arena.lab.powered or radio.tuned or quest_stage >= 2:
		return
	if radio.order != _radio_next:
		for other in arena.radios:
			other.set_tuned(false)
		_radio_next = 1
		_play_radio("static")
		return
	radio.set_tuned(true)
	_radio_next += 1
	if _radio_next <= arena.radios.size():
		_play_radio("tone")
		return
	quest_stage = 2
	_play_radio("answer")
	arena.lighthouse_red()
	hud.show_banner("Le phare a répondu")
	print("MAREE_QUEST 2")


func _play_radio(sound: String) -> void:
	_radio_sound.stream = Sfx.get_stream(sound)
	_radio_sound.play()


## Tide bench: upgrade the weapon held (power on, once per weapon).
func try_upgrade() -> bool:
	if not arena.lab.powered or player.weapons[player.current].data.upgraded:
		return false
	if not player.spend(Economy.UPGRADE, "upgrade"):
		hud.show_pickup("Pas assez de points")
		return false
	player.upgrade_current()
	arena.lab.bench.flash()
	_gate_sound.play()
	hud.show_banner("Grande Marée")
	achievements.unlock("UPGRADE")
	print("MAREE_UPGRADE %s" % player.weapons[player.current].data.id)
	return true


## Sea chest: pay and draw, or take the weapon on offer.
func try_chest() -> bool:
	var chest := arena.sea_chest
	if chest.state == SeaChest.State.OFFERING:
		var id := chest.take()
		player.give_weapon(id)
		hud.show_pickup(SeaChest.title(id).to_upper())
		achievements.unlock("CHEST")
		print("MAREE_CHEST took %s" % id)
		return true
	if chest.state != SeaChest.State.CLOSED:
		return false
	if not player.spend(Economy.SEA_CHEST, "chest"):
		hud.show_pickup("Pas assez de points")
		return false
	var held: Array = []
	for weapon in player.weapons:
		held.append(weapon.data.id)
	chest.open(held)
	_chest_sound.play()
	if chest.uses == SeaChest.MOVE_AFTER - 1:
		# Last draw here: warn once it closes.
		chest.drawn.connect(func(_id: String) -> void: hud.show_banner("La caisse a coulé…"), CONNECT_ONE_SHOT)
	return true


## Wall rack: buy the weapon, or its ammunition at half price.
func try_buy(rack: WallBuy) -> bool:
	var owned := player.owns(rack.weapon_id)
	if owned:
		for weapon in player.weapons:
			if weapon.data.id == rack.weapon_id and weapon.reserve >= weapon.data.reserve and weapon.ammo >= weapon.data.mag:
				return false
	var price := rack.price_for(player)
	if not player.spend(price, "rack " + rack.weapon_id):
		hud.show_pickup("Pas assez de points")
		return false
	player.give_weapon(rack.weapon_id)
	_pickup_sound.play()
	hud.show_pickup(("MUNITIONS : " if owned else "") + rack.title.to_upper())
	print("MAREE_BUY %s %s" % [rack.weapon_id, "ammo" if owned else "weapon"])
	return true


func try_drink(station: RemedyStation) -> bool:
	if not arena.lab.powered or player.remedies.has(station.id):
		return false
	if not player.spend(station.cost, "remedy " + station.id):
		hud.show_pickup("Pas assez de points")
		return false
	player.apply_remedy(station.id)
	_pickup_sound.play()
	hud.show_pickup(station.title.to_upper())
	print("MAREE_REMEDY %s" % station.id)
	return true


## Final wave of the quest: a flood of Drowned on top of the round.
func start_final_wave(count: int) -> void:
	_final_pending += count
	_to_spawn += count
	_spawn_timer = 0.5
	_intermission = 0.0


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


## "Lame de fond": a wave sweeps every Drowned standing; a flat bounty.
func sweep_wave() -> void:
	for drowned: Drowned in drowned_alive.duplicate():
		drowned.take_hit(1000000.0, false, Vector3.LEFT)
	player.earn(Economy.WAVE_BOUNTY, "wave")
	_wave_sound.play()
	hud.show_banner("Lame de fond")
	achievements.unlock("WAVE")
	print("MAREE_WAVE")


func start_double_prime() -> void:
	double_time = Economy.DOUBLE_TIME
	player.point_scale = 2
	hud.show_banner("Double prime")
	print("MAREE_DOUBLE on")


## Back to the title screen: a fresh station, the title menu on top.
func return_to_title() -> void:
	save_run()
	skip_title = false
	get_tree().paused = false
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


## Prompts show the button of the device in hand (Steam Deck: glyphs must
## match the input in use).
func prompt(text: String) -> String:
	return text.replace("[E]", "[B]") if using_pad else text


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false


func _unhandled_input(event: InputEvent) -> void:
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
	if get_tree().paused or not player.alive:
		return
	# Safety net (like Halo's kill barriers): never leave the player falling.
	if player.global_position.y < -6.0:
		player.global_position = arena.player_start
		player.velocity = Vector3.ZERO
		print("MAREE_RESCUE player returned to the courtyard")
	play_time += delta
	if not achievements.is_done("LANTERN") and Lighthouse.in_lantern(player.global_position):
		achievements.unlock("LANTERN")
	_foghorn_timer -= delta
	if _foghorn_timer <= 0.0:
		_foghorn_timer = _rng.randf_range(18.0, 30.0) if fog_night else _rng.randf_range(70.0, 130.0)
		_foghorn.play()
	# A page closes by itself once the player walks away from it.
	if hud.note_panel.visible and (_reading == null or not _reading.can_reach(player.global_position)):
		hud.hide_note()
	if double_time > 0.0:
		double_time -= delta
		if double_time <= 0.0:
			player.point_scale = 1
	hud.bonus_label.text = "DOUBLE PRIME  %d" % ceili(double_time) if double_time > 0.0 else ""
	_update_basin(delta)
	var action: Array = _interaction()
	hud.interact_label.text = "" if action.is_empty() else prompt(action[0])
	_update_objective()
	# Holding [E] at a breach keeps nailing planks back.
	_repair_cooldown = maxf(_repair_cooldown - delta, 0.0)
	var breach := _repair_target()
	if breach != null and Input.is_action_pressed("interact"):
		repair_once(breach)
	if _intermission > 0.0:
		_intermission -= delta
		if _intermission <= 0.0:
			start_round(round_number + 1)
		return
	if _to_spawn > 0:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0 and drowned_alive.size() < RoundRules.MAX_ALIVE:
			_spawn_timer = RoundRules.spawn_interval(round_number)
			if _guardian_pending:
				_guardian_pending = false
				spawn_guardian(arena.pick_spawn(player.camera.global_position, _rng))
			var at := arena.pick_spawn(player.camera.global_position, _rng)
			# The final: every other one climbs the tower to the gallery.
			if _final_pending > 0 and _final_pending % 2 == 0 and Lighthouse.is_up(player.global_position):
				at = Lighthouse.climb_spawn(player.global_position)
			var spawned := spawn_drowned(at)
			if _final_pending > 0:
				_final_pending -= 1
				spawned.set_meta("final", true)
				_spawn_timer = 0.5
			_to_spawn -= 1
	elif drowned_alive.is_empty() and round_number > 0:
		_intermission = 6.0
		arena.basin.set_tide(false)
		if fog_night:
			fog_night = false
			arena.set_fog_night(false)
			achievements.unlock("FOG")
		hud.show_banner("Marée basse")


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
	var text: String = goal.text
	var target := _objective_place(goal.target)
	if target != Vector3.INF:
		var to := target - player.global_position
		var metres := Vector2(to.x, to.z).length()
		if metres > 3.0:
			text += "  ·  %d m %s" % [roundi(metres), Objectives.bearing(-player.camera.global_basis.z, to)]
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
		"doors": doors, "powered": arena.lab.powered, "repaired_once": repaired_once, "quest": quest.to_dict()}


## Autosave: only a living player in a running night is worth keeping.
func save_run() -> void:
	achievements.save()
	if save_enabled and player.alive and round_number > 0 and not _run_over:
		SaveGame.write(snapshot())


## Rebuilds a saved run in this fresh station, then rings its round again.
func resume(data: Dictionary) -> void:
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
	for remedy: Variant in data.get("remedies", []):
		player.apply_remedy(str(remedy))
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
	round_number = int(data.round) - 1
	hud.round_label.text = _roman(maxi(round_number, 1))
	_intermission = 3.0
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


func start_round(number: int) -> void:
	round_number = number
	for at: int in [2, 5, 10, 20]:
		if number >= at:
			achievements.unlock("ROUND_1" if at == 2 else "ROUND_%d" % at)
	achievements.save()
	_to_spawn = RoundRules.drowned_count(number)
	_crate_available = true
	_wave_available = true
	repair_points_round = 0
	_spawn_timer = 1.0
	hud.round_label.text = _roman(number)
	# Spring tide floods the basin's pit for the whole round.
	arena.basin.set_tide(quest.is_spring_tide(number))
	_guardian_pending = RoundRules.is_guardian_round(number)
	fog_night = RoundRules.is_fog_night(number)
	arena.set_fog_night(fog_night)
	if fog_night:
		# Fog night: the foghorn sounds all night long.
		_foghorn_timer = 4.0
		hud.show_banner("Nuit de brume · Manche %d" % number)
		_bell.play()
	elif quest.is_spring_tide(number):
		# Spring tide: the harbour bell rings three times (quest hint).
		hud.show_banner("Grande marée · Manche %d" % number)
		_spring_bell.play()
	else:
		hud.show_banner("Manche %d" % number)
		_bell.play()
	quest.on_round(number)
	save_run()
	print("MAREE_ROUND %d" % number)


func spawn_drowned(at: Vector3) -> Drowned:
	var drowned := Drowned.new()
	drowned.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(drowned)
	drowned.global_position = at + Vector3(_rng.randf_range(-1.5, 1.5), 0, _rng.randf_range(-1.5, 1.5))
	var speed := RoundRules.drowned_speed(max(round_number, 1), _rng.randf()) * (RoundRules.FOG_SPEED if fog_night else 1.0)
	drowned.setup(RoundRules.drowned_health(max(round_number, 1)), speed, player)
	drowned.barricades = arena.barricades
	drowned.died.connect(_on_drowned_died)
	drowned_alive.append(drowned)
	return drowned


## The boss: one big Drowned, announced by the foghorn.
func spawn_guardian(at: Vector3) -> Drowned:
	var guardian := spawn_drowned(at)
	guardian.make_guardian(RoundRules.GUARDIAN_HEALTH)
	guardian.speed = RoundRules.GUARDIAN_SPEED
	_foghorn.play()
	hud.show_banner("Le Gardien de la Fosse")
	print("MAREE_GUARDIAN up")
	return guardian


func _on_drowned_died(drowned: Drowned, headshot: bool) -> void:
	drowned_alive.erase(drowned)
	print("MAREE_KILL head=%s" % headshot)
	achievements.add("kills")
	if headshot:
		achievements.add("headshots")
	if drowned.guardian:
		player.earn(Economy.GUARDIAN_BOUNTY * player.point_scale, "guardian")
		hud.show_banner("Le Gardien retourne à la Fosse")
		achievements.unlock("GUARDIAN")
		_crate_available = true
		drop_ammo("crate", drowned.global_position)
		print("MAREE_GUARDIAN down")
		return
	if drowned.has_meta("final"):
		quest.on_final_kill()
	var kind := AmmoRules.roll(_rng.randf(), _rng.randf(), AmmoRules.ammo_fraction(player.weapons), _crate_available)
	if double_time <= 0.0 and _rng.randf() < Economy.DOUBLE_CHANCE:
		kind = "double"
	elif round_number >= 2 and _wave_available and _rng.randf() < Economy.WAVE_CHANCE:
		kind = "wave"
		_wave_available = false
	# The last Drowned of a fog night leaves a full crate behind.
	if fog_night and _to_spawn == 0 and drowned_alive.is_empty():
		_crate_available = true
		kind = "crate"
	if not kind.is_empty():
		drop_ammo(kind, drowned.global_position)


func drop_ammo(kind: String, at: Vector3) -> AmmoPickup:
	if kind == "crate":
		_crate_available = false
	var pickup := AmmoPickup.new()
	pickup.kind = kind
	pickup.player = player
	pickup.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(pickup)
	# On the quays never below the ground; in the basin's pit, on its floor.
	pickup.global_position = Vector3(at.x, at.y if BasinZone.in_pit(at) else maxf(at.y, 0.0), at.z)
	pickup.collected.connect(func(p: AmmoPickup) -> void:
		_pickup_sound.play()
		if p.kind == "double":
			start_double_prime()
			return
		if p.kind == "wave":
			sweep_wave()
			return
		hud.show_pickup("CAISSE DE LA MARINE · MUNITIONS PLEINES" if p.kind == "crate" else "+ MUNITIONS"))
	return pickup


func _on_player_died() -> void:
	record_run("englouti")
	if save_enabled:
		SaveGame.erase()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.show_death(round_number, player.kills, player.headshots)
	print("MAREE_DEAD round=%d kills=%d" % [round_number, player.kills])


## Gamepad, console shooter layout (docs/STANDARDS.md: Steam Deck needs the
## whole game playable with the default controller layout).
static func _setup_gamepad() -> void:
	var axes := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
		"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
		"fire": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "aim": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
	for action: String in axes:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		var motion := InputEventJoypadMotion.new()
		motion.axis = axes[action][0]
		motion.axis_value = axes[action][1]
		if not InputMap.action_has_event(action, motion):
			InputMap.action_add_event(action, motion)
	var buttons := {"jump": JOY_BUTTON_A, "reload": JOY_BUTTON_X, "weapon_swap": JOY_BUTTON_Y, "interact": JOY_BUTTON_B,
		"weapon_prev": JOY_BUTTON_LEFT_SHOULDER, "weapon_next": JOY_BUTTON_RIGHT_SHOULDER, "sprint": JOY_BUTTON_LEFT_STICK,
		"pause": JOY_BUTTON_START, "controls": JOY_BUTTON_BACK}
	for action: String in buttons:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var button := InputEventJoypadButton.new()
		button.button_index = buttons[action]
		if not InputMap.action_has_event(action, button):
			InputMap.action_add_event(action, button)


static func _roman(n: int) -> String:
	var values := [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
	var out := ""
	var rest := n
	for pair: Array in values:
		while rest >= pair[0]:
			out += pair[1]
			rest -= pair[0]
	return out


## Physical keys, so ZQSD (AZERTY) and WASD (QWERTY) both work.
static func _setup_input() -> void:
	var keys := {
		"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
		"jump": KEY_SPACE, "sprint": KEY_SHIFT, "reload": KEY_R, "weapon_1": KEY_1, "weapon_2": KEY_2, "pause": KEY_ESCAPE,
		# Quick swap where CS and Valorant put it (the A key on AZERTY).
		"weapon_swap": KEY_Q,
		"controls": KEY_TAB,
		"interact": KEY_E,
	}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = keys[action]
		InputMap.action_add_event(action, key)
	for pair: Array in [["fire", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT],
			["weapon_next", MOUSE_BUTTON_WHEEL_DOWN], ["weapon_prev", MOUSE_BUTTON_WHEEL_UP]]:
		if InputMap.has_action(pair[0]):
			continue
		InputMap.add_action(pair[0])
		var button := InputEventMouseButton.new()
		button.button_index = pair[1]
		InputMap.action_add_event(pair[0], button)
	_setup_gamepad()
