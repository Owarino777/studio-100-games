extends SceneTree
## Records real gameplay with Godot's Movie Maker (frame-exact, 30 fps).
## Usage: godot --path . --fixed-fps 30 --write-movie out.avi --script res://tools/rush_video.gd

var game: RushGame
var autopilot := false


func _initialize() -> void:
	game = (load("res://scenes/rush.tscn") as PackedScene).instantiate() as RushGame
	game.save = RushSave.new("user://video_save.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save.path))
	game.save.sound = false
	root.add_child(game)
	process_frame.connect(func() -> void:
		if autopilot and game.mode == "play" and game.sim != null:
			game.sim.autopilot())
	call_deferred("_run")


func _run() -> void:
	await _wait(2.0)
	game.start_level(0)
	await _wait(3.6)
	game._on_switch_tapped("s1")
	await _wait(5.0)
	game.start_level(4)
	autopilot = true
	await _wait(12.0)
	game.start_level(9)
	await _wait(14.0)
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
