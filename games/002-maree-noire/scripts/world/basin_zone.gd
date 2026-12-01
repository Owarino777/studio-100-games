class_name BasinZone
extends RefCounted
## Zone 4, "le Bassin de marée" (plan: docs/BASSIN_PLAN.md). The fort's
## old dry dock north of the quay: granite quays around a pit 2.2 m deep,
## a slipway and a stone stair down into it, a timber footbridge across it,
## a lock to the sea (inner gates open under a walkway, outer gates shut
## against the sea) and the lock-keeper's house with its roof lookout.
## Two watertight doors (quay and courtyard) make a loop through the map.
## At spring tide the sea seeps in and floods the pit: the player wades,
## the Drowned do not care. The flushing sluice is a paid trap.

const X0 := 10.0
const X1 := 36.0
const SOUTH := -16.0
const NORTH := -40.0
const PIT_X0 := 20.0
const PIT_X1 := 30.0
const PIT_S := -21.0
const PIT_N := -33.0
const FLOOR_Y := -2.2
## Lock channel from the pit to the sea, crossed by the gate walkway.
const CHANNEL_S := -26.0
const CHANNEL_N := -30.0
const SEA_GATE_X := 36.2
const WALK_X0 := 30.6
const WALK_X1 := 32.4
const BRIDGE_Z := -28.0
const BRIDGE_WIDTH := 1.8
## Lock-keeper's house (north-east corner) and the stair to its roof.
const HUT_X0 := 31.0
const HUT_S := -35.0
const HUT_H := 2.5
const ROOF_TOP := 2.7
const HUT_DOOR_X := 33.4
const STAIR_X := 30.2
const STAIR_FOOT_Z := -34.4
const STAIR_TOP_Z := -38.3
## Watertight doors in the quay's and the courtyard's north walls.
const QUAY_DOOR_X := 21.0
const COURT_DOOR_X := 12.0
const DOOR_WIDTH := 2.0
const DOOR_HEIGHT := 2.4
## Water in the pit: hidden under the mud at low tide, knee-deep and more
## at spring tide, a torrent when the sluice is opened.
const WATER_LOW := -2.7
const WATER_HIGH := -1.0
const WATER_FLUSH := -0.6
const FLUSH_TIME := 8.0
const FLUSH_COOLDOWN := 45.0
## Where the Drowned come in once the basin is open: over the outer lock
## gate (into the channel) and over the sea wall.
const SPAWNS := [Vector3(34.0, FLOOR_Y + 0.2, -28.0), Vector3(14.0, 0.2, -38.4), Vector3(26.0, 0.2, -38.4)]
const SLUICE := Vector3(33.0, 0.0, -39.65)
const SEL_AT := Vector3(35.3, 0.0, -37.4)

var quay_door: PaidDoor
var court_door: PaidDoor
var sel: RemedyStation
var water: MeshInstance3D
var water_y := WATER_LOW
var flushing := 0.0
var flush_ready_in := 0.0
var _flush_target := WATER_LOW
var _foam: GPUParticles3D
var _arena: StationArena


static func build(arena: StationArena) -> BasinZone:
	var basin := BasinZone.new()
	basin._arena = arena
	basin._quays(arena)
	basin._pit(arena)
	basin._lock(arena)
	basin._bounds(arena)
	basin._hut(arena)
	basin._water(arena)
	basin._lights(arena)
	basin.quay_door = basin._door(arena, QUAY_DOOR_X)
	basin.court_door = basin._door(arena, COURT_DOOR_X)
	basin.sel = RemedyStation.new()
	basin.sel.position = SEL_AT
	basin.sel.rotation.y = -PI / 2.0
	arena.nav_region.add_child(basin.sel)
	basin.sel.setup("sel", "Sel de Fosse", Economy.SEL, Color(0.85, 0.9, 1.0))
	return basin


func is_open() -> bool:
	return quay_door.is_open or court_door.is_open


static func in_pit(at: Vector3) -> bool:
	return at.x > PIT_X0 and at.x < SEA_GATE_X and at.z < PIT_S and at.z > PIT_N and at.y < -0.5


## Granite quays around the pit, paved with old setts on top.
func _quays(arena: StationArena) -> void:
	for r: Rect2 in [Rect2(X0, SOUTH, X1 - X0, PIT_S - SOUTH), Rect2(X0, PIT_S, PIT_X0 - X0, PIT_N - PIT_S),
			Rect2(X0, PIT_N, X1 - X0, NORTH - PIT_N), Rect2(PIT_X1, PIT_S, X1 - PIT_X1, CHANNEL_S - PIT_S),
			Rect2(PIT_X1, CHANNEL_N, X1 - PIT_X1, PIT_N - CHANNEL_N)]:
		_block(arena, r.position.x, r.end.x, r.position.y, r.end.y)


## One quay block: granite from the pit floor up, setts on top.
func _block(arena: StationArena, x0: float, x1: float, z0: float, z1: float) -> void:
	var size := Vector3(absf(x1 - x0), 2.8, absf(z1 - z0))
	var centre := Vector3((x0 + x1) / 2.0, -1.4, (z0 + z1) / 2.0)
	arena._box(size, centre, "mossy")
	arena._box(Vector3(size.x, 0.03, size.z), Vector3(centre.x, 0.0, centre.z), "setts", 0.0, false)
	# A dressed granite coping along the edges that face the pit.
	arena._box(Vector3(size.x + 0.02, 0.06, size.z + 0.02), Vector3(centre.x, -0.04, centre.z), "wall", 0.0, false)


## The pit: mud floor with puddles and seaweed, a slipway down from the
## south quay, a stone stair down from the west quay, the footbridge.
func _pit(arena: StationArena) -> void:
	arena._box(Vector3(PIT_X1 - PIT_X0, 0.4, PIT_S - PIT_N), Vector3((PIT_X0 + PIT_X1) / 2.0, FLOOR_Y - 0.2, (PIT_S + PIT_N) / 2.0), "mud")
	arena._box(Vector3(SEA_GATE_X + 0.3 - PIT_X1, 0.4, CHANNEL_S - CHANNEL_N), Vector3((PIT_X1 + SEA_GATE_X + 0.3) / 2.0, FLOOR_Y - 0.2, (CHANNEL_S + CHANNEL_N) / 2.0), "mud")
	# Slipway (cale de halage) along the pit's west wall, 22 degrees.
	_ramp(arena, Vector3(21.6, 0, PIT_S), Vector3(21.6, FLOOR_Y, -26.5), 3.2, "setts")
	# Stone stair along the north wall, from the west quay down to the floor.
	_ramp(arena, Vector3(PIT_X0, 0, -32.3), Vector3(26.0, FLOOR_Y, -32.3), 1.4, "wall", true)
	# Timber footbridge across the pit, on posts, with hand rails.
	var length := WALK_X0 - PIT_X0
	var mid_x := (PIT_X0 + WALK_X0) / 2.0
	arena._box(Vector3(length, 0.16, BRIDGE_WIDTH), Vector3(mid_x, -0.08, BRIDGE_Z), "planks")
	for x: float in [22.5, 25.0, 27.5]:
		for side: float in [-1.0, 1.0]:
			var z := BRIDGE_Z + side * (BRIDGE_WIDTH / 2.0 - 0.08)
			arena._box(Vector3(0.16, -FLOOR_Y, 0.16), Vector3(x, FLOOR_Y / 2.0 - 0.08, z), "planks")
		arena._box(Vector3(0.1, 0.12, BRIDGE_WIDTH), Vector3(x, -0.3, BRIDGE_Z), "planks", 0.0, false)
	for side: float in [-1.0, 1.0]:
		var z := BRIDGE_Z + side * (BRIDGE_WIDTH / 2.0 - 0.04)
		arena._box(Vector3(length, 0.06, 0.06), Vector3(mid_x, 1.0, z), "planks", 0.0, false)
		var x := PIT_X0 + 1.0
		while x < WALK_X0:
			arena._box(Vector3(0.07, 1.0, 0.07), Vector3(x, 0.5, z), "planks", 0.0, false)
			x += 1.5


## A walkable slope from `top` down to `bottom` (one sloped collider for the
## player and the navigation); `steps` adds treads for a stair.
func _ramp(arena: StationArena, top: Vector3, bottom: Vector3, width: float, mat: String, steps: bool = false) -> void:
	var flat := Vector3(bottom.x - top.x, 0, bottom.z - top.z)
	var run := flat.length()
	var rise := top.y - bottom.y
	var length := Vector2(run, rise).length()
	var mid := (top + bottom) / 2.0
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_WORLD
	var forward := flat.normalized()
	var z_axis := -(Vector3(0, -rise, 0) + flat).normalized()
	var y_axis := (Vector3.UP - z_axis * Vector3.UP.dot(z_axis)).normalized()
	var x_axis := y_axis.cross(z_axis)
	body.transform = Transform3D(Basis(x_axis, y_axis, z_axis), mid - y_axis * 0.15)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 0.3, length)
	shape.shape = box
	body.add_child(shape)
	arena.nav_region.add_child(body)
	var mesh := MeshInstance3D.new()
	var visual := BoxMesh.new()
	visual.size = box.size
	mesh.mesh = visual
	mesh.material_override = arena._mats[mat]
	body.add_child(mesh)
	if steps:
		var count := int(round(rise / 0.2))
		for k in count:
			var t := (k + 0.5) / count
			var at := top.lerp(bottom, t)
			var tread := arena._box(Vector3(width, 0.2, run / count + 0.02), Vector3(at.x, at.y - 0.02, at.z), mat, 0.0, false)
			tread.rotation.y = atan2(forward.x, forward.z)


## The lock: inner gates swung open under a walkway, outer gates shut
## against the sea (it stands higher than the dry pit floor).
func _lock(arena: StationArena) -> void:
	var walk_x := (WALK_X0 + WALK_X1) / 2.0
	arena._box(Vector3(WALK_X1 - WALK_X0, 0.2, CHANNEL_S - CHANNEL_N), Vector3(walk_x, -0.1, (CHANNEL_S + CHANNEL_N) / 2.0), "planks")
	# Rails on the walkway, open where the footbridge lands.
	arena._box(Vector3(0.06, 0.06, CHANNEL_S - CHANNEL_N), Vector3(WALK_X1 - 0.04, 1.0, (CHANNEL_S + CHANNEL_N) / 2.0), "metal", 0.0, false)
	for z: float in [CHANNEL_S - 0.6, CHANNEL_N + 0.6]:
		arena._box(Vector3(0.06, 1.0, 0.06), Vector3(WALK_X1 - 0.04, 0.5, z), "metal", 0.0, false)
	# Inner gate leaves, swung back flat against the channel walls.
	var height := -0.3 - FLOOR_Y
	for z: float in [CHANNEL_S - 0.15, CHANNEL_N + 0.15]:
		arena._box(Vector3(2.1, height, 0.22), Vector3(walk_x + 1.1, FLOOR_Y + height / 2.0, z), "planks")
		arena._box(Vector3(2.1, 0.08, 0.26), Vector3(walk_x + 1.1, FLOOR_Y + height * 0.3, z), "metal", 0.0, false)
		arena._box(Vector3(2.1, 0.08, 0.26), Vector3(walk_x + 1.1, FLOOR_Y + height * 0.8, z), "metal", 0.0, false)
	# Outer gates, closed: timber with iron straps, wet to the sea's level.
	var outer := 0.3 - FLOOR_Y
	arena._box(Vector3(0.45, outer, CHANNEL_S - CHANNEL_N + 0.6), Vector3(SEA_GATE_X, FLOOR_Y + outer / 2.0, (CHANNEL_S + CHANNEL_N) / 2.0), "planks")
	for y: float in [0.25, 0.55, 0.85]:
		arena._box(Vector3(0.5, 0.1, CHANNEL_S - CHANNEL_N + 0.6), Vector3(SEA_GATE_X, FLOOR_Y + outer * y, (CHANNEL_S + CHANNEL_N) / 2.0), "metal", 0.0, false)
	# The gate's winch post (capstan) on the quay beside it.
	arena._cylinder(0.3, 0.9, Vector3(34.6, 0.45, CHANNEL_S + 1.0), "metal")
	arena._cylinder(0.3, 0.9, Vector3(34.6, 0.45, CHANNEL_N - 1.0), "metal")


## Walls: the fort's west wall, the sea wall north (low: the lighthouse
## stays in view), a parapet east; player clips above the low walls.
func _bounds(arena: StationArena) -> void:
	var h := StationArena.WALL_H
	arena._box(Vector3(0.6, h, SOUTH - NORTH), Vector3(X0, h / 2.0, (SOUTH + NORTH) / 2.0), "wall")
	arena._box(Vector3(X1 - X0 + 0.6, 1.4, 0.8), Vector3((X0 + X1) / 2.0, 0.7, NORTH - 0.2), "wall")
	for span: Vector2 in [Vector2(SOUTH, CHANNEL_S), Vector2(CHANNEL_N, NORTH)]:
		arena._box(Vector3(0.6, 1.1, absf(span.y - span.x)), Vector3(X1 + 0.1, 0.55, (span.x + span.y) / 2.0), "wall")
	# The quay's warehouse wall ends at its sea edge: close the corner.
	arena._box(Vector3(X1 - QuayZone.EDGE + 0.4, h, 0.6), Vector3((QuayZone.EDGE + X1 + 0.4) / 2.0, h / 2.0, SOUTH), "wall")
	_clip(arena, Vector3(X1 - X0, 4.0, 0.3), Vector3((X0 + X1) / 2.0, 2.0, NORTH - 0.1))
	_clip(arena, Vector3(0.3, 4.0, SOUTH - NORTH), Vector3(X1 + 0.2, 2.0, (SOUTH + NORTH) / 2.0))


func _clip(arena: StationArena, size: Vector3, at: Vector3) -> void:
	var clip := StaticBody3D.new()
	clip.collision_layer = StationArena.LAYER_PLAYER_CLIP
	clip.collision_mask = 0
	clip.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	clip.add_child(shape)
	arena.add_child(clip)


## The lock-keeper's house: granite, door to the pit side, the sluice
## wheel and the Sel de Fosse inside, a roof lookout up a steel stair.
func _hut(arena: StationArena) -> void:
	var w := X1 - HUT_X0
	var d := HUT_S - NORTH
	var cx := (HUT_X0 + X1) / 2.0
	var cz := (HUT_S + NORTH) / 2.0
	arena._box(Vector3(w, HUT_H, 0.4), Vector3(cx, HUT_H / 2.0, NORTH + 0.2), "wall")
	arena._box(Vector3(0.4, HUT_H, d), Vector3(X1 - 0.2, HUT_H / 2.0, cz), "wall")
	arena._box(Vector3(0.4, HUT_H, d), Vector3(HUT_X0 + 0.2, HUT_H / 2.0, cz), "wall")
	var door_w := 1.4
	var a := HUT_DOOR_X - door_w / 2.0
	var b := HUT_DOOR_X + door_w / 2.0
	arena._box(Vector3(a - HUT_X0, HUT_H, 0.4), Vector3((HUT_X0 + a) / 2.0, HUT_H / 2.0, HUT_S - 0.2), "wall")
	arena._box(Vector3(X1 - b, HUT_H, 0.4), Vector3((b + X1) / 2.0, HUT_H / 2.0, HUT_S - 0.2), "wall")
	arena._box(Vector3(door_w, HUT_H - 2.15, 0.4), Vector3(HUT_DOOR_X, 2.15 + (HUT_H - 2.15) / 2.0, HUT_S - 0.2), "wall")
	arena._box(Vector3(w + 0.3, ROOF_TOP - HUT_H, d + 0.3), Vector3(cx, (HUT_H + ROOF_TOP) / 2.0, cz), "roof")
	# Roof parapet, open on the west side where the stair lands.
	var low := 0.6
	arena._box(Vector3(w, low, 0.25), Vector3(cx, ROOF_TOP + low / 2.0, HUT_S - 0.12), "wall")
	arena._box(Vector3(0.25, low, d), Vector3(X1 - 0.12, ROOF_TOP + low / 2.0, cz), "wall")
	arena._box(Vector3(0.25, low, HUT_S - STAIR_TOP_Z - 0.1), Vector3(HUT_X0 + 0.12, ROOF_TOP + low / 2.0, (HUT_S + STAIR_TOP_Z + 0.1) / 2.0), "wall")
	# Steel stair against the west face, landing level with the roof.
	_stair(arena)
	# A window to the pit, the house's lamp over the door.
	arena._box(Vector3(0.9, 0.7, 0.05), Vector3(32.0, 1.7, HUT_S + 0.03), "window", 0.0, false)
	var lamp := OmniLight3D.new()
	lamp.light_color = StationArena.SODIUM
	lamp.light_energy = 1.6
	lamp.omni_range = 9.0
	lamp.position = Vector3(HUT_DOOR_X, 2.3, HUT_S + 0.8)
	arena.add_child(lamp)
	arena.lamps.append(lamp)
	QuayZone._model(arena, "industrial_wall_lamp", Vector3(HUT_DOOR_X, 2.3, HUT_S + 0.03), Basis.IDENTITY, false)
	# The sluice wheel on the north wall inside (the trap's control).
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.4
	wheel.mesh = torus
	wheel.material_override = arena._mats["copper"]
	wheel.position = SLUICE + Vector3(0, 1.3, 0.2)
	wheel.rotation.x = PI / 2.0
	arena.add_child(wheel)
	arena._box(Vector3(0.08, 0.7, 0.04), SLUICE + Vector3(0, 1.3, 0.2), "copper", 0.0, false)
	arena._box(Vector3(0.7, 0.08, 0.04), SLUICE + Vector3(0, 1.3, 0.2), "copper", 0.0, false)
	arena._box(Vector3(0.3, 1.2, 0.3), SLUICE + Vector3(0, 0.6, 0.15), "metal")


func _stair(arena: StationArena) -> void:
	var top := Vector3(STAIR_X, ROOF_TOP, STAIR_TOP_Z)
	var foot := Vector3(STAIR_X, 0.0, STAIR_FOOT_Z)
	_ramp(arena, top, foot, 1.2, "metal")
	var run := STAIR_FOOT_Z - STAIR_TOP_Z
	var count := int(round(ROOF_TOP / 0.2))
	for k in count:
		var t := (k + 0.5) / count
		arena._box(Vector3(1.1, 0.05, run / count + 0.04), Vector3(STAIR_X, ROOF_TOP * (1.0 - t) - 0.03, STAIR_TOP_Z + run * t), "metal", 0.0, false)
	# Landing at the top, then the roof.
	var deep := STAIR_TOP_Z - (NORTH + 0.4)
	arena._box(Vector3(HUT_X0 - (STAIR_X - 0.6), 0.2, deep), Vector3((STAIR_X - 0.6 + HUT_X0) / 2.0, ROOF_TOP - 0.1, STAIR_TOP_Z - deep / 2.0), "metal")
	# Outer hand rail.
	var rail := arena._box(Vector3(0.05, 0.05, Vector2(run, ROOF_TOP).length()), Vector3(STAIR_X - 0.6, ROOF_TOP / 2.0 + 0.95, (STAIR_FOOT_Z + STAIR_TOP_Z) / 2.0), "metal", 0.0, false)
	rail.rotation.x = atan2(ROOF_TOP, run)
	for k in 4:
		var t := (k + 0.5) / 4.0
		arena._box(Vector3(0.05, 0.95, 0.05), Vector3(STAIR_X - 0.6, ROOF_TOP * (1.0 - t) + 0.47, STAIR_TOP_Z + run * t), "metal", 0.0, false)


## Harbour lanterns on posts around the pit, like the quay's: sodium
## light, one of them casting shadows (the lock walkway's).
func _lights(arena: StationArena) -> void:
	for spec: Array in [[Vector3(15.0, 0, -27.0), PI / 2.0, false], [Vector3(26.0, 0, -18.4), PI, false],
			[Vector3(33.6, 0, -24.0), -PI / 2.0, true], [Vector3(18.0, 0, -38.6), 0.0, false]]:
		var base: Vector3 = spec[0]
		var yaw: float = spec[1]
		arena._box(Vector3(0.14, 4.2, 0.14), base + Vector3(0, 2.1, 0), "metal")
		var reach := Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.55)
		QuayZone._model(arena, "street_lamp_02", base + Vector3(0, 3.0, 0), Basis(Vector3.UP, yaw), false)
		var light := OmniLight3D.new()
		light.light_color = StationArena.SODIUM
		light.light_energy = 2.6
		light.omni_range = 12.0
		light.omni_attenuation = 1.3
		light.light_volumetric_fog_energy = 1.2
		if spec[2]:
			light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
			light.shadow_enabled = true
		light.position = base + reach + Vector3(0, 3.75, 0)
		arena.add_child(light)
		arena.lamps.append(light)


## The pit's water: a copy of the sea surface that rises at spring tide.
func _water(arena: StationArena) -> void:
	water = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(SEA_GATE_X - PIT_X0, PIT_S - PIT_N)
	plane.subdivide_width = 16
	plane.subdivide_depth = 12
	water.mesh = plane
	water.material_override = arena._mats["sea"]
	water.position = Vector3((PIT_X0 + SEA_GATE_X) / 2.0, WATER_LOW, (PIT_S + PIT_N) / 2.0)
	arena.add_child(water)
	# Water dripping from the gates and the pit walls.
	var drips := AudioStreamPlayer3D.new()
	drips.stream = Sfx.get_stream("drips")
	drips.position = Vector3(27.0, FLOOR_Y + 0.5, -27.0)
	drips.unit_size = 5.0
	drips.max_distance = 22.0
	drips.volume_db = -4.0
	drips.autoplay = true
	arena.add_child(drips)
	# Foam of the flushing sluice.
	_foam = GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3((SEA_GATE_X - PIT_X0) / 2.0, 0.1, (PIT_S - PIT_N) / 2.0)
	process.direction = Vector3(-1, 0.6, 0)
	process.spread = 25.0
	process.initial_velocity_min = 2.0
	process.initial_velocity_max = 5.0
	process.gravity = Vector3(0, -6, 0)
	process.scale_min = 0.3
	process.scale_max = 0.8
	_foam.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.4, 0.4)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.85, 0.9, 0.9, 0.55)
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = white
	_foam.draw_pass_1 = quad
	_foam.amount = 160
	_foam.lifetime = 1.2
	_foam.emitting = false
	_foam.position = water.position
	arena.add_child(_foam)


## Spring tide: the sea seeps over the outer gates.
func set_tide(high: bool) -> void:
	_flush_target = WATER_HIGH if high else WATER_LOW


## The flushing sluice: a torrent through the pit for FLUSH_TIME seconds.
func flush() -> bool:
	if flushing > 0.0 or flush_ready_in > 0.0:
		return false
	flushing = FLUSH_TIME
	flush_ready_in = FLUSH_COOLDOWN
	_foam.emitting = true
	return true


func update(delta: float) -> void:
	flush_ready_in = maxf(flush_ready_in - delta, 0.0)
	var target := _flush_target
	if flushing > 0.0:
		flushing -= delta
		target = WATER_FLUSH
		if flushing <= 0.0:
			_foam.emitting = false
	water_y = move_toward(water_y, target, delta * (1.6 if flushing > 0.0 else 0.25))
	water.position.y = water_y
	_foam.position.y = water_y


## Water depth over a point of the pit (0 outside it or above the water).
func depth_at(at: Vector3) -> float:
	if not in_pit(at):
		return 0.0
	return maxf(water_y - at.y, 0.0)


func _door(arena: StationArena, x: float) -> PaidDoor:
	var door := PaidDoor.new()
	door.position = Vector3(x, 0, SOUTH)
	arena.nav_region.add_child(door)
	door.setup(Economy.DOOR_BASIN, "Le Bassin", DOOR_WIDTH, DOOR_HEIGHT, "")
	# A ship's watertight door: riveted plate, frame and handwheel.
	var plate := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(DOOR_WIDTH - 0.1, DOOR_HEIGHT - 0.1, 0.12)
	plate.mesh = box
	plate.material_override = arena._mats["metal"]
	plate.position = Vector3(0, DOOR_HEIGHT / 2.0, 0)
	door.add_child(plate)
	for y: float in [0.5, 1.2, 1.9]:
		var rib := MeshInstance3D.new()
		var rib_box := BoxMesh.new()
		rib_box.size = Vector3(DOOR_WIDTH - 0.2, 0.08, 0.2)
		rib.mesh = rib_box
		rib.material_override = arena._mats["metal"]
		rib.position = Vector3(0, y, 0)
		door.add_child(rib)
	for side: float in [-1.0, 1.0]:
		var wheel := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.16
		torus.outer_radius = 0.2
		wheel.mesh = torus
		wheel.material_override = arena._mats["copper"]
		wheel.position = Vector3(0, 1.25, side * 0.14)
		wheel.rotation.x = PI / 2.0
		door.add_child(wheel)
	# Lintel over the opening.
	arena._box(Vector3(DOOR_WIDTH, StationArena.WALL_H - DOOR_HEIGHT, 0.6), Vector3(x, DOOR_HEIGHT + (StationArena.WALL_H - DOOR_HEIGHT) / 2.0, SOUTH), "wall")
	return door
