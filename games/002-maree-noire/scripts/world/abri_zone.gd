class_name AbriZone
extends RefCounted
## Zone 9, "l'Abri du canot" (docs/BOURG_PLAN.md): the lifeboat house east
## of the glacis, on the sea. Through a gate at the glacis's east end or one
## at the side of the venelle. The boathouse holds the Kerlann lifeboat on
## its trolley, ready to go down the slip; the crew's lifebuoys and jackets
## hang by the door, the station's rifle on a rack (the crew's). A loop
## round the boathouse; the Drowned come up the slip from the sea (boarded)
## and over the field wall from the heath (boarded gap).

const X0 := 42.0
const X1 := 70.0
const NORTH := 16.0
const SOUTH := 62.0
const GATE_WIDTH := 2.6
const GATE_HEIGHT := 2.6
## Gates in the glacis's (and venelle's) east wall.
const GLACIS_GATE_Z := 23.0
const LANE_GATE_Z := 50.0
## The boathouse.
const HOUSE_X0 := 50.0
const HOUSE_X1 := 62.0
const HOUSE_N := 22.0
const HOUSE_S := 44.0
const HOUSE_H := 6.5
## The slip down to the sea (boarded at the sea wall), the heath gap.
const SLIP := Vector3(56.0, 0.0, NORTH)
const HEATH_GAP := Vector3(X1, 0.0, 52.0)
const SPAWNS := [Vector3(56.0, 0.2, 9.5), Vector3(76.0, 0.2, 52.0)]

var glacis_gate: PaidDoor
var lane_gate: PaidDoor


static func build(arena: StationArena) -> AbriZone:
	var abri := AbriZone.new()
	abri._ground(arena)
	abri._walls(arena)
	abri._boathouse(arena)
	AbriDressing.build(arena)
	abri.glacis_gate = abri._gate(arena, GLACIS_GATE_Z)
	abri.lane_gate = abri._gate(arena, LANE_GATE_Z)
	var slip := Barricade.new()
	arena.add_child(slip)
	slip.setup(arena, SLIP, Vector3.RIGHT, 3.0, 610, Vector3.FORWARD)
	arena.barricades.append(slip)
	var heath := Barricade.new()
	arena.add_child(heath)
	heath.setup(arena, HEATH_GAP, Vector3.BACK, 2.4, 611)
	arena.barricades.append(heath)
	return abri


func is_open() -> bool:
	return glacis_gate.is_open or lane_gate.is_open


func _gate(arena: StationArena, z: float) -> PaidDoor:
	var door := PaidDoor.new()
	door.position = Vector3(X0, 0, z)
	door.rotation.y = PI / 2.0
	arena.nav_region.add_child(door)
	door.setup(Economy.DOOR_ABRI, "L'Abri du canot", GATE_WIDTH, GATE_HEIGHT)
	for side: float in [-1.0, 1.0]:
		arena.box(Vector3(0.7, 2.8, 0.7), Vector3(X0, 1.4, z + side * (GATE_WIDTH / 2.0 + 0.3)), "granite")
	return door


func _ground(arena: StationArena) -> void:
	arena.box(Vector3(X1 - X0, 0.4, SOUTH - NORTH), Vector3((X0 + X1) / 2.0, -0.2, (NORTH + SOUTH) / 2.0), "setts")
	# The slip into the sea, the heath beyond the east wall.
	arena.box(Vector3(5.0, 0.4, 9.0), Vector3(SLIP.x, -0.2, NORTH - 4.5), "mossy")
	arena.box(Vector3(12.0, 0.4, 16.0), Vector3(X1 + 6.0, -0.2, HEATH_GAP.z), "grass")


func _walls(arena: StationArena) -> void:
	# West: the glacis's and the venelle's east wall, two gates in it.
	var z := BourgZone.GLACIS_S - 14.0
	for gate_z: float in [GLACIS_GATE_Z, LANE_GATE_Z]:
		BourgZone.field_wall(arena, Vector3(X0, 0, z), Vector3(X0, 0, gate_z - GATE_WIDTH / 2.0 - 0.6))
		z = gate_z + GATE_WIDTH / 2.0 + 0.6
	BourgZone.field_wall(arena, Vector3(X0, 0, z), Vector3(X0, 0, SOUTH))
	# North: the sea wall, the slip in it.
	BourgZone.field_wall(arena, Vector3(X0, 0, NORTH), Vector3(SLIP.x - 1.9, 0, NORTH), 0.9, "mossy")
	BourgZone.field_wall(arena, Vector3(SLIP.x + 1.9, 0, NORTH), Vector3(X1, 0, NORTH), 0.9, "mossy")
	for side: float in [-1.0, 1.0]:
		arena.box(Vector3(0.8, 2.4, 0.8), Vector3(SLIP.x + side * 1.9, 1.2, NORTH), "granite")
	# East: the heath wall with its gap; south: closes on the enclos's wall.
	BourgZone.field_wall(arena, Vector3(X1, 0, NORTH), Vector3(X1, 0, HEATH_GAP.z - 1.4))
	BourgZone.field_wall(arena, Vector3(X1, 0, HEATH_GAP.z + 1.4), Vector3(X1, 0, SOUTH))
	for side: float in [-1.0, 1.0]:
		arena.box(Vector3(0.7, 2.2, 0.7), Vector3(X1, 1.1, HEATH_GAP.z + side * 1.55), "granite")
	BourgZone.field_wall(arena, Vector3(EnclosZone.X1 + 12.0, 0, SOUTH), Vector3(X1 + 12.0, 0, SOUTH), 2.2)
	BourgZone.field_wall(arena, Vector3(X1, 0, NORTH + 28.0), Vector3(X1 + 12.0, 0, NORTH + 28.0), 2.2)


## The lifeboat house: granite, a wide door on the slip side and a side
## door; inside, the lifeboat on its trolley and the crew's gear.
func _boathouse(arena: StationArena) -> void:
	BourgZone.room(arena, HOUSE_X0, HOUSE_X1, HOUSE_N, HOUSE_S, HOUSE_H,
		[["n", 6.0, 5.0], ["w", 16.0, 2.2], ["s", 6.0, 2.2]], "granite", "planks")
	var sign := Label3D.new()
	sign.text = "CANOT DE SAUVETAGE"
	sign.font = UiTheme.STENCIL
	sign.font_size = 90
	sign.pixel_size = 0.006
	sign.modulate = Color(0.9, 0.86, 0.75)
	sign.position = Vector3((HOUSE_X0 + HOUSE_X1) / 2.0, 3.6, HOUSE_N - 0.28)
	sign.rotation.y = PI
	arena.add_child(sign)
	# The lifeboat: white-and-blue hull on a wheeled trolley, bow to the slip.
	var cx := (HOUSE_X0 + HOUSE_X1) / 2.0
	arena.box(Vector3(2.4, 0.5, 9.0), Vector3(cx, 0.45, 33.0), "metal")
	for z: float in [29.5, 36.5]:
		for side: float in [-1.0, 1.0]:
			arena.cylinder(0.35, 0.25, Vector3(cx + side * 1.3, 0.35, z), "metal")
	# The hull, lofted (BoatHull: it was an upturned prism that read as a
	# white wedge): white topsides, a navy band, red antifouling.
	var hull := BoatHull.build(arena, Vector3(cx, 0.7, 33.0), 9.6, 2.8, 1.6, 0.0,
		Color(0.84, 0.82, 0.77), Color(0.1, 0.18, 0.36), Color(0.45, 0.12, 0.08))
	hull.name = "Lifeboat"
	# Her name on both bows, on the hull's own surface (BoatHull's section).
	for side: float in [-1.0, 1.0]:
		var name_plate := Label3D.new()
		name_plate.text = "VILLE DE KERLANN"
		name_plate.font = UiTheme.STENCIL
		name_plate.font_size = 40
		name_plate.pixel_size = 0.004
		name_plate.modulate = Color(0.1, 0.18, 0.36)
		name_plate.shaded = true
		name_plate.double_sided = false
		# Amidships forward, where the side is nearly flat; just outside
		# the planking at the name's top and bottom edges.
		var t := -0.4
		var y := 1.25
		var x := maxf(BoatHull.inner_half(t, y + 0.08, 2.8, 1.6), BoatHull.inner_half(t - 0.1, y + 0.08, 2.8, 1.6))
		name_plate.font_size = 32
		name_plate.position = Vector3(cx + side * (x + 0.04), 0.7 + y, 33.0 + t * 4.8)
		name_plate.rotation.y = side * PI / 2.0
		arena.add_child(name_plate)
	# The wheelhouse: white, a band of dark windows.
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.84, 0.82, 0.77)
	white.roughness = 0.6
	var house := arena.box(Vector3(1.6, 1.1, 2.2), Vector3(cx, 2.85, 34.5), "plaster", 0.0, false) as MeshInstance3D
	house.material_override = white
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.05, 0.07, 0.09)
	pane.roughness = 0.1
	for side: float in [-1.0, 1.0]:
		var glass := arena.box(Vector3(0.02, 0.35, 1.7), Vector3(cx + side * 0.81, 3.05, 34.5), "plaster", 0.0, false) as MeshInstance3D
		glass.material_override = pane
	var front := arena.box(Vector3(1.3, 0.35, 0.02), Vector3(cx, 3.05, 33.39), "plaster", 0.0, false) as MeshInstance3D
	front.material_override = pane
	# The boat and trolley are solid (a loop round them).
	var solid := StaticBody3D.new()
	solid.collision_layer = StationArena.LAYER_WORLD
	solid.position = Vector3(cx, 1.4, 33.0)
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(2.9, 2.8, 9.8)
	shape.shape = block
	solid.add_child(shape)
	arena.nav_region.add_child(solid)
	# The crew's gear by the side door.
	# Clear of the side door (z 36.9 to 39.1; a jacket hung in its opening).
	for z: float in [34.0, 35.4]:
		BourgZone.prop(arena, "life_jacket", Vector3(HOUSE_X0 + 0.3, 1.4, z), PI / 2.0, false)
	BourgZone.prop(arena, "lifebuoy", Vector3(HOUSE_X0 + 0.3, 1.9, 40.0), PI / 2.0, false)
	arena.add_wall_buy("rifle", "Fusil de bord", Economy.WALL_RIFLE, Vector3(HOUSE_X1 - 0.28, 1.45, 30.0), -PI / 2.0)
	QuayZone.model(arena, "hanging_industrial_lamp", Vector3(cx, HOUSE_H - 0.6, 33.0), Basis.IDENTITY, false)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.95, 0.85, 0.65)
	lamp.light_energy = 1.4
	lamp.omni_range = 12.0
	lamp.position = Vector3(cx, HOUSE_H - 1.2, 33.0)
	arena.add_child(lamp)
	arena.lamps.append(lamp)
	var slip_lamp := OmniLight3D.new()
	slip_lamp.light_color = StationArena.SODIUM
	slip_lamp.light_energy = 1.6
	slip_lamp.omni_range = 11.0
	slip_lamp.position = Vector3(SLIP.x, 3.2, NORTH + 3.0)
	arena.add_child(slip_lamp)
	arena.lamps.append(slip_lamp)
	QuayZone.model(arena, "industrial_wall_lamp", Vector3(cx, 3.4, HOUSE_N - 0.28), Basis(Vector3.UP, PI), false)
	QuayZone.model(arena, "ocean_buoy", Vector3(66.0, 0.0, 24.0), Basis.IDENTITY, true)
