extends SceneTree
## Renders the real scene from free viewpoints (map dressing checks).
## Usage: godot --path . --resolution 1600x900 --script res://tools/capture_view.gd -- <out_dir> name:x,y,z:tx,ty,tz ...
## A "rain" spec turns on a fog night with its drizzle, already soaked, for
## the views after it. "absents": a wax cross, then the ossuary (WaxCrosses).
## "job": Job Le Bihan's quest step by step through the player's eyes
## (JobQuest), then his punt seen from the slip.
## A "repair" spec shoots the player nailing a plank back
## at the north breach, through the player's own camera (repair_a: the
## plank laid and the hammer raised, repair_b: the second blow).

var game: MareeGame


func _initialize() -> void:
	# Never the player's own settings file.
	GameSettings.file = "user://tests_settings.cfg"
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	game.save_enabled = false
	root.add_child(game)
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	FileAccess.open(out_dir.path_join(".gdignore"), FileAccess.WRITE)
	game.menu.close()
	paused = false
	game.hud.visible = false
	for k in 90:
		await process_frame
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 600.0
	root.add_child(cam)
	cam.make_current()
	for spec in args.slice(1):
		if spec == "rain":
			game.arena.set_fog_night(true)
			game.arena.drizzle.follow = cam
			game.arena.drizzle._process(Drizzle.SOAK_TIME)
			# The fog thickens over 6 seconds.
			for k in 420:
				await process_frame
			continue
		if spec == "absents":
			await _absents_shots(out_dir, cam)
			continue
		if spec == "job":
			await _job_shots(out_dir, cam)
			continue
		if spec == "repair":
			await _repair_shots(out_dir, cam)
			continue
		if spec == "hands":
			await _hands_shots(out_dir, cam)
			continue
		if spec == "film":
			await _film_shots(out_dir, cam)
			continue
		var parts: PackedStringArray = spec.split(":")
		var at := _vec(parts[1])
		cam.global_position = at
		cam.look_at(_vec(parts[2]), Vector3.UP)
		for k in 30:
			await process_frame
		root.get_texture().get_image().save_png(out_dir.path_join(parts[0] + ".png"))
		print("VIEW %s" % parts[0])
	quit(0)


func _repair_shots(out_dir: String, cam: Camera3D) -> void:
	game.hud.visible = true
	game.player.camera.make_current()
	var north: Barricade = game.arena.barricades[0]
	for k in 3:
		north.tear()
	game.player.global_position = Vector3(-0.6, 0.1, -14.5)
	game.player._yaw = 0.15
	game.player._pitch = deg_to_rad(-12)
	for k in 60:
		await process_frame
	game.repair_cooldown = 0.0
	game.shop.repair_once(north)
	for spec: Array in [["repair_a", 0.5], ["repair_b", 0.26]]:
		await create_timer(spec[1]).timeout
		root.get_texture().get_image().save_png(out_dir.path_join(String(spec[0]) + ".png"))
		print("VIEW %s" % spec[0])
	game.hud.visible = false
	cam.make_current()


## "hands": the first-person arms with each kind of weapon, under the
## courtyard's lamps (the arms' look).
func _hands_shots(out_dir: String, cam: Camera3D) -> void:
	game.player.camera.make_current()
	game.player.global_position = Vector3(2.0, 0.1, -6.0)
	game.player._yaw = PI * 0.75
	game.player._pitch = deg_to_rad(-4)
	for id: String in ["pistol", "rifle", "shotgun"]:
		if id != "pistol":
			game.player.give_weapon(id)
		for k in 90:
			await process_frame
		root.get_texture().get_image().save_png(out_dir.path_join("hands_%s.png" % id))
		print("VIEW hands_%s" % id)
	cam.make_current()


## "film": the opening film (IntroFilm), one frame in each shot.
func _film_shots(out_dir: String, cam: Camera3D) -> void:
	game._start_film()
	for k in IntroFilm.SHOTS.size():
		var length: float = IntroFilm.SHOTS[k][4]
		await create_timer(length * 0.7).timeout
		root.get_texture().get_image().save_png(out_dir.path_join("film_%d.png" % (k + 1)))
		print("VIEW film_%d" % (k + 1))
		await create_timer(length * 0.3).timeout
	await create_timer(1.5).timeout
	root.get_texture().get_image().save_png(out_dir.path_join("film_end.png"))
	print("VIEW film_end")
	cam.make_current()


## "absents": a wax cross on the courtyard's ground, then the ossuary's
## page once the six are laid, with a radio message typed over it.
func _absents_shots(out_dir: String, cam: Camera3D) -> void:
	game.hud.visible = true
	game.player.camera.make_current()
	for door: PaidDoor in game.arena.doors.values():
		door.open()
	var p: Vector3 = WaxCrosses.ABSENTS[0][2]
	game.player.global_position = p + Vector3(0.9, 0.1, 1.2)
	game.player._yaw = atan2(0.9, 1.2)
	game.player._pitch = deg_to_rad(-38)
	for k in 60:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("absents_croix.png"))
	print("VIEW absents_croix")
	for i in WaxCrosses.ABSENTS.size():
		game.crosses.pick(i)
	game.player.global_position = EnclosZone.OSSUARY + Vector3(0, 0.1, 2.4)
	game.player._yaw = 0.0
	game.player._pitch = deg_to_rad(-5)
	game.lay_crosses()
	game.hud.show_intro(Lang.t(StoryRadio.message(6)))
	for k in 240:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("absents_ossuaire.png"))
	print("VIEW absents_ossuaire")
	game.hud.visible = false
	cam.make_current()


## "job": the voice in the street, a cold fire, the oil can, a fire lit
## again, Yves's lantern, Job's corner, then his punt leaving the slip.
func _job_shots(out_dir: String, cam: Camera3D) -> void:
	game.hud.visible = true
	game.player.camera.make_current()
	for door: PaidDoor in game.arena.doors.values():
		door.open()
	var job := game.job
	var shots := [
		["job_voix", Vector3(3.0, 0.1, 38.0), Vector3(8.3, 0.8, 46.0), 260],
		["job_froid", JobQuest.FIRES[1] + Vector3(1.3, 0.1, -1.1), JobQuest.FIRES[1] + Vector3(0, 0.6, 0), 40],
		["job_bidon", JobQuest.CAN_AT + Vector3(1.0, 0.1, 1.2), JobQuest.CAN_AT + Vector3(0, 0.2, 0), 40],
		["job_feu", JobQuest.FIRES[1] + Vector3(4.5, 0.1, -3.5), BourgZone.CALVARY + Vector3(0, 1.0, 0), 90],
		["job_lanterne", BourgZone.CALVARY + Vector3(2.0, 0.1, -3.4), JobQuest.LANTERN_AT, 200],
		["job_coin", JobQuest.CORNER + Vector3(1.9, 0.1, 2.6), JobQuest.CORNER + Vector3(0.2, 0.2, 0.6), 40],
	]
	for shot: Array in shots:
		match shot[0]:
			"job_bidon":
				pass
			"job_feu":
				job.take_can()
				for i in JobQuest.FIRES.size():
					job.light_fire(i)
			"job_lanterne":
				job.light_lantern()
		var from: Vector3 = shot[1]
		var to: Vector3 = shot[2]
		var eye := from + Vector3(0, 1.6, 0)
		game.player.global_position = from
		game.player._yaw = atan2(-(to - eye).x, -(to - eye).z)
		game.player._pitch = atan2(to.y - eye.y, Vector2(to.x - eye.x, to.z - eye.z).length())
		for k in int(shot[3]):
			await process_frame
		root.get_texture().get_image().save_png(out_dir.path_join(str(shot[0]) + ".png"))
		print("VIEW %s" % shot[0])
	job.read_book()
	for k in 120:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("job_livre.png"))
	print("VIEW job_livre")
	game.hud.hide_note()
	game.hud.visible = false
	# Out of the free views that follow.
	game.player.global_position = Vector3(0, 0.1, 9)
	cam.make_current()
	cam.global_position = AbriZone.SLIP + Vector3(1.5, 1.7, -3.0)
	for k in 360:
		cam.look_at(job.boat.global_position + Vector3(0, 0.6, 0) if job.boat != null else Vector3(50, 0, -10), Vector3.UP)
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("job_barque.png"))
	print("VIEW job_barque")


func _vec(text: String) -> Vector3:
	var n := text.split_floats(",")
	return Vector3(n[0], n[1], n[2])
