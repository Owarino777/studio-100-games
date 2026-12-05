extends SceneTree
## Autopilot: the real player (its collider, its movement, the keys held
## down) walks a tour of the whole map, every door open, from the courtyard
## through the village to each zone and back. It steers along navigation
## paths; at each stop it checks the place is reached and, where there is
## one, that the interaction shown is the expected one (the player, not
## just the Drowned's navmesh, can get there). Fails on a fall, on being
## stuck (no progress for 3 s) or on a stop not reached in time.
## Usage: godot --headless --fixed-fps 60 --path . --audio-driver Dummy --script res://tests/bot_tour.gd

## [name, goal, expected prompt (or "")]
const STOPS := [
	["Porte du fort", Vector3(3.0, 0, 13.0), ""],
	["Rue de la Cale", Vector3(3.0, 0, 45.0), ""],
	["Calvaire", Vector3(1.0, 0, 74.4), ""],
	["Lambig du café", BourgZone.LAMBIG_AT + Vector3(0.8, 0, -1.6), "Lambig"],
	["Fusil du café", Vector3(BourgZone.CAFE_X0 + 1.3, 0, 101.5), "Fusil de chasse"],
	["Portail de jardin", BourgZone.GARDEN_GATES[1] + Vector3(0, 0, -1.4), ""],
	["Arche de l'Enclos", Vector3(EnclosZone.X0 + 2.0, 0, EnclosZone.ARCH_Z), ""],
	["Nef de la chapelle", Vector3(35.0, 0, 80.5), ""],
	["Ossuaire", EnclosZone.OSSUARY + Vector3(0, 0, 1.4), ""],
	["Brèche de la grève", EnclosZone.SHORE_GAPS[1] + Vector3(-1.6, 0, 0), ""],
	["Rideau de la conserverie", Vector3(CanneryZone.X1 - 2.0, 0, CanneryZone.SHUTTER_Z), ""],
	["Vanne de vapeur", CanneryZone.VALVE + Vector3(-0.9, 0, 0.6), "Vanne des autoclaves"],
	["Pistolet-mitrailleur", Vector3(-48.0, 0, CanneryZone.HALL_S - 1.2), "Pistolet-mitrailleur"],
	["Porte de la cale", CanneryZone.SLIP_GAPS[0] + Vector3(1.6, 0, 0), ""],
	["Chemin creux", Vector3(-35.5, 0, 45.0), ""],
	["Glacis est", Vector3(38.0, 0, 23.0), ""],
	["Fusil de bord de l'abri", Vector3(AbriZone.HOUSE_X1 - 1.2, 0, 30.0), "Fusil de bord"],
	["Cale du canot", AbriZone.SLIP + Vector3(0, 0, 1.8), ""],
	["Brèche de la lande", AbriZone.HEATH_GAP + Vector3(-1.6, 0, 0), ""],
	["Venelle du calvaire", Vector3(37.5, 0, 45.0), ""],
	# Back in by the fort's gate: the Drowned's paths may cross a barricade
	# (the courtyard's breaches), the player's cannot.
	["Devant la Porte du fort", Vector3(BourgZone.GATE_X, 0, 19.0), ""],
	["Retour dans la cour", Vector3(0.0, 0, 6.0), ""],
]
const TIME_PER_STOP := 60.0
const STUCK_TIME := 3.0

var game: MareeGame
var _passed := 0
var _failed := 0
var _walked := 0.0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	GameSettings.file = "user://tests_settings.cfg"
	GameSettings.load_once()
	GameSettings.language = "fr"
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	game.save_enabled = false
	root.add_child(game)
	for k in 10:
		await process_frame
	# Every door open, the power on (the valve's prompt needs it).
	for door: PaidDoor in game.arena.doors.values():
		if not door.is_open:
			door.open()
	game.restore_power()
	game.arena.rebake_navigation()
	while game.arena.baking:
		await process_frame
	for k in 30:
		await physics_frame
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var started := Time.get_ticks_msec()
	for stop: Array in STOPS:
		await _walk_to(stop[0], stop[1], stop[2])
		if _failed > 0:
			break
	Input.action_release("move_forward")
	print("BOT_TOUR walked=%.0f m in %.1f s (real)" % [_walked, (Time.get_ticks_msec() - started) / 1000.0])
	print("BOT_TOUR passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _walk_to(stop: String, goal: Vector3, prompt: String) -> void:
	var player := game.player
	var map := game.arena.nav_region.get_navigation_map()
	var path := NavigationServer3D.map_get_path(map, player.global_position, goal, true)
	if path.size() < 2 or Vector2(path[path.size() - 1].x - goal.x, path[path.size() - 1].z - goal.z).length() > 1.0:
		_fail("%s: no path from %s" % [stop, str(player.global_position.snapped(Vector3.ONE * 0.1))])
		return
	var corner := 1
	var time := 0.0
	var best := INF
	var since_progress := 0.0
	var last := player.global_position
	Input.action_press("move_forward")
	while true:
		await physics_frame
		var delta := 1.0 / Engine.physics_ticks_per_second
		time += delta
		var at := player.global_position
		_walked += Vector2(at.x - last.x, at.z - last.z).length()
		last = at
		if at.y < -1.0:
			_fail("%s: fell at %s" % [stop, str(at.snapped(Vector3.ONE * 0.1))])
			break
		var target := path[corner]
		var flat := Vector2(target.x - at.x, target.z - at.z)
		if flat.length() < 0.5 and corner < path.size() - 1:
			corner += 1
			best = INF
			since_progress = 0.0
			continue
		var left := Vector2(goal.x - at.x, goal.z - at.z).length()
		if left < 0.7:
			Input.action_release("move_forward")
			for k in 6:
				await physics_frame
			var shown := game.hud.interact_label.text
			if prompt.is_empty() or shown.contains(prompt):
				_pass("%s reached%s" % [stop, "" if prompt.is_empty() else " (%s)" % shown.strip_edges()])
			else:
				_fail("%s: reached but the prompt is '%s', not '%s'" % [stop, shown, prompt])
			return
		player._yaw = atan2(-flat.x, -flat.y)
		# Progress is towards the current corner of the path (a path may
		# lead away from the goal for a while).
		if flat.length() < best - 0.05:
			best = flat.length()
			since_progress = 0.0
		else:
			since_progress += delta
		if since_progress > STUCK_TIME:
			_fail("%s: stuck at %s (%.1f m to go)" % [stop, str(at.snapped(Vector3.ONE * 0.1)), left])
			break
		if time > TIME_PER_STOP:
			_fail("%s: not reached in %.0f s" % [stop, TIME_PER_STOP])
			break
	Input.action_release("move_forward")


func _pass(message: String) -> void:
	_passed += 1
	print("PASS: " + message)


func _fail(message: String) -> void:
	_failed += 1
	print("FAIL: " + message)
	push_error("FAIL: " + message)
