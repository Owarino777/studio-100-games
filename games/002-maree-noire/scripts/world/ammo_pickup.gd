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
	var scene := load(MODEL) as PackedScene
	_model = scene.instantiate() as Node3D if scene != null else Node3D.new()
	_model.scale = Vector3.ONE * (1.7 if kind == "crate" else 1.1)
	add_child(_model)
	# Amber for a box, sea-cyan for the rare full crate: readable at a glance.
	_glow.light_color = Color(0.4, 0.95, 0.9) if kind == "crate" else Color(1.0, 0.7, 0.35)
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


## A box stays on the ground while every pouch is full, for later.
func _useful() -> bool:
	for weapon in player.weapons:
		if weapon.reserve < weapon.data.reserve or (kind == "crate" and weapon.ammo < weapon.data.mag):
			return true
	return false


func collect() -> void:
	if not is_instance_valid(player):
		return
	var total := 0
	for weapon in player.weapons:
		total += AmmoRules.refill(weapon, kind)
	collected.emit(self)
	print("MAREE_AMMO %s +%d" % [kind, total])
	queue_free()
