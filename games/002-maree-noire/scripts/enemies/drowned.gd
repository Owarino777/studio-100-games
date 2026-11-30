class_name Drowned
extends CharacterBody3D
## A Drowned: shambles towards the player along the navigation mesh, winds up
## before each swipe (telegraphed), flinches when hit, falls when killed.
## Collision shape 0 is the body, shape 1 the head (used by hitscan).

signal died(drowned: Drowned, headshot: bool)
signal damaged(drowned: Drowned, amount: float, headshot: bool)

const LAYER_ENEMY := 4
const HEAD_SHAPE := 1
const ATTACK_RANGE := 1.45
const HIT_RANGE := 1.9
const WINDUP := 0.55
const ATTACK_COOLDOWN := 1.1
const DAMAGE := 35.0
const GRAVITY := 14.0

var health := 150.0
var max_health := 150.0
var speed := 1.5
var target: Node3D
var dead := false

var _agent := NavigationAgent3D.new()
var _visual := Node3D.new()
var _torso: MeshInstance3D
var _arms: Array[Node3D] = []
var _skin: StandardMaterial3D
var _repath := 0.0
var _windup := -1.0
var _cooldown := 0.0
var _stagger := 0.0
var _walk := 0.0
var _groan := AudioStreamPlayer3D.new()
var _groan_timer := 0.0


func _ready() -> void:
	collision_layer = LAYER_ENEMY
	collision_mask = 1 | 2 | LAYER_ENEMY
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.5
	body_shape.shape = capsule
	body_shape.position = Vector3(0, 0.75, 0)
	add_child(body_shape)
	var head_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.19
	head_shape.shape = sphere
	head_shape.position = Vector3(0, 1.66, 0.04)
	add_child(head_shape)
	_agent.path_desired_distance = 0.6
	_agent.target_desired_distance = 1.0
	_agent.radius = 0.4
	add_child(_agent)
	_build_visual()
	_groan.stream = Sfx.get_stream("groan")
	_groan.unit_size = 4.0
	_groan.max_db = -2.0
	_groan.pitch_scale = randf_range(0.8, 1.15)
	add_child(_groan)
	_groan_timer = randf_range(0.5, 4.0)


func setup(round_health: float, walk_speed: float, chase: Node3D) -> void:
	health = round_health
	max_health = round_health
	speed = walk_speed
	target = chase


func take_hit(amount: float, headshot: bool, direction: Vector3) -> void:
	if dead:
		return
	health -= amount
	damaged.emit(self, amount, headshot)
	_stagger = 0.18 if not headshot else 0.3
	velocity += Vector3(direction.x, 0, direction.z).normalized() * (1.2 if headshot else 0.6)
	_flash()
	if health <= 0.0:
		_die(headshot, direction)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_stagger = maxf(_stagger - delta, 0.0)
	var to_target := Vector3.ZERO
	var distance := INF
	if is_instance_valid(target):
		to_target = target.global_position - global_position
		to_target.y = 0.0
		distance = to_target.length()
	var desired := Vector3.ZERO
	if _windup >= 0.0:
		_windup += delta
		if _windup >= WINDUP:
			_windup = -1.0
			_cooldown = ATTACK_COOLDOWN
			if distance <= HIT_RANGE and target.has_method("take_damage"):
				target.take_damage(DAMAGE, global_position)
	elif distance <= ATTACK_RANGE and _cooldown <= 0.0:
		_windup = 0.0
		_play_swing()
	elif is_instance_valid(target):
		_repath -= delta
		if _repath <= 0.0:
			_repath = 0.3
			_agent.target_position = target.global_position
		var next := _agent.get_next_path_position()
		var flat := next - global_position
		flat.y = 0.0
		if flat.length() < 0.05 or _agent.is_navigation_finished():
			flat = to_target
		desired = flat.normalized() * speed * (0.25 if _stagger > 0.0 else 1.0)
	var horizontal := Vector3(velocity.x, 0, velocity.z).lerp(desired, minf(delta * 6.0, 1.0))
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	if to_target.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(to_target.x, to_target.z), minf(delta * 5.0, 1.0))
	_animate(delta, horizontal.length())
	_groan_timer -= delta
	if _groan_timer <= 0.0:
		_groan_timer = randf_range(3.5, 8.0)
		_groan.play()


func _animate(delta: float, moving_speed: float) -> void:
	_walk += delta * (2.0 + moving_speed * 2.2)
	_visual.position.y = absf(sin(_walk)) * 0.05
	_visual.rotation.z = sin(_walk) * 0.06
	_visual.rotation.x = 0.12 + (0.25 if _stagger > 0.0 else 0.0)
	var reach := -1.35
	if _windup >= 0.0:
		reach = lerpf(-1.35, -2.6, _windup / WINDUP)
	elif _cooldown > ATTACK_COOLDOWN - 0.2:
		reach = -0.6
	for i in _arms.size():
		_arms[i].rotation.x = reach + sin(_walk + i * PI) * 0.15


func _die(headshot: bool, direction: Vector3) -> void:
	dead = true
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3.ZERO
	died.emit(self, headshot)
	var fall_axis := 1.0 if direction.dot(-global_transform.basis.z) > 0.0 else -1.0
	var tween := create_tween()
	tween.tween_property(_visual, "rotation:x", fall_axis * PI * 0.5, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_visual, "position:y", 0.15, 0.45)
	tween.tween_interval(3.5)
	tween.tween_property(_visual, "position:y", -0.6, 1.5)
	tween.tween_callback(queue_free)


func _flash() -> void:
	_skin.emission_energy_multiplier = 1.2
	var tween := create_tween()
	tween.tween_property(_skin, "emission_energy_multiplier", 0.0, 0.15)


func _play_swing() -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = Sfx.get_stream("swing")
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


## Silhouette built from primitives: soaked coat, pale head, sea-glow eyes,
## arms reaching forward.
func _build_visual() -> void:
	add_child(_visual)
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color(0.1, 0.13, 0.15)
	coat.roughness = 0.25
	_skin = StandardMaterial3D.new()
	_skin.albedo_color = Color(0.42, 0.5, 0.48)
	_skin.roughness = 0.4
	_skin.emission_enabled = true
	_skin.emission = Color(0.6, 0.9, 0.85)
	_skin.emission_energy_multiplier = 0.0
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(0.5, 1, 0.95)
	eye.emission_enabled = true
	eye.emission = Color(0.4, 1.0, 0.9)
	eye.emission_energy_multiplier = 4.0
	_torso = _part(CapsuleMesh.new(), coat, Vector3(0, 1.05, 0), Vector3(0.62, 0.46, 0.45))
	_part(CapsuleMesh.new(), coat, Vector3(-0.13, 0.38, 0), Vector3(0.22, 0.39, 0.22))
	_part(CapsuleMesh.new(), coat, Vector3(0.13, 0.38, 0), Vector3(0.22, 0.39, 0.22))
	var head := _part(SphereMesh.new(), _skin, Vector3(0, 1.64, 0.05), Vector3(0.25, 0.33, 0.28))
	head.rotation.z = randf_range(-0.25, 0.25)
	for side: float in [-1.0, 1.0]:
		_part(SphereMesh.new(), eye, Vector3(side * 0.07, 1.68, 0.21), Vector3(0.05, 0.035, 0.03))
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.3, 1.32, 0)
		_visual.add_child(shoulder)
		var arm := MeshInstance3D.new()
		arm.mesh = CapsuleMesh.new()
		arm.material_override = _skin
		arm.scale = Vector3(0.13, 0.32, 0.13)
		arm.position = Vector3(0, -0.3, 0)
		shoulder.add_child(arm)
		_arms.append(shoulder)


func _part(mesh: PrimitiveMesh, mat: Material, pos: Vector3, scale_vec: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	part.scale = scale_vec
	_visual.add_child(part)
	return part
