class_name BourgZone
extends RefCounted
## Zone 6, "le Bourg" (plan: docs/BOURG_PLAN.md). Through the fort's main
## gate in the courtyard's south wall: the glacis with the fort's old
## cannon, the rue de la Cale between granite and whitewashed houses with
## slate roofs, two lanes round the house blocks (the chemin creux west,
## the venelle du calvaire east), and the square round the granite calvary,
## with the Café du Port (Lambig de l'Aïeul, the grandfather's shotgun).
## Evacuated on 13 November: most windows dark, a few lamps left burning.
## The Drowned come in by the garden gates the villagers boarded up
## (barricades, repaired like the fort's). Also the builders the parish
## close and the cannery share: houses, rooms with doorways, field walls.

## The gate sits where the courtyard wall is free (the radio II and the
## torn letter are further west), the street in line with it.
const GATE_X := 3.0
## The opening is the oak door's own size (2.0 x 2.95 m): no gap round it.
const GATE_WIDTH := 2.0
const GATE_HEIGHT := 2.95
const GLACIS_S := 30.0
const GLACIS_X0 := -40.0
const GLACIS_X1 := 42.0
## The street, between the two house blocks.
const STREET_X0 := -3.0
const STREET_X1 := 9.0
const BLOCK_W := Vector2(-31.0, STREET_X0)
const BLOCK_E := Vector2(STREET_X1 + 1.0, 33.0)
const ROW_N := Vector2(31.0, 44.0)
const ROW_S := Vector2(48.0, 61.0)
## The square round the calvary.
const SQUARE_X0 := -24.0
const SQUARE_X1 := 26.0
const SQUARE_N := 62.0
const SQUARE_S := 96.0
const CALVARY := Vector3(1.0, 0.0, 79.0)
## Café du Port, on the square's south side; its door faces the calvary.
const CAFE_X0 := -16.0
const CAFE_X1 := -2.0
const CAFE_S := 106.0
const CAFE_DOOR_X := -9.0
const LAMBIG_AT := Vector3(-4.2, 0.0, 104.9)
## Garden gates boarded up on the square's south side (the Drowned's way in).
const GARDEN_GATES := [Vector3(-20.0, 0.0, SQUARE_S), Vector3(12.0, 0.0, SQUARE_S)]
const SPAWNS := [Vector3(-20.0, 0.2, 103.0), Vector3(12.0, 0.2, 103.0)]
## While the village is shut, the Drowned still come along the glacis to
## the courtyard's south breach (the spawn points StationArena had there).
const GLACIS_SPAWNS := [Vector3(12.5, 0.2, 23.0), Vector3(2.0, 0.2, 23.5)]
const WALL_LOW := 1.2
const CLIP_H := 4.0
const M := "res://assets/polyhaven/models/%s/%s_1k.gltf"

var gate: PaidDoor
var lambig: RemedyStation
var _lit: StandardMaterial3D
var _dark: StandardMaterial3D


static func build(arena: StationArena) -> BourgZone:
	var bourg := BourgZone.new()
	bourg._make_glass()
	bourg._ground(arena)
	bourg._glacis(arena)
	bourg._houses(arena)
	bourg._lanes(arena)
	bourg._square(arena)
	bourg._cafe(arena)
	bourg._lamps(arena)
	BourgDressing.build(arena)
	bourg.gate = PaidDoor.new()
	bourg.gate.position = Vector3(GATE_X, 0, StationArena.HALF)
	arena.nav_region.add_child(bourg.gate)
	bourg.gate.setup(Economy.DOOR_FORT, "Le Bourg", GATE_WIDTH, GATE_HEIGHT, M % ["large_castle_door", "large_castle_door"])
	# The wall closes over the door up to its top (playtest 14: sky showed
	# through a hole between the door and a lintel set above the wall).
	var over := StationArena.WALL_H - GATE_HEIGHT
	arena.box(Vector3(GATE_WIDTH, over, 0.6), Vector3(GATE_X, GATE_HEIGHT + over / 2.0, StationArena.HALF), "wall")
	# Granite surround on the glacis side only: nothing reaches past the
	# wall's top or into the wall walk on the courtyard side.
	var face := StationArena.HALF + 0.3 + 0.15
	for x: float in [GATE_X - GATE_WIDTH / 2.0 - 0.3, GATE_X + GATE_WIDTH / 2.0 + 0.3]:
		arena.box(Vector3(0.6, GATE_HEIGHT + 0.4, 0.3), Vector3(x, (GATE_HEIGHT + 0.4) / 2.0, face), "granite")
	arena.box(Vector3(GATE_WIDTH + 1.2, 0.4, 0.3), Vector3(GATE_X, GATE_HEIGHT + 0.2, face), "granite", 0.0, false)
	# The wall's capstone runs on over the gate.
	arena.box(Vector3(GATE_WIDTH + 0.3, 0.24, 0.9), Vector3(GATE_X, StationArena.WALL_H + 0.12, StationArena.HALF), "wall", 0.0, false)
	bourg.lambig = RemedyStation.new()
	bourg.lambig.position = LAMBIG_AT
	bourg.lambig.rotation.y = PI
	arena.nav_region.add_child(bourg.lambig)
	bourg.lambig.setup("lambig", "Lambig de l'Aïeul", Economy.LAMBIG, Color(0.85, 0.55, 0.2))
	# The grandfather's shotgun, on the café's west wall.
	arena.add_wall_buy("shotgun", "Fusil de chasse", Economy.WALL_SHOTGUN, Vector3(CAFE_X0 + 0.33, 1.45, 101.5), PI / 2.0)
	for at: Vector3 in GARDEN_GATES:
		var barricade := Barricade.new()
		arena.add_child(barricade)
		barricade.setup(arena, at, Vector3.RIGHT, 2.4, int(at.x) + 300)
		arena.barricades.append(barricade)
	return bourg


func is_open() -> bool:
	return gate.is_open


# ------------------------------------------------------------- builders

## A wall with collision, and a player-only clip above it up to CLIP_H.
static func field_wall(arena: StationArena, from: Vector3, to: Vector3, height: float = WALL_LOW, mat: String = "granite") -> void:
	var d := to - from
	var length := Vector2(d.x, d.z).length()
	var yaw := atan2(-d.z, d.x)
	var mid := (from + to) / 2.0
	arena.box(Vector3(length, height, 0.5), Vector3(mid.x, height / 2.0, mid.z), mat, yaw)
	arena.box(Vector3(length + 0.1, 0.12, 0.62), Vector3(mid.x, height + 0.06, mid.z), mat, yaw, false)
	if height < CLIP_H:
		clip(arena, Vector3(length, CLIP_H, 0.5), Vector3(mid.x, CLIP_H / 2.0, mid.z), yaw)


static func clip(arena: StationArena, size: Vector3, centre: Vector3, yaw: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_PLAYER_CLIP
	body.collision_mask = 0
	body.position = centre
	body.rotation.y = yaw
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	arena.add_child(body)


## A pitched slate roof over x0..x1, z0..z1 from height `eaves`: the ridge
## runs along z if `ridge_z`, else along x. Gable ends in the wall material.
static func roof(arena: StationArena, x0: float, x1: float, z0: float, z1: float, eaves: float, wall_mat: String, ridge_z: bool = true) -> void:
	var w := (x1 - x0) if ridge_z else (z1 - z0)
	var d := (z1 - z0) if ridge_z else (x1 - x0)
	var rise := w * 0.42
	var centre := Vector3((x0 + x1) / 2.0, eaves + rise / 2.0, (z0 + z1) / 2.0)
	var yaw := 0.0 if ridge_z else PI / 2.0
	_prism(arena, Vector3(w + 0.7, rise + 0.3, d + 0.5), centre + Vector3(0, 0.05, 0), yaw, "slates")
	for side: float in [-1.0, 1.0]:
		var end := Vector3(0, 0, side * (d / 2.0 + 0.01)) if ridge_z else Vector3(side * (d / 2.0 + 0.01), 0, 0)
		_prism(arena, Vector3(w, rise, 0.04), centre + end, yaw, wall_mat)
		# A granite chimney on each gable, as on Breton houses.
		var top := centre + end * 0.97 + Vector3(0, rise / 2.0 + 0.5, 0)
		arena.box(Vector3(0.9, 1.6, 0.7) if ridge_z else Vector3(0.7, 1.6, 0.9), top, "granite", 0.0, false)


static func _prism(arena: StationArena, size: Vector3, pos: Vector3, yaw: float, mat: String) -> void:
	var mesh := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = size
	mesh.mesh = prism
	mesh.material_override = arena.mats[mat]
	mesh.position = pos
	mesh.rotation.y = yaw
	arena.add_child(mesh)


## A solid two-storey house (no way in): walls, slate roof, windows with
## shutters and a door on the side facing `front` (unit vector).
func house(arena: StationArena, x0: float, x1: float, z0: float, z1: float, front: Vector3, mat: String, lit: int = -1) -> void:
	var h := 5.4
	arena.box(Vector3(x1 - x0, h, z1 - z0), Vector3((x0 + x1) / 2.0, h / 2.0, (z0 + z1) / 2.0), mat)
	var ridge_z := absf(front.x) > 0.5
	roof(arena, x0, x1, z0, z1, h, mat, ridge_z)
	# Openings on the front: a door and windows on two floors.
	var along := Vector3(0, 0, 1) if ridge_z else Vector3(1, 0, 0)
	var span := (z1 - z0) if ridge_z else (x1 - x0)
	var face := Vector3((x0 + x1) / 2.0 + front.x * (x1 - x0) / 2.0, 0, (z0 + z1) / 2.0 + front.z * (z1 - z0) / 2.0)
	var yaw := atan2(front.x, front.z)
	var count := maxi(int(span / 3.2), 2)
	# The same house always gets the same details (seeded by its corner).
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0 * 31.0 + z0 * 17.0)
	for k in count:
		var off := (k - (count - 1) / 2.0) * (span / count)
		var at := face + along * off + front * 0.03
		for floor_y: float in [1.5, 4.0]:
			if floor_y < 2.0 and k == count / 2:
				# The door: oak planks under a granite lintel, a worn step.
				arena.box(Vector3(1.1, 2.15, 0.06), at + Vector3(0, 1.075, 0), "planks", yaw, false)
				arena.box(Vector3(1.5, 0.3, 0.1), at + Vector3(0, 2.3, 0), "granite", yaw, false)
				arena.box(Vector3(1.4, 0.14, 0.42), at + Vector3(0, 0.07, 0) + front * 0.2, "granite", yaw, false)
				continue
			var window := arena.box(Vector3(0.85, 1.1, 0.05), at + Vector3(0, floor_y, 0), "window", yaw, false) as MeshInstance3D
			var on := lit >= 0 and (k * 2 + int(floor_y > 2.0)) == lit
			window.material_override = _lit if on else _dark
			arena.box(Vector3(1.05, 0.12, 0.12), at + Vector3(0, floor_y - 0.6, 0) + front * 0.04, "granite", yaw, false)
			var boarded := floor_y < 2.0 and not on and rng.randf() < 0.45
			if boarded:
				# Boarded up before leaving: shutters closed, planks nailed across.
				for s: float in [-1.0, 1.0]:
					arena.box(Vector3(0.44, 1.12, 0.04), at + Vector3(0, floor_y, 0) + along * s * 0.22 + front * 0.05, "shutter_wood", yaw, false)
				for p in 3:
					_plank(arena, at + Vector3(0, floor_y + (p - 1) * 0.34, 0) + front * 0.1, yaw, rng.randf_range(-0.12, 0.12))
				continue
			for s: float in [-1.0, 1.0]:
				arena.box(Vector3(0.45, 1.15, 0.04), at + Vector3(0, floor_y, 0) + along * s * 0.68 + front * 0.03, "shutter_wood", yaw, false)
			if floor_y > 2.0 and rng.randf() < 0.35:
				# A window box on the upstairs sill.
				var box := prop(arena, "planter_box_01", at + Vector3(0, floor_y - 0.54, 0) + front * 0.24, yaw, false, 0.85)
				if box != null:
					box.name = "WindowBox"
	# Zinc gutter under the eaves and a downpipe at one end of the front.
	arena.box(Vector3(span + 0.3, 0.12, 0.14) if not ridge_z else Vector3(0.14, 0.12, span + 0.3), face + front * 0.12 + Vector3(0, h - 0.06, 0), "zinc", 0.0, false)
	var pipe_end := 1.0 if rng.randf() < 0.5 else -1.0
	arena.box(Vector3(0.1, h - 0.1, 0.1), face + along * pipe_end * (span / 2.0 - 0.25) + front * 0.12 + Vector3(0, (h - 0.1) / 2.0, 0), "zinc", 0.0, false)


## One plank nailed across a window, rolled by `roll` in the wall's plane.
static func _plank(arena: StationArena, at: Vector3, yaw: float, roll: float) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.15, 0.16, 0.035)
	mesh.mesh = box
	mesh.material_override = arena.mats["planks"]
	mesh.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll), at)
	mesh.name = "BoardedPlank"
	arena.add_child(mesh)


## A room the player walks into: four walls of `mat` with doorways
## ([side, offset along the wall, width]; side "n", "s", "e", "w"), a slate
## roof and a floor.
static func room(arena: StationArena, x0: float, x1: float, z0: float, z1: float, h: float, doors: Array, mat: String, floor_mat: String) -> void:
	var t := 0.5
	var sides := {"n": [Vector3(x0, 0, z0), Vector3(x1, 0, z0)], "s": [Vector3(x0, 0, z1), Vector3(x1, 0, z1)],
		"w": [Vector3(x0, 0, z0), Vector3(x0, 0, z1)], "e": [Vector3(x1, 0, z0), Vector3(x1, 0, z1)]}
	for side: String in sides:
		var a: Vector3 = sides[side][0]
		var b: Vector3 = sides[side][1]
		var dir := (b - a).normalized()
		var length := a.distance_to(b)
		var cuts: Array = []
		for door: Array in doors:
			if door[0] == side:
				cuts.append([float(door[1]) - float(door[2]) / 2.0, float(door[1]) + float(door[2]) / 2.0])
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var start := -t / 2.0
		for cut: Array in cuts + [[length + t / 2.0, length + t / 2.0]]:
			var piece := float(cut[0]) - start
			if piece > 0.05:
				var mid := a + dir * (start + piece / 2.0)
				var size := Vector3(piece, h, t) if absf(dir.x) > 0.5 else Vector3(t, h, piece)
				arena.box(size, mid + Vector3(0, h / 2.0, 0), mat)
			if float(cut[1]) > float(cut[0]):
				# Lintel over the doorway.
				var width := float(cut[1]) - float(cut[0])
				var over := a + dir * ((float(cut[0]) + float(cut[1])) / 2.0)
				# From 12 cm up (rails and runners may cross a threshold), 0.8 m
				# either side of the wall.
				var span := Vector3(width, 2.43, 1.6) if absf(dir.x) > 0.5 else Vector3(1.6, 2.43, width)
				arena.doorways.append(AABB(over - Vector3(span.x / 2.0, 0.0, span.z / 2.0) + Vector3(0, 0.12, 0), span))
				var lintel := Vector3(width, h - 2.6, t) if absf(dir.x) > 0.5 else Vector3(t, h - 2.6, width)
				arena.box(lintel, over + Vector3(0, 2.6 + (h - 2.6) / 2.0, 0), mat, 0.0, false)
			start = float(cut[1])
	arena.box(Vector3(x1 - x0, 0.06, z1 - z0), Vector3((x0 + x1) / 2.0, 0.03, (z0 + z1) / 2.0), floor_mat, 0.0, false)
	arena.box(Vector3(x1 - x0, 0.2, z1 - z0), Vector3((x0 + x1) / 2.0, h - 0.1, (z0 + z1) / 2.0), "planks", 0.0, false)
	roof(arena, x0 - 0.25, x1 + 0.25, z0 - 0.25, z1 + 0.25, h, mat, (x1 - x0) < (z1 - z0))


static func prop(arena: StationArena, id: String, pos: Vector3, yaw: float, collide: bool, scale: float = 1.0) -> Node3D:
	var node := QuayZone.model(arena, id, pos, Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), collide)
	if node != null:
		node.add_to_group("dressing")
	return node


# ---------------------------------------------------------------- zone

func _make_glass() -> void:
	_dark = StandardMaterial3D.new()
	_dark.albedo_color = Color(0.03, 0.04, 0.05)
	_dark.roughness = 0.1
	_dark.metallic = 0.2
	_lit = StandardMaterial3D.new()
	_lit.albedo_color = Color(0.2, 0.15, 0.08)
	_lit.emission_enabled = true
	_lit.emission = Color(1.0, 0.68, 0.32)
	_lit.emission_energy_multiplier = 1.4


func _ground(arena: StationArena) -> void:
	var y := -0.2
	# Glacis grass, the cobbled road from the gate down the street.
	arena.box(Vector3(GLACIS_X1 - GLACIS_X0, 0.4, GLACIS_S - StationArena.HALF), Vector3((GLACIS_X0 + GLACIS_X1) / 2.0, y, (StationArena.HALF + GLACIS_S) / 2.0), "grass")
	arena.box(Vector3(STREET_X1 - STREET_X0, 0.04, GLACIS_S - StationArena.HALF), Vector3(GATE_X, 0.02, (StationArena.HALF + GLACIS_S) / 2.0), "setts", 0.0, false)
	# The street, the lanes, the square: cobbles; under the house blocks too.
	arena.box(Vector3(GLACIS_X1 - GLACIS_X0, 0.4, SQUARE_N - GLACIS_S), Vector3((GLACIS_X0 + GLACIS_X1) / 2.0, y, (GLACIS_S + SQUARE_N) / 2.0), "setts")
	arena.box(Vector3(SQUARE_X1 - SQUARE_X0, 0.4, SQUARE_S - SQUARE_N), Vector3((SQUARE_X0 + SQUARE_X1) / 2.0, y, (SQUARE_N + SQUARE_S) / 2.0), "setts")
	# Behind the square's south side: the café, gardens (where the Drowned come from).
	arena.box(Vector3(SQUARE_X1 - SQUARE_X0, 0.4, 14.0), Vector3((SQUARE_X0 + SQUARE_X1) / 2.0, y, SQUARE_S + 7.0), "grass")


func _glacis(arena: StationArena) -> void:
	# The fort's old cannon, disarmed, aimed at the sea (cover on the glacis).
	prop(arena, "cannon_01", Vector3(-20.0, 0.0, 22.5), PI * 0.5, true, 1.5)
	prop(arena, "cannon_01", Vector3(20.0, 0.0, 22.0), -PI * 0.5, true, 1.5)
	# Ends of the glacis: the field walls close the old ways round the fort
	# (to the lab's cliff path and to the quay's edge).
	field_wall(arena, Vector3(GLACIS_X0 - 4.0, 0, StationArena.HALF), Vector3(LabZone.X0, 0, StationArena.HALF))
	field_wall(arena, Vector3(QuayZone.EDGE, 0, StationArena.HALF), Vector3(GLACIS_X1, 0, StationArena.HALF))
	# Outer wall west of the chemin creux (the east one, with the gates to
	# the lifeboat house, is AbriZone's).
	field_wall(arena, Vector3(GLACIS_X0, 0, StationArena.HALF), Vector3(GLACIS_X0, 0, CanneryZone.LANE_GATE_Z))
	# Stone benches facing the sea, against the fort wall.
	for x: float in [-26.0, 10.0]:
		prop(arena, "painted_wooden_bench", Vector3(x, 0.0, StationArena.HALF + 0.9), 0.0, true)


func _houses(arena: StationArena) -> void:
	# West block (fronts on the street, backs on the chemin creux).
	house(arena, BLOCK_W.x, -17.0, ROW_N.x, ROW_N.y, Vector3.LEFT, "plaster")
	house(arena, -17.0, BLOCK_W.y, ROW_N.x, ROW_N.y, Vector3.RIGHT, "granite", 1)
	house(arena, BLOCK_W.x, -17.0, ROW_S.x, ROW_S.y, Vector3.LEFT, "granite")
	house(arena, -17.0, BLOCK_W.y, ROW_S.x, ROW_S.y, Vector3.RIGHT, "plaster")
	# East block, three houses a row.
	var xs := [BLOCK_E.x, 17.7, 25.3, BLOCK_E.y]
	for k in 3:
		house(arena, xs[k], xs[k + 1], ROW_N.x, ROW_N.y, Vector3.LEFT if k == 0 else Vector3.FORWARD, ["granite", "plaster", "granite"][k], 3 if k == 1 else -1)
		house(arena, xs[k], xs[k + 1], ROW_S.x, ROW_S.y, Vector3.LEFT if k == 0 else Vector3.BACK, ["plaster", "granite", "plaster"][k])
	# The square's south side, either side of the café and garden gates.
	for spec: Array in [[SQUARE_X0, -21.4], [-18.6, CAFE_X0], [CAFE_X1, 10.6], [13.4, SQUARE_X1]]:
		house(arena, spec[0], spec[1], SQUARE_S, SQUARE_S + 9.0, Vector3.FORWARD, "granite" if int(spec[0]) % 2 == 0 else "plaster", 0 if spec[0] == CAFE_X1 else -1)


## The alleys between the house rows, the lanes' outer walls, and the
## garden walls behind the square's south houses.
func _lanes(arena: StationArena) -> void:
	# Garden walls closing the gaps beside the garden gates: the gates are
	# the only way through (boarded: a Barricade each).
	for x: float in [-21.4, -18.6, 10.6, 13.4]:
		arena.box(Vector3(0.5, 2.6, 9.0), Vector3(x, 1.3, SQUARE_S + 4.5), "granite")
	# Back of the gardens: a high wall the Drowned's ground ends at.
	field_wall(arena, Vector3(SQUARE_X0, 0, SQUARE_S + 13.5), Vector3(SQUARE_X1, 0, SQUARE_S + 13.5), 2.2)
	# A well on the square's west side, a water trough by the street.
	arena.cylinder(0.9, 0.9, Vector3(-17.0, 0.45, 70.0), "granite")
	arena.box(Vector3(0.15, 2.0, 0.15), Vector3(-17.0, 1.9, 69.2), "planks", 0.0, false)
	arena.box(Vector3(0.15, 2.0, 0.15), Vector3(-17.0, 1.9, 70.8), "planks", 0.0, false)
	arena.box(Vector3(0.2, 0.2, 1.8), Vector3(-17.0, 2.85, 70.0), "planks", 0.0, false)
	prop(arena, "wooden_bucket_01", Vector3(-16.1, 0.0, 70.8), 0.4, false)


## The calvary: stepped granite base, shaft and cross (the square's loop).
func _square(arena: StationArena) -> void:
	arena.box(Vector3(4.4, 0.5, 4.4), CALVARY + Vector3(0, 0.25, 0), "granite")
	arena.box(Vector3(3.2, 0.5, 3.2), CALVARY + Vector3(0, 0.75, 0), "granite")
	arena.box(Vector3(1.4, 1.2, 1.4), CALVARY + Vector3(0, 1.6, 0), "granite")
	arena.box(Vector3(0.45, 4.2, 0.45), CALVARY + Vector3(0, 4.3, 0), "granite")
	arena.box(Vector3(2.4, 0.4, 0.42), CALVARY + Vector3(0, 5.6, 0), "granite", 0.0, false)
	for spec: Array in [[Vector3(-7.0, 0, 74.0), PI / 2.0], [Vector3(9.0, 0, 74.0), -PI / 2.0], [Vector3(-7.0, 0, 86.0), PI / 2.0], [Vector3(9.0, 0, 86.0), -PI / 2.0]]:
		prop(arena, "painted_wooden_bench", spec[0], spec[1], true)
	# Market-day leftovers: barrels and baskets by the café.
	for spec: Array in [[Vector3(-18.5, 0, 92.5), 0.3], [Vector3(-17.6, 0, 93.4), 1.2], [Vector3(4.0, 0, 92.8), 0.7]]:
		prop(arena, "wine_barrel_01", spec[0], spec[1], true)


## Café du Port: counter, tables, barrels; the Lambig at the end of the bar.
func _cafe(arena: StationArena) -> void:
	room(arena, CAFE_X0, CAFE_X1, SQUARE_S, CAFE_S, 3.6, [["n", CAFE_DOOR_X - CAFE_X0, 1.8]], "plaster", "planks")
	# Painted sign over the door.
	var sign := Label3D.new()
	sign.text = "CAFÉ DU PORT"
	sign.font = UiTheme.STENCIL
	sign.font_size = 96
	sign.pixel_size = 0.006
	sign.modulate = Color(0.92, 0.86, 0.7)
	sign.position = Vector3(CAFE_DOOR_X, 3.1, SQUARE_S - 0.28)
	sign.rotation.y = PI
	arena.add_child(sign)
	# The bar along the south wall, bottles behind it.
	arena.box(Vector3(7.0, 1.1, 0.7), Vector3(-8.0, 0.55, CAFE_S - 1.6), "planks")
	arena.box(Vector3(7.2, 0.06, 0.82), Vector3(-8.0, 1.13, CAFE_S - 1.6), "granite", 0.0, false)
	for k in 3:
		prop(arena, "wine_barrel_01", Vector3(-14.8, 0.0, 98.0 + k * 1.0), 0.4 * k, true)
	for spec: Array in [[Vector3(-12.0, 0, 99.5), 0.0], [Vector3(-6.0, 0, 99.0), 0.3]]:
		var table := prop(arena, "WoodenTable_01", spec[0], spec[1], true)
		if table != null:
			table.scale = Vector3(1.0, 1.35, 1.0)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 1.4
	lamp.omni_range = 9.0
	lamp.position = Vector3(-9.0, 3.0, 101.0)
	arena.add_child(lamp)
	arena.lamps.append(lamp)
	QuayZone.model(arena, "hanging_industrial_lamp", Vector3(-9.0, 3.5, 101.0), Basis.IDENTITY, false)


## Cast-iron street lamps (the village's own, wired to the station since
## 1961): along the street and round the square.
func _lamps(arena: StationArena) -> void:
	for spec: Array in [[Vector3(STREET_X1 - 0.5, 0, 36.0), -PI / 2.0], [Vector3(STREET_X0 + 0.5, 0, 52.0), PI / 2.0],
			[Vector3(-20.0, 0, 64.0), 0.0], [Vector3(20.0, 0, 64.0), 0.0], [Vector3(CAFE_DOOR_X - 2.6, 0, 94.8), PI], [Vector3(18.0, 0, 94.5), PI]]:
		prop(arena, "street_lamp_01", spec[0], spec[1], true)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.75, 0.45)
		light.light_energy = 1.7
		light.omni_range = 13.0
		light.position = (spec[0] as Vector3) + Vector3(0, 3.6, 0)
		arena.add_child(light)
		arena.lamps.append(light)
