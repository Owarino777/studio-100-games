class_name EnclosZone
extends RefCounted
## Zone 7, "l'Enclos" (docs/BOURG_PLAN.md): the parish close east of the
## square. Through the triumphal arch on the square or the iron gate at the
## end of the venelle: the chapel Notre-Dame-des-Flots (west door facing
## the arch, south door to the graves, a bell gable), the cemetery of the
## lost at sea (cenotaphs: the bodies never came back) and the ossuary of
## the absent, where the wax crosses are laid (QuestDirector, crosses).
## The Drowned climb over from the shore: boarded gaps in the east wall.

const X0 := 26.0
const X1 := 54.0
const NORTH := 62.0
const SOUTH := 104.0
const ARCH_Z := 79.0
const GATE_WIDTH := 3.0
const GATE_HEIGHT := 2.8
## The venelle's gate, at its south end.
const LANE_GATE_X := 37.5
const LANE_GATE_Z := 62.0
## The chapel, its doors and the bell gable.
const CHAPEL_X0 := 30.0
const CHAPEL_X1 := 40.0
const CHAPEL_N := 66.0
const CHAPEL_S := 84.0
const CHAPEL_H := 6.0
## The ossuary of the absent: where the wax crosses are brought.
const OSSUARY_X0 := 44.0
const OSSUARY_X1 := 50.0
const OSSUARY_N := 64.0
const OSSUARY_S := 69.0
const OSSUARY := Vector3(47.0, 0.0, 66.0)
## Boarded gaps in the east wall, and the shore beyond.
const SHORE_GAPS := [Vector3(X1, 0.0, 74.0), Vector3(X1, 0.0, 96.0)]
const SPAWNS := [Vector3(60.0, 0.2, 74.0), Vector3(60.0, 0.2, 96.0)]
const WALL_H := 1.6

var arch: PaidDoor
var lane_gate: PaidDoor
## Wax crosses laid on the ossuary's shelves (one per cross brought).
var crosses_shelf: Node3D
## Each cenotaph: {"at": foot of its headstone row, "lean": radians,
## "open": its slab pushed aside} (EnclosDressing engraves and dresses them).
var graves: Array[Dictionary] = []
## Cenotaphs whose slab the absent pushed aside on their way out.
const OPENED := [3, 12, 30]


static func build(arena: StationArena) -> EnclosZone:
	var enclos := EnclosZone.new()
	enclos._ground(arena)
	enclos._walls(arena)
	enclos._chapel(arena)
	enclos._ossuary(arena)
	enclos._graves(arena)
	EnclosDressing.build(arena, enclos)
	enclos.arch = PaidDoor.new()
	enclos.arch.position = Vector3(X0, 0, ARCH_Z)
	enclos.arch.rotation.y = PI / 2.0
	arena.nav_region.add_child(enclos.arch)
	enclos.arch.setup(Economy.DOOR_ENCLOS, "L'Enclos", GATE_WIDTH, GATE_HEIGHT)
	enclos.lane_gate = PaidDoor.new()
	enclos.lane_gate.position = Vector3(LANE_GATE_X, 0, LANE_GATE_Z)
	arena.nav_region.add_child(enclos.lane_gate)
	enclos.lane_gate.setup(Economy.DOOR_ENCLOS, "L'Enclos", GATE_WIDTH, GATE_HEIGHT)
	for at: Vector3 in SHORE_GAPS:
		var barricade := Barricade.new()
		arena.add_child(barricade)
		barricade.setup(arena, at, Vector3.BACK, 2.4, int(at.z) + 400)
		arena.barricades.append(barricade)
	return enclos


func is_open() -> bool:
	return arch.is_open or lane_gate.is_open


func _ground(arena: StationArena) -> void:
	arena.box(Vector3(X1 - X0, 0.4, SOUTH - NORTH), Vector3((X0 + X1) / 2.0, -0.2, (NORTH + SOUTH) / 2.0), "grass")
	# The shore path beyond the east wall (the Drowned's ground).
	arena.box(Vector3(12.0, 0.4, SOUTH - NORTH), Vector3(X1 + 6.0, -0.2, (NORTH + SOUTH) / 2.0), "mud")
	# A gravel path from the arch to the chapel door and round it.
	arena.box(Vector3(CHAPEL_X0 - X0, 0.04, 3.0), Vector3((X0 + CHAPEL_X0) / 2.0, 0.02, ARCH_Z), "setts", 0.0, false)


func _walls(arena: StationArena) -> void:
	# West (on the square): the triumphal arch in the middle.
	BourgZone.field_wall(arena, Vector3(X0, 0, NORTH), Vector3(X0, 0, ARCH_Z - GATE_WIDTH / 2.0 - 0.6), WALL_H)
	BourgZone.field_wall(arena, Vector3(X0, 0, ARCH_Z + GATE_WIDTH / 2.0 + 0.6), Vector3(X0, 0, SOUTH), WALL_H)
	# The arch: two granite piers and a round-topped crown.
	for z: float in [ARCH_Z - GATE_WIDTH / 2.0 - 0.3, ARCH_Z + GATE_WIDTH / 2.0 + 0.3]:
		arena.box(Vector3(1.0, 3.6, 0.8), Vector3(X0, 1.8, z), "granite")
		arena.box(Vector3(0.8, 0.6, 0.6), Vector3(X0, 3.9, z), "granite", 0.0, false)
	arena.box(Vector3(0.8, 0.7, GATE_WIDTH + 1.6), Vector3(X0, 3.35, ARCH_Z), "granite", 0.0, false)
	arena.box(Vector3(0.12, 1.4, 0.12), Vector3(X0, 4.4, ARCH_Z), "granite", 0.0, false)
	arena.box(Vector3(0.12, 0.12, 0.8), Vector3(X0, 4.75, ARCH_Z), "granite", 0.0, false)
	# North (on the venelle): the iron gate.
	BourgZone.field_wall(arena, Vector3(X0, 0, NORTH), Vector3(LANE_GATE_X - GATE_WIDTH / 2.0 - 0.4, 0, NORTH), WALL_H)
	BourgZone.field_wall(arena, Vector3(LANE_GATE_X + GATE_WIDTH / 2.0 + 0.4, 0, NORTH), Vector3(X1, 0, NORTH), WALL_H)
	for x: float in [LANE_GATE_X - GATE_WIDTH / 2.0 - 0.2, LANE_GATE_X + GATE_WIDTH / 2.0 + 0.2]:
		arena.box(Vector3(0.6, 2.8, 0.7), Vector3(x, 1.4, NORTH), "granite")
	# East (on the shore): boarded gaps between wall runs.
	var z := NORTH
	for gap: Vector3 in SHORE_GAPS:
		BourgZone.field_wall(arena, Vector3(X1, 0, z), Vector3(X1, 0, gap.z - 1.4), WALL_H)
		for side: float in [-1.0, 1.0]:
			arena.box(Vector3(0.7, 2.2, 0.7), Vector3(X1, 1.1, gap.z + side * 1.55), "granite")
		z = gap.z + 1.4
	BourgZone.field_wall(arena, Vector3(X1, 0, z), Vector3(X1, 0, SOUTH), WALL_H)
	BourgZone.field_wall(arena, Vector3(X0, 0, SOUTH), Vector3(X1 + 12.0, 0, SOUTH), 2.2)
	BourgZone.field_wall(arena, Vector3(X1, 0, NORTH), Vector3(X1 + 12.0, 0, NORTH), 2.2)


## Notre-Dame-des-Flots: a granite nave with pews, the altar at the north
## end, a choir chair; the bell gable over the south gable.
func _chapel(arena: StationArena) -> void:
	BourgZone.room(arena, CHAPEL_X0, CHAPEL_X1, CHAPEL_N, CHAPEL_S, CHAPEL_H,
		[["w", ARCH_Z - CHAPEL_N, 2.2], ["s", 5.0, 1.8], ["e", 4.0, 1.8]], "granite", "setts")
	arena.box(Vector3(3.0, 1.0, 1.0), Vector3((CHAPEL_X0 + CHAPEL_X1) / 2.0, 0.5, CHAPEL_N + 1.6), "granite")
	arena.box(Vector3(3.2, 0.08, 1.2), Vector3((CHAPEL_X0 + CHAPEL_X1) / 2.0, 1.04, CHAPEL_N + 1.6), "porcelain", 0.0, false)
	BourgZone.prop(arena, "WoodenChair_01", Vector3(CHAPEL_X0 + 1.6, 0, CHAPEL_N + 2.2), PI, true, 0.75)
	# Pews either side of the aisle (a loop round them).
	for k in 4:
		for x: float in [CHAPEL_X0 + 2.4, CHAPEL_X1 - 2.4]:
			BourgZone.prop(arena, "painted_wooden_bench", Vector3(x, 0, CHAPEL_N + 6.0 + k * 2.2), PI, true, 1.4)
	# The bell gable (clocher-mur) over the south end, a bronze bell in it.
	var cx := (CHAPEL_X0 + CHAPEL_X1) / 2.0
	arena.box(Vector3(4.0, 5.0, 0.8), Vector3(cx, CHAPEL_H + 3.0, CHAPEL_S), "granite", 0.0, false)
	var bell := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.28
	mesh.bottom_radius = 0.5
	mesh.height = 0.7
	bell.mesh = mesh
	bell.material_override = arena.mats["copper"]
	bell.position = Vector3(cx, CHAPEL_H + 4.4, CHAPEL_S + 0.5)
	arena.add_child(bell)
	# Candles left burning by the altar.
	var candles := OmniLight3D.new()
	candles.light_color = Color(1.0, 0.66, 0.35)
	candles.light_energy = 1.3
	candles.omni_range = 9.0
	candles.position = Vector3(cx, 1.8, CHAPEL_N + 2.6)
	arena.add_child(candles)
	arena.lamps.append(candles)


## The ossuary of the absent: an open granite house with a shelf where the
## wax crosses are laid; a lantern over its opening.
func _ossuary(arena: StationArena) -> void:
	BourgZone.room(arena, OSSUARY_X0, OSSUARY_X1, OSSUARY_N, OSSUARY_S, 3.4, [["s", 3.0, 2.6]], "granite", "setts")
	BourgZone.prop(arena, "wooden_bookshelf_worn", Vector3(OSSUARY.x, 0, OSSUARY_N + 0.6), 0.0, true)
	crosses_shelf = Node3D.new()
	crosses_shelf.position = Vector3(OSSUARY.x, 0, OSSUARY_N + 0.6)
	arena.add_child(crosses_shelf)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.4)
	lamp.light_energy = 1.2
	lamp.omni_range = 7.0
	lamp.position = Vector3(OSSUARY.x, 2.6, OSSUARY_S + 0.6)
	arena.add_child(lamp)
	arena.lamps.append(lamp)
	QuayZone.model(arena, "industrial_wall_lamp", Vector3(OSSUARY.x, 2.9, OSSUARY_S + 0.28), Basis.IDENTITY, false)


## Cenotaphs in rows with room to run between them: a granite slab and a
## cross each, some leaning.
func _graves(arena: StationArena) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1703
	for row in 4:
		for k in 7:
			var at := Vector3(30.0 + k * 3.2, 0, 89.0 + row * 3.6)
			_grave(arena, at, rng)
	for row in 5:
		for k in 2:
			var at := Vector3(45.0 + k * 3.5, 0, 74.0 + row * 2.8)
			_grave(arena, at, rng)


func _grave(arena: StationArena, at: Vector3, rng: RandomNumberGenerator) -> void:
	var lean := rng.randf_range(-0.08, 0.08)
	var opened := OPENED.has(graves.size())
	graves.append({"at": at, "lean": lean, "open": opened})
	if opened:
		# The slab slid off to one side, the dark pit of an empty grave.
		arena.box(Vector3(0.8, 0.02, 1.6), at + Vector3(0, 0.01, 0.05), "slate", 0.0, false)
		arena.box(Vector3(0.9, 0.25, 1.8), at + Vector3(0.75, 0.125, 0.25), "granite", 0.32)
	else:
		arena.box(Vector3(0.9, 0.25, 1.8), at + Vector3(0, 0.125, 0), "granite", lean * 0.3)
	var stone := arena.box(Vector3(0.75, 1.0, 0.18), at + Vector3(0, 0.6, -0.85), "granite", lean, false)
	stone.rotation.x = lean
	if rng.randf() < 0.6:
		arena.box(Vector3(0.1, 0.9, 0.1), at + Vector3(0, 1.4, -0.85), "granite", lean, false)
		arena.box(Vector3(0.5, 0.1, 0.1), at + Vector3(0, 1.6, -0.85), "granite", lean, false)
