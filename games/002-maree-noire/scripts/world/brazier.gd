class_name Brazier
extends Node3D
## A fire burning in a cut-down oil drum (Poly Haven "barrel_stove", CC0):
## the fires Job Le Bihan keeps up in the evacuated village (docs/STORY.md). Flames and
## embers are particles; the light flickers (two slow sines and a little
## noise, never strobing: photosensitivity). Also a bare flame for
## hurricane lanterns (`small`). A fire can start cold (`set_lit(false)`):
## grey ashes, no light, and be lit again (JobQuest).

const STOVE := "barrel_stove"

var light := OmniLight3D.new()
var small := false
var _base := 2.2
var _t := 0.0
var _seed := 0.0
var lit := true
var _flames_node: CPUParticles3D
var _embers_node: CPUParticles3D
var _smoke_node: CPUParticles3D
var _glow: StandardMaterial3D


func setup(arena: StationArena, at: Vector3, lantern: bool = false) -> void:
	small = lantern
	_seed = at.x * 1.7 + at.z * 0.3
	add_to_group("lanterns" if small else "fires")
	arena.add_child(self)
	global_position = at
	var top := 0.25
	if not small:
		QuayZone.model(arena, STOVE, at, Basis.IDENTITY, true)
		top = 0.86
		# A bed of glowing embers and charred wood inside the drum.
		var bed := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.27
		disc.bottom_radius = 0.27
		disc.height = 0.06
		bed.mesh = disc
		var glow := StandardMaterial3D.new()
		_glow = glow
		glow.albedo_color = Color(0.08, 0.03, 0.02)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.35, 0.08)
		glow.emission_energy_multiplier = 1.6
		glow.roughness = 0.9
		bed.material_override = glow
		bed.position = Vector3(0, top - 0.14, 0)
		add_child(bed)
		# Charred logs, round and black, sunk in the embers below the rim.
		var char := StandardMaterial3D.new()
		char.albedo_color = Color(0.02, 0.018, 0.016)
		char.roughness = 1.0
		for k in 3:
			var log := MeshInstance3D.new()
			var round_log := CylinderMesh.new()
			round_log.top_radius = 0.035
			round_log.bottom_radius = 0.04
			round_log.height = 0.4
			round_log.radial_segments = 8
			log.mesh = round_log
			log.material_override = char
			log.position = Vector3(0, top - 0.11 + k * 0.025, 0)
			log.rotation = Vector3(0, k * 1.05, PI / 2.0 - 0.1)
			add_child(log)
	light.light_color = Color(1.0, 0.55, 0.22) if not small else Color(1.0, 0.7, 0.36)
	_base = 2.4 if not small else 0.7
	light.light_energy = _base
	light.omni_range = 9.0 if not small else 3.5
	light.omni_attenuation = 1.4
	light.light_volumetric_fog_energy = 0.8
	light.position = Vector3(0, top + (0.5 if not small else 0.05), 0)
	# Not in arena.lamps: those are the lamps the quality presets give
	# shadows to; a fire's light stays shadowless (cost).
	add_child(light)
	_flames_node = _flames(top)
	add_child(_flames_node)
	if not small:
		_embers_node = _embers(top)
		add_child(_embers_node)
		_smoke_node = _smoke(top)
		add_child(_smoke_node)


## Cold: grey ashes and no light (a thin wisp of smoke still rises from a
## drum). Lit again: the flames catch and the light swells over a second.
func set_lit(on: bool) -> void:
	if on == lit:
		return
	lit = on
	_flames_node.emitting = on
	light.visible = on
	if _embers_node != null:
		_embers_node.emitting = on
		_smoke_node.amount = 10 if on else 4
	if _glow != null:
		_glow.emission_enabled = on
		_glow.albedo_color = Color(0.08, 0.03, 0.02) if on else Color(0.2, 0.19, 0.18)
	if on and is_inside_tree():
		var full := _base
		_base = 0.0
		create_tween().tween_property(self, "_base", full, 1.2).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not lit:
		return
	_t += delta
	var f := 0.82 + 0.1 * sin(_t * 7.3 + _seed) + 0.06 * sin(_t * 13.1 + _seed * 2.0) + 0.04 * sin(_t * 23.0)
	light.light_energy = _base * f


func _flames(top: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 40 if not small else 6
	p.lifetime = 0.55 if not small else 0.45
	p.position = Vector3(0, top - 0.05, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.2 if not small else 0.012
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 1.2, 0) if not small else Vector3(0, 0.15, 0)
	p.initial_velocity_min = 0.4 if not small else 0.03
	p.initial_velocity_max = 0.9 if not small else 0.06
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.6))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.62, 0.22, 0.9), Color(0.95, 0.32, 0.06, 0.7), Color(0.5, 0.08, 0.02, 0.0)])
	p.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.26, 0.36) if not small else Vector2(0.03, 0.06)
	quad.material = _flame_material()
	p.mesh = quad
	return p


func _embers(top: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 2.6
	p.position = Vector3(0, top, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.2
	p.direction = Vector3.UP
	p.spread = 35.0
	p.gravity = Vector3(0.5, 0.6, 0.2)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.6, 0.2, 1.0))
	ramp.set_color(1, Color(1.0, 0.3, 0.05, 0.0))
	p.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.025, 0.025)
	quad.material = _flame_material()
	p.mesh = quad
	return p


## Grey smoke rising slowly from the drum and drifting with the wind.
func _smoke(top: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 10
	p.lifetime = 4.0
	p.position = Vector3(0, top + 0.3, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	p.direction = Vector3.UP
	p.spread = 10.0
	p.gravity = Vector3(0.35, 0.25, 0.1)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.7
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(1.0, 1.6))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	ramp.colors = PackedColorArray([Color(0.16, 0.15, 0.14, 0.0), Color(0.16, 0.15, 0.14, 0.35), Color(0.2, 0.2, 0.2, 0.0)])
	p.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	var mat := _flame_material().duplicate() as StandardMaterial3D
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.albedo_color = Color(1, 1, 1)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	quad.material = mat
	p.mesh = quad
	return p


static var _flame_mat: StandardMaterial3D


## Additive, unshaded, camera-facing; a soft radial falloff drawn once.
static func _flame_material() -> StandardMaterial3D:
	if _flame_mat != null:
		return _flame_mat
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var u := (x + 0.5) / size * 2.0 - 1.0
			var v := (y + 0.5) / size * 2.0 - 1.0
			# Tear-drop: narrower at the top (v < 0).
			var w := 1.0 - clampf(sqrt(u * u / pow(0.55 + 0.45 * (v + 1.0) / 2.0, 2.0) + v * v), 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, w * w))
	_flame_mat = StandardMaterial3D.new()
	_flame_mat.albedo_texture = ImageTexture.create_from_image(image)
	_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame_mat.vertex_color_use_as_albedo = true
	_flame_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_flame_mat.albedo_color = Color(1.3, 1.3, 1.3)
	return _flame_mat
