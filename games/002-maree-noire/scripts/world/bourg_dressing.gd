class_name BourgDressing
extends RefCounted
## The village's set dressing (art direction: docs/ART_BIBLE.md, "Le
## bourg"). Kerlann was evacuated in a hurry by the prefecture's bus on the
## evening of 13 November 1974 (docs/STORY.md), the spring tide at 112;
## the sea came in after. Three stories told by objects, never by text alone:
## - the evacuation: suitcases dropped in the street, a car left under its
##   cover, a hand truck on its side, the café's terrace knocked over;
## - the night before: the gendarmes' checkpoint at the fort gate (police
##   barriers, crates), sandbags against the tide round the calvary, and
##   the fires and lanterns Job Le Bihan keeps burning, the old skipper who
##   would not get on the bus (never seen);
## - the sea in the streets: wet drag marks and wrack from the garden
##   gates, nets and pots, puddles, low mist in the sunken lanes.
## Plus village life: poles and sagging wires, gutters, window boxes,
## washing lines, notices on the walls, lanterns lit for the absent on the
## calvary's steps. Small things never collide (no snagging); the car,
## crates, sandbags and braziers do (cover). Nothing stands in a doorway,
## a lane gate, a barricade's approach or the loop round the calvary
## (tests/scene_runner.gd, _test_village_dressing).

const POLE_TOP := 6.6
## The alleys between the two house rows (z).
const ROW_GAP := Vector2(44.0, 48.0)

var arena: StationArena
var _cables := SurfaceTool.new()
var _cable_count := 0
static var _net: StandardMaterial3D
static var _trail_albedo: ImageTexture
static var _trail_orm: ImageTexture


## The builders alone, for the other zones' dressing (EnclosDressing...):
## call finish() once done (it commits the wires).
static func helper(on: StationArena) -> BourgDressing:
	var d := BourgDressing.new()
	d.arena = on
	d._cables.begin(Mesh.PRIMITIVE_TRIANGLES)
	return d


func finish() -> void:
	_finish_cables()


## A Poly Haven model as dressing (BourgZone.prop).
func put(id: String, pos: Vector3, yaw: float, collide: bool, scale: float = 1.0) -> Node3D:
	return _m(id, pos, yaw, collide, scale)


## A plain box of `mat`, visual only.
func piece(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	return _box(size, pos, mat)


## Dark weathered wood (poles, frames, oars).
static func wood() -> StandardMaterial3D:
	return _pole_mat()


## Many small flat things (one multimesh).
func scatter(xforms: Array[Transform3D], size: Vector3, material: Material, copies: int = 1) -> void:
	_scatter(xforms, size, material, copies)


## Hessian (sandbags, sacks of salt).
static func hessian() -> StandardMaterial3D:
	return _burlap()


static func build(on: StationArena) -> BourgDressing:
	var d := helper(on)
	d._glacis()
	d._street()
	d._square()
	d._cafe()
	d._lanes()
	d._poles()
	d._mist()
	d._kerbs()
	d._debris()
	d._painted_ads()
	d._finish_cables()
	return d


# --------------------------------------------------------------- places

## The fort gate: the gendarmes' checkpoint of the evacuation either side
## of the road (sandbags, a fire, their crates), the
## things the evacuees dropped on the way up to the fort, nets drying.
func _glacis() -> void:
	var gx := BourgZone.GATE_X
	sandbags(Vector3(gx - 7.2, 0, 21.0), Vector3(gx - 4.3, 0, 21.6))
	sandbags(Vector3(gx + 7.3, 0, 21.6), Vector3(gx + 10.2, 0, 21.0))
	var brazier := Brazier.new()
	brazier.setup(arena, Vector3(gx - 8.6, 0, 19.6))
	_m("wooden_military_crate", Vector3(gx - 9.6, 0, 22.2), 0.35, true)
	_m("Lantern_01", Vector3(gx - 9.4, 0.47, 22.1), 0.0, false)
	_m("wooden_crate_01", Vector3(gx + 11.4, 0, 20.4), -0.2, true)
	_m("wooden_crate_01", Vector3(gx + 11.3, 0.35, 20.5), 0.15, false)
	# Dropped on the road up to the fort.
	_m("vintage_suitcase", Vector3(gx + 3.2, 0, 26.4), 0.5, false)
	var truck := _m("hand_truck", Vector3(gx - 1.5, 0.3, 27.6), 1.2, false)
	if truck != null:
		truck.rotation = Vector3(0, 1.2, PI / 2.0)
	# Driftwood thrown up on the grass by the last tides.
	_m("dead_tree_trunk", Vector3(-31.0, 0.05, 26.5), 0.4, true)
	_m("dead_tree_trunk", Vector3(33.0, 0.05, 27.2), 2.6, true)
	# Nets drying on a frame, lobster pots stacked under them.
	net_frame(Vector3(24.0, 0, 28.0), Vector3(30.0, 0, 28.0))
	for spec: Array in [[Vector3(25.0, 0, 26.6), 0.0], [Vector3(25.9, 0, 26.8), 0.0], [Vector3(25.45, 0.46, 26.7), 0.0], [Vector3(28.6, 0, 26.5), 0.0]]:
		lobster_pot(spec[0])
	# Grass along the fort's foot and the field walls.
	for x: float in [-36.0, -24.0, -14.0, 14.0, 26.0, 36.0]:
		_m("grass_medium_01", Vector3(x, 0, StationArena.HALF + 0.55), 0.0, false)
	for x: float in [-35.0, -20.0, 18.0, 34.0]:
		_m("grass_medium_01", Vector3(x, 0, BourgZone.GLACIS_S - 0.4), PI, false)
	notice(Vector3(gx - 3.6, 1.75, StationArena.HALF + 0.31), 0.0, "avis")
	# Police barriers across the road, one knocked over.
	barrier(Vector3(gx + 0.6, 0, 23.4), 0.08, false)
	barrier(Vector3(gx + 4.4, 0, 23.0), -0.12, false)
	barrier(Vector3(gx + 7.0, 0, 25.2), 0.9, true)


## The rue de la Cale: a car under its cover, a ladder left against a
## front, crates and baskets by the doors, puddles in the gutters.
func _street() -> void:
	_m("covered_car", Vector3(7.5, 0, 39.0), 0.04, true)
	_m("wooden_ladder", Vector3(9.5, 0, 57.6), -PI / 2.0, false)
	_m("wicker_basket_02", Vector3(-2.4, 0, 35.2), 0.4, false)
	_m("wooden_crate_01", Vector3(-2.35, 0, 57.2), 1.5, false)
	_m("planter_pot_clay", Vector3(-2.5, 0, 38.2), 0.0, false)
	_m("planter_pot_clay", Vector3(-2.55, 0, 40.1), 1.0, false)
	_m("vintage_suitcase", Vector3(1.0, 0, 49.5), 2.2, false)
	_m("rubber_boots", Vector3(8.7, 0, 50.6), -1.4, false)
	for spec: Array in [[Vector3(-1.5, 0, 43.0), Vector2(3.0, 5.0)], [Vector3(8.0, 0, 52.5), Vector2(2.4, 4.2)], [Vector3(3.0, 0, 60.0), Vector2(5.0, 3.0)], [Vector3(-2.0, 0, 33.0), Vector2(2.0, 3.0)]]:
		arena.add_puddle(spec[0], spec[1], spec[0].z)
	# Grass and nettles at the foot of the fronts.
	for spec: Array in [[Vector3(-2.75, 0, 33.4), PI / 2.0], [Vector3(-2.75, 0, 58.0), PI / 2.0], [Vector3(9.75, 0, 44.6), PI / 2.0]]:
		_m("grass_medium_01", spec[0], spec[1], false)
	for spec: Array in [[Vector3(9.8, 0, 33.0), PI / 2.0], [Vector3(-2.8, 0, 47.0), -PI / 2.0]]:
		_m("nettle_plant", spec[0], spec[1], false)
	# Washing left on the lines across the two alleys between the rows.
	washing_line(Vector3(-20.0, 3.4, ROW_GAP.x), Vector3(-20.0, 3.4, ROW_GAP.y))
	washing_line(Vector3(21.5, 3.6, ROW_GAP.x), Vector3(21.5, 3.6, ROW_GAP.y))
	notice(Vector3(-2.96, 1.7, 34.25), PI / 2.0, "avis")
	# Job's fire at the alley's mouth (JobQuest: it starts cold).
	var fire := Brazier.new()
	fire.setup(arena, JobQuest.FIRES[0])
	notice(Vector3(9.96, 1.75, 51.25), -PI / 2.0, "festnoz")


## The square: sandbags against the tide round the calvary, Job Le
## Bihan's fires and his lanterns for the absent on its steps, and the
## sea's trail from the garden gates.
func _square() -> void:
	var c := BourgZone.CALVARY
	# Back from the base: the loop round the calvary stays 2.5 m wide.
	sandbags(c + Vector3(-5.0, 0, -5.2), c + Vector3(-1.4, 0, -5.6))
	sandbags(c + Vector3(-5.0, 0, -5.2), c + Vector3(-5.4, 0, -2.6))
	sandbags(c + Vector3(4.0, 0, 5.6), c + Vector3(6.6, 0, 5.1))
	_m("wooden_military_crate", c + Vector3(-3.2, 0, -6.9), 0.1, true)
	_m("wooden_military_crate", c + Vector3(3.0, 0, 7.0), 1.4, true)
	var brazier := Brazier.new()
	brazier.setup(arena, c + Vector3(-6.4, 0, -7.2))
	var brazier2 := Brazier.new()
	brazier2.setup(arena, Vector3(17.5, 0, 86.0))
	# Lanterns on the calvary's top step, one per family still at sea.
	for spec: Vector3 in [Vector3(-1.15, 1.0, -1.25), Vector3(1.2, 1.0, -1.2), Vector3(-1.25, 1.0, 1.15), Vector3(1.15, 1.0, 1.3)]:
		_m("Lantern_01", c + spec, spec.x, false)
		var flame := Brazier.new()
		flame.setup(arena, c + spec + Vector3(0, -0.1, 0), true)
	# The sea's way in: wet drag marks and wrack from the boarded gates
	# up into the square.
	for gate: Vector3 in BourgZone.GARDEN_GATES:
		trail(gate + Vector3(0, 0, -5.0), 0.12 if gate.x < 0 else -0.18, 8.0)
		trail(gate + Vector3(1.6, 0, -9.5), -0.3 if gate.x < 0 else 0.25, 6.0)
	wrack([Vector3(-20.4, 0, 91.0), Vector3(-19.2, 0, 88.5), Vector3(-21.0, 0, 86.4), Vector3(11.4, 0, 90.8),
		Vector3(13.0, 0, 88.0), Vector3(12.2, 0, 85.2), Vector3(-1.0, 0, 76.0), Vector3(3.4, 0, 82.6)])
	for spec: Array in [[Vector3(-10.0, 0, 70.0), Vector2(5.0, 4.0)], [Vector3(12.0, 0, 76.0), Vector2(4.0, 6.0)],
			[Vector3(-4.0, 0, 90.0), Vector2(6.0, 3.0)], [Vector3(20.0, 0, 70.0), Vector2(3.0, 4.0)], [Vector3(-20.0, 0, 80.0), Vector2(3.0, 5.0)]]:
		arena.add_puddle(spec[0], spec[1], spec[0].x)
	# Market-day leftovers by the barrels; a pole's crates by the café.
	_m("wicker_basket_02", Vector3(-16.6, 0, 92.6), 2.0, false)
	_m("wicker_basket_02", Vector3(-19.4, 0, 93.6), 0.6, false)
	_m("wooden_crate_01", Vector3(5.2, 0, 93.4), 0.2, true)
	_m("wooden_crate_01", Vector3(5.1, 0.35, 93.4), -0.1, false)
	_m("wooden_bucket_02", Vector3(-16.0, 0, 71.2), 0.0, false)
	# Grass round the calvary's base and the square's house fronts.
	for spec: Array in [[c + Vector3(0, 0, -2.45), 0.0], [c + Vector3(0, 0, 2.45), PI], [c + Vector3(-2.45, 0, 0), PI / 2.0], [c + Vector3(2.45, 0, 0), -PI / 2.0]]:
		_m("weed_plant_02", spec[0] + Vector3(-1.0, 0, 0).rotated(Vector3.UP, spec[1]), spec[1], false)
	for x: float in [-23.0, 16.0, 22.0]:
		_m("grass_medium_01", Vector3(x, 0, BourgZone.SQUARE_S - 0.3), 0.0, false)
	notice(Vector3(2.2, 1.75, BourgZone.SQUARE_S - 0.04), PI, "avis")
	notice(Vector3(17.7, 1.75, BourgZone.SQUARE_S - 0.04), PI, "festnoz")


## The Café du Port: the terrace knocked over, the slate, bottles on the
## bar, and Jeanne Le Ru's seaweed fork on the wall (WaxCrosses).
func _cafe() -> void:
	var z := BourgZone.SQUARE_S
	_m("outdoor_table_chair_set_01", Vector3(-14.0, 0, z - 2.4), PI / 2.0, false)
	var tipped := _m("outdoor_table_chair_set_01", Vector3(-4.6, 0.38, z - 2.2), 0.3, false)
	if tipped != null:
		tipped.rotation = Vector3(0, 0.3, PI / 2.0)
	var slate := _m("standing_chalkboard_01", Vector3(BourgZone.CAFE_DOOR_X + 1.7, 0, z - 0.9), PI + 0.2, false)
	if slate != null:
		var chalk := Label3D.new()
		chalk.text = "COTRIADE\nDU PATRON\n\nLAMBIG\n\nFEST-NOZ\nSAMEDI"
		chalk.font = UiTheme.TYPE
		chalk.font_size = 40
		chalk.pixel_size = 0.0042
		chalk.modulate = Color(0.86, 0.86, 0.82)
		chalk.shaded = true
		chalk.position = Vector3(0, 0.95, 0.36)
		chalk.rotation.x = -0.24
		slate.add_child(chalk)
	# Inside: chairs at the tables, bottles and an oil lamp on the bar.
	for spec: Array in [[Vector3(-12.9, 0, 99.0), 1.2], [Vector3(-11.2, 0, 100.3), -2.2], [Vector3(-6.8, 0, 98.4), 0.9], [Vector3(-5.3, 0, 99.8), -2.6]]:
		_m("painted_wooden_chair_01", spec[0], spec[1], false)
	_m("wine_bottles_01", Vector3(-10.9, 1.16, BourgZone.CAFE_S - 1.7), 0.0, false)
	_m("vintage_oil_lamp", Vector3(-11.4, 1.16, BourgZone.CAFE_S - 1.45), 0.0, false)
	var lamp := Brazier.new()
	lamp.setup(arena, Vector3(-11.4, 1.16 + 0.3, BourgZone.CAFE_S - 1.45), true)
	# Jeanne Le Ru's fork, hung on two pegs on the south wall.
	var wall := BourgZone.CAFE_S - 0.27
	_box(Vector3(1.9, 0.05, 0.05), Vector3(-13.2, 2.0, wall - 0.04), arena.mats["planks"])
	for k in 3:
		_box(Vector3(0.32, 0.02, 0.02), Vector3(-12.1, 2.0 + (k - 1) * 0.06, wall - 0.04), arena.mats["metal"])
	for x: float in [-13.8, -12.6]:
		_box(Vector3(0.04, 0.04, 0.09), Vector3(x, 1.96, wall - 0.02), arena.mats["planks"])


## The sunken lanes: nettles and grass along the walls, a barrow's worth
## of tools, washing, low mist (see _mist).
func _lanes() -> void:
	for z: float in [34.0, 42.0, 52.0, 59.0]:
		_m("nettle_plant", Vector3(-39.6, 0, z), PI / 2.0, false)
		_m("grass_medium_01", Vector3(-31.3, 0, z + 2.0), PI / 2.0, false)
		_m("nettle_plant", Vector3(33.3, 0, z + 1.5), -PI / 2.0, false)
	# East: clear of the lifeboat house's lane gate (z 48.7 to 51.3).
	for z: float in [33.0, 41.0, 57.0]:
		_m("grass_medium_01", Vector3(41.6, 0, z), PI / 2.0, false)
	_m("wooden_bucket_02", Vector3(-38.9, 0, 47.8), 0.0, false)
	_m("watering_can_metal_01", Vector3(-38.3, 0, 48.4), 1.2, false)
	_m("wooden_crate_01", Vector3(40.9, 0, 39.0), 1.57, false)
	_m("rubber_boots", Vector3(33.6, 0, 46.0), 0.3, false)
	for spec: Array in [[Vector3(-35.0, 0, 38.0), Vector2(3.0, 6.0)], [Vector3(37.5, 0, 55.0), Vector2(3.0, 5.0)]]:
		arena.add_puddle(spec[0], spec[1], 0.0)


## Wooden telegraph poles along the street and round the square, the
## wires sagging between them and dropping to the houses.
func _poles() -> void:
	var line: Array[Vector3] = [Vector3(9.55, 0, 31.6), Vector3(9.55, 0, 45.9), Vector3(9.55, 0, 60.6), Vector3(24.8, 0, 63.4), Vector3(24.8, 0, 94.6)]
	for p: Vector3 in line:
		pole(p)
	# Three wires on the cross-arms (along x); round the corner the
	# span runs along x, so they part in height instead.
	for i in line.size() - 1:
		var turn := absf(line[i + 1].x - line[i].x) > 1.0
		for side: float in [-0.45, 0.0, 0.45]:
			var off := Vector3(side, side * 0.3 if turn else 0.0, 0)
			cable(line[i] + off + Vector3(0, POLE_TOP - 0.25, 0), line[i + 1] + off + Vector3(0, POLE_TOP - 0.25, 0), 0.45)
	# From the first pole over the glacis to the fort, and drops from the
	# poles to the houses across the street.
	cable(line[0] + Vector3(0, POLE_TOP - 0.25, 0), Vector3(BourgZone.GATE_X + 2.5, StationArena.WALL_H + 0.2, StationArena.HALF + 0.3), 0.6)
	for spec: Array in [[line[0], 33.0], [line[1], 43.2], [line[2], 59.6]]:
		cable((spec[0] as Vector3) + Vector3(-0.45, POLE_TOP - 0.25, 0), Vector3(BourgZone.STREET_X0 - 0.02, 4.9, spec[1]), 0.5)


func _mist() -> void:
	# Low sea mist that pools in the sunken lanes and over the square.
	for spec: Array in [[Vector3(-35.5, 0.5, 46.0), Vector3(8.5, 1.6, 30.0)], [Vector3(37.5, 0.5, 46.0), Vector3(8.5, 1.6, 30.0)],
			[Vector3(1.0, 0.4, 79.0), Vector3(48.0, 1.3, 33.0)], [Vector3(3.0, 0.4, 23.0), Vector3(80.0, 1.2, 13.0)]]:
		var fog := FogVolume.new()
		fog.size = spec[1]
		fog.position = spec[0]
		var material := FogMaterial.new()
		material.density = 0.05
		material.albedo = Color(0.62, 0.68, 0.74)
		material.edge_fade = 0.6
		fog.material = material
		arena.add_child(fog)


# -------------------------------------------------------------- builders

## A wall of sandbags (two staggered courses and a top one) from a to b;
## collides as one block, the height of cover (0.85 m).
func sandbags(a: Vector3, b: Vector3) -> void:
	var along := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := along.length()
	along = along.normalized()
	var yaw := atan2(-along.z, along.x)
	# A filled sack is a flattened pillow, not a sausage.
	var bag := SphereMesh.new()
	bag.radius = 0.5
	bag.height = 1.0
	bag.radial_segments = 12
	bag.rings = 6
	bag.material = _burlap()
	var count := int(length / 0.56) + 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bag
	var xforms: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x * 13.0 + a.z * 7.0)
	for course in 4:
		var n := count - (course % 2)
		for k in n:
			var t := (k + (0.5 if course % 2 == 1 else 0.0)) * 0.56 + 0.28
			if t > length:
				continue
			var at := a + along * t + Vector3(0, 0.1 + course * 0.19, 0)
			var basis := Basis(Vector3.UP, yaw + rng.randf_range(-0.1, 0.1)) * Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06)) * Basis.from_scale(Vector3(0.62, 0.22, 0.4))
			xforms.append(Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.95, 1.05)), at))
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	arena.add_child(node)
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_WORLD
	body.position = (a + b) / 2.0 + Vector3(0, 0.42, 0)
	body.rotation.y = yaw
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(length + 0.3, 0.84, 0.5)
	shape.shape = box
	body.add_child(shape)
	arena.nav_region.add_child(body)


## A pole with its cross-arm and three porcelain insulators.
func pole(at: Vector3) -> void:
	var wood := _pole_mat()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.1
	mesh.bottom_radius = 0.14
	mesh.height = POLE_TOP + 0.3
	mesh.radial_segments = 10
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = wood
	node.position = at + Vector3(0, (POLE_TOP + 0.3) / 2.0, 0)
	arena.add_child(node)
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_WORLD
	body.position = node.position
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.14
	cylinder.height = POLE_TOP + 0.3
	shape.shape = cylinder
	body.add_child(shape)
	arena.nav_region.add_child(body)
	var across := Vector3(1, 0, 0)
	var arm := _box(Vector3(1.2, 0.1, 0.1), at + Vector3(0, POLE_TOP - 0.4, 0), wood)
	arm.name = "PoleArm"
	for s: float in [-0.45, 0.0, 0.45]:
		_box(Vector3(0.06, 0.12, 0.06), at + across * s + Vector3(0, POLE_TOP - 0.3, 0), arena.mats["porcelain"])


## A wire from a to b sagging by `sag` metres at mid-span (one mesh for
## all the village's wires, see _finish_cables).
func cable(a: Vector3, b: Vector3, sag: float) -> void:
	var steps := 10
	var prev := a
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var p := a.lerp(b, t) - Vector3(0, 4.0 * sag * t * (1.0 - t), 0)
		_tube(prev, p, 0.012)
		prev = p
	_cable_count += 1


func _tube(a: Vector3, b: Vector3, r: float) -> void:
	var dir := (b - a).normalized()
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized() * r
	var up := side.cross(dir).normalized() * r
	var ring: Array[Vector3] = [side, up, -side, -up]
	for k in 4:
		var o0 := ring[k]
		var o1 := ring[(k + 1) % 4]
		for v: Vector3 in [a + o0, b + o0, b + o1, a + o0, b + o1, a + o1]:
			_cables.set_normal((o0 + o1).normalized())
			_cables.add_vertex(v)


func _finish_cables() -> void:
	if _cable_count == 0:
		return
	var node := MeshInstance3D.new()
	node.name = "Wires"
	node.mesh = _cables.commit()
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.03, 0.03, 0.03)
	black.roughness = 0.6
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = black
	arena.add_child(node)


## Washing pegged on a line between two house walls; it stirs in the wind.
func washing_line(a: Vector3, b: Vector3) -> void:
	cable(a, b, 0.15)
	var colors := [Color(0.82, 0.8, 0.74), Color(0.3, 0.38, 0.52), Color(0.72, 0.68, 0.6), Color(0.55, 0.2, 0.16), Color(0.8, 0.78, 0.7)]
	var count := 5
	for k in count:
		var t := (k + 0.7) / (count + 0.4)
		var top := a.lerp(b, t) - Vector3(0, 4.0 * 0.15 * t * (1.0 - t), 0)
		var cloth := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.55 + (k % 2) * 0.25, 0.7 + (k % 3) * 0.15)
		quad.subdivide_depth = 4
		quad.subdivide_width = 2
		cloth.mesh = quad
		cloth.material_override = _cloth(colors[k % colors.size()])
		cloth.position = top - Vector3(0, quad.size.y / 2.0, 0)
		cloth.rotation.y = atan2(b.x - a.x, b.z - a.z) + PI / 2.0
		arena.add_child(cloth)


## A drying frame: two posts and a net hung between them.
func net_frame(a: Vector3, b: Vector3) -> void:
	for p: Vector3 in [a, b]:
		_box(Vector3(0.12, 2.3, 0.12), p + Vector3(0, 1.15, 0), _pole_mat())
	_box(Vector3(a.distance_to(b) + 0.2, 0.08, 0.08), (a + b) / 2.0 + Vector3(0, 2.25, 0), _pole_mat())
	var net := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(a.distance_to(b) - 0.2, 2.0)
	quad.subdivide_width = 8
	net.mesh = quad
	net.material_override = net_material()
	net.position = (a + b) / 2.0 + Vector3(0, 1.22, 0)
	net.rotation.y = atan2(-(b.z - a.z), b.x - a.x)
	arena.add_child(net)
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_WORLD
	body.position = net.position
	body.rotation.y = net.rotation.y
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(a.distance_to(b) + 0.2, 2.4, 0.2)
	shape.shape = box
	body.add_child(shape)
	arena.nav_region.add_child(body)


## A Breton lobster pot: a wooden base, a netted half-barrel.
func lobster_pot(at: Vector3) -> void:
	_box(Vector3(0.7, 0.05, 0.5), at + Vector3(0, 0.025, 0), arena.mats["planks"])
	var dome := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.25
	cylinder.bottom_radius = 0.25
	cylinder.height = 0.66
	cylinder.radial_segments = 12
	dome.mesh = cylinder
	dome.material_override = net_material()
	dome.rotation.z = PI / 2.0
	dome.position = at + Vector3(0, 0.2, 0)
	arena.add_child(dome)
	for x: float in [-0.3, 0.0, 0.3]:
		var hoop := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.235
		torus.outer_radius = 0.255
		torus.rings = 12
		hoop.mesh = torus
		hoop.material_override = _pole_mat()
		hoop.rotation.z = PI / 2.0
		hoop.position = at + Vector3(x, 0.2, 0)
		arena.add_child(hoop)


## A notice pasted on a wall: "avis" (the prefecture's evacuation order)
## or "festnoz" (the dance that never took place). `yaw` turns the paper's
## face (+Z) away from the wall.
func notice(at: Vector3, yaw: float, kind: String) -> void:
	if kind == "avis":
		poster(at, yaw, "RÉPUBLIQUE FRANÇAISE\nPRÉFECTURE DU FINISTÈRE\n\nAVIS À LA POPULATION\n\nPar ordre du préfet, la population de Kerlann est évacuée sans délai. Rassemblement au fort à 19 h. Emportez le strict nécessaire.\n\nBrest, le 13 novembre 1974",
			Color(0.78, 0.74, 0.62), 22, 0.03)
	else:
		poster(at, yaw, "GRAND\nFEST-NOZ\n\nSamedi 16 novembre\nSalle du Café du Port\n\nsonneurs de Kerlann", Color(0.72, 0.55, 0.38), 26, -0.05)


## A sheet of paper pasted on a wall with typed text; `yaw` turns its face
## (+Z) away from the wall.
func poster(at: Vector3, yaw: float, body: String, paper_colour: Color, font_size: int, tilt: float = 0.0, size: Vector2 = Vector2(0.62, 0.86)) -> MeshInstance3D:
	var paper := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	paper.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_color = paper_colour
	mat.roughness = 0.95
	paper.material_override = mat
	paper.position = at
	paper.rotation = Vector3(0, yaw, tilt)
	paper.name = "Notice%d" % arena.get_child_count()
	arena.add_child(paper)
	paper.add_to_group("dressing")
	var text := Label3D.new()
	text.font = UiTheme.TYPE
	text.shaded = true
	text.modulate = Color(0.08, 0.07, 0.06)
	text.outline_size = 0
	text.pixel_size = 0.0021
	text.width = (size.x - 0.08) / 0.0021
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	text.font_size = font_size
	text.text = body
	text.position = Vector3(0, 0, 0.005)
	paper.add_child(text)
	return paper


## A wet drag mark on the cobbles, `length` metres long from `at` towards
## the square (north), turned by `yaw`.
func trail(at: Vector3, yaw: float, length: float) -> void:
	_make_trail()
	var decal := Decal.new()
	decal.texture_albedo = _trail_albedo
	decal.texture_orm = _trail_orm
	decal.size = Vector3(1.3, 0.8, length)
	decal.position = at + Vector3(0, 0, -length / 2.0).rotated(Vector3.UP, yaw)
	decal.rotation.y = yaw
	decal.name = "Trail"
	arena.add_child(decal)


## Wrack: torn kelp left where the Drowned came through.
func wrack(spots: Array) -> void:
	var leaf := SphereMesh.new()
	leaf.radius = 0.5
	leaf.height = 1.0
	leaf.radial_segments = 8
	leaf.rings = 4
	var kelp := StandardMaterial3D.new()
	kelp.albedo_color = Color(0.09, 0.1, 0.04)
	kelp.roughness = 0.25
	kelp.metallic_specular = 0.6
	leaf.material = kelp
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = leaf
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	var xforms: Array[Transform3D] = []
	for spot: Vector3 in spots:
		for k in 5:
			var at := spot + Vector3(rng.randf_range(-0.5, 0.5), 0.015, rng.randf_range(-0.5, 0.5))
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.5, 0.9), 0.03, rng.randf_range(0.1, 0.18)))
			xforms.append(Transform3D(basis, at))
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	arena.add_child(node)


## Granite kerbstones along the house fronts of the street (a strip of
## flat slabs, 3 cm: nothing to trip on).
func _kerbs() -> void:
	for x: float in [BourgZone.STREET_X0 + 0.45, BourgZone.STREET_X1 + 0.5]:
		for z0: float in [31.0, 48.0]:
			arena.box(Vector3(0.9, 0.03, 13.0), Vector3(x, 0.015, z0 + 6.5), "granite", 0.0, false)


## What a storm and a hurried night leave on the ground: slates blown off
## the roofs at the foot of the walls, sheets of paper, a few dead leaves.
func _debris() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1973
	var slates: Array[Transform3D] = []
	var papers: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	# Foot of the street's fronts and the square's south houses.
	var runs := [[Vector3(-2.6, 0, 31.5), Vector3(-2.6, 0, 60.5)], [Vector3(9.6, 0, 31.5), Vector3(9.6, 0, 60.5)],
		[Vector3(-23.5, 0, 95.4), Vector3(25.5, 0, 95.4)], [Vector3(-30.6, 0, 31.5), Vector3(-30.6, 0, 60.5)],
		[Vector3(32.6, 0, 31.5), Vector3(32.6, 0, 60.5)]]
	for run: Array in runs:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var n := int(a.distance_to(b) / 1.6)
		for k in n:
			var at := a.lerp(b, rng.randf()) + Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
			if rng.randf() < 0.55:
				var tilt := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.15, 0.15))
				slates.append(Transform3D(tilt, at + Vector3(0, 0.012, 0)))
			else:
				leaves.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at + Vector3(0, 0.008, 0)))
	# Papers blown across the street and the square (the evacuation lists).
	for k in 26:
		var at := Vector3(rng.randf_range(-2.0, 8.0), 0.006, rng.randf_range(32.0, 60.0)) if k < 12 else Vector3(rng.randf_range(-20.0, 22.0), 0.006, rng.randf_range(64.0, 94.0))
		papers.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)), at))
	_scatter(slates, Vector3(0.3, 0.012, 0.2), arena.mats["slate"])
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.62, 0.6, 0.54)
	paper.roughness = 0.9
	_scatter(papers, Vector3(0.21, 0.002, 0.29), paper)
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color(0.22, 0.12, 0.05)
	leaf.roughness = 0.8
	_scatter(leaves, Vector3(0.09, 0.004, 0.06), leaf, 6)


func _scatter(xforms: Array[Transform3D], size: Vector3, material: Material, copies: int = 1) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var rng := RandomNumberGenerator.new()
	rng.seed = xforms.size()
	var all: Array[Transform3D] = []
	for t: Transform3D in xforms:
		for c in copies:
			var o := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)) if c > 0 else Vector3.ZERO
			all.append(Transform3D(t.basis.rotated(Vector3.UP, c * 1.3), t.origin + o))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = all.size()
	for i in all.size():
		mm.set_instance_transform(i, all[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.name = "Debris"
	arena.add_child(node)


## Old advertisements painted on the gables that face the fort, faded by
## the salt (fictional brands of the village).
func _painted_ads() -> void:
	for spec: Array in [[Vector3(13.85, 3.3, BourgZone.ROW_N.x - 0.02), PI, "CONSERVERIE\nDE KERLANN\nSARDINES À L'HUILE"],
			[Vector3(-24.0, 3.3, BourgZone.ROW_N.x - 0.02), PI, "CIDRE\nAR MOR\nBOUCHÉ"]]:
		var ad := Label3D.new()
		ad.text = spec[2]
		ad.font = UiTheme.STENCIL
		ad.font_size = 120
		ad.pixel_size = 0.011
		ad.line_spacing = -18.0
		ad.modulate = Color(0.85, 0.8, 0.66, 0.42)
		ad.shaded = true
		ad.double_sided = false
		ad.position = spec[0]
		ad.rotation.y = spec[1]
		ad.name = "PaintedAd%d" % arena.get_child_count()
		arena.add_child(ad)


## A French police barrier: two trestles and a red-and-white striped rail.
func barrier(at: Vector3, yaw: float, knocked: bool) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation = Vector3(0, yaw, PI / 2.0 if knocked else 0.0)
	if knocked:
		holder.position.y = 0.32
	arena.add_child(holder)
	var wood := _pole_mat()
	for x: float in [-0.9, 0.9]:
		for s: float in [-1.0, 1.0]:
			var leg := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.05, 1.05, 0.05)
			leg.mesh = box
			leg.material_override = wood
			leg.position = Vector3(x, 0.5, s * 0.18)
			leg.rotation.x = -s * 0.36
			holder.add_child(leg)
	for k in 6:
		var stripe := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.35, 0.16, 0.03)
		stripe.mesh = box
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.62, 0.1, 0.08) if k % 2 == 0 else Color(0.78, 0.76, 0.7)
		paint.roughness = 0.7
		stripe.material_override = paint
		stripe.position = Vector3(-0.875 + k * 0.35, 0.95, 0)
		holder.add_child(stripe)


# -------------------------------------------------------------- materials

func _m(id: String, pos: Vector3, yaw: float, collide: bool, scale: float = 1.0) -> Node3D:
	return BourgZone.prop(arena, id, pos, yaw, collide, scale)


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	arena.add_child(node)
	node.add_to_group("dressing")
	return node


static var _burlap_mat: StandardMaterial3D
static var _pole: StandardMaterial3D


## Hessian sacking: a woven texture drawn once (albedo and normal), so
## the sandbags read as cloth filled with sand, not smooth plastic.
static func _burlap() -> StandardMaterial3D:
	if _burlap_mat == null:
		var size := 128
		var noise := FastNoiseLite.new()
		noise.frequency = 0.04
		var albedo := Image.create(size, size, false, Image.FORMAT_RGB8)
		var height := PackedFloat32Array()
		height.resize(size * size)
		for y in size:
			for x in size:
				# Over-under weave: threads 4 px wide, crossing every cell.
				var cell := (x / 4 + y / 4) % 2
				var across := fposmod(x, 4.0) / 4.0
				var down := fposmod(y, 4.0) / 4.0
				var thread := sin(PI * (across if cell == 0 else down))
				var dirt := noise.get_noise_2d(x, y) * 0.5 + 0.5
				height[y * size + x] = thread
				var c := Color(0.5, 0.43, 0.3).lerp(Color(0.3, 0.26, 0.19), dirt * 0.8)
				albedo.set_pixel(x, y, c * (0.75 + 0.25 * thread))
		var normal := Image.create(size, size, false, Image.FORMAT_RGB8)
		for y in size:
			for x in size:
				var dx := height[y * size + (x + 1) % size] - height[y * size + (x - 1 + size) % size]
				var dy := height[((y + 1) % size) * size + x] - height[((y - 1 + size) % size) * size + x]
				var n := Vector3(-dx * 1.5, -dy * 1.5, 1.0).normalized()
				normal.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
		albedo.generate_mipmaps()
		normal.generate_mipmaps()
		_burlap_mat = StandardMaterial3D.new()
		_burlap_mat.albedo_texture = ImageTexture.create_from_image(albedo)
		_burlap_mat.normal_enabled = true
		_burlap_mat.normal_texture = ImageTexture.create_from_image(normal)
		_burlap_mat.normal_scale = 1.2
		_burlap_mat.uv1_scale = Vector3(3, 2, 1)
		_burlap_mat.roughness = 1.0
	return _burlap_mat


static func _pole_mat() -> StandardMaterial3D:
	if _pole == null:
		_pole = StandardMaterial3D.new()
		_pole.albedo_color = Color(0.17, 0.13, 0.1)
		_pole.roughness = 0.9
	return _pole


## Washing: double-sided, swaying from its top edge (vertex shader).
func _cloth(color: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
void vertex() {
	float hang = 0.5 - VERTEX.y / 1.0; // 0 at the line, grows downwards
	float sway = sin(TIME * 1.7 + NODE_POSITION_WORLD.x * 0.7 + NODE_POSITION_WORLD.z) * 0.12 + sin(TIME * 3.1 + VERTEX.x * 4.0) * 0.03;
	VERTEX.z += sway * hang * hang * 1.6;
}
void fragment() { ALBEDO = tint * (0.85 + 0.15 * sin(UV.x * 60.0)); ROUGHNESS = 0.95; }
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tint", color)
	return mat


## Fishing net: dark, tarred twine knotted in diamonds (alpha-cut).
static func net_material() -> StandardMaterial3D:
	if _net != null:
		return _net
	var size := 128
	var image := Image.create(size, size, true, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var u := fposmod((x + y) / 32.0, 1.0)
			var v := fposmod((x - y) / 32.0, 1.0)
			var twine := minf(minf(u, 1.0 - u), minf(v, 1.0 - v)) < 0.06
			image.set_pixel(x, y, Color(0.12, 0.11, 0.07, 1.0 if twine else 0.0))
	image.generate_mipmaps()
	_net = StandardMaterial3D.new()
	_net.albedo_texture = ImageTexture.create_from_image(image)
	_net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_net.alpha_scissor_threshold = 0.5
	_net.cull_mode = BaseMaterial3D.CULL_DISABLED
	_net.uv1_scale = Vector3(6, 3, 1)
	_net.roughness = 0.9
	return _net


static func _make_trail() -> void:
	if _trail_albedo != null:
		return
	var w := 64
	var h := 256
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	var albedo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var orm := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			# Two dragged feet: streaks either side of the centre line.
			var u := (x + 0.5) / w
			var v := (y + 0.5) / h
			var streak := maxf(1.0 - absf(u - 0.36) / 0.12, 0.0) + maxf(1.0 - absf(u - 0.64) / 0.12, 0.0)
			var n := noise.get_noise_2d(x * 2.0, y * 0.5) * 0.5 + 0.5
			var ends := smoothstep(0.0, 0.15, v) * smoothstep(1.0, 0.7, v)
			var mask := clampf(smoothstep(0.25, 0.75, streak * (0.6 + n * 0.8)) * ends, 0.0, 1.0)
			albedo.set_pixel(x, y, Color(0.03, 0.04, 0.03, mask * 0.7))
			orm.set_pixel(x, y, Color(1.0, 0.08, 0.0, mask))
	_trail_albedo = ImageTexture.create_from_image(albedo)
	_trail_orm = ImageTexture.create_from_image(orm)
