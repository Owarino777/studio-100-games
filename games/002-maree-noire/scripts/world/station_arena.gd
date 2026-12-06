class_name StationArena
extends Node3D
## Blockout of the Kerlann station courtyard, built in code: wet concrete,
## perimeter walls with breaches (spawn routes), lab block, cover, sodium
## lamps, distant lighthouse, volumetric fog. Bakes its navigation mesh.

const LAYER_WORLD := 1
## Blocks only the player (Drowned and the navmesh ignore it), behind a
## visible barricade so the limit is credible, never an empty invisible wall.
const LAYER_PLAYER_CLIP := 8
## Breaches: centre, direction along the wall, width.
const BREACHES := [[Vector3(0, 0, -16), Vector3.RIGHT, 3.0], [Vector3(12.5, 0, 16), Vector3.RIGHT, 3.0],
	[Vector3(16, 0, 2), Vector3.BACK, 3.0], [Vector3(-16, 0, -3), Vector3.BACK, 3.0]]
const HALF := 16.0
## Height of the player clips over the fort's walls.
const OVER_WALL := 8.0
const WALL_H := 4.0
const SODIUM := Color(1.0, 0.62, 0.3)
## Sea fog density: a clear night (playtest 9: the old 0.026 washed the whole
## picture out, "c'est un peu flou") and a fog night.
const FOG_CLEAR := 0.016
## Tone-mapping exposure at "Luminosité" 100 % (the option scales it).
const EXPOSURE := 1.4
const FOG_THICK := 0.06
## The cheap depth fog of the "Basse" preset, same two nights.
const DEPTH_FOG_CLEAR := 0.022
const DEPTH_FOG_THICK := 0.065
const CLINIC := Color(0.37, 0.82, 0.77)
const PH := "res://assets/polyhaven/"

## Where the Drowned appear (outside the breaches) and where the player starts.
## Where the Drowned appear: only at the edges of the map (behind the
## courtyard walls, the quay ladders, the cliff path behind the lab), never
## inside a room. See pick_spawn().
var spawn_points: Array[Vector3] = [Vector3(0, 0.2, -23), Vector3(8, 0.2, -22.5), Vector3(12.5, 0.2, 23), Vector3(2, 0.2, 23.5),
	QuayZone.LADDERS[0], QuayZone.LADDERS[1], Vector3(LabZone.OUTSIDE_X, 0.2, -8), Vector3(LabZone.OUTSIDE_X, 0.2, 8),
	BasinZone.SPAWNS[0], BasinZone.SPAWNS[1], BasinZone.SPAWNS[2], DikeZone.SPAWNS[0], DikeZone.SPAWNS[1],
	BourgZone.SPAWNS[0], BourgZone.SPAWNS[1], EnclosZone.SPAWNS[0], EnclosZone.SPAWNS[1], CanneryZone.SPAWNS[0], CanneryZone.SPAWNS[1],
	AbriZone.SPAWNS[0], AbriZone.SPAWNS[1]]
const SPAWN_MIN_DISTANCE := 12.0
## Gate to zone 2 (le Quai), bought with points.
var quay_door: PaidDoor
## Zone 3 (le Laboratoire): shutter, breaker, Tonique du Marin.
var lab: LabZone
## Zone 4 (le Bassin de marée): two watertight doors, Sel de Fosse, sluice.
var basin: BasinZone
## Zone 5 (la Digue et le Phare): gate, rock terrace, Rhum de l'Écluse.
var dike: DikeZone
## Lot 6 (docs/BOURG_PLAN.md): the village, the parish close, the cannery.
var bourg: BourgZone
var enclos: EnclosZone
var cannery: CanneryZone
var abri: AbriZone
## Every paid door by id (saved and restored by these ids).
var doors: Dictionary = {}
## Every remedy cabinet (they all need the power).
var remedies: Array[RemedyStation] = []
## Café de Quart, in front of the quay's net store.
var cafe: RemedyStation
## The boarded breaches: four in the courtyard, two lab windows.
var barricades: Array[Barricade] = []
## The sea chest (random weapon), against the courtyard's north wall.
var sea_chest: SeaChest
## Secret quest, step 2: three radio sets (lab = I, courtyard = II, quay = III).
var radios: Array[RadioSet] = []
## Weapon racks of every zone.
var wall_buys: Array[WallBuy] = []
var player_start := Vector3(0, 1.0, 9)
var nav_region := NavigationRegion3D.new()
var lighthouse_beam: SpotLight3D
var lighthouse_lantern: MeshInstance3D
## The Kerlann light (zone 5): its stair, lantern room and lens.
var lighthouse: Lighthouse
var environment: Environment
var lamps: Array[OmniLight3D] = []
## Every doorway of a room (BourgZone.room), as the box a person walks
## through: set dressing never reaches into one (tests).
var doorways: Array[AABB] = []

var mats: Dictionary = {}
## Drizzle on fog nights (drops, rain sound, soaked ground).
var drizzle := Drizzle.new()
var _puddle_albedo: Texture2D
var _puddle_orm: Texture2D


func _ready() -> void:
	_make_materials()
	_build_environment()
	add_child(drizzle)
	drizzle.soak([mats["yard"], mats["roof"], mats["setts"], mats["mossy"], mats["planks"], mats["mud"], mats["grass"], mats["slates"]])
	add_child(nav_region)
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_collision_mask = LAYER_WORLD
	nav.agent_radius = 0.5
	nav.agent_height = 1.75
	nav.agent_max_climb = 0.25
	nav.cell_size = 0.25
	nav.cell_height = 0.25
	# Layers: the lighthouse stair overlaps itself turn after turn (watershed
	# regions would spiral over themselves and be dropped).
	nav.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_LAYERS
	nav_region.navigation_mesh = nav
	_build_ground()
	_build_walls()
	_build_lab()
	_build_cover()
	_build_lamps()
	_build_backdrop()
	Coast.build(self)
	_build_puddles()
	quay_door = QuayZone.build(self)
	cafe = QuayZone.remedy(self)
	lab = LabZone.build(self)
	basin = BasinZone.build(self)
	dike = DikeZone.build(self)
	bourg = BourgZone.build(self)
	enclos = EnclosZone.build(self)
	cannery = CanneryZone.build(self)
	abri = AbriZone.build(self)
	doors = {"quay": quay_door, "lab": lab.door, "basin_quay": basin.quay_door, "basin_court": basin.court_door, "dike": dike.gate,
		"fort": bourg.gate, "enclos_arch": enclos.arch, "enclos_lane": enclos.lane_gate,
		"cannery_shutter": cannery.shutter, "cannery_lane": cannery.lane_gate,
		"abri_glacis": abri.glacis_gate, "abri_lane": abri.lane_gate}
	remedies = [lab.tonique, cafe, basin.sel, dike.rhum, bourg.lambig]
	_build_lab_windows()
	Dressing.build(self)
	# Racks: rifle on the courtyard building, shotgun on the quay warehouse,
	# submachine gun in the lab's tank room.
	add_wall_buy("rifle", "Fusil de bord", Economy.WALL_RIFLE, Vector3(5.03, 1.45, -6.0), PI / 2.0)
	add_wall_buy("shotgun", "Fusil de chasse", Economy.WALL_SHOTGUN, Vector3(25.5, 1.45, -15.68), 0.0)
	sea_chest = SeaChest.new()
	sea_chest.position = Vector3(-8.0, 0, -15.3)
	nav_region.add_child(sea_chest)
	# It rises only in zones already open: courtyard, quay, lab machine room.
	sea_chest.spots = [
		[Vector3(-8.0, 0, -15.3), 0.0, null],
		[Vector3(9.0, 0, 15.3), PI, null],
		[Vector3(16.75, 0, 6.5), PI / 2.0, quay_door],
		[Vector3(-31.2, 0, -3.6), PI / 2.0, lab.door],
		[Vector3(-21.0, 0, 86.0), PI / 2.0, bourg.gate],
		[CanneryZone.CHEST_SPOT, PI, cannery.shutter],
	]
	sea_chest.moved.connect(func(_c: SeaChest) -> void: rebake_navigation())
	for spec: Array in [[1, Vector3(-31.55, 1.1, 2.6), PI / 2.0], [2, Vector3(-6.0, 1.1, 15.55), PI], [3, Vector3(29.8, 1.1, -15.55), 0.0]]:
		var radio := RadioSet.new()
		radio.position = spec[1]
		radio.rotation.y = spec[2]
		add_child(radio)
		radio.setup(spec[0])
		radios.append(radio)
	add_wall_buy("smg", "Pistolet-mitrailleur", Economy.WALL_SMG, Vector3(-19.4, 1.45, 0.22), 0.0)
	nav_region.bake_navigation_mesh(false)


func add_wall_buy(id: String, title: String, price: int, at: Vector3, yaw: float) -> WallBuy:
	var rack := WallBuy.new()
	rack.position = at
	rack.rotation.y = yaw
	add_child(rack)
	rack.setup(id, title, price)
	wall_buys.append(rack)
	return rack


## Secret quest step 2: the lighthouse turns red.
func lighthouse_red() -> void:
	lighthouse_beam.light_color = Color(1.0, 0.12, 0.08)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.6, 0.05, 0.03)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.1, 0.06)
	red.emission_energy_multiplier = 6.0
	lighthouse_lantern.material_override = red


## After a door opens: rebake in the background so the Drowned use it too.
## Fog night: the drizzle sets in and the sea fog thickens (both the volumetric and the cheap fog,
## whichever the quality preset uses), then clears.
func set_fog_night(on: bool) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(environment, "volumetric_fog_density", FOG_THICK if on else FOG_CLEAR, 6.0)
	tween.tween_property(environment, "fog_density", DEPTH_FOG_THICK if on else DEPTH_FOG_CLEAR, 6.0)
	drizzle.set_raining(on)


## The village made the bake longer (about a second): a second door opened
## meanwhile waits for the first bake to end, then bakes again (Godot
## refuses a bake while one runs, and that door would be ignored).
var baking := false
var _rebake_again := false


func rebake_navigation() -> void:
	if baking:
		_rebake_again = true
		return
	baking = true
	if not nav_region.bake_finished.is_connected(_on_baked):
		nav_region.bake_finished.connect(_on_baked)
	nav_region.bake_navigation_mesh(true)


func _on_baked() -> void:
	baking = false
	if _rebake_again:
		_rebake_again = false
		rebake_navigation()


func _process(delta: float) -> void:
	if basin != null:
		basin.update(delta)
	if cannery != null:
		cannery.update(delta)
	if lighthouse_beam != null and not lighthouse_beam.get_parent().has_meta("stopped"):
		lighthouse_beam.get_parent().rotate_y(delta * 0.6)


# ---------------------------------------------------------------- look

func _make_materials() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var grain := NoiseTexture2D.new()
	grain.noise = noise
	# Low-contrast grain: concrete, not granite.
	var grain_ramp := Gradient.new()
	grain_ramp.set_color(0, Color(0.74, 0.74, 0.74))
	grain_ramp.set_color(1, Color(1, 1, 1))
	grain.color_ramp = grain_ramp
	grain.seamless = true
	grain.width = 512
	grain.height = 512
	var puddles := NoiseTexture2D.new()
	var puddle_noise := FastNoiseLite.new()
	puddle_noise.frequency = 0.008
	puddles.noise = puddle_noise
	# Roughness: wide glossy puddles (0.08) in rough concrete (0.95).
	var puddle_ramp := Gradient.new()
	puddle_ramp.offsets = PackedFloat32Array([0.0, 0.45, 0.55, 1.0])
	puddle_ramp.colors = PackedColorArray([Color(0.08, 0.08, 0.08), Color(0.08, 0.08, 0.08), Color(0.95, 0.95, 0.95), Color(0.95, 0.95, 0.95)])
	puddles.color_ramp = puddle_ramp
	puddles.seamless = true
	puddles.width = 512
	puddles.height = 512
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.2, 0.21, 0.22)
	floor_mat.albedo_texture = grain
	floor_mat.roughness_texture = puddles
	floor_mat.roughness = 1.0
	floor_mat.uv1_triplanar = true
	floor_mat.uv1_scale = Vector3(0.15, 0.15, 0.15)
	mats["floor"] = floor_mat
	mats["wall"] = _concrete(Color(0.32, 0.32, 0.31), grain)
	mats["lab"] = _concrete(Color(0.45, 0.44, 0.41), grain)
	mats["wood"] = _flat(Color(0.33, 0.22, 0.13), 0.8)
	mats["rust"] = _flat(Color(0.38, 0.14, 0.08), 0.6, 0.4)
	mats["metal"] = _flat(Color(0.16, 0.17, 0.18), 0.45, 0.7)
	var window := StandardMaterial3D.new()
	# Wired glass with the lab's cold light behind, dimmed: a pane, not a
	# flat cyan sign (playtest 17).
	window.albedo_color = Color(0.02, 0.035, 0.04)
	window.roughness = 0.06
	window.metallic = 0.3
	window.emission_enabled = true
	window.emission = Color(0.3, 0.5, 0.48)
	window.emission_energy_multiplier = 0.1
	mats["window"] = window
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(1, 0.8, 0.5)
	lamp.emission_enabled = true
	lamp.emission = SODIUM
	lamp.emission_energy_multiplier = 6.0
	mats["lamp"] = lamp
	var sea := StandardMaterial3D.new()
	sea.albedo_color = Color(0.02, 0.05, 0.07)
	sea.roughness = 0.08
	sea.metallic = 0.3
	mats["sea"] = sea
	# Real PBR surfaces (Poly Haven, CC0) replace the procedural placeholders.
	mats["floor"] = pbr("damaged_concrete_floor_02", 0.3, Color(0.78, 0.78, 0.78))
	# The same concrete out in the open: it soaks on drizzle nights.
	mats["yard"] = pbr("damaged_concrete_floor_02", 0.3, Color(0.78, 0.78, 0.78))
	# The perimeter is the old coastal fort's granite (story: docs/STORY.md);
	# the 1960s station buildings stay concrete.
	mats["wall"] = pbr("stone_wall_04", 0.3, Color(0.62, 0.64, 0.66))
	mats["lab"] = pbr("concrete_wall_006", 0.33, Color(1.0, 0.98, 0.94))
	# Outside faces of the station's concrete: weathered by the sea air
	# (playtest 17: the central block looked "too perfect").
	mats["block"] = Weathering.concrete()
	mats["metal"] = pbr("rusty_metal_02", 0.5, Color(0.85, 0.85, 0.85))
	mats["rust"] = mats["metal"]
	mats["wood"] = pbr("rusty_metal_02", 0.7, Color(0.55, 0.62, 0.68))
	mats["shutter"] = pbr("painted_metal_shutter", 0.4, Color(1, 1, 1))
	# Flat concrete roofs, dark with tar and rain.
	mats["roof"] = pbr("damaged_concrete_floor_02", 0.35, Color(0.34, 0.34, 0.35))
	# Tide basin: wet granite, old harbour setts, timber, mud.
	mats["mossy"] = pbr("mossy_stone_wall", 0.35, Color(0.7, 0.72, 0.72))
	mats["setts"] = pbr("cobblestone_large_01", 0.35, Color(0.62, 0.62, 0.62))
	mats["planks"] = pbr("weathered_planks", 0.5, Color(0.7, 0.66, 0.6))
	mats["mud"] = pbr("brown_mud_rocks_01", 0.3, Color(0.45, 0.42, 0.38))
	# The village (lot 6): slate roofs, granite and whitewashed houses,
	# short grass, painted wooden shutters.
	mats["slates"] = pbr("roof_slates_02", 0.35, Color(0.62, 0.64, 0.68))
	# Village granite: the fort's own stone (one quarry for the whole point).
	mats["granite"] = pbr("stone_wall_04", 0.3, Color(0.66, 0.67, 0.69))
	mats["plaster"] = pbr("white_plaster_rough_01", 0.3, Color(0.86, 0.85, 0.8))
	# Zinc-topped packing tables and steel autoclaves (the cannery).
	mats["zinc"] = _flat(Color(0.42, 0.44, 0.46), 0.42, 0.65)
	# Light enough that the moon shadows on it stay grass, not holes.
	mats["grass"] = pbr("sparse_grass", 0.2, Color(1.0, 1.05, 0.95))
	mats["shutter_wood"] = _flat(Color(0.16, 0.27, 0.32), 0.7)
	# Switchboard parts: slate panel, glazed porcelain, bare copper.
	mats["slate"] = _flat(Color(0.09, 0.1, 0.11), 0.75)
	mats["porcelain"] = _flat(Color(0.82, 0.8, 0.74), 0.25)
	mats["copper"] = _flat(Color(0.55, 0.3, 0.16), 0.35, 0.9)


func pbr(texture_id: String, scale: float, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var base := PH + "textures/" + texture_id + "/"
	m.albedo_texture = load(base + "albedo.jpg")
	m.albedo_color = tint
	m.roughness_texture = load(base + "rough.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.normal_enabled = true
	m.normal_texture = load(base + "normal.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	return m


func _concrete(color: Color, grain: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = grain
	m.roughness = 0.9
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.25, 0.25, 0.25)
	return m


func _flat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.045, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.33, 0.42)
	# Ambient and moon raised (playtest 10: "par moment c'est trop sombre"):
	# shapes and the Drowned read everywhere, the lamps still make the pools.
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = EXPOSURE
	env.glow_enabled = true
	env.glow_intensity = 0.7
	# No bloom: it veiled the whole frame; glow stays on bright lamps only.
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	# A touch of contrast so the dark stays dark and the lit stays crisp.
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.05
	env.ssao_enabled = true
	env.ssr_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = FOG_CLEAR
	# Less temporal reprojection: the fog no longer smears lights when turning.
	env.volumetric_fog_temporal_reprojection_amount = 0.75
	env.volumetric_fog_albedo = Color(0.55, 0.62, 0.7)
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_length = 60.0
	environment = env
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 0.92)
	moon.light_energy = 0.75
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 45.0
	moon.rotation_degrees = Vector3(-38, 30, 0)
	add_child(moon)


# ---------------------------------------------------------------- geometry

func box(size: Vector3, pos: Vector3, mat: String, rot_y: float = 0.0, collide: bool = true) -> Node3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mats[mat]
	if not collide:
		mesh.position = pos
		mesh.rotation.y = rot_y
		add_child(mesh)
		return mesh
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.position = pos
	body.rotation.y = rot_y
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	body.add_child(mesh)
	nav_region.add_child(body)
	return body


func cylinder(radius: float, height: float, pos: Vector3, mat: String) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.position = pos
	var shape := CollisionShape3D.new()
	var cyl_shape := CylinderShape3D.new()
	cyl_shape.radius = radius
	cyl_shape.height = height
	shape.shape = cyl_shape
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	mesh.mesh = cyl
	mesh.material_override = mats[mat]
	body.add_child(shape)
	body.add_child(mesh)
	nav_region.add_child(body)


func _build_ground() -> void:
	# Courtyard, quay and lab; the foreshore north of the courtyard. The
	# tide basin (north-east) builds its own quays around its pit.
	# Up to the fort's south wall: the glacis beyond is BourgZone's.
	box(Vector3(64, 0.4, 32.3), Vector3(0, -0.2, 0.15), "yard")
	box(Vector3(42, 0.4, 16), Vector3(-11, -0.2, -24), "yard")


## Perimeter with four breaches facing the spawn points.
func _build_walls() -> void:
	var t := 0.6
	var y := WALL_H / 2.0
	# North wall (z = -HALF), breach centred on x = 0, the basin's
	# watertight door at x = 11..13.
	box(Vector3(HALF - 1.5, WALL_H, t), Vector3(-(HALF + 1.5) / 2.0, y, -HALF), "wall")
	var door_a := BasinZone.COURT_DOOR_X - BasinZone.DOOR_WIDTH / 2.0
	var door_b := BasinZone.COURT_DOOR_X + BasinZone.DOOR_WIDTH / 2.0
	box(Vector3(door_a - 1.5, WALL_H, t), Vector3((1.5 + door_a) / 2.0, y, -HALF), "wall")
	box(Vector3(HALF - door_b, WALL_H, t), Vector3((door_b + HALF) / 2.0, y, -HALF), "wall")
	# South wall (z = +HALF): the fort's main gate to the village
	# (BourgZone, x = 1.7..4.3), breach at x = 11..14.
	var fort_a := BourgZone.GATE_X - BourgZone.GATE_WIDTH / 2.0
	var fort_b := BourgZone.GATE_X + BourgZone.GATE_WIDTH / 2.0
	box(Vector3(fort_a + HALF, WALL_H, t), Vector3((-HALF + fort_a) / 2.0, y, HALF), "wall")
	box(Vector3(11.0 - fort_b, WALL_H, t), Vector3((fort_b + 11.0) / 2.0, y, HALF), "wall")
	box(Vector3(2.0, WALL_H, t), Vector3(15.0, y, HALF), "wall")
	# East wall (x = +HALF): quay gate at z = -10.5..-7.5, breach at z = 0.5..3.5.
	var gate_a := QuayZone.GATE_Z - QuayZone.GATE_WIDTH / 2.0
	var gate_b := QuayZone.GATE_Z + QuayZone.GATE_WIDTH / 2.0
	box(Vector3(t, WALL_H, gate_a + HALF), Vector3(HALF, y, (-HALF + gate_a) / 2.0), "wall")
	box(Vector3(t, WALL_H, 0.5 - gate_b), Vector3(HALF, y, (gate_b + 0.5) / 2.0), "wall")
	box(Vector3(t, WALL_H, HALF - 3.5), Vector3(HALF, y, (HALF + 3.5) / 2.0), "wall")
	# West wall (x = -HALF), breach at z = -4.5..-1.5.
	box(Vector3(t, WALL_H, HALF - 4.5), Vector3(-HALF, y, (-HALF - 4.5) / 2.0), "wall")
	# West wall, south part: lab shutter at z = 6.5..9.5.
	var lab_a := LabZone.DOOR_Z - LabZone.DOOR_WIDTH / 2.0
	var lab_b := LabZone.DOOR_Z + LabZone.DOOR_WIDTH / 2.0
	box(Vector3(t, WALL_H, lab_a + 1.5), Vector3(-HALF, y, (-1.5 + lab_a) / 2.0), "wall")
	box(Vector3(t, WALL_H, HALF - lab_b), Vector3(-HALF, y, (lab_b + HALF) / 2.0), "wall")
	# Nothing goes over the fort's walls (playtest 17: from the wall walk,
	# 0.7 m under the coping, the player jumped into the shut village):
	# player-only clips above the whole perimeter, from just under the
	# coping, so the doors and breaches below stay open.
	var over := WALL_H - 0.3 + OVER_WALL / 2.0
	for side: Array in [[Vector3(2.0 * HALF + 1.2, OVER_WALL, t + 0.2), Vector3(0, over, -HALF)],
			[Vector3(2.0 * HALF + 1.2, OVER_WALL, t + 0.2), Vector3(0, over, HALF)],
			[Vector3(t + 0.2, OVER_WALL, 2.0 * HALF + 1.2), Vector3(HALF, over, 0)],
			[Vector3(t + 0.2, OVER_WALL, 2.0 * HALF + 1.2), Vector3(-HALF, over, 0)]]:
		BourgZone.clip(self, side[0], side[1])
	_build_barricades()
	# Rubble at the breaches.
	for p: Vector3 in [Vector3(-2.2, 0.3, -16.8), Vector3(2.4, 0.25, -17.2), Vector3(16.9, 0.3, 4.4), Vector3(-16.8, 0.3, -5.3)]:
		box(Vector3(0.9, 0.6, 0.8), p, "wall", p.x * 0.7)


## Boarded breaches the Drowned tear open and the player repairs.
func _build_barricades() -> void:
	for i in BREACHES.size():
		var breach: Array = BREACHES[i]
		var barricade := Barricade.new()
		add_child(barricade)
		barricade.setup(self, breach[0], breach[1], breach[2], 74 + i)
		barricades.append(barricade)


func _build_lab_windows() -> void:
	for i in LabZone.WINDOWS_Z.size():
		var barricade := Barricade.new()
		add_child(barricade)
		barricade.setup(self, Vector3(LabZone.X0, 0, LabZone.WINDOWS_Z[i]), Vector3.BACK, LabZone.WINDOW_WIDTH, 90 + i)
		barricades.append(barricade)


## A spawn point out of the player's sight and at least 12 m away, among
## the closest ones so the pressure stays where the player is (the way
## survival modes feed the active area through its windows).
func pick_spawn(player_eye: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var space := get_world_3d().direct_space_state
	var hidden: Array[Vector3] = []
	for point in spawn_points:
		# A closed zone's own entries feed nothing.
		if not spawn_open(point):
			continue
		if Vector2(point.x - player_eye.x, point.z - player_eye.z).length() < SPAWN_MIN_DISTANCE:
			continue
		var query := PhysicsRayQueryParameters3D.create(player_eye, point + Vector3(0, 1.4, 0), LAYER_WORLD)
		if space.intersect_ray(query).is_empty():
			continue
		hidden.append(point)
	if hidden.is_empty():
		for point in spawn_points:
			if spawn_open(point):
				hidden.append(point)
	hidden.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(player_eye) < b.distance_to(player_eye))
	return hidden[rng.randi_range(0, mini(2, hidden.size() - 1))]


## A zone's own entries are live only once the zone is open; the glacis
## ones (below the courtyard's south breach) only while the village is shut.
func spawn_open(point: Vector3) -> bool:
	if BasinZone.SPAWNS.has(point):
		return basin.is_open()
	if DikeZone.SPAWNS.has(point):
		return dike.is_open()
	if BourgZone.SPAWNS.has(point):
		return bourg.is_open()
	if BourgZone.GLACIS_SPAWNS.has(point):
		return not bourg.is_open()
	if EnclosZone.SPAWNS.has(point):
		return enclos.is_open()
	if CanneryZone.SPAWNS.has(point):
		return cannery.is_open()
	if AbriZone.SPAWNS.has(point):
		return abri.is_open()
	return true


func _build_lab() -> void:
	box(Vector3(10, 5, 7), Vector3(0, 2.5, -6), "block")
	# A footing a little proud of the walls, as poured first; none across
	# the shutter's opening (x = -0.9..0.9 on the south face).
	box(Vector3(10.16, 0.32, 0.08), Vector3(0, 0.16, -9.54), "block")
	box(Vector3(0.08, 0.32, 7.16), Vector3(-5.04, 0.16, -6), "block")
	box(Vector3(0.08, 0.32, 7.16), Vector3(5.04, 0.16, -6), "block")
	for span: Vector2 in [Vector2(-5.08, -0.9), Vector2(0.9, 5.08)]:
		box(Vector3(span.y - span.x, 0.32, 0.08), Vector3((span.x + span.y) / 2.0, 0.16, -2.46), "block")
	box(Vector3(10.6, 0.4, 7.6), Vector3(0, 5.2, -6), "roof")
	for x: float in [-3.5, -1.2, 1.2, 3.5]:
		box(Vector3(1.4, 1.1, 0.06), Vector3(x, 2.8, -2.47), "window", 0.0, false)
		# A cast sill under each window, throwing the rain off the wall.
		box(Vector3(1.72, 0.07, 0.17), Vector3(x, 2.15, -2.42), "block", 0.0, false)
		box(Vector3(1.56, 0.08, 0.1), Vector3(x, 3.37, -2.45), "metal", 0.0, false)
		box(Vector3(1.56, 0.08, 0.1), Vector3(x, 2.23, -2.45), "metal", 0.0, false)
		box(Vector3(0.06, 1.1, 0.1), Vector3(x, 2.8, -2.45), "metal", 0.0, false)
	box(Vector3(1.8, 2.6, 0.08), Vector3(0, 1.3, -2.46), "shutter", 0.0, false)
	# Clinical cyan over the lab door: the light has a visible source
	# (a caged bulkhead lamp, as fitted to ships and stations then).
	_prop("industrial_wall_lamp", Vector3(0, 3.25, -2.45), 0.0, false)
	var door_light := OmniLight3D.new()
	door_light.light_color = CLINIC
	door_light.light_energy = 1.6
	door_light.omni_range = 6.0
	door_light.position = Vector3(0, 3.0, -1.9)
	add_child(door_light)
	box(Vector3(2.4, 0.15, 1.2), Vector3(0, 2.8, -2.0), "metal", 0.0, false)


func _build_cover() -> void:
	# Steel cargo boxes (station supplies).
	for p: Vector3 in [Vector3(-8, 0.6, 3), Vector3(-6.8, 0.6, 3.4), Vector3(-7.4, 1.8, 3.2), Vector3(9, 0.6, -1), Vector3(7.5, 0.6, 9)]:
		box(Vector3(1.2, 1.2, 1.2), p, "wood", p.x)
	# Concrete road barriers in short rows (low cover, keeps the centre open).
	for row: Array in [[Vector3(-4, 0, 11), -0.3], [Vector3(5, 0, 4), 0.4], [Vector3(-11, 0, -9), -0.3]]:
		var basis := Basis(Vector3.UP, row[1])
		for k in [-1, 0, 1]:
			_prop("concrete_road_barrier", row[0] + basis * Vector3(k * 1.1, 0, 0), row[1] + PI / 2.0)
	for p: Vector3 in [Vector3(10.5, 0, -9), Vector3(11.3, 0, -8.2), Vector3(10.6, 0, -7.4), Vector3(-12, 0, 8)]:
		# Plain painted steel drums (no modern hazard pictograms).
		_prop("barrel_03", p, p.x * 1.3)
	for p: Vector3 in [Vector3(4.6, 0, -2.0), Vector3(-3.4, 0, -1.9)]:
		_prop("metal_trash_can", p, p.x)
	for p: Vector3 in [Vector3(-7.9, 1.2, 2.8), Vector3(8.6, 1.2, -1.3)]:
		_prop("ammo_box", p, 0.4, false)
	# Lifebuoys hung on the inner face of the sea wall.
	for x: float in [-9.0, 6.0]:
		_prop("lifebuoy", Vector3(x, 1.9, -15.62), 0.0, false)


## Instances a Poly Haven glTF prop; with `collide`, adds a box collider
## fitted to the model's bounds (used by physics and the navmesh bake).
func _prop(model_id: String, pos: Vector3, rot_y: float, collide: bool = true) -> void:
	var scene := load(PH + "models/%s/%s_1k.gltf" % [model_id, model_id]) as PackedScene
	if scene == null:
		push_warning("missing prop %s" % model_id)
		return
	var visual := scene.instantiate() as Node3D
	var holder := StaticBody3D.new() if collide else Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	holder.add_child(visual)
	if collide:
		(holder as StaticBody3D).collision_layer = LAYER_WORLD
		var bounds := _bounds(visual, Transform3D.IDENTITY)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = bounds.size
		shape.shape = box
		shape.position = bounds.get_center()
		holder.add_child(shape)
		nav_region.add_child(holder)
	else:
		add_child(holder)


func _bounds(node: Node, xform: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	var local := xform * ((node as Node3D).transform if node is Node3D else Transform3D.IDENTITY)
	if node is MeshInstance3D:
		result = local * (node as MeshInstance3D).get_aabb()
		first = false
	for child in node.get_children():
		var child_bounds := _bounds(child, local)
		if child_bounds.size == Vector3.ZERO:
			continue
		result = child_bounds if first else result.merge(child_bounds)
		first = false
	return result


## Puddles only where water gathers: wall feet, drains, under lamps.
func _build_puddles() -> void:
	var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var orm := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var edge := clampf(1.0 - Vector2(x - 128, y - 128).length() / 128.0, 0.0, 1.0)
			var mask := smoothstep(0.35, 0.55, noise.get_noise_2d(x, y) * 0.5 + 0.5 + edge * 0.45 - 0.25) * smoothstep(0.0, 0.3, edge)
			image.set_pixel(x, y, Color(0.02, 0.025, 0.03, mask * 0.55))
			orm.set_pixel(x, y, Color(1.0, 0.04, 0.0, mask))
	_puddle_albedo = ImageTexture.create_from_image(image)
	_puddle_orm = ImageTexture.create_from_image(orm)
	var spots: Array[Vector3] = [Vector3(-14.5, 0, -14), Vector3(14, 0, -12), Vector3(-10, 0, -11), Vector3(10, 0, -11),
		Vector3(-12, 0, 5.5), Vector3(12.5, 0, 6), Vector3(0, 0, -1.2), Vector3(-3, 0, 12), Vector3(8, 0, 12), Vector3(14.5, 0, 14)]
	for i in spots.size():
		add_puddle(spots[i], Vector2(4.5 + (i % 3), 3.5 + (i % 2) * 1.5), i * 1.3)


## A wet patch (decal) on whatever ground lies at `at`.
func add_puddle(at: Vector3, size: Vector2, yaw: float) -> void:
	var decal := Decal.new()
	decal.texture_albedo = _puddle_albedo
	decal.texture_orm = _puddle_orm
	decal.size = Vector3(size.x, 0.6, size.y)
	decal.position = at
	decal.rotation.y = yaw
	add_child(decal)


func _build_lamps() -> void:
	var spots: Array[Vector3] = [Vector3(-10, 0, -12), Vector3(10, 0, -12), Vector3(-12, 0, 4), Vector3(12, 0, 5), Vector3(-3, 0, 13), Vector3(8, 0, 13)]
	for i in spots.size():
		var base := spots[i]
		cylinder(0.08, 4.2, base + Vector3(0, 2.1, 0), "metal")
		box(Vector3(0.6, 0.15, 0.35), base + Vector3(0.25, 4.25, 0), "lamp", 0.0, false)
		var light := OmniLight3D.new()
		light.light_color = SODIUM
		light.light_energy = 3.4
		light.omni_range = 12.0
		light.omni_attenuation = 1.4
		# Dual paraboloid: one shadow render per lamp instead of six (cube).
		light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		lamps.append(light)
		light.light_volumetric_fog_energy = 1.5
		light.position = base + Vector3(0.25, 4.0, 0)
		add_child(light)


## Sea to the north and a lighthouse whose beam sweeps through the fog.
func _build_backdrop() -> void:
	# The sea itself is built by Coast (one animated surface for the bay).
	lighthouse = Lighthouse.build(self)
	var pivot := Node3D.new()
	pivot.position = Lighthouse.AT + Vector3(0, Lighthouse.LAMP_Y, 0)
	add_child(pivot)
	lighthouse_beam = SpotLight3D.new()
	lighthouse_beam.light_color = Color(1.0, 0.92, 0.75)
	lighthouse_beam.light_energy = 14.0
	lighthouse_beam.spot_range = 90.0
	lighthouse_beam.spot_angle = 7.0
	lighthouse_beam.light_volumetric_fog_energy = 3.0
	lighthouse_beam.rotation_degrees = Vector3(-6, 0, 0)
	pivot.add_child(lighthouse_beam)
	var lantern := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	lantern.mesh = sphere
	lantern.material_override = mats["lamp"]
	lantern.position = pivot.position
	lighthouse_lantern = lantern
	add_child(lantern)
