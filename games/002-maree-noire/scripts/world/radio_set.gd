class_name RadioSet
extends Node3D
## A valve field radio on a wall shelf, part of the secret quest (step 2):
## the three sets must be switched on in the order chalked above them.
## Faces the node's +Z.

const REACH := 2.0
const MODEL := "res://assets/polyhaven/models/vintage_radio_transceiver/vintage_radio_transceiver_1k.gltf"
const SCALE := 1.25

## Position in the secret order (1 to 3), chalked on the wall as I, II, III.
var order := 1
var tuned := false
var _dial := StandardMaterial3D.new()


func setup(position_in_order: int) -> void:
	order = position_in_order
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.6, 0.58, 0.52)
	metal.metallic = 0.8
	metal.roughness = 0.35
	_part(Vector3(0.95, 0.04, 0.55), Vector3(0, -0.02, 0.06), metal)
	# The set itself: a field radio of the period with its microphone and
	# Morse key (Poly Haven, CC0), on the shelf; its dial glows when tuned.
	var scene := load(MODEL) as PackedScene
	if scene != null:
		var radio := scene.instantiate() as Node3D
		radio.scale = Vector3.ONE * SCALE
		radio.position = Vector3(0.04, 0.0, -0.02)
		add_child(radio)
	_dial.albedo_color = Color(0.4, 0.33, 0.15)
	_dial.emission_enabled = true
	_dial.emission = Color(1.0, 0.75, 0.35)
	var glow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.04 * SCALE
	disc.bottom_radius = 0.04 * SCALE
	disc.height = 0.004
	glow.mesh = disc
	glow.material_override = _dial
	glow.rotation.x = PI / 2.0
	glow.position = Vector3(0.04 - 0.036 * SCALE, 0.049 * SCALE, -0.02 + 0.124 * SCALE)
	add_child(glow)
	# Chalk sign on the wall above: who listens here (see the radio log).
	var chalk := Label3D.new()
	chalk.text = ["Zz", "( o )", "~ ~ ~"][order - 1]
	chalk.font_size = 96
	chalk.pixel_size = 0.004
	chalk.modulate = Color(0.92, 0.92, 0.88, 0.7)
	chalk.outline_size = 0
	chalk.position = Vector3(0.05, 0.75, -0.12)
	chalk.rotation.z = 0.08
	add_child(chalk)
	set_tuned(false)


func set_tuned(on: bool) -> void:
	tuned = on
	_dial.emission_energy_multiplier = 3.0 if on else 0.15


func can_reach(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() < REACH


func _part(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	add_child(mesh)
