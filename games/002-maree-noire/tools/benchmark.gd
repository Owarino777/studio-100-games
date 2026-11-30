extends SceneTree
## Measures real frame times per quality preset on this machine: VSync off,
## 16 Drowned in view, 1 s warm-up then 5 s of samples per preset.
## Usage: godot --path . --resolution 1600x900 --script res://tools/benchmark.gd

var game: MareeGame


func _initialize() -> void:
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	root.add_child(game)
	call_deferred("_run")


func _run() -> void:
	await create_timer(1.0).timeout
	game.menu.close()
	paused = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	game.player.global_position = Vector3(0, 0.1, 12)
	game.player._yaw = 0.0
	game.player._pitch = deg_to_rad(-4)
	for i in 16:
		var d := game.spawn_drowned(Vector3(-6 + (i % 8) * 1.7, 0.1, -2 - (i / 8) * 3.0))
		d.target = null
	print("BENCH GPU=%s" % RenderingServer.get_video_adapter_name())
	for level in GameSettings.QUALITIES.size():
		Quality.apply(level, root, game.arena.environment, game.arena.lamps)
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
