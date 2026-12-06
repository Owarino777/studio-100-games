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
const ANIMS := preload("res://assets/makehuman/drowned_anims.res")
const WALK_ANIM_SPEED := 1.1
## Corpses collide with the world only (not the player, nor each other).
const LAYER_CORPSE := 16
## Ragdoll: bone -> [bone where its segment ends ("" = head), capsule radius].
const RAGDOLL := {
	"pelvis": ["spine_02", 0.14], "spine_02": ["neck_01", 0.15], "head": ["", 0.11],
	"upperarm_l": ["lowerarm_l", 0.06], "lowerarm_l": ["hand_l", 0.05],
	"upperarm_r": ["lowerarm_r", 0.06], "lowerarm_r": ["hand_r", 0.05],
	"thigh_l": ["calf_l", 0.08], "calf_l": ["foot_l", 0.06],
	"thigh_r": ["calf_r", 0.08], "calf_r": ["foot_r", 0.06],
}
const RAGDOLL_PUSH := 22.0
const CORPSE_REST := 3.0
const CORPSE_SINK := 2.5
## Drowned look over the MakeHuman textures (tools/model_drowned.py): one
## material per garment texture, shared by every Drowned in that outfit
## (compiled once); each body varies through instance uniforms. Skin goes
## livid and bruised, cloth is soaked from the feet up with algae in it.
const DROWNED_SHADER := """shader_type spatial;
render_mode cull_back;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_normal = false;
uniform bool is_skin = false;
uniform bool alpha_clip = false;
uniform float rough = 0.85;
instance uniform float flash = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 dye = vec4(0.0);
instance uniform vec3 skin_tint : source_color = vec3(0.56, 0.64, 0.62);
varying float height;
void vertex() { height = VERTEX.y; }
float hash(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 v) {
	vec2 i = floor(v); vec2 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec4 a = texture(albedo_tex, UV);
	if (alpha_clip && a.a < 0.5) { discard; }
	vec2 q = UV * 9.0 + vec2(seed * 7.1, seed * 3.3);
	float n = noise(q) * 0.6 + noise(q * 3.1) * 0.4;
	vec3 c = a.rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	float wet = 1.0 - smoothstep(0.15, 1.35, height);
	if (is_skin) {
		// Bloodless, grey-green, darker in patches (bruising, lividity).
		c = mix(c, vec3(lum) * skin_tint * 1.6, 0.8);
		c = mix(c, vec3(0.20, 0.22, 0.30), smoothstep(0.55, 0.85, n) * 0.55);
	} else {
		c = mix(c, dye.rgb * (0.4 + lum), dye.a);
		c *= mix(0.78, 0.48, wet);
		float algae = smoothstep(0.66, 0.86, n) * (0.25 + wet * 0.75);
		c = mix(c, vec3(0.09, 0.13, 0.06), algae * 0.65);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(is_skin ? 0.42 : rough * mix(0.85, 0.5, wet), 0.08, 1.0);
	SPECULAR = 0.5;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	EMISSION = vec3(0.5, 0.9, 0.85) * flash;
}"""
## Period outfits (1974 Breton coast), built from MakeHuman bodies and
## clothes: [weight, model scene].
const OUTFITS := {
	"marin": [35, "res://assets/makehuman/drowned_fisherman.gltf"],
	"technicien": [25, "res://assets/makehuman/drowned_mechanic.gltf"],
	"pull": [20, "res://assets/makehuman/drowned_sailor.gltf"],
	"bourg": [20, "res://assets/makehuman/drowned_villager.gltf"],
}
## A bare body (the lab's specimen in its tank).
const SPECIMEN := "res://assets/makehuman/drowned_specimen.gltf"
## Clips that answer a hit (short flinches; the knockback fell over).
const HIT_CLIPS := ["Hit_Chest", "Hit_Head"]
const ATTACK_CLIPS := ["Zombie_Scratch", "Attack_Hook"]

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
var _eye_mesh: MeshInstance3D
static var _shared_eyes: StandardMaterial3D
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
static var _shader: Shader
## Garment material -> its drowned ShaderMaterial (shared by all bodies).
static var _materials := {}
static var _scenes := {}
var _attack_clip := "Zombie_Scratch"
var _hit_clip := ""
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
	_hit_clip = HIT_CLIPS[1] if headshot else HIT_CLIPS[0]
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
		_attack_clip = ATTACK_CLIPS[randi() % ATTACK_CLIPS.size()]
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
	if _windup >= 0.0:
		_play(_attack_clip, 1.25)
	elif _tearing >= 0.0:
		_play("Zombie_Scratch")
	elif _stagger > 0.0:
		if not _hit_clip.is_empty():
			_anim.play(_hit_clip, 0.06)
			_anim.speed_scale = 1.6
			_hit_clip = ""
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
	var hit_part: PhysicalBone3D = parts["head" if headshot else "spine_02"]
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
	# Rubberised canvas diving dress over his clothes; the helmet replaces
	# cap and hair.
	for mesh in _meshes:
		mesh.set_instance_shader_parameter("dye", Color(0.24, 0.2, 0.14, 0.85))
		if _is_headwear(mesh):
			mesh.visible = false
	if _eye_mat != null:
		_eye_mat = _eye_mat.duplicate() as StandardMaterial3D
		_eye_mat.albedo_color = Color(0.3, 1.0, 0.7)
		_apply_eye_material()
	if _head_mount != null:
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
		_eye_mat = _eye_mat.duplicate() as StandardMaterial3D
		_eye_mat.albedo_color = Color(1.0, 0.15, 0.08)
		_apply_eye_material()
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


## A MakeHuman body in period clothes (tools/model_drowned.py, CC0 and
## CC BY), the drowned material over its own textures, pale sea-glow eyes
## and the retargeted Quaternius clips (tools/bake_drowned.gd).
func _build_visual() -> void:
	add_child(_visual)
	outfit = force_outfit if OUTFITS.has(force_outfit) else _pick_outfit()
	var path: String = OUTFITS[outfit][1]
	if not _scenes.has(path):
		_scenes[path] = load(path)
	var body := (_scenes[path] as PackedScene).instantiate() as Node3D
	_visual.add_child(body)
	_skeleton = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var tint := Color(0.56, 0.64, 0.62).lightened(randf_range(-0.08, 0.06))
	var seed := randf() * 10.0
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == "Eyes":
			_eye_mesh = mesh
			continue
		for surface in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(surface, _drowned_material(mesh.mesh.surface_get_material(surface), mesh.name))
		mesh.set_instance_shader_parameter("skin_tint", tint)
		mesh.set_instance_shader_parameter("seed", seed)
		_meshes.append(mesh)
	if _eye_mesh != null:
		if _shared_eyes == null:
			_shared_eyes = StandardMaterial3D.new()
			_shared_eyes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_shared_eyes.albedo_color = Color(0.55, 1.0, 0.95)
			var source := _eye_mesh.mesh.surface_get_material(0) as BaseMaterial3D
			if source != null:
				_shared_eyes.albedo_texture = source.albedo_texture
		_eye_mat = _shared_eyes
		_apply_eye_material()
	_visual.scale = Vector3.ONE * randf_range(0.95, 1.05)
	_head_bone = _skeleton.find_bone("head")
	if _head_bone >= 0:
		var mount := BoneAttachment3D.new()
		mount.bone_idx = _head_bone
		_skeleton.add_child(mount)
		_head_mount = mount
	_anim = AnimationPlayer.new()
	body.add_child(_anim)
	_anim.root_node = NodePath("..")
	_anim.add_animation_library("", ANIMS)
	_anim.play("Zombie_Walk_Fwd")
	_anim.seek(randf() * 1.0)


func _apply_eye_material() -> void:
	if _eye_mesh != null:
		_eye_mesh.material_override = _eye_mat


static func _is_headwear(mesh: MeshInstance3D) -> bool:
	var n := String(mesh.name).to_lower()
	return n.contains("hat") or n.contains("cap") or n == "hair" or n == "brows"


static func _drowned_material(source: Material, mesh_name: String) -> Material:
	if _materials.has(source):
		return _materials[source]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = DROWNED_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	var base := source as BaseMaterial3D
	if base != null:
		mat.set_shader_parameter("albedo_tex", base.albedo_texture)
		if base.normal_enabled and base.normal_texture != null:
			mat.set_shader_parameter("normal_tex", base.normal_texture)
			mat.set_shader_parameter("has_normal", true)
		mat.set_shader_parameter("rough", base.roughness)
		mat.set_shader_parameter("alpha_clip", base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
	mat.set_shader_parameter("is_skin", mesh_name == "Body")
	_materials[source] = mat
	return mat


static func _pick_outfit() -> String:
	var roll := randi() % 100
	for outfit_name: String in OUTFITS:
		roll -= int(OUTFITS[outfit_name][0])
		if roll < 0:
			return outfit_name
	return OUTFITS.keys()[0]
