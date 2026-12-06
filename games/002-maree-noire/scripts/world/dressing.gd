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
	_rampart(arena)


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
		if mesh == null or mesh.material_override != arena.mats["wall"] or not mesh.mesh is BoxMesh:
			continue
		var size: Vector3 = (mesh.mesh as BoxMesh).size
		if not is_equal_approx(size.y, StationArena.WALL_H):
			continue
		walls.append([(body as Node3D).position, size])
	for wall: Array in walls:
		var pos: Vector3 = wall[0]
		var size: Vector3 = wall[1]
		arena.box(Vector3(size.x + 0.3, 0.24, size.z + 0.3), Vector3(pos.x, StationArena.WALL_H + 0.12, pos.z), "wall", 0.0, false)
		var along_x := size.x > size.z
		var length := size.x if along_x else size.z
		var count := int(length / BUTTRESS_EVERY)
		for k in range(1, count + 1):
			var offset := -length / 2.0 + k * length / (count + 1)
			var at := pos + (Vector3(offset, 0, 0) if along_x else Vector3(0, 0, offset))
			var foot := Vector3(0.7, StationArena.WALL_H - 0.4, 1.3) if along_x else Vector3(1.3, StationArena.WALL_H - 0.4, 0.7)
			if along_x and is_equal_approx(pos.z, StationArena.HALF) and at.x > RAMPART_X0 - 1.0 and at.x < RAMPART_X1 + 1.0:
				# Under the wall walk the buttress stands outside only
				# (playtest 14: they went up through the deck).
				foot.z = 0.65
				at.z += 0.3 + 0.325
			arena.box(foot, Vector3(at.x, (StationArena.WALL_H - 0.4) / 2.0, at.z), "wall")


## Pipes, junction boxes and lamps on the station's concrete buildings.
static func _machinery(arena: StationArena) -> void:
	# No pipes or cabinets for show (playtest 8): pipes exist only where
	# something flows, in the machine room (LabZone); 1974 has no grey
	# plastic junction boxes.
	# Caged wall lamps beside the breaches, lit (playtest 10: "trop sombre"):
	# a bare bulb behind the cage, its light spilling through the breach so
	# the Drowned are seen coming.
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.9, 0.7)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.85, 0.6)
	bulb.emission_energy_multiplier = 5.0
	for spec: Array in [[Vector3(-2.6, 3.0, -15.62), 0.0], [Vector3(2.6, 3.0, -15.62), 0.0], [Vector3(15.62, 3.0, 4.6), -PI / 2.0],
			[Vector3(-15.62, 3.0, -5.6), PI / 2.0], [Vector3(10.4, 3.0, 15.62), PI]]:
		var basis := Basis(Vector3.UP, spec[1])
		_model(arena, "industrial_wall_lamp", spec[0], basis, false)
		var glow := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.05
		sphere.height = 0.1
		glow.mesh = sphere
		glow.material_override = bulb
		glow.position = spec[0] + basis * Vector3(0, 0, 0.08)
		arena.add_child(glow)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.86, 0.66)
		light.light_energy = 1.8
		light.omni_range = 9.0
		light.omni_attenuation = 1.2
		light.light_volumetric_fog_energy = 0.8
		light.position = spec[0] + basis * Vector3(0, -0.2, 0.5)
		arena.add_child(light)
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
			arena.box(Vector3(0.32, top, 0.32), Vector3(x, top / 2.0, z), "metal")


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
		arena.box(Vector3(1.2, 0.05, run / steps + 0.04), Vector3(STAIR_X, ROOF_Y * t - 0.03, STAIR_FOOT_Z - run * t), "metal", 0.0, false)
	# Stringers and handrails, on both sides.
	for side: float in [-0.65, 0.65]:
		var stringer := arena.box(Vector3(0.06, 0.3, length), mid + Vector3(side, -0.12, 0), "metal", 0.0, false)
		stringer.rotation.x = angle
		var rail := arena.box(Vector3(0.05, 0.05, length), mid + Vector3(side, 0.95, 0), "metal", 0.0, false)
		rail.rotation.x = angle
		for k in 5:
			var t := (k + 0.5) / 5.0
			arena.box(Vector3(0.05, 0.95, 0.05), Vector3(STAIR_X + side, ROOF_Y * t + 0.47, STAIR_FOOT_Z - run * t), "metal", 0.0, false)
		# The rails hold the player (playtest 17: one walked through them).
		var guard := StaticBody3D.new()
		guard.collision_layer = StationArena.LAYER_PLAYER_CLIP
		guard.collision_mask = 0
		guard.position = mid + Vector3(side, 0.45, 0)
		guard.rotation.x = angle
		var guard_shape := CollisionShape3D.new()
		var guard_box := BoxShape3D.new()
		guard_box.size = Vector3(0.08, 1.1, length)
		guard_shape.shape = guard_box
		guard.add_child(guard_shape)
		arena.add_child(guard)
	# Landing at the top, flush with the roof.
	arena.box(Vector3(1.5, 0.2, 1.7), Vector3(STAIR_X, ROOF_Y - 0.1, STAIR_TOP_Z - 0.85), "metal")
	# Roof parapet (0.6 m), open where the landing meets the roof.
	var low := 0.6
	arena.box(Vector3(10.6, low, 0.25), Vector3(0, ROOF_Y + low / 2.0, -2.32), "block")
	arena.box(Vector3(10.6, low, 0.25), Vector3(0, ROOF_Y + low / 2.0, -9.68), "block")
	arena.box(Vector3(0.25, low, 7.6), Vector3(5.18, ROOF_Y + low / 2.0, -6.0), "block")
	arena.box(Vector3(0.25, low, 5.4), Vector3(-5.18, ROOF_Y + low / 2.0, -4.9), "block")
	# Things on a station roof: the radio mast's crate, a fuel can, a vent.
	_model(arena, "old_military_crate", Vector3(2.5, ROOF_Y, -7.8), Basis(Vector3.UP, 0.2), true)
	_model(arena, "metal_jerrycan", Vector3(-3.6, ROOF_Y, -9.2), Basis(Vector3.UP, 1.1), false)
	arena.box(Vector3(1.2, 0.9, 1.2), Vector3(1.5, ROOF_Y + 0.45, -4.0), "metal")


## Wall walk (chemin de ronde) along the inside of the courtyard's south
## wall: a timber deck on posts at 3.3 m, so the player can look over the
## fort's wall at the Drowned coming up from the south, with one stair
## down (they can climb it too). Stops short of the south breach.
const RAMPART_Y := 3.3
const RAMPART_Z0 := 14.0
const RAMPART_Z1 := 15.7
const RAMPART_X0 := -15.7
const RAMPART_X1 := 10.0
const RAMPART_STAIR_FOOT_X := -4.6
const RAMPART_STAIR_TOP_X := -12.1
const RAMPART_STAIR_Z := 13.2


static func _rampart(arena: StationArena) -> void:
	var length := RAMPART_X1 - RAMPART_X0
	var mid_x := (RAMPART_X0 + RAMPART_X1) / 2.0
	var depth := RAMPART_Z1 - RAMPART_Z0
	var mid_z := (RAMPART_Z0 + RAMPART_Z1) / 2.0
	arena.box(Vector3(length, 0.25, depth), Vector3(mid_x, RAMPART_Y - 0.125, mid_z), "planks")
	# Landing where the stair arrives.
	var landing_x0 := RAMPART_STAIR_TOP_X - 1.6
	arena.box(Vector3(1.6, 0.25, RAMPART_Z0 - (RAMPART_STAIR_Z - 0.7)), Vector3(landing_x0 + 0.8, RAMPART_Y - 0.125, (RAMPART_Z0 + RAMPART_STAIR_Z - 0.7) / 2.0), "planks")
	# Posts and braces under the deck, a hand rail on the courtyard side.
	# Posts every 3.2 m, but none in front of the fort's main gate: two
	# frame it instead (playtest 14: a post stood in the doorway).
	var posts: Array[float] = []
	var x := RAMPART_X0 + 0.4
	while x < RAMPART_X1:
		if (x < landing_x0 - 0.3 or x > RAMPART_STAIR_TOP_X + 0.3) and absf(x - BourgZone.GATE_X) > 2.5:
			posts.append(x)
		x += 3.2
	for side: float in [-1.0, 1.0]:
		posts.append(BourgZone.GATE_X + side * (BourgZone.GATE_WIDTH / 2.0 + 0.45))
	for post: float in posts:
		arena.box(Vector3(0.22, RAMPART_Y - 0.25, 0.22), Vector3(post, (RAMPART_Y - 0.25) / 2.0, RAMPART_Z0 + 0.15), "planks")
		var brace := arena.box(Vector3(0.1, 1.4, 0.1), Vector3(post, RAMPART_Y - 0.75, RAMPART_Z0 + 0.6), "planks", 0.0, false)
		brace.rotation.x = 0.75
	arena.box(Vector3(length, 0.07, 0.07), Vector3(mid_x, RAMPART_Y + 1.0, RAMPART_Z0 + 0.04), "planks", 0.0, false)
	# The hand rail holds the player, except where the stair arrives.
	for span: Vector2 in [Vector2(RAMPART_X0, landing_x0), Vector2(RAMPART_STAIR_TOP_X, RAMPART_X1)]:
		BourgZone.clip(arena, Vector3(span.y - span.x, 1.2, 0.1), Vector3((span.x + span.y) / 2.0, RAMPART_Y + 0.6, RAMPART_Z0 + 0.04))
	x = RAMPART_X0 + 0.8
	while x < RAMPART_X1:
		if x < landing_x0 or x > RAMPART_STAIR_TOP_X:
			arena.box(Vector3(0.08, 1.0, 0.08), Vector3(x, RAMPART_Y + 0.5, RAMPART_Z0 + 0.04), "planks", 0.0, false)
		x += 1.6
	# The stair, rising west along the wall walk.
	var run := RAMPART_STAIR_FOOT_X - RAMPART_STAIR_TOP_X
	var angle := atan2(RAMPART_Y, run)
	var ramp := StaticBody3D.new()
	ramp.collision_layer = StationArena.LAYER_WORLD
	var mid := Vector3((RAMPART_STAIR_FOOT_X + RAMPART_STAIR_TOP_X) / 2.0, RAMPART_Y / 2.0, RAMPART_STAIR_Z)
	ramp.position = mid - Vector3(sin(angle), cos(angle), 0) * 0.12
	ramp.rotation.z = -angle
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(Vector2(run, RAMPART_Y).length(), 0.24, 1.4)
	shape.shape = box
	ramp.add_child(shape)
	arena.nav_region.add_child(ramp)
	var steps := int(round(RAMPART_Y / 0.2))
	for k in steps:
		var t := (k + 0.5) / steps
		arena.box(Vector3(run / steps + 0.04, 0.06, 1.3), Vector3(RAMPART_STAIR_FOOT_X - run * t, RAMPART_Y * t - 0.03, RAMPART_STAIR_Z), "planks", 0.0, false)
	for side: float in [-0.7, 0.7]:
		var stringer := arena.box(Vector3(Vector2(run, RAMPART_Y).length(), 0.28, 0.08), mid + Vector3(0, -0.1, side), "planks", 0.0, false)
		stringer.rotation.z = -angle


static func _model(arena: StationArena, id: String, pos: Vector3, basis: Basis, collide: bool) -> Node3D:
	return QuayZone.model(arena, id, pos, basis, collide)
