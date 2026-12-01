class_name AmmoPickup
extends Node3D
## Ammo on the ground: a Poly Haven ammo box (CC0) that bobs under a small
## glow, picked up by walking over it, blinking before it is washed away.

signal collected(pickup: AmmoPickup)

const MODEL := "res://assets/polyhaven/models/ammo_box/ammo_box_1k.gltf"
const RADIUS := 1.3

var kind := "box"
var player: Player
var _age := 0.0
var _model: Node3D
var _glow := OmniLight3D.new()


func _ready() -> void:
	if kind == "double":
		_model = _medal()
	elif kind == "wave":
		_model = _float()
	elif kind == "vial":
		_model = _vial()
	else:
		var scene := load(MODEL) as PackedScene
		_model = scene.instantiate() as Node3D if scene != null else Node3D.new()
		_model.scale = Vector3.ONE * (1.7 if kind == "crate" else 1.1)
	add_child(_model)
	# Amber for a box, sea-cyan for the rare full crate: readable at a glance.
	_glow.light_color = Color(0.4, 0.95, 0.9) if kind == "crate" else (Color(1.0, 0.82, 0.3) if kind == "double" else Color(1.0, 0.7, 0.35))
	if kind == "wave":
		_glow.light_color = Color(0.35, 0.6, 1.0)
	_glow.light_energy = 1.6 if kind == "crate" else 0.9
	_glow.omni_range = 2.5
	_glow.position = Vector3(0, 0.5, 0)
	add_child(_glow)


func _physics_process(delta: float) -> void:
	_age += delta
	_model.position.y = 0.12 + sin(_age * 3.0) * 0.04
	_model.rotation.y += delta * 1.2
	var left := AmmoRules.LIFETIME - _age
	if left <= 0.0:
		queue_free()
		return
	# Blinks during the last 5 seconds.
	visible = left > 5.0 or fmod(_age, 0.4) < 0.25
	if is_instance_valid(player) and player.alive:
		var flat := player.global_position - global_position
		flat.y *= 0.5
		if flat.length() < RADIUS and _useful():
			collect()


## The marked Drowned's vial: a small glass phial glowing sea-cyan.
func _vial() -> Node3D:
	var holder := Node3D.new()
	var glass := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.06
	mesh.height = 0.2
	glass.mesh = mesh
	var liquid := StandardMaterial3D.new()
	liquid.albedo_color = Color(0.3, 0.9, 0.85, 0.8)
	liquid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	liquid.emission_enabled = true
	liquid.emission = Color(0.3, 0.95, 0.9)
	liquid.emission_energy_multiplier = 2.0
	glass.material_override = liquid
	glass.position.y = 0.35
	holder.add_child(glass)
	return holder


## "Double prime": a brass medal stamped x2, standing on its edge.
func _medal() -> Node3D:
	var holder := Node3D.new()
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.28
	mesh.bottom_radius = 0.28
	mesh.height = 0.05
	disc.mesh = mesh
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.85, 0.65, 0.25)
	gold.metallic = 1.0
	gold.roughness = 0.25
	gold.emission_enabled = true
	gold.emission = Color(0.6, 0.42, 0.1)
	disc.material_override = gold
	disc.rotation.x = PI / 2.0
	disc.position.y = 0.45
	holder.add_child(disc)
	for side: float in [1.0, -1.0]:
		var label := Label3D.new()
		label.text = "x2"
		label.font_size = 64
		label.pixel_size = 0.004
		label.modulate = Color(0.25, 0.15, 0.02)
		label.position = Vector3(0, 0.45, 0.03 * side)
		label.rotation.y = 0.0 if side > 0.0 else PI
		holder.add_child(label)
	return holder


## "Lame de fond": a blue glass fishing float in its rope net.
func _float() -> Node3D:
	var holder := Node3D.new()
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.4
	ball.mesh = sphere
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.2, 0.45, 0.85, 0.6)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.emission_enabled = true
	glass.emission = Color(0.15, 0.35, 0.9)
	glass.emission_energy_multiplier = 0.8
	ball.material_override = glass
	ball.position.y = 0.45
	holder.add_child(ball)
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.4, 0.3, 0.18)
	rope.roughness = 0.9
	for k in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.195
		torus.outer_radius = 0.215
		ring.mesh = torus
		ring.material_override = rope
		ring.position.y = 0.45
		ring.rotation = Vector3(PI / 2.0, k * PI / 3.0, 0)
		holder.add_child(ring)
	return holder


## A box stays on the ground while every pouch is full, for later.
func _useful() -> bool:
	if kind == "double" or kind == "vial" or kind == "wave":
		return true
	for weapon in player.weapons:
		if weapon.reserve < weapon.data.reserve or (kind == "crate" and weapon.ammo < weapon.data.mag):
			return true
	return false


func collect() -> void:
	if not is_instance_valid(player):
		return
	var total := 0
	if kind != "double" and kind != "vial" and kind != "wave":
		for weapon in player.weapons:
			total += AmmoRules.refill(weapon, kind)
	collected.emit(self)
	print("MAREE_AMMO %s +%d" % [kind, total])
	queue_free()
