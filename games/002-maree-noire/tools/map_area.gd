extends SceneTree
## Measures the walkable area (MapArea): every paid door opened, the
## navigation rebaked, then one line per zone and the total.
## Usage: godot --headless --path . --script res://tools/map_area.gd

var game: MareeGame


func _initialize() -> void:
	GameSettings.file = "user://tests_settings.cfg"
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	game.save_enabled = false
	root.add_child(game)
	call_deferred("_run")


func _run() -> void:
	for i in 5:
		await process_frame
	for door: PaidDoor in game.arena.doors.values():
		door.open()
	for i in 3:
		await physics_frame
	game.arena.nav_region.bake_navigation_mesh(false)
	for i in 3:
		await physics_frame
	var area := MapArea.measure(game.arena)
	for z: Array in MapArea.ZONES:
		print("MAP_ZONE %s=%d" % [z[0], roundi(float(area.zones.get(z[0], 0.0)))])
	print("MAP_ZONE autres=%d" % roundi(area.outside))
	print("MAP_AREA total=%d (x%.2f)" % [roundi(area.total), area.total / MapArea.BEFORE_LOT_6])
	quit(0)
