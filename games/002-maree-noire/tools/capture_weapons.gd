extends SceneTree
## Real-render close-ups of the first-person weapons: hip, aiming, reload,
## for tuning the viewmodel. Usage:
## godot --path . --resolution 1600x900 --script res://tools/capture_weapons.gd -- <out_dir>

var out_dir := "res://artifacts/captures"
var game: MareeGame


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	game.save_enabled = false
	root.add_child(game)
	call_deferred("_run")


func _run() -> void:
	await _wait(1.0)
	game.menu.close()
	paused = false
	var player := game.player
	player.global_position = Vector3(-3, 0.1, 5)
	player._yaw = 0.3
	player._pitch = -0.05
	for id: int in 4:
		player.give_weapon(["pistol", "rifle", "shotgun", "smg"][id])
		await _wait(0.8)
		Input.action_release("aim")
		await _wait(0.6)
		await _shot("w%d-hip" % id)
		Input.action_press("aim")
		await _wait(0.8)
		await _shot("w%d-ads" % id)
		Input.action_release("aim")
		await _wait(0.6)
		var held := player.weapons[player.current]
		# Reload sequence: hand to the well, at the belt, carrying up, seated.
		player.viewmodel.play_reload(held.data.reload)
		var at := 0.0
		for f: float in [0.12, 0.3, 0.48, 0.63]:
			await _wait(held.data.reload * (f - at))
			at = f
			await _shot("w%d-reload-%02d" % [id, int(f * 100)])
		await _wait(1.5)
	print("MAREE_CAPTURE done -> %s" % out_dir)
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join(shot_name + ".png"))
	print("MAREE_CAPTURE %s" % shot_name)
