class_name Drowned
extends CharacterBody3D
## A Drowned: shambles towards the player along the navigation mesh, winds up
## before each swipe (telegraphed), flinches when hit, falls when killed.
## Collision shape 0 is the body, shape 1 the head (used by hitscan).

signal died(drowned: Drowned, headshot: bool)
signal damaged(drowned: Drowned, amount: float, headshot: bool)
## Not getting any nearer for STUCK_STRIKES checks in a row although its
## path goes on (RoundDirector moves it to a hidden entry and logs where).
signal stuck(drowned: Drowned)

const LAYER_ENEMY := 4
const HEAD_SHAPE := 1
const ATTACK_RANGE := 1.45
const HIT_RANGE := 1.9
const WINDUP := 0.55
const ATTACK_COOLDOWN := 1.1
## A blow lands only on someone at about the same height, with no wall
## or floor between (playtest 17: hits through the lighthouse's stair).
const REACH_HEIGHT := 1.3
const STUCK_CHECK := 2.5
const STUCK_MOVE := 0.6
const STUCK_STRIKES := 3
const DAMAGE := 35.0
const GRAVITY := 14.0
const BODY_SCENE := preload("res://assets/quaternius/drowned_body.scn")
const ANIMS := preload("res://assets/quaternius/drowned_anims.res")
const WALK_ANIM_SPEED := 1.1
## Corpses collide with the world only (not the player, nor each other).
const LAYER_CORPSE := 16
## Ragdoll: bone -> [bone where its segment ends ("" = head), capsule radius].
const RAGDOLL := {
	"pelvis": ["spine_02", 0.14], "spine_02": ["neck_01", 0.15], "Head": ["", 0.11],
	"upperarm_l": ["lowerarm_l", 0.06], "lowerarm_l": ["hand_l", 0.05],
	"upperarm_r": ["lowerarm_r", 0.06], "lowerarm_r": ["hand_r", 0.05],
	"thigh_l": ["calf_l", 0.08], "calf_l": ["foot_l", 0.06],
	"thigh_r": ["calf_r", 0.08], "calf_r": ["foot_r", 0.06],
}
const RAGDOLL_PUSH := 22.0
const CORPSE_REST := 3.0
const CORPSE_SINK := 2.5
## One material shared by every Drowned (compiled once); each body's outfit
## comes from instance uniforms. Regions use the bind-pose position baked in
## CUSTOM0 (arms along X, feet at y = 0), so clothes stay put on a ragdoll.
const SKIN_SHADER := """shader_type spatial;
instance uniform vec3 skin_tint : source_color = vec3(0.40, 0.48, 0.46);
instance uniform vec3 top_col : source_color = vec3(0.6, 0.45, 0.1);
instance uniform vec3 bottom_col : source_color = vec3(0.08, 0.09, 0.12);
instance uniform float coat_bottom = 0.92;
instance uniform float sleeve_end = 0.68;
instance uniform float boot_top = 0.12;
instance uniform float stripes = 0.0;
instance uniform float gloss = 0.0;
instance uniform float seed = 0.0;
instance uniform float flash = 0.0;
varying vec3 rest;
void vertex() { rest = CUSTOM0.xyz; }
float hash(vec3 v) { return fract(sin(dot(v, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 v) {
	vec3 i = floor(v); vec3 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y);
	return mix(a, b, f.z);
}
void fragment() {
	vec3 rn = rest + vec3(seed * 13.7);
	float ax = abs(rest.x);
	float n1 = noise(rn * 7.0) * 0.6 + noise(rn * 19.0) * 0.4;
	// Skin: bruised, sunken eye sockets and a gaping mouth.
	vec3 skin = mix(skin_tint, vec3(0.30, 0.34, 0.40), smoothstep(0.55, 0.8, n1));
	float sockets = 1.0 - smoothstep(0.018, 0.045, length(vec3(ax, rest.y, rest.z) - vec3(0.035, 1.659, 0.10)));
	float mouth = (1.0 - smoothstep(0.006, 0.014, abs(rest.y - 1.585))) * (1.0 - smoothstep(0.022, 0.036, ax)) * step(0.05, rest.z);
	skin = mix(skin, vec3(0.04, 0.05, 0.05), max(sockets * 0.85, mouth * 0.9));
	// Garments: torso and legs below the collar, sleeves along the arms.
	float arm = smoothstep(0.17, 0.22, ax) * step(1.25, rest.y);
	float hem = coat_bottom + (noise(rn * 14.0) - 0.5) * 0.07;
	// Collar: low at the neck, up over the shoulders.
	float collar = mix(1.45, 1.53, smoothstep(0.07, 0.12, ax));
	float torso = step(hem, rest.y) * (1.0 - smoothstep(collar - 0.015, collar, rest.y)) * (1.0 - arm);
	float sleeve = arm * (1.0 - smoothstep(sleeve_end - 0.01, sleeve_end + 0.01, ax + (noise(rn * 20.0) - 0.5) * 0.04));
	float top = max(torso, sleeve);
	float bottom = step(rest.y, 0.95) * (1.0 - arm) * (1.0 - top);
	float boot = step(rest.y, boot_top + (noise(rn * 10.0) - 0.5) * 0.03);
	float holes = smoothstep(0.78, 0.82, noise(rn * 6.0 + 11.0));
	float cloth = max(max(top, bottom) * (1.0 - holes), boot);
	vec3 top_c = top_col;
	if (stripes > 0.5) {
		float along = mix(rest.y, ax, arm);
		top_c = mix(vec3(0.70, 0.68, 0.60), vec3(0.06, 0.09, 0.20), step(0.5, fract(along * 14.0)));
	}
	vec3 garment = mix(bottom_col, top_c, top) * (0.72 + n1 * 0.45);
	vec3 c = mix(skin, garment, cloth);
	c = mix(c, vec3(0.035, 0.035, 0.04), boot);
	// Soaked from the feet up, algae caught in the folds.
	float wet = 1.0 - smoothstep(0.0, 1.1, rest.y);
	c *= mix(1.0, 0.55, wet);
	float algae = smoothstep(0.7, 0.9, noise(rn * 11.0 + 3.0)) * (0.3 + wet * 0.7);
	c = mix(c, vec3(0.10, 0.15, 0.07), algae * 0.6);
	ALBEDO = c;
	float rough = mix(0.5 - smoothstep(0.6, 0.9, n1) * 0.15, mix(0.85, 0.28, gloss * top), cloth);
	rough = mix(rough, 0.25, boot) - wet * 0.25;
	ROUGHNESS = clamp(rough, 0.08, 1.0);
	SPECULAR = 0.5;
	// Cheap fabric and skin relief: bump from screen-space derivatives.
	float h = noise(rn * mix(24.0, 30.0, cloth)) + holes * 0.5;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * mix(0.003, 0.01, cloth));
	EMISSION = vec3(0.5, 0.9, 0.85) * flash;
}"""
## 1974 Breton coast outfits: [weight, top, bottom, coat_bottom, sleeve_end,
## boot_top, stripes, gloss, hat]. Heights are rest-pose metres.
const OUTFITS := {
	"marin": [35, Color(0.62, 0.45, 0.08), Color(0.08, 0.09, 0.12), 0.5, 0.69, 0.36, 0.0, 1.0, "suroit"],
	"technicien": [25, Color(0.12, 0.20, 0.33), Color(0.12, 0.20, 0.33), 0.0, 0.58, 0.14, 0.0, 0.0, ""],
	"mariniere": [20, Color.WHITE, Color(0.26, 0.22, 0.16), 0.9, 0.5, 0.11, 1.0, 0.0, ""],
	"pull": [20, Color(0.15, 0.18, 0.16), Color(0.10, 0.10, 0.10), 0.86, 0.68, 0.36, 0.0, 0.0, "bonnet"],
}

var health := 150.0
var max_health := 150.0
var speed := 1.5
## Seconds left walking slowly: near one of Job's fires (JobQuest).
var fire_slow := 0.0
var target: Node3D
## Every player this Drowned may go for (the game's list, shared): it picks
## its prey by Targeting.choose and looks again twice a second.
var targets: Array = []
var _rethink := 0.0
## Boarded breaches that hold this Drowned back until torn open.
var barricades: Array[Barricade] = []
var _tearing := -1.0
var dead := false
var ragdoll: PhysicalBoneSimulator3D

var _agent := NavigationAgent3D.new()
var _visual := Node3D.new()
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _head_bone := -1
var _head_shape: CollisionShape3D
var _meshes: Array[MeshInstance3D] = []
var _eye_mat: StandardMaterial3D
## The quest's "marked" Drowned: red eyes, tougher.
var marked := false
## The Guardian of the Fosse (boss): bigger, tougher, hits harder and further.
var guardian := false
var _hit_scale := 1.0
var _reach_scale := 1.0
var _head_mount: BoneAttachment3D
var _body_shape: CollisionShape3D
var outfit := ""
## Tools and tests can force the next outfit ("" = random).
static var force_outfit := ""
static var _shared_skin: ShaderMaterial
static var _hat_materials := {}
var _repath := 0.0
var _windup := -1.0
var _cooldown := 0.0
var _stagger := 0.0
var _walk := 0.0
var _groan := AudioStreamPlayer3D.new()
var _groan_timer := 0.0
var _stuck_timer := 0.0
var _stuck_from := Vector3.ZERO
var _stuck_strikes := 0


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
	_body_shape = body_shape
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


func setup(round_health: float, walk_speed: float, players: Array) -> void:
	health = round_health
	max_health = round_health
	speed = walk_speed
	targets = players
	_choose_target()


## Stand still and chase nobody (tests and capture tools).
func hold() -> void:
	targets = []
	target = null


func _choose_target() -> void:
	var positions: Array[Vector3] = []
	var standing: Array[bool] = []
	for p: Variant in targets:
		var valid := is_instance_valid(p)
		positions.append((p as Node3D).global_position if valid and (p as Node3D).is_inside_tree() else Vector3.ZERO)
		standing.append(valid and (p as Node3D).is_inside_tree() and bool(p.get("alive")))
	var i := Targeting.choose(global_position if is_inside_tree() else Vector3.ZERO, positions, standing, targets.find(target))
	target = targets[i] if i >= 0 else null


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
	else:
		# Playtest: the knockback clip made them fall at every headshot.
		# A short jolt backwards reads as a hit without knocking them down.
		var jolt := create_tween()
		jolt.tween_property(_visual, "rotation:x", -0.15 if headshot else -0.07, 0.06)
		jolt.tween_property(_visual, "rotation:x", 0.0, 0.25).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_stagger = maxf(_stagger - delta, 0.0)
	fire_slow = maxf(fire_slow - delta, 0.0)
	if not targets.is_empty():
		_rethink -= delta
		if _rethink <= 0.0:
			_rethink = Targeting.RETHINK
			_choose_target()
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
			if distance <= HIT_RANGE * _reach_scale and target.has_method("take_damage") and can_strike():
				target.take_damage(DAMAGE * _hit_scale, global_position)
	elif distance <= ATTACK_RANGE * _reach_scale and _cooldown <= 0.0 and can_strike():
		_windup = 0.0
		_play_swing()
	elif _held_by() != null:
		# At a boarded breach: stand and rip the planks off one by one.
		var barricade := _held_by()
		to_target = -barricade.outward
		_tearing = maxf(_tearing, 0.0) + delta
		if _tearing >= Barricade.TEAR_TIME:
			_tearing = 0.0
			barricade.tear()
			_play_sound("tear")
			get_tree().call_group("sound_cues", "sound_cue", "Planche arrachée", barricade.global_position)
	elif is_instance_valid(target):
		_tearing = -1.0
		_repath -= delta
		if _repath <= 0.0:
			_repath = 0.3
			_agent.target_position = target.global_position
		var next := _agent.get_next_path_position()
		var flat := next - global_position
		flat.y = 0.0
		if flat.length() < 0.05 or _agent.is_navigation_finished():
			flat = to_target
		desired = flat.normalized() * speed * (0.25 if _stagger > 0.0 else 1.0) * (JobQuest.FIRE_SLOW if fire_slow > 0.0 else 1.0)
		_watch_progress(delta, distance)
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
		get_tree().call_group("sound_cues", "sound_cue", "Gardien" if guardian else "Grognement", global_position, true, Hud.GROAN_REACH)


## The target is at arm's height and nothing solid stands between.
func can_strike() -> bool:
	if not is_instance_valid(target) or not is_inside_tree():
		return false
	if absf(target.global_position.y - global_position.y) > REACH_HEIGHT:
		return false
	var from := global_position + Vector3(0, 1.3, 0)
	var to := target.global_position + Vector3(0, 1.2, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, to, StationArena.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Chasing but not getting anywhere while the path goes on: stuck on a
## corner or a prop. (A target out of reach ends the path: not stuck.)
func _watch_progress(delta: float, distance: float) -> void:
	_stuck_timer += delta
	if _stuck_timer < STUCK_CHECK:
		return
	_stuck_timer = 0.0
	var moved := Vector2(global_position.x - _stuck_from.x, global_position.z - _stuck_from.z).length()
	_stuck_from = global_position
	if moved < STUCK_MOVE and distance > ATTACK_RANGE * 2.0 and speed > 0.3 and not _agent.is_navigation_finished():
		_stuck_strikes += 1
		if _stuck_strikes >= STUCK_STRIKES:
			_stuck_strikes = 0
			stuck.emit(self)
	else:
		_stuck_strikes = 0


func _animate(_delta: float, moving_speed: float) -> void:
	if _anim == null:
		return
	if _windup >= 0.0 or _tearing >= 0.0:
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


func _die(headshot: bool, direction: Vector3) -> void:
	dead = true
	collision_layer = 0
	collision_mask = 0
	died.emit(self, headshot)
	if _skeleton != null and _skeleton.find_bone("pelvis") >= 0:
		_start_ragdoll(headshot, direction)
		return
	# Fallback for a skeleton without the expected bones: canned animation.
	if _anim != null:
		_anim.speed_scale = 1.0
		_anim.play("Death01", 0.1)
	var tween := create_tween()
	tween.tween_interval(4.0)
	tween.tween_property(_visual, "position:y", -0.8, 1.5)
	tween.tween_callback(queue_free)


## Physical death (what shooters do instead of one canned fall): the body
## keeps its momentum, takes the bullet's push on the hit part, and crumples
## against the ground. Built only on death, so the living cost nothing.
func _start_ragdoll(headshot: bool, direction: Vector3) -> void:
	_anim.pause()
	var carried := velocity
	velocity = Vector3.ZERO
	ragdoll = PhysicalBoneSimulator3D.new()
	_skeleton.add_child(ragdoll)
	var parts := {}
	for bone_name: String in RAGDOLL:
		var spec: Array = RAGDOLL[bone_name]
		var part := _ragdoll_bone(bone_name, spec[0], spec[1])
		ragdoll.add_child(part)
		parts[bone_name] = part
	ragdoll.physical_bones_start_simulation()
	await get_tree().physics_frame
	if not is_instance_valid(ragdoll):
		return
	var push := Vector3(direction.x, 0.0, direction.z).normalized() + Vector3.UP * 0.15
	for part: PhysicalBone3D in parts.values():
		part.linear_velocity = carried
	var hit_part: PhysicalBone3D = parts["Head" if headshot else "spine_02"]
	hit_part.apply_central_impulse(push * (RAGDOLL_PUSH * (1.4 if headshot else 1.0)))
	# A tween bound to this node pauses with the game and dies with the scene.
	var tween := create_tween()
	tween.tween_interval(CORPSE_REST)
	tween.tween_callback(_sink.bind(parts.values()))
	tween.tween_interval(CORPSE_SINK)
	tween.tween_callback(queue_free)


## Back to the sea: the body stops colliding and slowly sinks.
func _sink(parts: Array) -> void:
	for part: PhysicalBone3D in parts:
		part.collision_mask = 0
		part.gravity_scale = 0.15
		part.linear_damp = 6.0


func _ragdoll_bone(bone_name: String, child_name: String, radius: float) -> PhysicalBone3D:
	var bone := _skeleton.find_bone(bone_name)
	# Segment from this bone to the end bone, in this bone's local frame.
	var to_child := Vector3(0, 0.2, 0)
	if not child_name.is_empty():
		var child := _skeleton.find_bone(child_name)
		to_child = _skeleton.get_bone_global_rest(bone).affine_inverse() * _skeleton.get_bone_global_rest(child).origin
	var half := to_child.length() * 0.5
	# Same layout as Godot's "Create physical skeleton": the body looks along
	# the segment, centred on it; the joint sits back at the bone's origin.
	var up := Vector3.UP if not Vector3.UP.cross(to_child).is_zero_approx() else Vector3.BACK
	var body := Transform3D(Basis.looking_at(to_child, up), Vector3.ZERO)
	body.origin = body.basis * Vector3(0, 0, -half)
	var part := PhysicalBone3D.new()
	part.bone_name = bone_name
	part.body_offset = body
	part.joint_offset = Transform3D(Basis(), Vector3(0, 0, half))
	part.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
	part.set("joint_constraints/swing_span", 50.0)
	part.set("joint_constraints/twist_span", 25.0)
	part.collision_layer = LAYER_CORPSE
	part.collision_mask = 1
	part.mass = 6.0 if bone_name in ["pelvis", "spine_02"] else 2.5
	part.friction = 0.9
	part.angular_damp = 3.0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = maxf(half * 2.0 + radius, radius * 2.0)
	shape.shape = capsule
	# Capsules stand along Y: lay them along the body's Z (the segment).
	shape.rotation = Vector3(PI / 2.0, 0, 0)
	part.add_child(shape)
	return part


func _flash() -> void:
	var tween := create_tween()
	tween.tween_method(_set_flash, 1.0, 0.0, 0.15)


func _set_flash(value: float) -> void:
	for mesh in _meshes:
		mesh.set_instance_shader_parameter("flash", value)


## Secret quest: eyes like the red lighthouse, tougher, a faint red glow.
## The Guardian of the Fosse: the station's hard-hat diver, who went down
## into the Fosse and came back up. Half as tall again, many times tougher,
## a heavy blow with a long reach, a brass helmet with a glowing port.
func make_guardian(health_scale: float) -> void:
	guardian = true
	health *= health_scale
	max_health *= health_scale
	_hit_scale = 1.9
	_reach_scale = 1.45
	var size := 1.55
	_visual.scale = Vector3.ONE * size
	var capsule := _body_shape.shape as CapsuleShape3D
	capsule.radius = 0.32 * size
	capsule.height = 1.15 * size
	_body_shape.position = Vector3(0, 0.58 * size, 0)
	(_head_shape.shape as SphereShape3D).radius = 0.19 * size
	_head_shape.position = Vector3(0, 1.66 * size, 0.04 * size)
	_agent.radius = 0.5
	# Rubberised canvas diving dress, wet, heavy boots.
	for mesh in _meshes:
		mesh.set_instance_shader_parameter("top_col", Color(0.22, 0.19, 0.14))
		mesh.set_instance_shader_parameter("bottom_col", Color(0.2, 0.17, 0.13))
		mesh.set_instance_shader_parameter("coat_bottom", 0.0)
		mesh.set_instance_shader_parameter("sleeve_end", 0.66)
		mesh.set_instance_shader_parameter("boot_top", 0.3)
		mesh.set_instance_shader_parameter("stripes", 0.0)
		mesh.set_instance_shader_parameter("gloss", 0.6)
	if _eye_mat != null:
		_eye_mat.albedo_color = Color(0.3, 1.0, 0.7)
	if _head_mount != null:
		for child in _head_mount.get_children():
			if child is MeshInstance3D and not (child as MeshInstance3D).mesh is SphereMesh:
				child.queue_free()
		_diving_helmet(_head_mount)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.3, 1.0, 0.7)
	glow.light_energy = 1.6
	glow.omni_range = 4.0
	glow.position = Vector3(0, 1.7 * size, 0.4)
	add_child(glow)
	_groan.pitch_scale = 0.6
	_groan.unit_size = 8.0


func _diving_helmet(head: BoneAttachment3D) -> void:
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.55, 0.4, 0.18)
	brass.metallic = 0.9
	brass.roughness = 0.45
	var port := StandardMaterial3D.new()
	port.albedo_color = Color(0.05, 0.2, 0.15)
	port.emission_enabled = true
	port.emission = Color(0.3, 1.0, 0.7)
	port.emission_energy_multiplier = 2.0
	var dome := SphereMesh.new()
	dome.radius = 0.17
	dome.height = 0.34
	_part_on(head, dome, brass, Vector3(0, 0.08, 0.01), Vector3.ONE)
	var collar := CylinderMesh.new()
	collar.top_radius = 0.15
	collar.bottom_radius = 0.22
	collar.height = 0.1
	_part_on(head, collar, brass, Vector3(0, -0.07, 0.0), Vector3.ONE)
	var front := CylinderMesh.new()
	front.top_radius = 0.075
	front.bottom_radius = 0.075
	front.height = 0.05
	var face := _part_on(head, front, port, Vector3(0, 0.08, 0.17), Vector3.ONE)
	face.rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var round_port := _part_on(head, front, port, Vector3(side * 0.16, 0.09, 0.02), Vector3(0.6, 1.0, 0.6))
		round_port.rotation.z = PI / 2.0


func _part_on(parent: Node3D, mesh: PrimitiveMesh, mat: Material, pos: Vector3, scale_vec: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	part.scale = scale_vec
	parent.add_child(part)
	return part


func make_marked(health_scale: float) -> void:
	marked = true
	health *= health_scale
	max_health *= health_scale
	_visual.scale *= 1.1
	if _eye_mat != null:
		_eye_mat.albedo_color = Color(1.0, 0.15, 0.08)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.15, 0.08)
	glow.light_energy = 1.2
	glow.omni_range = 2.5
	glow.position = Vector3(0, 1.6, 0.3)
	add_child(glow)


func _held_by() -> Barricade:
	for barricade in barricades:
		if barricade.blocks(global_position):
			return barricade
	return null


func _play_sound(sound: String) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = Sfx.get_stream(sound)
	player.unit_size = 5.0
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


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
	if _shared_skin == null:
		_shared_skin = ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = SKIN_SHADER
		_shared_skin.shader = shader
	outfit = force_outfit if OUTFITS.has(force_outfit) else _pick_outfit()
	var spec: Array = OUTFITS[outfit]
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _shared_skin
		mesh.set_instance_shader_parameter("skin_tint", Color(0.40, 0.48, 0.46).lightened(randf_range(-0.08, 0.08)))
		mesh.set_instance_shader_parameter("top_col", (spec[1] as Color).darkened(randf_range(0.0, 0.25)))
		mesh.set_instance_shader_parameter("bottom_col", spec[2])
		mesh.set_instance_shader_parameter("coat_bottom", spec[3])
		mesh.set_instance_shader_parameter("sleeve_end", spec[4])
		mesh.set_instance_shader_parameter("boot_top", spec[5])
		mesh.set_instance_shader_parameter("stripes", spec[6])
		mesh.set_instance_shader_parameter("gloss", spec[7])
		mesh.set_instance_shader_parameter("seed", randf() * 10.0)
		_meshes.append(mesh)
	_visual.scale = Vector3.ONE * randf_range(0.94, 1.06)
	for bone_name: String in ["head", "Head", "DEF-head", "mixamorig:Head"]:
		_head_bone = _skeleton.find_bone(bone_name)
		if _head_bone >= 0:
			break
	if _head_bone >= 0:
		var eyes := BoneAttachment3D.new()
		eyes.bone_idx = _head_bone
		_skeleton.add_child(eyes)
		_head_mount = eyes
		var eye_mat := StandardMaterial3D.new()
		_eye_mat = eye_mat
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
		_add_hat(eyes, spec[8])
	_anim = AnimationPlayer.new()
	body.add_child(_anim)
	_anim.root_node = NodePath("..")
	_anim.add_animation_library("", ANIMS)
	_anim.play("Zombie_Walk_Fwd")
	_anim.seek(randf() * 1.0)


static func _pick_outfit() -> String:
	var roll := randi() % 100
	for outfit_name: String in OUTFITS:
		roll -= int(OUTFITS[outfit_name][0])
		if roll < 0:
			return outfit_name
	return OUTFITS.keys()[0]


## Sou'wester (oilskin storm hat) or wool watch cap, on the head bone.
func _add_hat(head: BoneAttachment3D, kind: String) -> void:
	if kind.is_empty() or randf() < 0.35:
		return
	if not _hat_materials.has(kind):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.40, 0.08) if kind == "suroit" else Color(0.22, 0.17, 0.13)
		mat.roughness = 0.35 if kind == "suroit" else 0.95
		_hat_materials[kind] = mat
	var mat: Material = _hat_materials[kind]
	var crown := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.118 if kind == "suroit" else 0.1
	dome.height = 0.17 if kind == "suroit" else 0.11
	dome.is_hemisphere = true
	crown.mesh = dome
	crown.material_override = mat
	crown.position = Vector3(0, 0.115 if kind == "suroit" else 0.125, -0.01)
	head.add_child(crown)
	if kind == "suroit":
		# Wide brim, longer at the back to shed the rain.
		var brim := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.17
		disc.bottom_radius = 0.19
		disc.height = 0.012
		disc.radial_segments = 20
		brim.mesh = disc
		brim.material_override = mat
		brim.position = Vector3(0, 0.12, -0.03)
		brim.rotation = Vector3(deg_to_rad(-8), 0, 0)
		head.add_child(brim)


func _part(mesh: PrimitiveMesh, mat: Material, pos: Vector3, scale_vec: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	part.scale = scale_vec
	_visual.add_child(part)
	return part
