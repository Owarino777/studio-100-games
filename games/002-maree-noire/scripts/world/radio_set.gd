class_name RadioSet
extends Node3D
## A 1970s valve radio on a wall shelf, part of the secret quest (step 2):
## the three sets must be switched on in the order chalked above them.
## Built from primitives; faces the node's +Z.

const REACH := 2.0

## Position in the secret order (1 to 3), chalked on the wall as I, II, III.
var order := 1
var tuned := false
var _dial := StandardMaterial3D.new()


func setup(position_in_order: int) -> void:
	order = position_in_order
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.17, 0.08)
	wood.roughness = 0.5
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.55, 0.48, 0.36)
	cloth.roughness = 1.0
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.6, 0.58, 0.52)
	metal.metallic = 0.8
	metal.roughness = 0.35
	_part(Vector3(0.7, 0.04, 0.36), Vector3(0, -0.02, 0), metal)
	_part(Vector3(0.52, 0.32, 0.26), Vector3(0, 0.16, 0), wood)
	_part(Vector3(0.24, 0.2, 0.01), Vector3(-0.1, 0.17, 0.131), cloth)
	_dial.albedo_color = Color(0.4, 0.33, 0.15)
	_dial.emission_enabled = true
	_dial.emission = Color(1.0, 0.75, 0.35)
	_part(Vector3(0.16, 0.06, 0.01), Vector3(0.14, 0.22, 0.131), _dial)
	for x: float in [0.09, 0.19]:
		var knob := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.022
		cyl.bottom_radius = 0.025
		cyl.height = 0.025
		knob.mesh = cyl
		knob.material_override = metal
		knob.rotation.x = PI / 2.0
		knob.position = Vector3(x, 0.1, 0.14)
		add_child(knob)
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
