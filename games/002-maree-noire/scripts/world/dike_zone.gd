class_name DikeZone
extends RefCounted
## Zone 5, "la Digue et le Phare": through an iron gate in the basin's sea
## wall, a granite causeway leads to the rock terrace the lighthouse stands
## on. Around the tower, a loop between the plinth, the keeper's house and
## the parapets; the Drowned climb up from the rocks. The keeper's porch
## sells the Rhum de l'Écluse (one second chance).

const GATE_X := 26.0
const GATE_WIDTH := 2.0
const GATE_HEIGHT := 2.6
const WALL_Z := -40.2
## Causeway from the sea wall to the terrace.
const CAUSE_X0 := 24.5
const CAUSE_X1 := 27.5
const CAUSE_N := -42.5
## Rock terrace around the lighthouse.
const TERRACE_X0 := 24.5
const TERRACE_X1 := 40.0
const TERRACE_N := -54.0
const SPAWNS := [Vector3(39.0, 0.2, -53.0), Vector3(25.6, 0.2, -53.2)]
const RHUM_AT := Vector3(28.0, 0.0, -50.3)

var gate: PaidDoor
var rhum: RemedyStation


static func build(arena: StationArena) -> DikeZone:
	var dike := DikeZone.new()
	dike._ground(arena)
	dike._edges(arena)
	dike._lighthouse_solid(arena)
	dike.gate = PaidDoor.new()
	dike.gate.position = Vector3(GATE_X, 0, WALL_Z)
	arena.nav_region.add_child(dike.gate)
	dike.gate.setup(Economy.DOOR_DIKE, "La Digue", GATE_WIDTH, GATE_HEIGHT)
	# Granite gate pillars, taller than the low sea wall.
	for x: float in [GATE_X - GATE_WIDTH / 2.0 - 0.35, GATE_X + GATE_WIDTH / 2.0 + 0.35]:
		arena._box(Vector3(0.7, 3.0, 0.9), Vector3(x, 1.5, WALL_Z), "wall")
		arena._box(Vector3(0.85, 0.2, 1.05), Vector3(x, 3.1, WALL_Z), "wall", 0.0, false)
	dike.rhum = RemedyStation.new()
	dike.rhum.position = RHUM_AT
	arena.nav_region.add_child(dike.rhum)
	dike.rhum.setup("rhum", "Rhum de l'Écluse", Economy.RHUM, Color(0.95, 0.6, 0.2))
	dike._lights(arena)
	return dike


func is_open() -> bool:
	return gate.is_open


## The causeway and the terrace: granite blocks standing out of the sea.
func _ground(arena: StationArena) -> void:
	var cause_s := BasinZone.NORTH
	arena._box(Vector3(CAUSE_X1 - CAUSE_X0, 2.0, cause_s - CAUSE_N), Vector3((CAUSE_X0 + CAUSE_X1) / 2.0, -1.0, (cause_s + CAUSE_N) / 2.0), "mossy")
	arena._box(Vector3(CAUSE_X1 - CAUSE_X0, 0.03, cause_s - CAUSE_N), Vector3((CAUSE_X0 + CAUSE_X1) / 2.0, 0.0, (cause_s + CAUSE_N) / 2.0), "setts", 0.0, false)
	arena._box(Vector3(TERRACE_X1 - TERRACE_X0, 2.0, CAUSE_N - TERRACE_N), Vector3((TERRACE_X0 + TERRACE_X1) / 2.0, -1.0, (CAUSE_N + TERRACE_N) / 2.0), "mossy")
	arena._box(Vector3(TERRACE_X1 - TERRACE_X0, 0.03, CAUSE_N - TERRACE_N), Vector3((TERRACE_X0 + TERRACE_X1) / 2.0, 0.0, (CAUSE_N + TERRACE_N) / 2.0), "setts", 0.0, false)


## Low parapets along the sea, doubled by player clips.
func _edges(arena: StationArena) -> void:
	var cause_s := BasinZone.NORTH
	var low := 0.6
	for spec: Array in [[Vector3(0.4, low, cause_s - TERRACE_N), Vector3(CAUSE_X0 - 0.2, low / 2.0, (cause_s + TERRACE_N) / 2.0)],
			[Vector3(0.4, low, cause_s - CAUSE_N), Vector3(CAUSE_X1 + 0.2, low / 2.0, (cause_s + CAUSE_N) / 2.0)],
			[Vector3(0.4, low, CAUSE_N - TERRACE_N), Vector3(TERRACE_X1 + 0.2, low / 2.0, (CAUSE_N + TERRACE_N) / 2.0)],
			[Vector3(TERRACE_X1 - TERRACE_X0 + 0.8, low, 0.4), Vector3((TERRACE_X0 + TERRACE_X1) / 2.0, low / 2.0, TERRACE_N - 0.2)],
			[Vector3(TERRACE_X1 - CAUSE_X1, low, 0.4), Vector3((CAUSE_X1 + TERRACE_X1) / 2.0, low / 2.0, CAUSE_N + 0.2)]]:
		arena._box(spec[0], spec[1], "wall")
		var clip := StaticBody3D.new()
		clip.collision_layer = StationArena.LAYER_PLAYER_CLIP
		clip.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3((spec[0] as Vector3).x, 4.0, (spec[0] as Vector3).z)
		shape.shape = box
		clip.add_child(shape)
		clip.position = Vector3((spec[1] as Vector3).x, 2.0, (spec[1] as Vector3).z)
		arena.add_child(clip)


## The lighthouse's plinth and the keeper's house become solid (the
## Drowned walk round them).
func _lighthouse_solid(arena: StationArena) -> void:
	var plinth := StaticBody3D.new()
	plinth.collision_layer = StationArena.LAYER_WORLD
	plinth.position = Lighthouse.AT + Vector3(0, Lighthouse.BASE_Y + 1.2, 0)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 3.9
	cylinder.height = 2.4
	shape.shape = cylinder
	plinth.add_child(shape)
	arena.nav_region.add_child(plinth)
	var house := StaticBody3D.new()
	house.collision_layer = StationArena.LAYER_WORLD
	house.position = Lighthouse.AT + Lighthouse.HOUSE + Vector3(0, Lighthouse.HOUSE_SIZE.y / 2.0, 0)
	var house_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Lighthouse.HOUSE_SIZE
	house_shape.shape = box
	house.add_child(house_shape)
	arena.nav_region.add_child(house)


func _lights(arena: StationArena) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = StationArena.SODIUM
	lamp.light_energy = 1.8
	lamp.omni_range = 10.0
	lamp.position = RHUM_AT + Vector3(0, 2.4, 0.6)
	arena.add_child(lamp)
	arena.lamps.append(lamp)
	QuayZone._model(arena, "industrial_wall_lamp", Lighthouse.AT + Lighthouse.HOUSE + Vector3(0.4, 2.3, Lighthouse.HOUSE_SIZE.z / 2.0 + 0.03), Basis.IDENTITY, false)
