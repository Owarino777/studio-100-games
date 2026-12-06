extends SceneTree
## Real-game captures of the Drowned (19th request): the four outfits under
## the courtyard lamps, faces up close, walking, striking, flinching, dying.
## Usage: godot --path . --resolution 1600x900 --script res://tools/capture_drowned.gd -- <out_dir>

var out_dir := "res://artifacts/captures_drowned"
var game: MareeGame


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	FileAccess.open(out_dir.path_join(".gdignore"), FileAccess.WRITE)
	GameSettings.file = "user://tests_settings.cfg"
	GameSettings.load_once()
	GameSettings.language = "fr"
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	game.save_enabled = false
	root.add_child(game)
	call_deferred("_run")


func _run() -> void:
	await _wait(1.0)
	game.menu.close()
	paused = false
	game.start_round(1)
	# Untouchable for the shots (health regenerates up to its maximum).
	game.player._spared = 1.0e9
	await _wait(0.5)
	for d: Drowned in game.drowned_alive.duplicate():
		d.queue_free()
	game.drowned_alive.clear()
	# Lineup, standing.
	var x := -2.4
	var lineup: Array[Drowned] = []
	for outfit_name: String in Drowned.OUTFITS:
		Drowned.force_outfit = outfit_name
		var d := game.spawn_drowned(Vector3(x, 0.1, 2))
		d.global_position = Vector3(x, 0.1, 2)
		d.hold()
		lineup.append(d)
		x += 1.6
	Drowned.force_outfit = ""
	_look(Vector3(0, 0.1, 6.2), Vector3(0, 1.0, 2))
	await _wait(1.2)
	await _shot("d01-lineup")
	_look(Vector3(-1.7, 0.1, 4.6), Vector3(-1.2, 1.2, 2))
	await _wait(0.3)
	await _shot("d02-lineup-side")
	# Faces.
	# Faces, through a free camera (the player's body cannot float).
	var cam := Camera3D.new()
	cam.fov = 40.0
	game.add_child(cam)
	var k := 0
	for d in lineup:
		var head: Vector3 = d._head_shape.global_position
		var front := d.global_transform.basis.z.normalized()
		cam.global_position = head + front * 0.75 + Vector3(0.15, 0.05, 0)
		cam.look_at(head, Vector3.UP)
		cam.make_current()
		await _wait(0.2)
		await _shot("d03-face-%d" % k)
		k += 1
	cam.global_position = lineup[0].global_position + Vector3(0.8, 1.0, 1.6)
	cam.look_at(lineup[0].global_position + Vector3(0, 0.8, 0), Vector3.UP)
	await _wait(0.1)
	await _shot("d03-body-0")
	game.player.camera.make_current()
	# Walking towards the player, then striking.
	for d in lineup:
		d.targets = [game.player]
		d.target = game.player
	_look(Vector3(0.6, 0.1, 6.5), Vector3(0, 1.0, 2))
	await _wait(0.9)
	await _shot("d04-walk")
	await _wait(1.4)
	await _shot("d05-close")
	await _wait(1.0)
	await _shot("d06-strike")
	# Flinch.
	var hit := lineup[1]
	hit.take_hit(5.0, false, Vector3(0, 0, -1))
	await _wait(0.12)
	await _shot("d07-flinch")
	# Death (ragdoll) seen a second later.
	hit.take_hit(10000.0, true, Vector3(0.2, 0, -1).normalized())
	await _wait(1.2)
	_look(game.player.global_position + Vector3(1.5, 0, 0.5), hit.global_position + Vector3(0, 0.2, 0))
	await _shot("d08-ragdoll")
	print("MAREE_CAPTURE done -> %s" % out_dir)
	quit(0)


func _look(from: Vector3, at: Vector3) -> void:
	var player := game.player
	player.global_position = from
	var d := at - (from + Vector3(0, 1.62, 0))
	player._yaw = atan2(-d.x, -d.z)
	player._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player._update_view(0.0, false, false)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	var image := root.get_texture().get_image()
	image.save_png(out_dir.path_join(shot_name + ".png"))
	print("MAREE_CAPTURE %s" % shot_name)
