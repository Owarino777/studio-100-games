extends SceneTree
## Measures real frame times per quality preset on this machine: VSync off,
## 16 Drowned in view, 1 s warm-up then 5 s of samples per preset.
## Usage: godot --path . --resolution 1600x900 --script res://tools/benchmark.gd [-- lab]
## "lab": inside the powered laboratory, looking at the tanks.
## "phare": on the lighthouse's gallery, the whole station in view.
## "pluie": a fog night with its drizzle (any scene).
## "bourg": in the village square, the calvary and the café in view.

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
	await create_timer(1.0).timeout
	game.menu.close()
	paused = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var lab := OS.get_cmdline_user_args().has("lab")
	var tower := OS.get_cmdline_user_args().has("phare")
	var village := OS.get_cmdline_user_args().has("bourg")
	game.player.global_position = Vector3(-17.8, 0.1, 9.5) if lab else Vector3(0, 0.1, 12)
	game.player._yaw = PI / 2.0 if lab else 0.0
	game.player._pitch = deg_to_rad(-4)
	if lab:
		game.player.points = 5000
		game.shop.try_open(game.arena.lab.door)
		game.restore_power()
	for i in 16:
		var at := Vector3(-27 + (i / 8) * 3.0, 0.1, 3 + (i % 8) * 1.3) if lab else Vector3(-6 + (i % 8) * 1.7, 0.1, -2 - (i / 8) * 3.0)
		var d := game.spawn_drowned(at)
		d.global_position = at
		d.hold()
	if village:
		for door: PaidDoor in game.arena.doors.values():
			door.open()
		game.player.global_position = Vector3(-14.0, 0.1, 66.0)
		var look := BourgZone.CALVARY + Vector3(0, 1.5, 12.0) - game.player.global_position
		game.player._yaw = atan2(-look.x, -look.z)
		for d: Drowned in game.drowned_alive:
			d.global_position += Vector3(4.0, 0.0, 74.0)
	if tower:
		var at := Lighthouse._p(Lighthouse.lantern_door(), 3.7, Lighthouse.GALLERY_Y + 0.05)
		game.player.global_position = at
		var d := Vector3(10.0, 0.0, -10.0) - at
		game.player._yaw = atan2(-d.x, -d.z)
		game.player._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	var rain := OS.get_cmdline_user_args().has("pluie")
	if rain:
		game.arena.set_fog_night(true)
		game.arena.drizzle.follow = game.player.camera
		await create_timer(6.5).timeout
	print("BENCH rain=%s" % rain)
	print("BENCH scene=%s" % ("laboratoire" if lab else ("phare" if tower else ("bourg" if village else "cour"))))
	print("BENCH GPU=%s" % RenderingServer.get_video_adapter_name())
	for level in GameSettings.QUALITIES.size():
		Quality.apply(level, root, game.arena.environment, game.arena.lamps)
		game.arena.drizzle.set_quality(level)
		await create_timer(1.0).timeout
		var samples: Array[float] = []
		var start := Time.get_ticks_usec()
		var last := start
		while Time.get_ticks_usec() - start < 5_000_000:
			await process_frame
			var now := Time.get_ticks_usec()
			samples.append((now - last) / 1000.0)
			last = now
		samples.sort()
		var total := 0.0
		for s in samples:
			total += s
		var avg := total / samples.size()
		var p99 := samples[int(samples.size() * 0.99)]
		print("BENCH %-8s avg %.2f ms (%d i/s)  1%% lent %.2f ms" % [GameSettings.QUALITIES[level], avg, roundi(1000.0 / avg), p99])
	quit(0)
