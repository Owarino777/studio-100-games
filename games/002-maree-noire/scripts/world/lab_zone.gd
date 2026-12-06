class_name LabZone
extends RefCounted
## Zone 3, "le Laboratoire": the station's research building west of the
## courtyard, behind a roller shutter. South, the tank room: specimens
## floating in lit tanks, one tank burst open (the Drowned crawl out of it),
## and the Tonique du Marin cabinet. North, the machine room: generator and
## the breaker that brings the power back (quest step 1). Without power the
## building is lit only by red emergency lamps.

const X0 := -32.0
const X1 := -16.3
const NORTH := -16.0
const SOUTH := 16.0
const HEIGHT := 4.6
const DOOR_Z := 8.0
const DOOR_WIDTH := 3.0
const DOOR_HEIGHT := 2.4
const BREAKER := Vector3(-24.0, 0.0, -15.3)
const GENERATOR := Vector3(-27.0, 1.0, -9.0)
## Boarded windows in the lab's outer wall (one per room), facing the
## cliff path; the Drowned come in from outside, at the edge of the map.
const WINDOWS_Z := [-8.0, 8.0]
const WINDOW_WIDTH := 2.4
const OUTSIDE_X := -37.0
const M := "res://assets/polyhaven/models/%s/%s_1k.gltf"

var door: PaidDoor
var tonique: RemedyStation
var bench: TideBench
var breaker_lever: Node3D
var powered := false
var _clinic_lights: Array[OmniLight3D] = []
var _emergency: Array[OmniLight3D] = []
var _liquid := StandardMaterial3D.new()
## The diesel's hum, heard in the machine room once the power is back.
var _hum: AudioStreamPlayer3D


static func build(arena: StationArena) -> LabZone:
	var lab := LabZone.new()
	lab._shell(arena)
	lab._tank_room(arena)
	lab._machine_room(arena)
	lab._lights(arena)
	lab.door = PaidDoor.new()
	lab.door.position = Vector3(StationArena.HALF * -1.0, 0, DOOR_Z)
	lab.door.rotation.y = PI / 2.0
	arena.nav_region.add_child(lab.door)
	lab.door.setup(Economy.DOOR_LAB, "Le Laboratoire", DOOR_WIDTH, DOOR_HEIGHT,
		"res://assets/polyhaven/models/rollershutter_door/rollershutter_door_1k.gltf", true)
	arena.box(Vector3(0.6, StationArena.WALL_H - DOOR_HEIGHT, DOOR_WIDTH),
		Vector3(-StationArena.HALF, DOOR_HEIGHT + (StationArena.WALL_H - DOOR_HEIGHT) / 2.0, DOOR_Z), "wall")
	lab.set_power(false)
	return lab


## Brings the station back to life: clinic lamps, tanks and remedies.
func set_power(on: bool) -> void:
	powered = on
	for light in _clinic_lights:
		light.light_energy = 2.0 if on else 0.0
	for light in _emergency:
		light.light_energy = 0.12 if on else 0.9
	_liquid.emission_energy_multiplier = 0.45 if on else 0.12
	if bench != null:
		bench.set_powered(on)
	if _hum != null:
		if on and not _hum.playing:
			_hum.play()
		elif not on:
			_hum.stop()
	if breaker_lever != null:
		breaker_lever.rotation.x = -0.9 if on else 0.9


func _shell(arena: StationArena) -> void:
	var width := X1 - X0
	var mid := (X0 + X1) / 2.0
	for z: float in [NORTH, SOUTH]:
		arena.box(Vector3(width, HEIGHT, 0.6), Vector3(mid, HEIGHT / 2.0, z), "lab")
	# Outer wall with two window breaches, lintels above them.
	var edges: Array[float] = [NORTH]
	for z: float in WINDOWS_Z:
		edges.append(z - WINDOW_WIDTH / 2.0)
		edges.append(z + WINDOW_WIDTH / 2.0)
	edges.append(SOUTH)
	for k in range(0, edges.size(), 2):
		var a: float = edges[k]
		var b: float = edges[k + 1]
		arena.box(Vector3(0.6, HEIGHT, b - a), Vector3(X0, HEIGHT / 2.0, (a + b) / 2.0), "lab")
	for z: float in WINDOWS_Z:
		arena.box(Vector3(0.6, HEIGHT - 2.4, WINDOW_WIDTH), Vector3(X0, 2.4 + (HEIGHT - 2.4) / 2.0, z), "lab")
	# The cliff path outside: ground for the Drowned, rocks to close it off.
	arena.box(Vector3(10.0, 0.4, SOUTH - NORTH + 8.0), Vector3(X0 - 5.0, -0.2, 0), "floor")
	for z: float in [NORTH - 3.5, SOUTH + 3.5]:
		arena.box(Vector3(10.0, 3.0, 1.0), Vector3(X0 - 5.0, 1.5, z), "wall")
	arena.box(Vector3(1.0, 3.0, SOUTH - NORTH + 8.0), Vector3(X0 - 9.5, 1.5, 0), "wall")
	arena.box(Vector3(width + 0.6, 0.3, SOUTH - NORTH + 0.6), Vector3(mid, HEIGHT + 0.15, 0), "metal")
	# The courtyard wall is lower than the lab: close the gap under the roof.
	arena.box(Vector3(0.6, HEIGHT - StationArena.WALL_H, SOUTH - NORTH), Vector3(-StationArena.HALF, StationArena.WALL_H + (HEIGHT - StationArena.WALL_H) / 2.0, 0), "block")
	# Partition between the two rooms, with a wide opening.
	arena.box(Vector3(4.5, HEIGHT, 0.4), Vector3(-29.75, HEIGHT / 2.0, 0), "lab")
	arena.box(Vector3(6.2, HEIGHT, 0.4), Vector3(-19.4, HEIGHT / 2.0, 0), "lab")


func _tank_room(arena: StationArena) -> void:
	_liquid.albedo_color = Color(0.25, 0.65, 0.6, 0.14)
	_liquid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_liquid.emission_enabled = true
	_liquid.emission = Color(0.3, 0.85, 0.78)
	_liquid.roughness = 0.1
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.9, 0.9, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.03
	glass.metallic_specular = 1.0
	var specimen := StandardMaterial3D.new()
	# Pale bodies lit by the tank: they read against the cyan liquid.
	specimen.albedo_color = Color(0.62, 0.7, 0.66)
	specimen.roughness = 0.4
	specimen.emission_enabled = true
	specimen.emission = Color(0.2, 0.42, 0.38)
	for z: float in [4.0, 8.0, 12.0]:
		var base := Vector3(-29.3, 0, z)
		var burst := z > 10.0
		_cylinder_body(arena, 1.05, 0.5, base + Vector3(0, 0.25, 0), arena.mats["metal"])
		_cylinder_mesh(arena, 1.0, 0.35, base + Vector3(0, 3.3, 0), arena.mats["metal"])
		_cylinder_mesh(arena, 0.09, 0.9, base + Vector3(0, 4.0, 0), arena.mats["metal"])
		if burst:
			# Shattered glass around the base, liquid spilled on the floor.
			for k in 6:
				var shard := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.5, 0.02, 0.3)
				shard.mesh = box
				shard.material_override = glass
				var a := k * TAU / 6.0
				shard.position = base + Vector3(cos(a) * 1.4, 0.02, sin(a) * 1.4)
				shard.rotation = Vector3(0, a, 0.1)
				arena.add_child(shard)
			_cylinder_mesh(arena, 1.9, 0.02, base + Vector3(1.0, 0.01, 0), _liquid)
			continue
		_cylinder_body(arena, 0.95, 2.6, base + Vector3(0, 1.8, 0), glass)
		_cylinder_mesh(arena, 0.88, 2.3, base + Vector3(0, 1.68, 0), _liquid)
		var body := (load(Drowned.SPECIMEN) as PackedScene).instantiate() as Node3D
		for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			# The tank's tint over the body's own skin (MakeHuman texture).
			var own := specimen.duplicate() as StandardMaterial3D
			var source := mesh.mesh.surface_get_material(0) as BaseMaterial3D
			if source != null:
				own.albedo_texture = source.albedo_texture
			mesh.material_override = own
		body.position = base + Vector3(0, 0.75, 0)
		body.rotation = Vector3(0.08, PI / 2.0 + z * 0.3, 0.05)
		body.scale = Vector3.ONE * 0.8
		arena.add_child(body)
	# Desks, stools, cabinets and a first-aid box.
	_model(arena, "metal_office_desk", Vector3(-22.5, 0, 5.5), 0.0, true)
	_model(arena, "metal_office_desk", Vector3(-22.5, 0, 10.5), PI, true)
	for spot: Vector3 in [Vector3(-23.2, 0, 4.4), Vector3(-21.4, 0, 11.7)]:
		_model(arena, "metal_stool_02", spot, spot.x, false)
	# Wooden filing cabinets (sample records), as a 1960s lab had.
	for x: float in [-26.0, -24.7]:
		casier(arena, x)
	_model(arena, "medical_box", Vector3(-16.68, 1.5, 3.0), -PI / 2.0, false)
	tonique = RemedyStation.new()
	tonique.position = Vector3(-19.2, 0, 15.25)
	tonique.rotation.y = PI
	arena.nav_region.add_child(tonique)
	tonique.setup("tonique", "Tonique du Marin", Economy.TONIQUE, Color(0.45, 0.95, 0.5))


func _machine_room(arena: StationArena) -> void:
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = Sfx.get_stream("engine_room")
	_hum.position = GENERATOR
	_hum.unit_size = 4.0
	_hum.max_distance = 26.0
	_hum.volume_db = -6.0
	arena.add_child(_hum)
	# Diesel generator with its flywheel and exhaust to the roof.
	arena.box(Vector3(3.2, 1.8, 1.6), Vector3(-27.0, 0.9, -9.0), "metal")
	var wheel := _cylinder_mesh(arena, 0.8, 0.35, Vector3(-25.2, 1.0, -9.0), arena.mats["metal"])
	wheel.rotation.z = PI / 2.0
	_cylinder_mesh(arena, 0.15, 2.9, Vector3(-28.0, 3.15, -9.5), arena.mats["metal"])
	for z: float in [-15.4, -14.9]:
		var pipe := _cylinder_mesh(arena, 0.11, X1 - X0 - 1.0, Vector3(-24.2, 4.1, z), arena.mats["metal"])
		pipe.rotation.z = PI / 2.0
	for z: float in [-12.0, -6.0]:
		_model(arena, "worn_metal_rack", Vector3(-31.35, 0, z), PI / 2.0, true)
	for spot: Vector3 in [Vector3(-30.9, 0, -14.9), Vector3(-30.4, 0, -15.1), Vector3(-30.7, 0, -2.0)]:
		_model(arena, "small_lpg_tank", spot, spot.z, false)
	# Air compressor for the diesel's starter, oil tins by the engine.
	var compressor := _model(arena, "old_military_compressor", Vector3(-27.0, 0, -12.6), PI / 2.0, false)
	compressor.position -= compressor.basis * Vector3(-0.42, 0, -4.22)
	for spot: Vector3 in [Vector3(-25.1, 0, -10.2), Vector3(-24.9, 0, -10.45), Vector3(-29.0, 0, -7.8)]:
		_model(arena, "oil_tin", spot, spot.x * 2.0, false)
	_model(arena, "metal_tool_chest", Vector3(-19.5, 0, -15.3), 0.0, true)
	# The tide bench, against the courtyard-side wall of the machine room.
	bench = TideBench.new()
	bench.position = Vector3(-17.2, 0, -8.0)
	bench.rotation.y = -PI / 2.0
	arena.nav_region.add_child(bench)
	# The breaker: a 1950s switchboard, slate panel with porcelain fuse
	# carriers, and the big knife-switch lever.
	arena.box(Vector3(1.1, 1.3, 0.05), BREAKER + Vector3(0.1, 1.45, -0.37), "slate", 0.0, false)
	for k in 3:
		arena.box(Vector3(0.12, 0.2, 0.08), BREAKER + Vector3(-0.25 + k * 0.2, 1.85, -0.32), "porcelain", 0.0, false)
	arena.box(Vector3(0.5, 0.06, 0.06), BREAKER + Vector3(-0.05, 1.05, -0.32), "copper", 0.0, false)
	breaker_lever = Node3D.new()
	breaker_lever.position = BREAKER + Vector3(0.45, 1.35, -0.3)
	arena.add_child(breaker_lever)
	var handle := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(0.06, 0.42, 0.06)
	handle.mesh = bar
	handle.position = Vector3(0, 0.2, 0)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.7, 0.08, 0.05)
	handle.material_override = red
	breaker_lever.add_child(handle)


func _lights(arena: StationArena) -> void:
	for z: float in [-8.0, 8.0]:
		var red := OmniLight3D.new()
		red.light_color = Color(1.0, 0.16, 0.1)
		red.omni_range = 10.0
		red.position = Vector3(-24.0, 4.0, z)
		arena.add_child(red)
		_emergency.append(red)
	var spots: Array[Vector3] = [Vector3(-22.5, 0, 4.5), Vector3(-22.5, 0, 11.0), Vector3(-25.0, 0, -8.0)]
	for i in spots.size():
		var at := spots[i]
		_model(arena, "hanging_industrial_lamp", Vector3(at.x, HEIGHT - 1.36, at.z), 0.0, false)
		var light := OmniLight3D.new()
		light.light_color = Color(0.78, 0.96, 0.92)
		light.omni_range = 10.0
		light.omni_attenuation = 1.2
		light.position = Vector3(at.x, HEIGHT - 1.5, at.z)
		# One shadowed lamp indoors is enough (machine room).
		if i == 2:
			light.shadow_enabled = true
			light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		arena.add_child(light)
		_clinic_lights.append(light)


func _cylinder_body(arena: StationArena, radius: float, height: float, pos: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_WORLD
	body.position = pos
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mesh.mesh = cm
	mesh.material_override = mat
	body.add_child(mesh)
	arena.nav_region.add_child(body)


func _cylinder_mesh(arena: StationArena, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mesh.mesh = cm
	mesh.material_override = mat
	mesh.position = pos
	arena.add_child(mesh)
	return mesh


const CASIER_SCALE := 0.74


## One wooden filing cabinet against the tank room's south wall.
static func casier(arena: StationArena, x: float) -> void:
	# The model is 1.7 m wide: scaled to fit three side by side.
	var holder := QuayZone.model(arena, "vintage_wooden_drawer_01", Vector3(x, 0, 15.2), Basis(Vector3.UP, PI), true)
	if holder == null:
		return
	for child in holder.get_children():
		if child is CollisionShape3D:
			var shape := child as CollisionShape3D
			(shape.shape as BoxShape3D).size *= CASIER_SCALE
			shape.position *= CASIER_SCALE
		else:
			(child as Node3D).scale = Vector3.ONE * CASIER_SCALE


func _model(arena: StationArena, id: String, pos: Vector3, yaw: float, collide: bool) -> Node3D:
	return QuayZone.model(arena, id, pos, Basis(Vector3.UP, yaw), collide)
