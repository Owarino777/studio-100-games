class_name Dressing
extends RefCounted
## Detail pass on the station (playtest 7: "trop carré, trop plat, trop
## démo"). The fort's granite walls get capstones and buttresses; the
## station's machinery runs along them (pipes, junction boxes, wall lamps);
## a travelling crane spans the quay. Real Poly Haven models (CC0) where one
## exists; plain boxes only for masonry and steel columns.

const M := "res://assets/polyhaven/models/%s/%s_1k.gltf"
## Buttress spacing along the fort walls (m).
const BUTTRESS_EVERY := 5.5


static func build(arena: StationArena) -> void:
	_masonry(arena)
	_machinery(arena)
	_crane(arena)
	_roof_stair(arena)


## Capstones on every full-height granite wall, and buttresses along the
## long runs: the walls stop reading as flat boxes.
static func _masonry(arena: StationArena) -> void:
	var walls: Array[Array] = []
	for body in arena.nav_region.get_children():
		if not body is StaticBody3D:
			continue
		var mesh: MeshInstance3D = null
		for child in body.get_children():
			if child is MeshInstance3D:
				mesh = child
		if mesh == null or mesh.material_override != arena._mats["wall"] or not mesh.mesh is BoxMesh:
			continue
		var size: Vector3 = (mesh.mesh as BoxMesh).size
		if not is_equal_approx(size.y, StationArena.WALL_H):
			continue
		walls.append([(body as Node3D).position, size])
	for wall: Array in walls:
		var pos: Vector3 = wall[0]
		var size: Vector3 = wall[1]
		arena._box(Vector3(size.x + 0.3, 0.24, size.z + 0.3), Vector3(pos.x, StationArena.WALL_H + 0.12, pos.z), "wall", 0.0, false)
		var along_x := size.x > size.z
		var length := size.x if along_x else size.z
		var count := int(length / BUTTRESS_EVERY)
		for k in range(1, count + 1):
			var offset := -length / 2.0 + k * length / (count + 1)
			var at := pos + (Vector3(offset, 0, 0) if along_x else Vector3(0, 0, offset))
			var foot := Vector3(0.7, StationArena.WALL_H - 0.4, 1.3) if along_x else Vector3(1.3, StationArena.WALL_H - 0.4, 0.7)
			arena._box(foot, Vector3(at.x, (StationArena.WALL_H - 0.4) / 2.0, at.z), "wall")


## Pipes, junction boxes and lamps on the station's concrete buildings.
static func _machinery(arena: StationArena) -> void:
	# Central block (x -5..5, z -9.5..-2.5): pipe runs on its side faces.
	# (East face only: the west face carries the service stair.)
	for spec: Array in [[Vector3(5.12, 1.2, -3.4), PI / 2.0], [Vector3(5.12, 1.2, -8.6), PI / 2.0],
			[Vector3(-18.0, 1.4, -15.62), 0.0], [Vector3(-28.5, 1.4, -15.62), 0.0]]:
		_model(arena, "modular_industrial_pipes_01", spec[0], Basis(Vector3.UP, spec[1]) * Basis.from_scale(Vector3.ONE * 1.5), false)
	# Junction boxes by the doors the power runs to.
	for spec: Array in [[Vector3(-15.55, 0.0, 10.3), PI / 2.0], [Vector3(3.2, 0.0, -2.3), 0.0], [Vector3(15.5, 0.0, -11.9), -PI / 2.0]]:
		_model(arena, "utility_box_01", spec[0], Basis(Vector3.UP, spec[1]), true)
	# Caged wall lamps beside the breaches (light comes from the lamp posts).
	for spec: Array in [[Vector3(-2.6, 3.0, -15.62), 0.0], [Vector3(2.6, 3.0, -15.62), 0.0], [Vector3(15.62, 3.0, 4.6), -PI / 2.0],
			[Vector3(-15.62, 3.0, -5.6), PI / 2.0], [Vector3(10.4, 3.0, 15.62), PI]]:
		_model(arena, "industrial_wall_lamp", spec[0], Basis(Vector3.UP, spec[1]), false)
	# Fuel cans and an army surplus crate by the cover, things people used.
	for spec: Array in [[Vector3(-8.9, 0.0, 3.6), 0.4], [Vector3(-9.2, 0.0, 3.1), 1.9], [Vector3(10.0, 0.0, -9.9), 0.2], [Vector3(29.0, 0.0, -14.9), 2.4]]:
		_model(arena, "metal_jerrycan", spec[0], Basis(Vector3.UP, spec[1]), false)
	for spec: Array in [[Vector3(-12.6, 0.0, 9.4), 0.3], [Vector3(20.5, 0.0, 13.6), -0.2]]:
		_model(arena, "old_military_crate", spec[0], Basis(Vector3.UP, spec[1]), true)


## A travelling crane over the quay on two steel rails and four columns:
## the quay gets a skyline, and the beam is a landmark from the courtyard.
static func _crane(arena: StationArena) -> void:
	var at := Vector3(24.0, 7.0, -2.5)
	_model(arena, "overhead_crane", at, Basis.IDENTITY, false)
	# The rails run along x, 4 m apart (model: z -0.96 and +3.04, top at -0.4).
	var top := at.y - 0.45
	for x: float in [at.x - 6.0, at.x + 6.0]:
		for z: float in [at.z - 0.96, at.z + 3.04]:
			arena._box(Vector3(0.32, top, 0.32), Vector3(x, top / 2.0, z), "metal")


## Straight steel service stair up the central block's west face to a flat
## roof with a parapet: a vantage point with a single way down, which the
## Drowned can climb too (one sloped collider carries both the player and
## the navigation mesh; the treads are only seen).
const STAIR_X := -6.1
const STAIR_FOOT_Z := -0.5
const STAIR_TOP_Z := -8.0
const ROOF_Y := 5.4


static func _roof_stair(arena: StationArena) -> void:
	var run := STAIR_FOOT_Z - STAIR_TOP_Z
	var angle := atan2(ROOF_Y, run)
	var length := Vector2(run, ROOF_Y).length()
	var mid := Vector3(STAIR_X, ROOF_Y / 2.0, (STAIR_FOOT_Z + STAIR_TOP_Z) / 2.0)
	var up := Vector3(0, cos(angle), sin(angle))
	var ramp := StaticBody3D.new()
	ramp.collision_layer = StationArena.LAYER_WORLD
	ramp.position = mid - up * 0.1
	ramp.rotation.x = angle
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.3, 0.2, length)
	shape.shape = box
	ramp.add_child(shape)
	arena.nav_region.add_child(ramp)
	var steps := int(round(ROOF_Y / 0.2))
	for k in steps:
		var t := (k + 0.5) / steps
		arena._box(Vector3(1.2, 0.05, run / steps + 0.04), Vector3(STAIR_X, ROOF_Y * t - 0.03, STAIR_FOOT_Z - run * t), "metal", 0.0, false)
	# Stringers and handrails, on both sides.
	for side: float in [-0.65, 0.65]:
		var stringer := arena._box(Vector3(0.06, 0.3, length), mid + Vector3(side, -0.12, 0), "metal", 0.0, false)
		stringer.rotation.x = angle
		var rail := arena._box(Vector3(0.05, 0.05, length), mid + Vector3(side, 0.95, 0), "metal", 0.0, false)
		rail.rotation.x = angle
		for k in 5:
			var t := (k + 0.5) / 5.0
			arena._box(Vector3(0.05, 0.95, 0.05), Vector3(STAIR_X + side, ROOF_Y * t + 0.47, STAIR_FOOT_Z - run * t), "metal", 0.0, false)
	# Landing at the top, flush with the roof.
	arena._box(Vector3(1.5, 0.2, 1.7), Vector3(STAIR_X, ROOF_Y - 0.1, STAIR_TOP_Z - 0.85), "metal")
	# Roof parapet (0.6 m), open where the landing meets the roof.
	var low := 0.6
	arena._box(Vector3(10.6, low, 0.25), Vector3(0, ROOF_Y + low / 2.0, -2.32), "lab")
	arena._box(Vector3(10.6, low, 0.25), Vector3(0, ROOF_Y + low / 2.0, -9.68), "lab")
	arena._box(Vector3(0.25, low, 7.6), Vector3(5.18, ROOF_Y + low / 2.0, -6.0), "lab")
	arena._box(Vector3(0.25, low, 5.4), Vector3(-5.18, ROOF_Y + low / 2.0, -4.9), "lab")
	# Things on a station roof: the radio mast's crate, a fuel can, a vent.
	_model(arena, "old_military_crate", Vector3(2.5, ROOF_Y, -7.8), Basis(Vector3.UP, 0.2), true)
	_model(arena, "metal_jerrycan", Vector3(-3.6, ROOF_Y, -9.2), Basis(Vector3.UP, 1.1), false)
	arena._box(Vector3(1.2, 0.9, 1.2), Vector3(1.5, ROOF_Y + 0.45, -4.0), "metal")


static func _model(arena: StationArena, id: String, pos: Vector3, basis: Basis, collide: bool) -> Node3D:
	return QuayZone._model(arena, id, pos, basis, collide)
