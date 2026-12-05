class_name RemedyStation
extends StaticBody3D
## An apothecary cabinet of the station: drink its remedy for a permanent
## effect until death. Needs the station's power; dark without it.
## Model: Poly Haven "vintage_cabinet_01" (CC0) with glowing bottles and a
## painted sign.

const MODEL := "res://assets/polyhaven/models/vintage_cabinet_01/vintage_cabinet_01_1k.gltf"
const REACH := 2.9

var id := ""
var title := ""
var cost := 0
var _light := OmniLight3D.new()
var _glass := StandardMaterial3D.new()
var _colour := Color.WHITE


func setup(remedy_id: String, remedy_title: String, price: int, colour: Color) -> void:
	id = remedy_id
	title = remedy_title
	cost = price
	_colour = colour
	collision_layer = StationArena.LAYER_WORLD
	var scene := load(MODEL) as PackedScene
	var size := Vector3(1.5, 1.7, 0.5)
	if scene != null:
		var visual := scene.instantiate() as Node3D
		visual.scale = Vector3.ONE * 0.75
		add_child(visual)
		var bounds := PaidDoor.bounds(visual)
		size = bounds.size * 0.75
		visual.position = Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z) * 0.75
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0, size.y / 2.0, 0)
	add_child(shape)
	# Row of bottles on the counter, lit from inside when powered.
	_glass.albedo_color = Color(colour, 0.85)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.roughness = 0.08
	_glass.emission_enabled = true
	_glass.emission = colour
	for k in 5:
		var bottle := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.025
		mesh.bottom_radius = 0.045
		mesh.height = 0.22
		mesh.radial_segments = 8
		bottle.mesh = mesh
		bottle.material_override = _glass
		bottle.position = Vector3(-0.4 + k * 0.2, size.y * 0.55, size.z / 2.0 + 0.08)
		add_child(bottle)
	var sign := Label3D.new()
	sign.text = Lang.t(title).to_upper()
	sign.font_size = 48
	sign.pixel_size = 0.004
	sign.modulate = Color(0.95, 0.9, 0.78)
	sign.outline_modulate = Color(0.05, 0.04, 0.03)
	sign.position = Vector3(0, size.y + 0.22, size.z / 2.0)
	add_child(sign)
	_light.light_color = colour
	_light.omni_range = 3.5
	_light.position = Vector3(0, size.y * 0.6, size.z / 2.0 + 0.5)
	add_child(_light)
	set_powered(false)


func set_powered(on: bool) -> void:
	_light.light_energy = 1.6 if on else 0.0
	_glass.emission_energy_multiplier = 2.5 if on else 0.0


func can_reach(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() < REACH


func prompt(points: int, powered: bool, owned: bool) -> String:
	if owned:
		return ""
	if not powered:
		return Lang.t("%s  ·  il faut le courant") % Lang.t(title)
	if points < cost:
		return Lang.t("%s  ·  %d points (il vous en manque %d)") % [Lang.t(title), cost, cost - points]
	return Lang.t("[E]  Boire : %s  ·  %d points") % [Lang.t(title), cost]
