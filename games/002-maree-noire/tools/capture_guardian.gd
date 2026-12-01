extends SceneTree
## Real-render shots of the Guardian of the Fosse next to an ordinary
## Drowned, for tuning the boss. Usage:
## godot --path . --resolution 1280x720 --script res://tools/capture_guardian.gd -- <out_dir>

var game: MareeGame


func _initialize() -> void:
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	game.save_enabled = false
	root.add_child(game)
	call_deferred("_run")


func _run() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	FileAccess.open(out_dir.path_join(".gdignore"), FileAccess.WRITE)
	await create_timer(1.0).timeout
	game.menu.close()
	paused = false
	var player := game.player
	player.input_enabled = false
	player.global_position = Vector3(0, 0.1, 10)
	player._yaw = 0.0
	player._pitch = 0.05
	var guardian := game.spawn_guardian(Vector3(1.2, 0.2, 3.0))
	var other := game.spawn_drowned(Vector3(-1.4, 0.2, 3.5))
	for drowned: Drowned in [guardian, other]:
		drowned.speed = 0.0
	await create_timer(1.5).timeout
	_save(out_dir, "guardian-front")
	player.global_position = Vector3(4.5, 0.1, 6.5)
	player._yaw = 0.6
	await create_timer(0.6).timeout
	_save(out_dir, "guardian-side")
	print("MAREE_CAPTURE done")
	quit(0)


func _save(out_dir: String, shot: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join(shot + ".png"))
	print("MAREE_CAPTURE %s" % shot)
