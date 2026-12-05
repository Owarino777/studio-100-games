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
## Reload in progress: hand path keys, the magazine carried, 0..1 progress.
var _reload: Dictionary = {}
var _reload_t := 0.0
var _reload_tweens: Array[Tween] = []
## Real arms (Quaternius mannequin); the weapon sits in the right palm.
var arms: ArmsRig
## The carpenter's hammer used at the barricades, held low on the right;
## the weapon is lowered out of view while it works.
var _hammer := Node3D.new()
var _hammer_tween: Tween
var _lower := 0.0
var _busy := 0.0
const HAMMER_REST := Vector3(0.24, -0.36, -0.62)
const HAMMER_TILT := Vector3(0.25, 0.55, 0.45)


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
	_build_hammer()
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


## Weapon finish (Cosmetics): the held weapons get their own copies of the
## shared metal and wood, so the racks on the walls keep theirs.
var _finish_materials := {}


func apply_finish(finish: Dictionary) -> void:
	if finish.is_empty():
		return
	var palette: Dictionary = WeaponModels.palette()
	if _finish_materials.is_empty():
		for key: String in ["blued", "parkerized", "wood"]:
			_finish_materials[palette[key]] = (palette[key] as Material).duplicate()
		for info: Dictionary in _models.values():
			_remap(info.root as Node3D)
	var blued: StandardMaterial3D = _finish_materials[palette.blued]
	blued.albedo_color = finish.metal
	blued.roughness = finish.roughness
	blued.metallic = finish.metallic
	var frame: StandardMaterial3D = _finish_materials[palette.parkerized]
	frame.albedo_color = finish.frame
	var wood: ShaderMaterial = _finish_materials[palette.wood]
	var tint: Color = finish.wood
	wood.set_shader_parameter("light_wood", Color(0.32, 0.18, 0.09) * tint)
	wood.set_shader_parameter("dark_wood", Color(0.13, 0.065, 0.03) * tint)


func _remap(node: Node) -> void:
	var mesh := node as MeshInstance3D
	if mesh != null and _finish_materials.has(mesh.material_override):
		mesh.material_override = _finish_materials[mesh.material_override]
	for child in node.get_children():
		_remap(child)


func show_weapon(id: String) -> void:
	_cancel_reload()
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


## Reload as a hand does it: the left hand goes to the magazine well, the
## spent magazine drops out and falls, the hand fetches a fresh one from the
## belt below the frame and carries it up into the well, gives it a push,
## then returns to the fore-end. Nothing moves on its own (playtest 8: the
## new magazine "came back floating"). Shotgun: three shells, each carried
## from the belt to the loading port.
func play_reload(duration: float) -> void:
	_cancel_reload()
	var info: Dictionary = _models[_current]
	var mag: Node3D = info.mag
	var rest: Vector3 = info.mag_rest
	mag.position = rest
	mag.visible = not info.get("shell", false)
	var tilt := create_tween()
	tilt.tween_property(self, "_tilt", 1.0, duration * 0.15).set_trans(Tween.TRANS_SINE)
	tilt.tween_interval(duration * 0.65)
	tilt.tween_property(self, "_tilt", 0.0, duration * 0.2).set_trans(Tween.TRANS_SINE)
	_reload_tweens.append(tilt)
	# Path of the left hand, in this node's space.
	var well := to_local(_base_of(mag))
	var down := to_local(mag.get_parent().to_global(rest + (info.mag_drop as Vector3))) - to_local(mag.global_position)
	var home := _left_home(info, well)
	var belt := well + Vector3(-0.08, -0.55, 0.18)
	var keys: Array = []
	if info.get("shell", false):
		keys.append([0.0, home, false])
		var t := 0.12
		for k in 3:
			keys.append([t + 0.08, belt + Vector3(0, 0.25, 0), false])
			keys.append([t + 0.18, well + down * 1.4, true])
			keys.append([t + 0.24, well, true])
			t += 0.24
		keys.append([0.92, home, false])
	else:
		keys.append_array([[0.0, home, false], [0.14, well + down * 0.3, false], [0.34, belt, false],
			[0.56, well + down, true], [0.66, well, true], [0.7, well + Vector3(0, 0.012, 0), false],
			[0.88, home, false]])
		# The spent magazine is let go and falls out of the frame.
		var drop := create_tween()
		drop.tween_interval(duration * 0.15)
		drop.tween_property(mag, "position", rest + (info.mag_drop as Vector3) * 4.0, duration * 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		drop.tween_callback(func() -> void: mag.visible = false)
		_reload_tweens.append(drop)
	_reload = {"keys": keys, "mag": mag, "rest": rest, "offset": to_local(mag.global_position) - well,
		"support": info.has("support"), "shell": info.get("shell", false)}
	_reload_t = 0.0
	var clock := create_tween()
	clock.tween_property(self, "_reload_t", 1.0, duration)
	clock.tween_callback(_end_reload)
	_reload_tweens.append(clock)


## The magazine's floor plate (its lowest part): where the hand holds it.
func _base_of(mag: Node3D) -> Vector3:
	var lowest: Node3D = mag
	for child in mag.get_children():
		if child is MeshInstance3D and (lowest == mag or (child as Node3D).position.y < lowest.position.y):
			lowest = child
	return lowest.global_position


## Where the left hand rests: on the fore-end, or (pistol) under the grip.
func _left_home(info: Dictionary, well: Vector3) -> Vector3:
	if info.has("support"):
		return (info.mount as Vector3) + (info.support as Vector3) * float(info.scale)
	return well + Vector3(-0.03, -0.02, 0.02)


## Moves the left hand along the reload path; the new magazine (or shell)
## is drawn in the hand while it is carried.
func _update_reload() -> void:
	if _reload.is_empty():
		return
	var keys: Array = _reload.keys
	var i := 0
	while i < keys.size() - 2 and _reload_t > float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[mini(i + 1, keys.size() - 1)]
	var span := maxf(float(b[0]) - float(a[0]), 0.001)
	var u := smoothstep(0.0, 1.0, clampf((_reload_t - float(a[0])) / span, 0.0, 1.0))
	var hand := (a[1] as Vector3).lerp(b[1], u)
	arms.reach_left(hand)
	var mag: Node3D = _reload.mag
	if b[2] and _reload_t > float(a[0]):
		mag.visible = true
		mag.global_position = to_global(hand + (_reload.offset as Vector3))
	elif a[2] and not b[2]:
		# Seated: the magazine stays in the well (a shell goes in), the hand leaves it.
		mag.position = _reload.rest
		mag.visible = not _reload.shell


func _end_reload() -> void:
	if _reload.is_empty():
		return
	var mag: Node3D = _reload.mag
	mag.position = _reload.rest
	mag.visible = not _reload.shell
	_reload = {}
	_locked = false
	var info: Dictionary = _models[_current]
	if info.has("support"):
		arms.reach_left((info.mount as Vector3) + (info.support as Vector3) * float(info.scale))
	else:
		arms.reset_left()


## A weapon switch mid-reload: the magazine goes back where it belongs.
func _cancel_reload() -> void:
	for tween in _reload_tweens:
		if tween.is_valid():
			tween.kill()
	_reload_tweens.clear()
	_tilt = 0.0
	if not _reload.is_empty():
		var mag: Node3D = _reload.mag
		mag.position = _reload.rest
		mag.visible = not _reload.shell
		_reload = {}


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
	_busy = maxf(_busy - delta, 0.0)
	_lower = move_toward(_lower, 1.0 if _busy > 0.0 else 0.0, delta * 6.0)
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
	# Both hands busy with the hammer and plank: the weapon drops away.
	target += Vector3(0.02, -0.3, 0.1) * _lower
	position = position.lerp(target, minf(delta * 18.0, 1.0))
	rotation.x = _kick * 2.5 * (1.0 - aim * 0.7) + _dip * -0.6 + _tilt * 0.25 + _tuck * 0.75 - _lower * 0.5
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
	_update_reload()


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


## Wooden handle and a dark steel head; the pivot is the hand, off screen.
func _build_hammer() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.24, 0.14)
	wood.roughness = 0.75
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.42, 0.42, 0.44)
	steel.metallic = 0.5
	steel.roughness = 0.45
	# Handle, head, striking face and the split claw behind.
	for spec: Array in [[Vector3(0.022, 0.28, 0.018), Vector3(0, 0.14, 0), wood],
			[Vector3(0.026, 0.03, 0.075), Vector3(0, 0.285, -0.01), steel],
			[Vector3(0.022, 0.022, 0.025), Vector3(0, 0.285, -0.055), steel],
			[Vector3(0.024, 0.016, 0.05), Vector3(0, 0.29, 0.045), steel]]:
		var part := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = spec[0]
		part.mesh = box
		part.position = spec[1]
		part.material_override = spec[2]
		_hammer.add_child(part)
	_set_layer(_hammer)
	_hammer.visible = false
	_hammer.position = HAMMER_REST + Vector3(0, -0.3, 0)
	get_parent().add_child.call_deferred(_hammer)


## Nails one plank: the weapon drops out of view, the hammer comes up and
## strikes at each time of `blows` (seconds from now), then goes away.
func hammer(blows: Array[float]) -> void:
	if _hammer_tween != null and _hammer_tween.is_valid():
		_hammer_tween.kill()
	var last: float = blows[blows.size() - 1]
	_busy = last + 0.3
	_hammer.visible = true
	_hammer.position = HAMMER_REST + Vector3(0, -0.3, 0)
	_hammer.rotation = HAMMER_TILT
	_hammer_tween = create_tween()
	_hammer_tween.tween_property(_hammer, "position", HAMMER_REST, 0.12).set_ease(Tween.EASE_OUT)
	var t := 0.12
	for blow: float in blows:
		var up := maxf(blow - 0.16 - t, 0.04)
		_hammer_tween.tween_property(_hammer, "rotation:x", HAMMER_TILT.x + 0.8, up).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_hammer_tween.tween_property(_hammer, "rotation:x", HAMMER_TILT.x - 0.6, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		# The rebound off the nail head.
		_hammer_tween.tween_property(_hammer, "rotation:x", HAMMER_TILT.x - 0.4, 0.06)
		t = blow + 0.06
	_hammer_tween.tween_property(_hammer, "position", HAMMER_REST + Vector3(0, -0.3, 0), 0.2).set_ease(Tween.EASE_IN)
	_hammer_tween.tween_callback(func() -> void: _hammer.visible = false)


func is_hammering() -> bool:
	return _busy > 0.0


func _set_layer(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = 1 << (LAYER_VIEWMODEL - 1)
	for child in node.get_children():
		_set_layer(child)
