extends SceneTree
## Measures how big the map really is for the player: every paid door
## opened, the navigation rebaked, then the area of the navigation polygons
## the player can walk to from the start: a flood from polygon to polygon
## that never crosses a player-only clip, so the Drowned's ground outside
## the breaches and unconnected roofs do not count. Square metres on the
## ground plane (the lighthouse stair, joined by links, is left out).
## Usage: godot --headless --path . --script res://tools/map_area.gd
## Prints MAP_AREA total=<m2> and one line per zone box (ZONES below).

## Rough zone boxes [name, x0, x1, z0, z1] to see where the area is.
const ZONES := [
	["Cour", -16.3, 16.3, -16.0, 16.0],
	["Laboratoire", -32.0, -16.3, -16.0, 16.0],
	["Quai", 16.3, 32.0, -16.0, 16.0],
	["Bassin", 10.0, 36.0, -40.0, -16.0],
	["Digue et Phare", 20.0, 42.0, -60.0, -40.0],
]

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
	var space := game.arena.get_world_3d().direct_space_state
	var mesh := game.arena.nav_region.navigation_mesh
	var verts := mesh.get_vertices()
	var count := mesh.get_polygon_count()
	var areas: Array[float] = []
	var centres: Array[Vector3] = []
	# Polygons sharing an edge (two vertex indices) are neighbours.
	var edges := {}
	for p in count:
		var poly := mesh.get_polygon(p)
		var area := 0.0
		var centre := Vector3.ZERO
		for k in poly.size():
			var a := verts[poly[k]]
			var b := verts[poly[(k + 1) % poly.size()]]
			area += a.x * b.z - b.x * a.z
			centre += a
			var key := Vector2i(mini(poly[k], poly[(k + 1) % poly.size()]), maxi(poly[k], poly[(k + 1) % poly.size()]))
			if not edges.has(key):
				edges[key] = []
			(edges[key] as Array).append(p)
		areas.append(absf(area) / 2.0)
		centres.append(centre / poly.size())
	var neighbours: Array[Array] = []
	neighbours.resize(count)
	for p in count:
		neighbours[p] = []
	for pair: Array in edges.values():
		for a: int in pair:
			for b: int in pair:
				if a != b:
					neighbours[a].append(b)
	# Flood from the polygon under the player's start, never through a clip.
	var first := 0
	for p in count:
		if centres[p].distance_to(game.arena.player_start) < centres[first].distance_to(game.arena.player_start):
			first = p
	var seen := {first: true}
	var queue: Array[int] = [first]
	while not queue.is_empty():
		var p: int = queue.pop_back()
		for q: int in neighbours[p]:
			if seen.has(q):
				continue
			var ray := PhysicsRayQueryParameters3D.create(centres[p] + Vector3.UP, centres[q] + Vector3.UP, StationArena.LAYER_PLAYER_CLIP)
			if not space.intersect_ray(ray).is_empty():
				continue
			seen[q] = true
			queue.append(q)
	var total := 0.0
	var per_zone := {}
	var outside := 0.0
	for p: int in seen:
		total += areas[p]
		var found := false
		for z: Array in ZONES:
			if centres[p].x >= z[1] and centres[p].x < z[2] and centres[p].z >= z[3] and centres[p].z < z[4]:
				per_zone[z[0]] = float(per_zone.get(z[0], 0.0)) + areas[p]
				found = true
				break
		if not found:
			outside += areas[p]
	for z: Array in ZONES:
		print("MAP_ZONE %s=%d" % [z[0], roundi(float(per_zone.get(z[0], 0.0)))])
	print("MAP_ZONE autres=%d" % roundi(outside))
	print("MAP_AREA total=%d" % roundi(total))
	quit(0)
