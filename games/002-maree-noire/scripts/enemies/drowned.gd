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
const BODY_SCENE := preload("res://assets/quaternius/drowned_body.scn")
const ANIMS := preload("res://assets/quaternius/drowned_anims.res")
const WALK_ANIM_SPEED := 1.1
## Wet skin above the collar, soaked coat below, darker towards the feet,
## algae flecks; `flash` lights the body up when hit.
const SKIN_SHADER := """shader_type spatial;
uniform vec3 skin : source_color = vec3(0.46, 0.53, 0.50);
uniform vec3 cloth : source_color = vec3(0.09, 0.11, 0.13);
uniform float waist = 0.85;
uniform float height = 1.8;
uniform float flash = 0.0;
varying vec3 p;
void vertex() { p = VERTEX; }
// Smooth value noise: blotchy bruises and dirt, no visible grid.
float hash(vec3 v) { return fract(sin(dot(v, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 v) {
	vec3 i = floor(v); vec3 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y);
	return mix(a, b, f.z);
}
void fragment() {
	float trousers = 1.0 - smoothstep(waist - 0.03, waist + 0.03, p.y);
	float blotch = noise(p * 7.0) * 0.6 + noise(p * 19.0) * 0.4;
	vec3 bruised = mix(skin, vec3(0.30, 0.34, 0.40), smoothstep(0.55, 0.8, blotch));
	vec3 c = mix(bruised, cloth * (0.8 + blotch * 0.4), trousers);
	// Soaked: darker towards the feet, slime streaks on the skin.
	c *= mix(0.6, 1.0, smoothstep(0.0, height * 0.45, p.y));
	c = mix(c, vec3(0.13, 0.19, 0.12), smoothstep(0.72, 0.9, noise(p * 11.0 + 3.0)) * 0.5);
	ALBEDO = c;
	ROUGHNESS = mix(0.48, 0.6, trousers) - smoothstep(0.6, 0.9, blotch) * 0.2;
	SPECULAR = 0.45;
	EMISSION = vec3(0.5, 0.9, 0.85) * flash;
}"""

var health := 150.0
var max_health := 150.0
var speed := 1.5
var target: Node3D
var dead := false

var _agent := NavigationAgent3D.new()
var _visual := Node3D.new()
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _head_bone := -1
var _head_shape: CollisionShape3D
var _skin: ShaderMaterial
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
	# Body stops below the hunched head (~1.3 m) so headshots are not eaten.
	capsule.radius = 0.32
	capsule.height = 1.15
	body_shape.shape = capsule
	body_shape.position = Vector3(0, 0.58, 0)
	add_child(body_shape)
	var head_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.19
	head_shape.shape = sphere
	head_shape.position = Vector3(0, 1.66, 0.04)
	add_child(head_shape)
	_head_shape = head_shape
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
		_groan.stream = Sfx.get_stream("groan")
		_groan.play()


func _animate(_delta: float, moving_speed: float) -> void:
	if _anim == null:
		return
	if _windup >= 0.0:
		_play("Zombie_Scratch")
	elif _stagger > 0.0:
		pass
	elif moving_speed > 0.2:
		_play("Zombie_Walk_Fwd", moving_speed / WALK_ANIM_SPEED)
	else:
		_play("Zombie_Idle")
	# The head hitbox follows the animated head bone.
	if _head_bone >= 0:
		var head_pose := _skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone)
		_head_shape.global_position = head_pose.origin + head_pose.basis.y.normalized() * 0.08


func _play(anim_name: String, speed_scale: float = 1.0) -> void:
	if _anim.current_animation != anim_name:
		_anim.play(anim_name, 0.2)
	_anim.speed_scale = clampf(speed_scale, 0.6, 2.2)


func _die(headshot: bool, _direction: Vector3) -> void:
	dead = true
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3.ZERO
	died.emit(self, headshot)
	if _anim != null:
		_anim.speed_scale = 1.0
		_anim.play("Death01", 0.1)
	var tween := create_tween()
	tween.tween_interval(4.0)
	tween.tween_property(_visual, "position:y", -0.8, 1.5)
	tween.tween_callback(queue_free)


func _flash() -> void:
	_skin.set_shader_parameter("flash", 1.0)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _skin.set_shader_parameter("flash", v), 1.0, 0.0, 0.15)
	if _anim != null and not dead:
		_anim.play("Hit_Head" if randf() < 0.5 else "Hit_Chest", 0.05)
		_anim.speed_scale = 1.6


func _play_swing() -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = Sfx.get_stream("swing")
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


## Rigged Quaternius mannequin (CC0) with the drowned skin shader, sea-glow
## eyes on the head bone and the baked animation subset.
func _build_visual() -> void:
	add_child(_visual)
	var body := BODY_SCENE.instantiate() as Node3D
	_visual.add_child(body)
	_skeleton = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bounds := AABB()
	_skin = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = SKIN_SHADER
	_skin.shader = shader
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _skin
		bounds = mesh.get_aabb()
	_skin.set_shader_parameter("height", bounds.end.y)
	_skin.set_shader_parameter("waist", bounds.end.y * 0.47)
	_skin.set_shader_parameter("skin", Color(0.40, 0.48, 0.46).lightened(randf_range(-0.08, 0.08)))
	for bone_name: String in ["head", "Head", "DEF-head", "mixamorig:Head"]:
		_head_bone = _skeleton.find_bone(bone_name)
		if _head_bone >= 0:
			break
	if _head_bone >= 0:
		var eyes := BoneAttachment3D.new()
		eyes.bone_idx = _head_bone
		_skeleton.add_child(eyes)
		var eye_mat := StandardMaterial3D.new()
		eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye_mat.albedo_color = Color(0.55, 1.0, 0.95)
		for side: float in [-1.0, 1.0]:
			var eye := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.018
			sphere.height = 0.03
			eye.mesh = sphere
			eye.material_override = eye_mat
			eye.position = Vector3(side * 0.035, 0.09, 0.095)
			eyes.add_child(eye)
	_anim = AnimationPlayer.new()
	body.add_child(_anim)
	_anim.root_node = NodePath("..")
	_anim.add_animation_library("", ANIMS)
	_anim.play("Zombie_Walk_Fwd")
	_anim.seek(randf() * 1.0)


func _part(mesh: PrimitiveMesh, mat: Material, pos: Vector3, scale_vec: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	part.scale = scale_vec
	_visual.add_child(part)
	return part
