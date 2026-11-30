extends SceneTree
## Drives the real Rush scene and saves rendered frames (not mock-ups).
## Usage: godot --path . --resolution 720x1560 --script res://tools/rush_capture.gd -- <out_dir>

var out_dir := "res://build/captures"
var game: RushGame
var autopilot := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	# Captures must not touch the player's real save.
	game = (load("res://scenes/rush.tscn") as PackedScene).instantiate() as RushGame
	game.save = RushSave.new("user://capture_save.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save.path))
	game.save.stars = {"rush-01": 3, "rush-02": 2, "rush-03": 3, "rush-04": 1, "rush-05": 2, "rush-06": 2, "rush-07": 2}
	game.save.best = {"rush-endless": 7400}
	root.add_child(game)
	process_frame.connect(func() -> void:
		if autopilot and game.mode == "play" and game.sim != null:
			game.sim.autopilot())
	call_deferred("_run")


func _run() -> void:
	await _wait(2.5)
	await _shot("01-menu")
	game.start_level(0)
	await _wait(3.4)
	await _shot("02-level1-tutorial")
	game._on_switch_tapped("s1")
	await _until(func() -> bool: return game.sim.delivered_ok >= 1)
	await _wait(0.12)
	await _shot("03-level1-delivery")
	game.start_level(4)
	autopilot = true
	await _wait(10.0)
	await _shot("04-level5-rush")
	autopilot = false
	await _until(func() -> bool: return game.sim.delivered_bad >= 1, 20.0)
	await _wait(0.1)
	await _shot("05-level5-mistake")
	game._set_paused(true)
	await _wait(0.6)
	await _shot("06-pause")
	game.start_level(2)
	autopilot = true
	await _until(func() -> bool: return game.mode == "results", 120.0)
	await _wait(1.8)
	await _shot("07-results")
	game.start_level(game.levels.size() - 1)
	await _wait(40.0)
	await _shot("08-endless")
	game.start_level(5)
	await _wait(9.0)
	await _shot("09-level6-twins")
	game.start_level(9)
	await _until(func() -> bool: return game.sim.combo == 5, 60.0)
	await _wait(0.2)
	await _shot("10-level10-combo")
	autopilot = false
	game.show_menu()
	game._chapter = "port"
	game._refresh_level_list()
	await _wait(1.0)
	await _shot("11-menu-port")
	var port_first := game._first_of_chapter("port")
	game.start_level(port_first + 1)
	autopilot = true
	await _until(func() -> bool: return game.sim.trains.filter(func(t: Dictionary) -> bool: return t["waiting"]).size() >= 1, 60.0)
	await _wait(0.3)
	await _shot("12-port2-bridge-queue")
	game.start_level(port_first + 9)
	await _until(func() -> bool: return game.sim.trains.any(func(t: Dictionary) -> bool: return t["express"]), 60.0)
	await _wait(6.0)
	await _shot("13-port10-express")
	autopilot = false
	game.start_level(port_first)
	await _wait(5.0)
	await _shot("14-port1-hint")
	game.start_level(game._daily_index())
	autopilot = true
	await _wait(15.0)
	await _shot("15-daily")
	autopilot = false
	game.start_level(2)
	await _until(func() -> bool: return game.mode == "results", 120.0)
	await _wait(1.5)
	await _shot("16-defeat-explained")
	print("RUSH_CAPTURE done -> %s" % out_dir)
	quit(0)


func _until(condition: Callable, timeout: float = 30.0) -> void:
	var waited := 0.0
	while not condition.call() and waited < timeout:
		await process_frame
		waited += get_root().get_process_delta_time()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	image.save_png(path)
	print("RUSH_CAPTURE %s %dx%d" % [path, image.get_width(), image.get_height()])
