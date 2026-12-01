class_name Barricade
extends Node3D
## Boarded breach in the courtyard wall. The Drowned stop outside and tear
## the planks off one by one; they get through only once it is bare. The
## player nails planks back from inside by holding [E] (points, capped per
## round). Behind the planks, a player-only clip keeps the player in even
## when the breach is bare (TECHNIQUES.md).

const PLANKS := 5
const TEAR_TIME := 1.3
const REPAIR_TIME := 0.45
const HOLD_DISTANCE := 1.35
const REPAIR_REACH := 2.6

var centre := Vector3.ZERO
var along := Vector3.RIGHT
var width := 3.0
## Horizontal unit vector pointing out of the courtyard.
var outward := Vector3.FORWARD
var planks := PLANKS
var _boards: Array[MeshInstance3D] = []
var _rest: Array[Transform3D] = []


func setup(arena: StationArena, breach_centre: Vector3, breach_along: Vector3, breach_width: float, seed_value: int) -> void:
	centre = breach_centre
	along = breach_along
	width = breach_width
	outward = Vector3(along.z, 0, -along.x)
	if outward.dot(Vector3(centre.x, 0, centre.z)) < 0.0:
		outward = -outward
	var yaw := atan2(along.z, -along.x) + PI
	var clip := StaticBody3D.new()
	clip.collision_layer = StationArena.LAYER_PLAYER_CLIP
	clip.collision_mask = 0
	clip.position = centre + Vector3(0, StationArena.WALL_H / 2.0, 0)
	clip.rotation.y = yaw
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width + 0.2, StationArena.WALL_H, 0.6)
	shape.shape = box
	clip.add_child(shape)
	arena.add_child(clip)
	var wood: Material = arena._mats["wood"]
	var metal: Material = arena._mats["metal"]
	for side: float in [-1.0, 1.0]:
		_mesh(arena, Vector3(0.12, 1.7, 0.12), centre + along * side * (width / 2.0 - 0.1) + Vector3(0, 0.85, 0), yaw, metal)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k in PLANKS:
		var plank := _mesh(arena, Vector3(width * rng.randf_range(0.8, 1.0), 0.2, 0.05),
			centre + Vector3(0, 0.3 + k * 0.3, 0) + along * rng.randf_range(-0.2, 0.2), yaw, wood)
		plank.rotation.z = rng.randf_range(-0.2, 0.2)
		_boards.append(plank)
		_rest.append(plank.transform)


## A Drowned standing here is held back by the planks (outside only).
func blocks(at: Vector3) -> bool:
	if planks <= 0:
		return false
	var flat := Vector3(at.x - centre.x, 0, at.z - centre.z)
	return flat.length() < HOLD_DISTANCE and flat.dot(outward) > -0.05


func can_repair_from(at: Vector3) -> bool:
	if planks >= PLANKS:
		return false
	var flat := Vector3(at.x - centre.x, 0, at.z - centre.z)
	return flat.length() < REPAIR_REACH and flat.dot(outward) < 0.0


## Rips the top plank off: it flies outwards and drops out of sight.
func tear() -> void:
	if planks <= 0:
		return
	planks -= 1
	var plank := _boards[planks]
	var tween := plank.create_tween()
	tween.tween_property(plank, "position", plank.position + outward * 1.2 + Vector3.DOWN * 0.6, 0.35)
	tween.parallel().tween_property(plank, "rotation:x", 1.2, 0.35)
	tween.tween_callback(func() -> void: plank.visible = false)


## Nails the next plank back, sliding in from inside.
func repair() -> bool:
	if planks >= PLANKS:
		return false
	var plank := _boards[planks]
	var rest := _rest[planks]
	planks += 1
	plank.visible = true
	plank.transform = rest
	plank.position -= outward * 0.5
	var tween := plank.create_tween()
	tween.tween_property(plank, "position", rest.origin, 0.18).set_ease(Tween.EASE_OUT)
	return true


func _mesh(arena: StationArena, size: Vector3, pos: Vector3, yaw: float, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	mesh.rotation.y = yaw
	arena.add_child(mesh)
	return mesh
