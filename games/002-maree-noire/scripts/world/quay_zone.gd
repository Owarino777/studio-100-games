class_name QuayZone
extends RefCounted
## Zone 2, "le Quai": the station's fishing quay east of the courtyard,
## behind a barred gate the player buys open. The Drowned climb out of the
## sea by the quay ladders. Boundaries follow TECHNIQUES.md: the sea edge is
## visible (coping, bollards, chain) and backed by a player-only clip.
## Props are Poly Haven CC0 models (see assets/CREDITS.md).

const X0 := 16.3
const EDGE := 32.0
const NORTH := -16.0
const SOUTH := 16.0
const GATE_Z := -9.0
const GATE_WIDTH := 3.0
const GATE_HEIGHT := 2.95
const M := "res://assets/polyhaven/models/%s/%s_1k.gltf"
const TRAWLER := "res://assets/models/trawler/trawler.glb"
## Where the Drowned climb out of the water (top of the ladders).
const LADDERS := [Vector3(31.2, 0.2, -11.0), Vector3(31.2, 0.2, 9.0)]


static func build(arena: StationArena) -> PaidDoor:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1974
	_bounds_and_edge(arena)
	_hangar(arena)
	_props(arena, rng)
	_lights(arena)
	_trawler(arena)
	var door := PaidDoor.new()
	door.position = Vector3(StationArena.HALF, 0, GATE_Z)
	# Gate plane along the wall (Z); its local X runs along the wall.
	door.rotation.y = PI / 2.0
	arena.nav_region.add_child(door)
	door.setup(Economy.DOOR_QUAY, "Le Quai", GATE_WIDTH, GATE_HEIGHT)
	# Lintel over the gate, so the opening reads as a doorway in the wall.
	arena._box(Vector3(0.6, StationArena.WALL_H - GATE_HEIGHT, GATE_WIDTH),
		Vector3(StationArena.HALF, GATE_HEIGHT + (StationArena.WALL_H - GATE_HEIGHT) / 2.0, GATE_Z), "wall")
	return door


## Warehouse walls north and south, the quay wall dropping to the sea, a
## stone coping, bollards with a sagging chain, and the player clip.
static func _bounds_and_edge(arena: StationArena) -> void:
	var length := EDGE - X0
	var mid := (X0 + EDGE) / 2.0
	arena._box(Vector3(length, StationArena.WALL_H, 0.6), Vector3(mid, StationArena.WALL_H / 2.0, SOUTH), "wall")
	# North wall, with the tide basin's watertight door.
	var door_a := BasinZone.QUAY_DOOR_X - BasinZone.DOOR_WIDTH / 2.0
	var door_b := BasinZone.QUAY_DOOR_X + BasinZone.DOOR_WIDTH / 2.0
	arena._box(Vector3(door_a - X0, StationArena.WALL_H, 0.6), Vector3((X0 + door_a) / 2.0, StationArena.WALL_H / 2.0, NORTH), "wall")
	arena._box(Vector3(EDGE - door_b, StationArena.WALL_H, 0.6), Vector3((door_b + EDGE) / 2.0, StationArena.WALL_H / 2.0, NORTH), "wall")
	arena._box(Vector3(0.8, 3.0, SOUTH - NORTH), Vector3(EDGE + 0.4, -1.5, 0), "wall")
	arena._box(Vector3(0.7, 0.14, SOUTH - NORTH), Vector3(EDGE + 0.2, 0.07, 0), "lab", 0.0, false)
	var z := NORTH + 2.0
	while z < SOUTH - 1.0:
		arena._cylinder(0.17, 0.55, Vector3(EDGE + 0.15, 0.27, z), "metal")
		if z + 4.0 < SOUTH - 1.0:
			var chain := MeshInstance3D.new()
			var link := CylinderMesh.new()
			link.top_radius = 0.02
			link.bottom_radius = 0.02
			link.height = 4.0
			link.radial_segments = 6
			chain.mesh = link
			chain.material_override = arena._mats["metal"]
			chain.position = Vector3(EDGE + 0.15, 0.42, z + 2.0)
			chain.rotation.x = PI / 2.0
			arena.add_child(chain)
		z += 4.0
	var clip := StaticBody3D.new()
	clip.collision_layer = StationArena.LAYER_PLAYER_CLIP
	clip.collision_mask = 0
	clip.position = Vector3(EDGE + 0.35, 2.0, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 4.0, SOUTH - NORTH)
	shape.shape = box
	clip.add_child(shape)
	arena.add_child(clip)
	# The sea beyond the quay is Coast's (one surface for the whole bay).


## Net store on the south side: cover in the middle of the quay, shutter
## facing the sea.
static func _hangar(arena: StationArena) -> void:
	arena._box(Vector3(8.0, 3.6, 5.0), Vector3(23.5, 1.8, 12.5), "wall")
	arena._box(Vector3(8.6, 0.25, 5.6), Vector3(23.5, 3.72, 12.5), "metal")
	arena._box(Vector3(0.05, 2.6, 3.2), Vector3(27.53, 1.3, 12.5), "shutter", 0.0, false)


static func _props(arena: StationArena, rng: RandomNumberGenerator) -> void:
	# Iron ladders set into the quay wall where the Drowned climb out:
	# two stiles and rungs on the face of the wall (face at EDGE + 0.8).
	for top: Vector3 in LADDERS:
		for side: float in [-0.25, 0.25]:
			arena._box(Vector3(0.06, 1.6, 0.06), Vector3(EDGE + 0.9, -0.6, top.z + side), "metal", 0.0, false)
		for k in 5:
			arena._box(Vector3(0.04, 0.04, 0.5), Vector3(EDGE + 0.92, -1.1 + k * 0.3, top.z), "metal", 0.0, false)
	# Old tyres hung along the quay face as fenders.
	for z: float in [-13.0, -6.0, 1.0, 6.0, 13.0]:
		var hang := Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)
		_model(arena, "old_tyre", Vector3(EDGE + 0.85, -0.45, z), hang, false)
	# Fish crates and drums by the warehouse, leaving lanes to walk.
	for spot: Vector3 in [Vector3(29.4, 0, -12.6), Vector3(29.4, 0, -11.3), Vector3(29.4, 0.53, -12.0), Vector3(27.5, 0, -14.5), Vector3(28.8, 0, -14.3)]:
		_model(arena, "wooden_crate_02", spot, Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), spot.y < 0.1)
	for spot: Vector3 in [Vector3(17.4, 0, -14.8), Vector3(17.5, 0, -13.9), Vector3(18.0, 0, 2.5), Vector3(29.6, 0, 5.2)]:
		_model(arena, "barrel_03", spot, Basis(Vector3.UP, rng.randf() * TAU), true)
	# More stacks across the quay: cover and lanes, not an empty slab.
	for spot: Vector3 in [Vector3(21.5, 0, -4.0), Vector3(22.8, 0, -4.2), Vector3(22.1, 0.53, -4.1), Vector3(27.8, 0, 3.0), Vector3(27.8, 0, 4.3), Vector3(19.0, 0, 8.5), Vector3(19.0, 0.53, 8.5)]:
		_model(arena, "wooden_crate_02", spot, Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.15, 0.15)), spot.y < 0.1)
	for spot: Vector3 in [Vector3(24.2, 0, -5.0), Vector3(24.8, 0, -4.4), Vector3(30.2, 0, -7.5), Vector3(17.5, 0, 14.5), Vector3(18.2, 0, 14.6)]:
		_model(arena, "barrel_03", spot, Basis(Vector3.UP, rng.randf() * TAU), true)
	# A buoy hauled out for repairs, lying on the quay.
	_model(arena, "ocean_buoy", Vector3(26.0, 0.48, -3.5), Basis(Vector3.FORWARD, PI / 2.0) * Basis(Vector3.UP, 0.4), true)


## Café de Quart cabinet against the net store, facing the gate.
static func remedy(arena: StationArena) -> RemedyStation:
	var station := RemedyStation.new()
	station.position = Vector3(23.5, 0, 9.75)
	station.rotation.y = PI
	arena.nav_region.add_child(station)
	station.setup("cafe", "Café de Quart", Economy.CAFE, Color(1.0, 0.62, 0.25))
	return station


## A Breton trawler moored along the quay, rolling gently: a wooden hull,
## black topsides peeling to the bare wood, red antifouling, white
## planked wheelhouse, a worn deck (Poly Haven CC0 textures, playtest 10).
static func _trawler(arena: StationArena) -> void:
	var boat := Node3D.new()
	boat.name = "Trawler"
	boat.position = Vector3(EDGE + 3.2, -1.2, 2.0)
	arena.add_child(boat)
	# A 1960s Breton side trawler modelled for the game in Blender
	# (tools/model_trawler.py); waterline at the model's origin.
	var scene := load(TRAWLER) as PackedScene
	if scene != null:
		var model := scene.instantiate()
		boat.add_child(model)
		_texture_trawler(arena, model)
	# Port of registry and number on both bows (Brest, a made-up number).
	for side: float in [-1.0, 1.0]:
		var number := Label3D.new()
		number.text = "BR 7412"
		number.font = UiTheme.STENCIL
		number.font_size = 64
		number.pixel_size = 0.0042
		number.modulate = Color(0.85, 0.83, 0.76)
		number.outline_size = 0
		# Painted on the planks: not seen through the bow from the other side.
		number.double_sided = false
		# On the bow planking, turned with its taper (hull from tools/model_trawler.py).
		number.position = Vector3(side * 1.77, 0.7, -3.0)
		number.rotation = Vector3(0, side * (PI / 2.0 + 0.37), 0)
		boat.add_child(number)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 1.2
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 3.0, 3.6)
	boat.add_child(lamp)
	# Gentle roll and heave, driven by a looping tween (pauses with the game).
	var tween := boat.create_tween().set_loops()
	tween.tween_property(boat, "rotation:z", 0.035, 2.6).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(boat, "position:y", -1.12, 2.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(boat, "rotation:z", -0.035, 2.6).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(boat, "position:y", -1.26, 2.6).set_trans(Tween.TRANS_SINE)


## Blender material name -> [Poly Haven texture, tile scale, tint].
const TRAWLER_SKINS := {
	"Topsides": ["wood_peeling_paint_weathered", 0.45, Color(0.75, 0.75, 0.78)],
	"Antifouling": ["rust_coarse_01", 0.5, Color(0.78, 0.3, 0.24)],
	"White paint": ["white_planks_clean", 0.7, Color(0.92, 0.9, 0.84)],
	"Deck planks": ["weathered_brown_planks", 0.45, Color(0.85, 0.8, 0.74)],
	"Galvanised steel": ["rusty_metal_02", 0.8, Color(0.62, 0.64, 0.64)],
	"Trawl net": ["rust_coarse_01", 2.5, Color(0.22, 0.3, 0.24)],
}


## The model's flat colours become textured paint and wood. Triplanar in
## the boat's own space: the textures roll with the hull, they don't slide.
static func _texture_trawler(arena: StationArena, node: Node) -> void:
	var cache := {}
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		stack.append_array(current.get_children())
		var mesh_instance := current as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var original := mesh_instance.mesh.surface_get_material(i) as BaseMaterial3D
			if original == null or not TRAWLER_SKINS.has(original.resource_name):
				continue
			if not cache.has(original.resource_name):
				var skin: Array = TRAWLER_SKINS[original.resource_name]
				var mat := arena._pbr(skin[0], skin[1], skin[2])
				mat.uv1_world_triplanar = false
				mat.cull_mode = original.cull_mode
				cache[original.resource_name] = mat
			mesh_instance.set_surface_override_material(i, cache[original.resource_name])


static func _paint(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat


static func _part(parent: Node3D, mesh: PrimitiveMesh, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	elif mesh is PrismMesh:
		(mesh as PrismMesh).size = size
	elif mesh is CylinderMesh:
		(mesh as CylinderMesh).height = size.y
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	part.rotation = rot
	parent.add_child(part)


## Harbour lanterns on steel posts along the quay (period cast-iron
## brackets, not modern street lights) and a red light at the end.
static func _lights(arena: StationArena) -> void:
	for z: float in [-12.0, 0.0, 12.0]:
		var base := Vector3(30.4, 0, z)
		arena._box(Vector3(0.14, 4.2, 0.14), base + Vector3(0, 2.1, 0), "metal", 0.0, false)
		_model(arena, "street_lamp_02", base + Vector3(-0.07, 3.0, 0), Basis(Vector3.UP, -PI / 2.0), false)
		var light := OmniLight3D.new()
		light.light_color = StationArena.SODIUM
		light.light_energy = 3.0
		light.omni_range = 11.0
		light.omni_attenuation = 1.4
		light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		light.light_volumetric_fog_energy = 1.5
		light.position = base + Vector3(-0.3, 3.6, 0)
		arena.lamps.append(light)
		arena.add_child(light)
	var beacon := OmniLight3D.new()
	beacon.light_color = Color(1.0, 0.15, 0.1)
	beacon.light_energy = 2.0
	beacon.omni_range = 7.0
	beacon.position = Vector3(31.4, 2.2, NORTH + 0.8)
	arena.add_child(beacon)
	arena._cylinder(0.12, 2.0, Vector3(31.4, 1.0, NORTH + 0.8), "metal")
	var glass := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	glass.mesh = sphere
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.6, 0.05, 0.03)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.12, 0.08)
	red.emission_energy_multiplier = 4.0
	glass.material_override = red
	glass.position = Vector3(31.4, 2.15, NORTH + 0.8)
	arena.add_child(glass)


## Places a Poly Haven model; `collide` adds a box from its bounds that the
## navigation bake sees.
static func _model(arena: StationArena, id: String, pos: Vector3, basis: Basis, collide: bool) -> Node3D:
	var scene := load(M % [id, id]) as PackedScene
	if scene == null:
		push_warning("missing model %s" % id)
		return null
	var visual := scene.instantiate() as Node3D
	var holder: Node3D = StaticBody3D.new() if collide else Node3D.new()
	holder.transform = Transform3D(basis, pos)
	holder.add_child(visual)
	if collide:
		(holder as StaticBody3D).collision_layer = StationArena.LAYER_WORLD
		var bounds := PaidDoor._bounds(visual)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = bounds.size
		shape.shape = box
		shape.position = bounds.get_center()
		holder.add_child(shape)
		arena.nav_region.add_child(holder)
	else:
		arena.add_child(holder)
	return holder
