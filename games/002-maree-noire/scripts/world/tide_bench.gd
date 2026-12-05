class_name TideBench
extends StaticBody3D
## "L'établi de la marée": the lab's workbench, wired to a glowing coil.
## With the power on, it upgrades the weapon held (Economy.UPGRADE): more
## damage, bigger magazine and reserve, a new name and a cyan sheen.
## Built from primitives; faces the node's +Z.

const REACH := 2.4

var _coil := StandardMaterial3D.new()
var _light := OmniLight3D.new()


func _ready() -> void:
	collision_layer = StationArena.LAYER_WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.0, 0.9)
	shape.shape = box
	shape.position = Vector3(0, 0.5, 0)
	add_child(shape)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.16, 0.17, 0.18)
	steel.metallic = 0.7
	steel.roughness = 0.5
	_part(Vector3(2.0, 0.08, 0.9), Vector3(0, 0.92, 0), steel)
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.38, 0.38]:
			_part(Vector3(0.07, 0.88, 0.07), Vector3(x, 0.44, z), steel)
	_part(Vector3(1.9, 0.04, 0.8), Vector3(0, 0.25, 0), steel)
	# Vice at one end, coil and its cable at the other.
	_part(Vector3(0.22, 0.14, 0.16), Vector3(-0.7, 1.03, 0.25), steel)
	_part(Vector3(0.05, 0.05, 0.3), Vector3(-0.7, 1.03, 0.45), steel)
	_coil.albedo_color = Color(0.2, 0.35, 0.35)
	_coil.emission_enabled = true
	_coil.emission = Color(0.35, 0.95, 0.9)
	for k in 6:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.09
		torus.outer_radius = 0.12
		ring.mesh = torus
		ring.material_override = _coil
		ring.position = Vector3(0.65, 1.0 + k * 0.045, -0.15)
		add_child(ring)
	var sign := Label3D.new()
	sign.text = Lang.t("ÉTABLI DE LA MARÉE\n%d") % Economy.UPGRADE
	sign.font_size = 36
	sign.pixel_size = 0.0035
	sign.modulate = Color(0.85, 0.97, 0.95)
	sign.outline_modulate = Color(0.02, 0.05, 0.05)
	sign.position = Vector3(0, 1.55, -0.3)
	add_child(sign)
	_light.light_color = Color(0.35, 0.95, 0.9)
	_light.omni_range = 4.0
	_light.position = Vector3(0.6, 1.5, 0.2)
	add_child(_light)
	set_powered(false)


func set_powered(on: bool) -> void:
	_coil.emission_energy_multiplier = 2.5 if on else 0.0
	_light.light_energy = 1.4 if on else 0.0


## A burst of light while a weapon is being upgraded.
func flash() -> void:
	var tween := create_tween()
	tween.tween_property(_light, "light_energy", 6.0, 0.15)
	tween.tween_property(_light, "light_energy", 1.4, 0.9)


func can_reach(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() < REACH


func prompt(player: Player, powered: bool) -> String:
	if not powered:
		return "Établi de la marée  ·  il faut le courant"
	var weapon := player.weapons[player.current]
	if weapon.data.upgraded:
		return Lang.t("%s  ·  déjà amélioré") % weapon.data.shown_name()
	if player.points < Economy.UPGRADE:
		return Lang.t("Améliorer  ·  %d points (il vous en manque %d)") % [Economy.UPGRADE, Economy.UPGRADE - player.points]
	return Lang.t("[E]  Améliorer : %s  ·  %d points") % [weapon.data.shown_name(), Economy.UPGRADE]


func _part(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	add_child(mesh)
