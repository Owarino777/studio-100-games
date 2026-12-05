class_name Barricade
extends Node3D
## Boarded breach in the courtyard wall. The Drowned stop outside and tear
## the planks off one by one; they get through only once it is bare. The
## player nails planks back from inside by holding [E] (points, capped per
## round): a spare plank from the stack by the breach slides into place,
## then two hammer blows, seen (Viewmodel.hammer) and heard from the breach
## itself, on the beats of the recording (playtest 14: the sound was cut
## and restarted every 0.45 s with nothing hammering, "pas logique").
## Behind the planks, a player-only clip keeps the player in even when the
## breach is bare (TECHNIQUES.md).

const PLANKS := 5
const TEAR_TIME := 1.3
## One plank: laid (0.2 s), then the nailing recording (0.9 s, blows at
## 0.09 s and 0.61 s) started at NAIL_DELAY, so the blows land at BLOWS.
const REPAIR_TIME := 1.05
const NAIL_DELAY := 0.15
const BLOWS: Array[float] = [0.24, 0.76]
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
## The hammering, heard from the breach (not from inside the player's head).
var sound := AudioStreamPlayer3D.new()


## `out`: the side the Drowned come from; by default away from the fort's
## centre (right for the fort and the village, not for a wall facing it).
func setup(arena: StationArena, breach_centre: Vector3, breach_along: Vector3, breach_width: float, seed_value: int, out: Vector3 = Vector3.ZERO) -> void:
	centre = breach_centre
	along = breach_along
	width = breach_width
	outward = Vector3(along.z, 0, -along.x)
	var away := out if out != Vector3.ZERO else Vector3(centre.x, 0, centre.z)
	if outward.dot(away) < 0.0:
		outward = -outward
	var yaw := atan2(along.z, -along.x) + PI
	sound.position = centre + Vector3(0, 1.2, 0)
	sound.unit_size = 6.0
	sound.max_distance = 40.0
	add_child(sound)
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
	# Real weathered boards (the old "wood" material is rusted sheet metal:
	# planks that looked like metal under a hammer sound, playtest 14).
	var wood: Material = arena.mats["planks"]
	var metal: Material = arena.mats["metal"]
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
	# The spare planks, stacked on the ground inside, against the wall
	# beside the opening: where the planks nailed back come from.
	var side := along * (width / 2.0 + 0.8) - outward * 0.55
	for k in 4:
		var spare := _mesh(arena, Vector3(1.6, 0.05, 0.2), centre + side + Vector3(0, 0.03 + k * 0.05, 0) + along * rng.randf_range(-0.05, 0.05), yaw + PI / 2.0 + rng.randf_range(-0.08, 0.08), wood)
		spare.name = "SparePlank%d" % k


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
	tween.tween_property(plank, "position", rest.origin, 0.2).set_ease(Tween.EASE_OUT)
	return true


## The two blows of one plank, from the breach (the clip is never cut: one
## plank takes longer than the recording).
func play_nailing() -> void:
	sound.stream = Sfx.get_stream("board")
	if is_inside_tree():
		get_tree().create_timer(NAIL_DELAY).timeout.connect(sound.play)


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
