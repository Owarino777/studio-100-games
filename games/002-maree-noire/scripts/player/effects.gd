class_name Effects
extends RefCounted
## Short-lived shot effects: tracers, wall impacts (sparks + scorch decal),
## and dark sea-water splashes on the Drowned.

const MAX_DECALS := 48
static var _decals: Array[Node3D] = []
static var _scorch: Texture2D
static var _tracer_mat: StandardMaterial3D
static var _burst_meshes: Dictionary = {}


static func tracer(root: Node, from: Vector3, to: Vector3) -> void:
	if _tracer_mat == null:
		_tracer_mat = StandardMaterial3D.new()
		_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tracer_mat.albedo_color = Color(1.0, 0.85, 0.55, 0.7)
		_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var length := from.distance_to(to)
	if length < 0.5:
		return
	var line := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.012, 0.012, length)
	line.mesh = box
	line.material_override = _tracer_mat
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(line)
	line.look_at_from_position(from.lerp(to, 0.5), to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	root.get_tree().create_timer(0.04).timeout.connect(line.queue_free)


static func impact(root: Node, at: Vector3, normal: Vector3) -> void:
	_burst(root, at, normal, Color(1.0, 0.7, 0.35), 10, 4.0, 0.25)
	if _scorch == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(0.02, 0.02, 0.02, 0.9))
		gradient.set_color(1, Color(0, 0, 0, 0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		_scorch = texture
	var decal := Decal.new()
	decal.texture_albedo = _scorch
	decal.size = Vector3(0.12, 0.1, 0.12)
	root.add_child(decal)
	decal.global_position = at
	if absf(normal.dot(Vector3.UP)) < 0.99:
		decal.look_at(at + normal, Vector3.UP)
		decal.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
	_decals.append(decal)
	while _decals.size() > MAX_DECALS:
		var old: Node3D = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()


static func flesh(root: Node, at: Vector3, normal: Vector3) -> void:
	_burst(root, at, normal, Color(0.05, 0.16, 0.17), 14, 2.5, 0.5)


static func _burst(root: Node, at: Vector3, normal: Vector3, color: Color, amount: int, speed: float, life: float) -> void:
	var particles := CPUParticles3D.new()
	particles.one_shot = true
	particles.emitting = false
	particles.amount = amount
	particles.lifetime = life
	particles.explosiveness = 1.0
	particles.direction = Vector3(0, 0, -1)
	particles.spread = 35.0
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0, -9.8, 0)
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.0
	if not _burst_meshes.has(color):
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.025, 0.025, 0.025)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = color.r > 0.5
		mat.emission = color
		mat.emission_energy_multiplier = 3.0
		mesh.material = mat
		_burst_meshes[color] = mesh
	particles.mesh = _burst_meshes[color]
	root.add_child(particles)
	particles.global_position = at + normal * 0.02
	if absf(normal.dot(Vector3.UP)) < 0.99:
		# -Z (emission direction) now points out of the surface.
		particles.look_at(at + normal, Vector3.UP)
	else:
		particles.direction = Vector3(0, 1, 0)
	particles.emitting = true
	root.get_tree().create_timer(life + 0.2).timeout.connect(particles.queue_free)
