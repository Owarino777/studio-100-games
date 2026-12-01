class_name Viewmodel
extends Node3D
## First-person weapons (see WeaponModels) with sway, bob, kick, sights that
## line up when aiming, a slide / bolt that cycles and locks back on empty,
## a magazine that comes out on reload, ejected brass and weapon switch.

## Hip offsets per weapon; aiming puts the sight line on the screen centre.
const HIP := {"pistol": Vector3(0.13, -0.105, -0.32), "rifle": Vector3(0.12, -0.11, -0.3),
	"shotgun": Vector3(0.12, -0.11, -0.3), "smg": Vector3(0.13, -0.11, -0.3)}
## The weapon lives on its own render layer, lit by a small fill light so it
## never reads as a black blob in the night scene.
const LAYER_VIEWMODEL := 2
const MAX_CASINGS := 10
## Within this distance of a wall the weapon starts tucking back.
const TUCK_RANGE := 0.95

var _models: Dictionary = {}
var _current := ""
var _sway := Vector2.ZERO
var _kick := 0.0
var _dip := 0.0
## Reload roll: the weapon turns to show the magazine well.
var _tilt := 0.0
var _tuck := 0.0
var _flash: OmniLight3D
var _flash_mesh: MeshInstance3D
var _flash_time := 0.0
var _cycle := 0.0
var _locked := false
var _casings: Array[Dictionary] = []
## Real arms (Quaternius mannequin); the weapon sits in the right palm.
var arms: ArmsRig


func _ready() -> void:
	arms = ArmsRig.new()
	add_child(arms)
	var palm := arms.right_palm()
	for id: String in HIP:
		var info: Dictionary = WeaponModels.build(id, false)
		var root: Node3D = info.root
		root.visible = false
		root.scale = Vector3.ONE * float(info.scale)
		# The weapon's grip sits in the right palm, the weapon pointing ahead.
		info.mount = palm.origin - (info.grip as Vector3) * float(info.scale)
		root.position = info.mount
		add_child(root)
		_set_layer(root)
		info.mag_rest = (info.mag as Node3D).position
		_models[id] = info
	position = HIP["pistol"]
	var fill := OmniLight3D.new()
	fill.light_cull_mask = 1 << (LAYER_VIEWMODEL - 1)
	fill.light_color = Color(0.85, 0.8, 0.72)
	fill.light_energy = 0.3
	fill.omni_range = 1.5
	fill.position = Vector3(-0.3, 0.25, 0.2)
	add_child(fill)
	# Rim light from behind-right: picks out the edges of blued steel.
	var rim := OmniLight3D.new()
	rim.light_cull_mask = fill.light_cull_mask
	rim.light_color = Color(0.55, 0.75, 0.85)
	rim.light_energy = 0.6
	rim.omni_range = 1.0
	rim.position = Vector3(0.35, 0.15, -0.5)
	add_child(rim)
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


## Tide bench mark: a small cyan glow that lights only the weapon, and
## two thin glowing lines along its sides. The weapon keeps its own
## materials (a material overlay washed the whole weapon out in tests).
func set_upgraded(id: String, on: bool) -> void:
	if not _models.has(id):
		return
	var root: Node3D = _models[id].root
	var old := root.get_node_or_null("TideMark")
	if old != null:
		old.free()
	if not on:
		return
	var mark := Node3D.new()
	mark.name = "TideMark"
	root.add_child(mark)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.3, 0.95, 0.88)
	glow.light_energy = 0.5
	glow.omni_range = 0.35
	glow.light_cull_mask = 1 << (LAYER_VIEWMODEL - 1)
	glow.position = Vector3(0.06, 0.05, -0.15)
	mark.add_child(glow)
	var line := StandardMaterial3D.new()
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.albedo_color = Color(0.4, 1.0, 0.92)
	var muzzle: Vector3 = _models[id].muzzle
	for side: float in [-1.0, 1.0]:
		var strip := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.0015, 0.003, absf(muzzle.z) * 0.6)
		strip.mesh = box
		strip.material_override = line
		strip.position = Vector3(side * 0.0185, 0.022, muzzle.z * 0.4)
		strip.layers = 1 << (LAYER_VIEWMODEL - 1)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.add_child(strip)


func show_weapon(id: String) -> void:
	for key: String in _models:
		(_models[key].root as Node3D).visible = key == id
	_current = id
	_locked = false
	_cycle = 0.0
	var info: Dictionary = _models[id]
	_flash.position = (info.mount as Vector3) + (info.muzzle as Vector3) * float(info.scale)
	_flash_mesh.position = _flash.position
	if info.has("support"):
		arms.reach_left((info.mount as Vector3) + (info.support as Vector3) * float(info.scale))
	else:
		arms.reset_left()


func switch_to(id: String) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_dip", 1.0, 0.15)
	tween.tween_callback(show_weapon.bind(id))
	tween.tween_property(self, "_dip", 0.0, 0.2)


## Magazine out, fresh one in, slide or bolt released if it was locked.
func play_reload(duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_tilt", 1.0, duration * 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(duration * 0.65)
	tween.tween_property(self, "_tilt", 0.0, duration * 0.2).set_trans(Tween.TRANS_SINE)
	var info: Dictionary = _models[_current]
	var mag: Node3D = info.mag
	var rest: Vector3 = info.mag_rest
	var out: Vector3 = rest + (info.mag_drop as Vector3)
	var hands := create_tween()
	hands.tween_interval(duration * 0.15)
	if info.get("shell", false):
		# Shotgun: shells pushed one after another into the loading port.
		hands.tween_callback(func() -> void: mag.visible = true)
		for k in 3:
			hands.tween_callback(func() -> void: mag.position = out)
			hands.tween_property(mag, "position", rest, duration * 0.16).set_ease(Tween.EASE_OUT)
		hands.tween_callback(func() -> void: mag.visible = false)
	else:
		hands.tween_property(mag, "position", out, duration * 0.15).set_ease(Tween.EASE_IN)
		hands.tween_callback(func() -> void: mag.visible = false)
		hands.tween_interval(duration * 0.2)
		hands.tween_callback(func() -> void: mag.visible = true)
		hands.tween_property(mag, "position", rest, duration * 0.25).set_ease(Tween.EASE_OUT)
	hands.tween_interval(duration * 0.1)
	hands.tween_callback(func() -> void: _locked = false)


func kick(amount: float, empty: bool = false) -> void:
	_kick = minf(_kick + amount, 0.12)
	_flash_time = 0.05
	_flash_mesh.scale = Vector3.ONE * randf_range(0.8, 1.4)
	_flash_mesh.rotation.z = randf() * TAU
	_cycle = 1.0
	_locked = empty
	_eject()


func add_sway(mouse_delta: Vector2) -> void:
	_sway = (_sway + mouse_delta * 0.0006).limit_length(0.04)


func muzzle_position() -> Vector3:
	return _flash.global_position


## Viewmodel offset that puts the sight line of `id` on the screen centre.
func ads_offset(id: String) -> Vector3:
	var info: Dictionary = _models[id]
	return Vector3(0, -float(info.sight_y) * float(info.scale), -float(info.eye_z))


func update_pose(delta: float, aim: float, moving: bool, sprinting: bool, bob: float, block: float = 0.0) -> void:
	if _current.is_empty():
		return
	_tuck = move_toward(_tuck, block, delta * 5.0)
	_sway = _sway.lerp(Vector2.ZERO, minf(delta * 8.0, 1.0))
	_kick = move_toward(_kick, 0.0, delta * 0.6)
	# Targets are for the weapon; the arms carry it, so offset by its mount.
	var target: Vector3 = (HIP[_current] as Vector3).lerp(ads_offset(_current), aim) - (_models[_current].mount as Vector3)
	var bob_scale := (1.0 - aim * 0.8) * (1.0 if moving else 0.0)
	target += Vector3(sin(bob * 0.5) * 0.012, absf(sin(bob)) * -0.012, 0) * bob_scale
	target += Vector3(-_sway.x, _sway.y, _kick) * (1.0 - aim * 0.6)
	target.y -= _dip * 0.25 + _tilt * 0.02
	target.x -= _tilt * 0.03
	if sprinting:
		target += Vector3(-0.06, -0.04, 0.04)
	# Against a wall: pulled in to the chest, muzzle raised.
	target += Vector3(-0.03, -0.05, 0.2) * _tuck
	position = position.lerp(target, minf(delta * 18.0, 1.0))
	rotation.x = _kick * 2.5 * (1.0 - aim * 0.7) + _dip * -0.6 + _tilt * 0.25 + _tuck * 0.75
	rotation.z = (0.35 if sprinting else 0.0) + _sway.x * 2.0 * (1.0 - aim) + _tilt * 0.55
	# Angled slightly towards the crosshair at the hip, straight when aiming.
	rotation.y = lerpf(0.07, 0.0, aim)
	# Slide / bolt: snaps back on the shot, returns forward unless locked.
	_cycle = move_toward(_cycle, 0.0, delta * 22.0)
	var info: Dictionary = _models[_current]
	(info.cycler as Node3D).position.z = float(info.cycle_travel) * (1.0 if _locked else _cycle)
	_flash_time -= delta
	_flash.light_energy = 3.5 if _flash_time > 0.0 else 0.0
	_flash_mesh.visible = _flash_time > 0.0
	_update_casings(delta)


## Brass flies out of the port to the right and falls out of view.
func _eject() -> void:
	var info: Dictionary = _models[_current]
	var case := WeaponModels.casing()
	case.layers = 1 << (LAYER_VIEWMODEL - 1)
	add_child(case)
	case.position = (info.mount as Vector3) + (info.ejection as Vector3) * float(info.scale) + Vector3(0.01, 0, 0)
	case.rotation = Vector3(0, 0, PI / 2.0)
	var velocity := Vector3(randf_range(0.9, 1.3), randf_range(0.7, 1.0), randf_range(0.0, 0.3))
	_casings.append({"node": case, "velocity": velocity, "spin": Vector3(randf_range(-20, 20), randf_range(-20, 20), 15.0), "age": 0.0})
	if _casings.size() > MAX_CASINGS:
		(_casings.pop_front().node as Node3D).queue_free()


func _update_casings(delta: float) -> void:
	for entry: Dictionary in _casings:
		var node: Node3D = entry.node
		entry.velocity += Vector3.DOWN * 5.0 * delta
		node.position += (entry.velocity as Vector3) * delta
		node.rotation += (entry.spin as Vector3) * delta
		entry.age += delta
	while not _casings.is_empty() and float(_casings[0].age) > 0.6:
		(_casings.pop_front().node as Node3D).queue_free()


func _set_layer(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = 1 << (LAYER_VIEWMODEL - 1)
	for child in node.get_children():
		_set_layer(child)
