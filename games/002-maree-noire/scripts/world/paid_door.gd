class_name PaidDoor
extends StaticBody3D
## A barred gate the player buys open with points to reach a new zone.
## Closed, it blocks the player and the Drowned (it is part of the baked
## navigation); opened, it slides into the wall and the navigation is
## rebaked so the Drowned use the new way too.

signal opened(door: PaidDoor)

const MODEL := "res://assets/polyhaven/models/large_iron_gate/large_iron_gate_1k.gltf"
const REACH := 3.2

var cost := 750
var zone_name := ""
var is_open := false
## Roller shutters roll up; gates slide into the wall.
var lifts := false
## What it sounds like opening (GameAudio.play_door): an oak door creaks,
## a rolling shutter rattles up, an iron gate's clasp scrapes.
var sound := "gate"
var _height := 3.0
var _visual: Node3D
var _shape := CollisionShape3D.new()


## `width` along the local X axis; the node's basis orients it in the wall.
func setup(price: int, zone: String, width: float, height: float, model: String = MODEL, lift: bool = false) -> void:
	cost = price
	lifts = lift
	sound = "shutter" if lift else ("door_wood" if model.contains("castle_door") else "gate")
	_height = height
	zone_name = zone
	collision_layer = StationArena.LAYER_WORLD
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, 0.3)
	_shape.shape = box
	_shape.position = Vector3(0, height / 2.0, 0)
	add_child(_shape)
	# An empty model: the caller adds its own visual (watertight doors).
	if model.is_empty():
		return
	var scene := load(model) as PackedScene
	if scene == null:
		return
	_visual = scene.instantiate() as Node3D
	add_child(_visual)
	# Fit the CC0 gate model into the opening, standing on the ground.
	var bounds := bounds(_visual)
	if bounds.size.x > 0.01:
		var s := minf(width / bounds.size.x, height / bounds.size.y)
		_visual.scale = Vector3.ONE * s
		_visual.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * s


func prompt(points: int) -> String:
	if points >= cost:
		return Lang.t("[E]  Ouvrir : %s  ·  %d points") % [Lang.t(zone_name), cost]
	return Lang.t("%s  ·  %d points (il vous en manque %d)") % [Lang.t(zone_name), cost, cost - points]


func can_reach(at: Vector3) -> bool:
	return not is_open and Vector2(at.x - global_position.x, at.z - global_position.z).length() < REACH


## Slides the gate into the wall. The caller pays and rebakes navigation.
func open() -> void:
	if is_open:
		return
	is_open = true
	_shape.disabled = true
	collision_layer = 0
	var tween := create_tween()
	if lifts and _visual != null:
		# Rolls up into the lintel: rises while its height shrinks.
		tween.tween_property(_visual, "position:y", _visual.position.y + _height * 0.88, 1.6).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(_visual, "scale:y", _visual.scale.y * 0.12, 1.6).set_trans(Tween.TRANS_SINE)
	else:
		tween.tween_property(self, "position", position + global_basis.x * -3.1, 1.4) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	opened.emit(self)


static func bounds(node: Node) -> AABB:
	var result := AABB()
	var first := true
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.transform * mesh.get_aabb()
		var parent := mesh.get_parent()
		while parent != node and parent is Node3D:
			box = (parent as Node3D).transform * box
			parent = parent.get_parent()
		result = box if first else result.merge(box)
		first = false
	return result
