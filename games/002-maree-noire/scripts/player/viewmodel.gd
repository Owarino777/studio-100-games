class_name Viewmodel
extends Node3D
## First-person weapon models built from primitives, with sway, bob, kick,
## aim-down-sights pose, reload dip and weapon switch.

const HIP := Vector3(0.17, -0.15, -0.36)
const ADS := Vector3(0.0, -0.118, -0.3)
## The weapon lives on its own render layer, lit by a small fill light so it
## never reads as a black blob in the night scene.
const LAYER_VIEWMODEL := 2

var _models: Dictionary = {}
var _current := ""
var _sway := Vector2.ZERO
var _kick := 0.0
var _dip := 0.0
var _flash: OmniLight3D
var _flash_mesh: MeshInstance3D
var _flash_time := 0.0


func _ready() -> void:
	var metal := _mat(Color(0.3, 0.31, 0.33), 0.32, 0.85)
	var dark := _mat(Color(0.12, 0.12, 0.13), 0.5, 0.6)
	var wood := _mat(Color(0.42, 0.25, 0.13), 0.55, 0.0)
	var glove := _mat(Color(0.2, 0.14, 0.1), 0.8, 0.0)
	var sleeve := _mat(Color(0.12, 0.15, 0.2), 0.9, 0.0)
	var pistol := Node3D.new()
	_add(pistol, Vector3(0.045, 0.06, 0.24), Vector3(0, 0, -0.06), metal)
	_add(pistol, Vector3(0.04, 0.045, 0.22), Vector3(0, -0.045, -0.05), dark)
	var grip := _add(pistol, Vector3(0.04, 0.12, 0.05), Vector3(0, -0.1, 0.03), dark)
	grip.rotation.x = 0.25
	_add(pistol, Vector3(0.012, 0.012, 0.012), Vector3(0, 0.036, -0.17), metal)
	_add(pistol, Vector3(0.07, 0.08, 0.09), Vector3(0.004, -0.1, 0.05), glove)
	# Sleeve kept in front of the camera near plane (it used to fill the view).
	_add(pistol, Vector3(0.08, 0.08, 0.16), Vector3(0.02, -0.14, 0.12), sleeve)
	_models["pistol"] = pistol
	var rifle := Node3D.new()
	_add(rifle, Vector3(0.06, 0.08, 0.46), Vector3(0, 0, -0.12), metal)
	_add(rifle, Vector3(0.035, 0.035, 0.3), Vector3(0, 0.01, -0.5), dark)
	_add(rifle, Vector3(0.055, 0.06, 0.28), Vector3(0, -0.035, -0.28), wood)
	var mag := _add(rifle, Vector3(0.04, 0.16, 0.07), Vector3(0, -0.11, -0.12), dark)
	mag.rotation.x = 0.2
	var stock := _add(rifle, Vector3(0.05, 0.09, 0.22), Vector3(0, -0.04, 0.2), wood)
	stock.rotation.x = -0.12
	_add(rifle, Vector3(0.015, 0.03, 0.015), Vector3(0, 0.055, -0.04), metal)
	_add(rifle, Vector3(0.075, 0.07, 0.09), Vector3(-0.01, -0.06, -0.3), glove)
	_add(rifle, Vector3(0.07, 0.08, 0.09), Vector3(0.01, -0.07, 0.02), glove)
	_add(rifle, Vector3(0.08, 0.08, 0.16), Vector3(0.03, -0.11, 0.1), sleeve)
	_models["rifle"] = rifle
	for model: Node3D in _models.values():
		model.visible = false
		add_child(model)
	position = HIP
	var fill := OmniLight3D.new()
	fill.light_cull_mask = 1 << (LAYER_VIEWMODEL - 1)
	fill.light_color = Color(0.85, 0.8, 0.72)
	fill.light_energy = 1.4
	fill.omni_range = 1.5
	fill.position = Vector3(-0.3, 0.25, 0.2)
	add_child(fill)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.75, 0.4)
	_flash.omni_range = 6.0
	_flash.light_energy = 0.0
	add_child(_flash)
	# Additive billboard with a radial falloff instead of an opaque disc.
	_flash_mesh = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	_flash_mesh.mesh = quad
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.85, 0.55, 1.0))
	gradient.set_color(1, Color(1.0, 0.5, 0.15, 0.0))
	var falloff := GradientTexture2D.new()
	falloff.gradient = gradient
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(0.5, 0.5)
	falloff.fill_to = Vector2(0.95, 0.5)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.albedo_texture = falloff
	glow.no_depth_test = true
	_flash_mesh.material_override = glow
	_flash_mesh.layers = 1 << (LAYER_VIEWMODEL - 1)
	_flash_mesh.visible = false
	add_child(_flash_mesh)


func show_weapon(id: String) -> void:
	for key: String in _models:
		_models[key].visible = key == id
	_current = id
	var muzzle := Vector3(0, 0.0, -0.2) if id == "pistol" else Vector3(0, 0.01, -0.67)
	_flash.position = muzzle
	_flash_mesh.position = muzzle


func switch_to(id: String) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_dip", 1.0, 0.15)
	tween.tween_callback(show_weapon.bind(id))
	tween.tween_property(self, "_dip", 0.0, 0.2)


func play_reload(duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_dip", 0.8, duration * 0.3)
	tween.tween_interval(duration * 0.4)
	tween.tween_property(self, "_dip", 0.0, duration * 0.3)


func kick(amount: float) -> void:
	_kick = minf(_kick + amount, 0.12)
	_flash_time = 0.05
	_flash_mesh.scale = Vector3.ONE * randf_range(0.8, 1.4)
	_flash_mesh.rotation.z = randf() * TAU


func add_sway(mouse_delta: Vector2) -> void:
	_sway = (_sway + mouse_delta * 0.0006).limit_length(0.04)


func muzzle_position() -> Vector3:
	return _flash.global_position


func update_pose(delta: float, aim: float, moving: bool, sprinting: bool, bob: float) -> void:
	_sway = _sway.lerp(Vector2.ZERO, minf(delta * 8.0, 1.0))
	_kick = move_toward(_kick, 0.0, delta * 0.6)
	var target := HIP.lerp(ADS, aim)
	var bob_scale := (1.0 - aim * 0.8) * (1.0 if moving else 0.0)
	target += Vector3(sin(bob * 0.5) * 0.012, absf(sin(bob)) * -0.012, 0) * bob_scale
	target += Vector3(-_sway.x, _sway.y, _kick)
	target.y -= _dip * 0.25
	if sprinting:
		target += Vector3(-0.06, -0.04, 0.04)
	position = position.lerp(target, minf(delta * 18.0, 1.0))
	rotation.x = _kick * 2.5 + _dip * -0.6
	rotation.z = (0.35 if sprinting else 0.0) + _sway.x * 2.0
	# Angled slightly towards the crosshair at the hip, straight when aiming.
	rotation.y = lerpf(0.07, 0.0, aim)
	_flash_time -= delta
	_flash.light_energy = 3.5 if _flash_time > 0.0 else 0.0
	_flash_mesh.visible = _flash_time > 0.0


func _add(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.material_override = mat
	part.position = pos
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.layers = 1 << (LAYER_VIEWMODEL - 1)
	parent.add_child(part)
	return part


func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m
