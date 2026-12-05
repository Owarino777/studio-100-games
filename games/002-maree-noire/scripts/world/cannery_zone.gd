class_name CanneryZone
extends RefCounted
## Zone 8, "la Conserverie" (docs/BOURG_PLAN.md): the Kerdreux sardine
## cannery, shut since 1971, west of the square. Through the roller
## shutter on the square or the gate at the end of the chemin creux. A
## yard round the big hall; inside, two long packing tables to run round
## (a room to train the Drowned in) and the autoclaves along the north
## wall, whose steam valve is a paid trap: a line of scalding steam down
## the middle aisle (needs the station's power, like the sluice). The
## Drowned come up the slipway from the cove: boarded doors on the west.

const X0 := -66.0
const X1 := -24.0
const NORTH := 62.0
const SOUTH := 96.0
const SHUTTER_Z := 79.0
const GATE_WIDTH := 3.0
const GATE_HEIGHT := 2.8
## The roller shutter's own proportions (3.0 x 2.34 m), so nothing shows
## above it; the wall and its granite lintel come down to meet it.
const SHUTTER_HEIGHT := 2.34
## The chemin creux's gate, at its south end.
const LANE_GATE_X := -35.5
const LANE_GATE_Z := 62.0
## The hall.
const HALL_X0 := -60.0
const HALL_X1 := -36.0
const HALL_N := 66.0
const HALL_S := 90.0
const HALL_H := 6.0
## The steam trap: the valve wheel by the east door, the aisle it scalds.
const VALVE := Vector3(-37.2, 0.0, 69.5)
const STEAM_BOX := AABB(Vector3(-49.6, 0.0, 67.0), Vector3(3.2, 2.5, 22.0))
const RECHARGE := 30.0
## Slipway doors (boarded) and the slip beyond, down to the cove.
const SLIP_GAPS := [Vector3(X0, 0.0, 72.0), Vector3(X0, 0.0, 88.0)]
const SPAWNS := [Vector3(-72.0, 0.2, 72.0), Vector3(-72.0, 0.2, 88.0)]
const WALL_H := 3.0
const CHEST_SPOT := Vector3(-28.0, 0.0, 92.5)

var shutter: PaidDoor
var lane_gate: PaidDoor
## Seconds of steam left, and seconds before the valve can turn again.
var steaming := 0.0
var steam_ready_in := 0.0
var _steam: GPUParticles3D
var _hiss := AudioStreamPlayer3D.new()


static func build(arena: StationArena) -> CanneryZone:
	var cannery := CanneryZone.new()
	cannery._ground(arena)
	cannery._walls(arena)
	cannery._hall(arena)
	cannery._steam_line(arena)
	CanneryDressing.build(arena)
	cannery.shutter = PaidDoor.new()
	cannery.shutter.position = Vector3(X1, 0, SHUTTER_Z)
	cannery.shutter.rotation.y = PI / 2.0
	arena.nav_region.add_child(cannery.shutter)
	cannery.shutter.setup(Economy.DOOR_CANNERY, "La Conserverie", GATE_WIDTH, SHUTTER_HEIGHT, LabZone.M % ["rollershutter_door", "rollershutter_door"], true)
	cannery.lane_gate = PaidDoor.new()
	cannery.lane_gate.position = Vector3(LANE_GATE_X, 0, LANE_GATE_Z)
	arena.nav_region.add_child(cannery.lane_gate)
	cannery.lane_gate.setup(Economy.DOOR_CANNERY, "La Conserverie", GATE_WIDTH, GATE_HEIGHT)
	for at: Vector3 in SLIP_GAPS:
		var barricade := Barricade.new()
		arena.add_child(barricade)
		barricade.setup(arena, at, Vector3.BACK, 2.4, int(at.z) + 500)
		arena.barricades.append(barricade)
	return cannery


func is_open() -> bool:
	return shutter.is_open or lane_gate.is_open


## Opens the valve: false while it is steaming or recharging.
func vent() -> bool:
	if steaming > 0.0 or steam_ready_in > 0.0:
		return false
	steaming = Economy.STEAM_TIME
	steam_ready_in = Economy.STEAM_TIME + RECHARGE
	_steam.emitting = true
	_hiss.play()
	return true


func update(delta: float) -> void:
	steam_ready_in = maxf(steam_ready_in - delta, 0.0)
	if steaming > 0.0:
		steaming = maxf(steaming - delta, 0.0)
		if steaming <= 0.0:
			_steam.emitting = false
			_hiss.stop()


func in_steam(at: Vector3) -> bool:
	return steaming > 0.0 and STEAM_BOX.has_point(Vector3(at.x, 0.5, at.z))


func _ground(arena: StationArena) -> void:
	arena.box(Vector3(X1 - X0, 0.4, SOUTH - NORTH), Vector3((X0 + X1) / 2.0, -0.2, (NORTH + SOUTH) / 2.0), "yard")
	# The slip down to the cove (wet granite, the Drowned's ground).
	arena.box(Vector3(14.0, 0.4, SOUTH - NORTH), Vector3(X0 - 7.0, -0.2, (NORTH + SOUTH) / 2.0), "mossy")


func _walls(arena: StationArena) -> void:
	# East, on the square: the shutter.
	BourgZone.field_wall(arena, Vector3(X1, 0, NORTH), Vector3(X1, 0, SHUTTER_Z - GATE_WIDTH / 2.0 - 0.4), WALL_H, "plaster")
	BourgZone.field_wall(arena, Vector3(X1, 0, SHUTTER_Z + GATE_WIDTH / 2.0 + 0.4), Vector3(X1, 0, SOUTH), WALL_H, "plaster")
	for z: float in [SHUTTER_Z - GATE_WIDTH / 2.0 - 0.2, SHUTTER_Z + GATE_WIDTH / 2.0 + 0.2]:
		arena.box(Vector3(0.7, 3.6, 0.6), Vector3(X1, 1.8, z), "granite")
	var lintel := 3.6 - SHUTTER_HEIGHT
	arena.box(Vector3(0.7, lintel, GATE_WIDTH + 1.2), Vector3(X1, SHUTTER_HEIGHT + lintel / 2.0, SHUTTER_Z), "granite")
	# Painted name over the shutter.
	var sign := Label3D.new()
	sign.text = "CONSERVERIE KERDREUX & FILS"
	sign.font = UiTheme.STENCIL
	sign.font_size = 80
	sign.pixel_size = 0.006
	sign.modulate = Color(0.85, 0.82, 0.72)
	sign.position = Vector3(X1 + 0.38, 3.2, SHUTTER_Z)
	sign.rotation.y = PI / 2.0
	arena.add_child(sign)
	# North, on the chemin creux: the yard gate.
	BourgZone.field_wall(arena, Vector3(X0, 0, NORTH), Vector3(LANE_GATE_X - GATE_WIDTH / 2.0 - 0.4, 0, NORTH), WALL_H, "plaster")
	BourgZone.field_wall(arena, Vector3(LANE_GATE_X + GATE_WIDTH / 2.0 + 0.4, 0, NORTH), Vector3(X1, 0, NORTH), WALL_H, "plaster")
	for x: float in [LANE_GATE_X - GATE_WIDTH / 2.0 - 0.2, LANE_GATE_X + GATE_WIDTH / 2.0 + 0.2]:
		arena.box(Vector3(0.6, 3.2, 0.7), Vector3(x, 1.6, NORTH), "granite")
	# South.
	BourgZone.field_wall(arena, Vector3(X0 - 14.0, 0, SOUTH), Vector3(X1, 0, SOUTH), WALL_H, "plaster")
	BourgZone.field_wall(arena, Vector3(X0 - 14.0, 0, NORTH), Vector3(X0, 0, NORTH), WALL_H, "plaster")
	# West, on the slip: two boarded doors.
	var z := NORTH
	for gap: Vector3 in SLIP_GAPS:
		BourgZone.field_wall(arena, Vector3(X0, 0, z), Vector3(X0, 0, gap.z - 1.4), WALL_H, "plaster")
		arena.box(Vector3(0.6, 0.8, 2.8), Vector3(X0, 2.6, gap.z), "plaster", 0.0, false)
		z = gap.z + 1.4
	BourgZone.field_wall(arena, Vector3(X0, 0, z), Vector3(X0, 0, SOUTH), WALL_H, "plaster")


func _hall(arena: StationArena) -> void:
	BourgZone.room(arena, HALL_X0, HALL_X1, HALL_N, HALL_S, HALL_H,
		[["e", 6.0, 3.0], ["e", 20.0, 3.0], ["w", 12.0, 3.0], ["n", 17.0, 2.2]], "plaster", "yard")
	# Two long packing tables (zinc tops), baskets of sardines left on them.
	for x: float in [-54.0, -43.0]:
		arena.box(Vector3(1.4, 0.82, 13.8), Vector3(x, 0.41, 78.0), "planks")
		arena.box(Vector3(1.6, 0.06, 14.0), Vector3(x, 0.85, 78.0), "zinc", 0.0, false)
		for k in 4:
			BourgZone.prop(arena, "wicker_basket_01", Vector3(x + 0.3 * (k % 2), 0.9, 72.5 + k * 3.5), 0.3 * k, false)
	# Autoclaves along the north wall: steel drums lying on their cradles.
	for k in 3:
		var drum := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.9
		mesh.bottom_radius = 0.9
		mesh.height = 3.2
		drum.mesh = mesh
		drum.material_override = arena.mats["zinc"]
		drum.rotation.z = PI / 2.0
		drum.position = Vector3(-57.5 + k * 4.0, 1.25, HALL_N + 1.4)
		arena.add_child(drum)
		arena.box(Vector3(3.2, 2.2, 1.9), Vector3(-57.5 + k * 4.0, 1.1, HALL_N + 1.4), "metal", 0.0, true).get_child(1).visible = false
	# A steam pipe from the autoclaves down the aisle, the nozzles under it.
	arena.box(Vector3(0.2, 0.2, STEAM_BOX.size.z), Vector3(STEAM_BOX.get_center().x, 3.4, STEAM_BOX.get_center().z), "zinc", 0.0, false)
	# Shelves of empty tins, barrels, and the office's racks.
	# On the west wall north of its door (one stood in the doorway, playtest 15).
	for k in 3:
		BourgZone.prop(arena, "wooden_bookshelf_worn", Vector3(HALL_X0 + 0.5, 0, 69.5 + k * 1.6), PI / 2.0, true)
	for spec: Array in [[Vector3(-30.0, 0, 66.0), 0.2], [Vector3(-29.0, 0, 66.8), 1.0], [Vector3(-63.0, 0, 93.0), 0.5]]:
		BourgZone.prop(arena, "wine_barrel_01", spec[0], spec[1], true)
	arena.add_wall_buy("smg", "Pistolet-mitrailleur", Economy.WALL_SMG, Vector3(-48.0, 1.45, HALL_S - 0.28), PI)
	for z: float in [72.0, 84.0]:
		QuayZone.model(arena, "hanging_industrial_lamp", Vector3(-48.5, HALL_H - 0.6, z), Basis.IDENTITY, false)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.9, 0.85, 0.7)
		lamp.light_energy = 2.3
		lamp.omni_range = 14.0
		lamp.position = Vector3(-48.5, HALL_H - 1.2, z)
		arena.add_child(lamp)
		arena.lamps.append(lamp)
	var yard_lamp := OmniLight3D.new()
	yard_lamp.light_color = StationArena.SODIUM
	yard_lamp.light_energy = 1.6
	yard_lamp.omni_range = 12.0
	yard_lamp.position = Vector3(-30.0, 3.6, 80.0)
	arena.add_child(yard_lamp)
	arena.lamps.append(yard_lamp)
	QuayZone.model(arena, "industrial_wall_lamp", Vector3(X1 - 0.35, 3.9, 74.0), Basis(Vector3.UP, -PI / 2.0), false)


## The valve wheel (red) and the steam itself.
func _steam_line(arena: StationArena) -> void:
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.22
	torus.outer_radius = 0.3
	wheel.mesh = torus
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.55, 0.08, 0.05)
	red.roughness = 0.5
	wheel.material_override = red
	wheel.rotation.z = PI / 2.0
	wheel.position = VALVE + Vector3(0, 1.3, 0)
	arena.add_child(wheel)
	arena.box(Vector3(0.12, 1.3, 0.12), VALVE + Vector3(0, 0.65, 0), "metal", 0.0, false)
	_steam = GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.2, 0.1, STEAM_BOX.size.z / 2.0)
	process.direction = Vector3.DOWN
	process.spread = 25.0
	process.initial_velocity_min = 2.0
	process.initial_velocity_max = 3.5
	process.gravity = Vector3(0, 0.6, 0)
	process.scale_min = 0.6
	process.scale_max = 1.6
	process.damping_min = 1.0
	process.damping_max = 2.0
	_steam.process_material = process
	var puff := QuadMesh.new()
	puff.size = Vector2(0.9, 0.9)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(0.9, 0.92, 0.95, 0.16)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	soft.gradient = ramp
	mat.albedo_texture = soft
	puff.material = mat
	_steam.draw_pass_1 = puff
	_steam.amount = 220
	_steam.lifetime = 1.4
	_steam.emitting = false
	_steam.position = Vector3(STEAM_BOX.get_center().x, 3.2, STEAM_BOX.get_center().z)
	_steam.visibility_aabb = AABB(Vector3(-3, -4, -STEAM_BOX.size.z / 2.0 - 2), Vector3(6, 6, STEAM_BOX.size.z + 4))
	arena.add_child(_steam)
	_hiss.stream = Sfx.get_stream("steam")
	_hiss.unit_size = 10.0
	_hiss.position = Vector3(STEAM_BOX.get_center().x, 2.5, STEAM_BOX.get_center().z)
	arena.add_child(_hiss)
