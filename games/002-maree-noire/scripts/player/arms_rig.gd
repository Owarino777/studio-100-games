class_name ArmsRig
extends Node3D
## First-person arms: the Quaternius mannequin (CC0) frozen in a two-handed
## pistol pose (real fingers closed on a grip), seen from its own eyes.
## Head, neck and legs are collapsed so only the arms show. The right hand
## holds the weapon; for long guns the left arm reaches the fore-end with a
## two-bone IK. Gloves and pea-coat sleeves: real leather and wool
## textures projected on the bind-pose position (CUSTOM0), relief from the
## textures (playtest 15: the plain shading looked like modelling clay).

const BODY := preload("res://assets/quaternius/arms_body.scn")
## Eyes in the posed mannequin (just in front of the head bone).
const EYE := Vector3(-0.02, 1.60, 0.09)
const SHADER := """shader_type spatial;
// Gloves of worn brown leather and a navy pea-coat sleeve in herringbone
// wool (Poly Haven textures, CC0), projected three ways on the bind-pose
// position so they never slide on the skinned mesh. Relief comes from the
// textures (bump from screen derivatives: the mesh has no tangents).
uniform sampler2D leather : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D leather_rough : hint_roughness_g, filter_linear_mipmap, repeat_enable;
uniform sampler2D wool : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 rest;
varying vec3 axis;
void vertex() { rest = CUSTOM0.xyz; axis = NORMAL; }
float hash(vec3 v) { return fract(sin(dot(v, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 v) {
	vec3 i = floor(v); vec3 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y);
	return mix(a, b, f.z);
}
vec4 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}
void fragment() {
	float ax = abs(rest.x);
	vec3 w = pow(abs(normalize(axis)), vec3(4.0));
	w /= (w.x + w.y + w.z);
	// Leather gloves past the wrist, a turned-back cuff, wool sleeves.
	float glove = smoothstep(0.682, 0.69, ax);
	float cuff = smoothstep(0.6, 0.608, ax) * (1.0 - glove);
	vec3 skin_leather = tri(leather, rest * 1.6, w).rgb;
	float lr = tri(leather_rough, rest * 1.6, w).g;
	vec3 cloth = tri(wool, rest * 4.0, w).rgb;
	// Navy wool: the grey herringbone dyed dark blue.
	vec3 navy = cloth * vec3(0.07, 0.085, 0.15);
	vec3 c = mix(navy, navy * 1.18, cuff);
	// Worn leather: lighter and smoother on the knuckles and finger backs,
	// darker in the creases.
	float worn = smoothstep(0.45, 0.9, noise(rest * 14.0 + 3.0));
	vec3 hide = skin_leather * vec3(0.5, 0.42, 0.36) * (1.0 + worn * 0.18);
	// A darker welt where the glove meets the cuff (stitches drawn here
	// were too fine for the screen: they flickered as a pale line).
	float welt = glove * (1.0 - smoothstep(0.0, 0.008, ax - 0.69));
	hide = mix(hide, hide * 0.55, welt);
	c = mix(c, hide, glove);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, clamp(lr - worn * 0.1, 0.5, 0.9), glove);
	SPECULAR = mix(0.15, 0.3, glove);
	// Relief from the textures' brightness (bump through derivatives).
	// Each texture's relief around its own mean, so the seam between wool
	// and leather is no cliff (it caught the light as a white line).
	float hc = dot(cloth, vec3(0.33)) - dot(textureLod(wool, vec2(0.5), 10.0).rgb, vec3(0.33));
	float hl = dot(skin_leather, vec3(0.33)) - dot(textureLod(leather, vec2(0.5), 10.0).rgb, vec3(0.33));
	float h = mix(hc, hl, glove);
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 n = normalize(NORMAL);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	// Height in metres: a fraction of a millimetre of grain.
	// No relief on the seam itself (the step between the two caught the light).
	float seam = smoothstep(0.668, 0.68, ax) * (1.0 - smoothstep(0.692, 0.704, ax));
	NORMAL = normalize(abs(det) * n - grad * mix(0.0012, 0.0008, glove) * (1.0 - seam));
	// A faint sheen at grazing angles: leather and wool catch the light.
	RIM = 0.15 * glove;
	RIM_TINT = 0.5;
}"""
const LEATHER := "res://assets/polyhaven/textures/brown_leather/"
const WOOL := "res://assets/polyhaven/textures/poly_wool_herringbone/"

## Curl per finger joint (radians), base to tip.
const CURL := [0.9, 1.1, 0.8]

var skeleton: Skeleton3D
var _rest_left: Array[Transform3D] = []
var _left := PackedInt32Array()
var _fingers := PackedInt32Array()
var _finger_rest: Array[Transform3D] = []


func _ready() -> void:
	var body := BODY.instantiate() as Node3D
	add_child(body)
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# Seen from its own eyes: turn it to face -Z and put the eyes at origin.
	transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	position = -(transform.basis * EYE)
	for bone_name: String in ["DEF-neck", "DEF-thigh.L", "DEF-thigh.R"]:
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			skeleton.set_bone_pose_scale(bone, Vector3.ONE * 0.001)
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = SHADER
	material.shader = shader
	material.set_shader_parameter("leather", load(LEATHER + "albedo.jpg"))
	material.set_shader_parameter("leather_rough", load(LEATHER + "rough.jpg"))
	material.set_shader_parameter("wool", load(WOOL + "albedo.jpg"))
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.layers = 1 << (Viewmodel.LAYER_VIEWMODEL - 1)
		# The skinned arms move far from the bind pose: never cull them.
		mesh.extra_cull_margin = 2.0
	for bone_name: String in ["DEF-upper_arm.L", "DEF-forearm.L", "DEF-hand.L"]:
		var bone := skeleton.find_bone(bone_name)
		_left.append(bone)
		_rest_left.append(skeleton.get_bone_pose(bone))
	for i in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(i)
		if bone_name.begins_with("DEF-f_") and bone_name.ends_with(".L"):
			_fingers.append(i)
			_finger_rest.append(skeleton.get_bone_pose(i))


## Centre of the right fist (between knuckles and curled fingertips: where a
## grip sits), in this rig's parent space.
func right_palm() -> Transform3D:
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("DEF-hand.R"))
	var knuckle := skeleton.get_bone_global_pose(skeleton.find_bone("DEF-f_middle.01.R")).origin
	var tip := skeleton.get_bone_global_pose(skeleton.find_bone("DEF-f_middle.03.R")).origin
	return transform * Transform3D(hand.basis, (knuckle + tip) / 2.0)


## Left arm back to the two-handed pistol pose.
func reset_left() -> void:
	for i in _left.size():
		skeleton.set_bone_pose(_left[i], _rest_left[i])
	for i in _finger_rest.size():
		skeleton.set_bone_pose(_fingers[i], _finger_rest[i])


## Two-bone IK: the left wrist reaches `target` (in this rig's parent
## space), the elbow keeps bending the way it already does.
func reach_left(target: Vector3) -> void:
	reset_left()
	# The wrist sits left of and below the fore-end; the fingers wrap under it.
	var t := transform.affine_inverse() * (target + Vector3(-0.055, -0.06, 0.04))
	var upper := skeleton.get_bone_global_pose(_left[0])
	var fore := skeleton.get_bone_global_pose(_left[1])
	var hand := skeleton.get_bone_global_pose(_left[2])
	var s := upper.origin
	var a := s.distance_to(fore.origin)
	var b := fore.origin.distance_to(hand.origin)
	# Out of reach (a long gun's fore-end): bring the shoulder forward, as
	# first-person rigs do; the shoulder itself is off screen.
	if s.distance_to(t) > a + b - 0.02:
		s = t + (s - t).normalized() * (a + b - 0.02)
		skeleton.set_bone_global_pose(_left[0], Transform3D(upper.basis, s))
		upper = skeleton.get_bone_global_pose(_left[0])
		fore = skeleton.get_bone_global_pose(_left[1])
		hand = skeleton.get_bone_global_pose(_left[2])
	var to_target := t - s
	var d := clampf(to_target.length(), absf(a - b) + 0.01, a + b - 0.005)
	var dir := to_target.normalized()
	var pole := (fore.origin - s) - dir * (fore.origin - s).dot(dir)
	if pole.length() < 0.001:
		pole = Vector3.DOWN
	pole = pole.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var elbow := s + dir * a * cos_a + pole * a * sqrt(1.0 - cos_a * cos_a)
	var turn_upper := Quaternion((fore.origin - s).normalized(), (elbow - s).normalized())
	skeleton.set_bone_global_pose(_left[0], Transform3D(Basis(turn_upper) * upper.basis, s))
	fore = skeleton.get_bone_global_pose(_left[1])
	hand = skeleton.get_bone_global_pose(_left[2])
	var wrist := s + dir * d
	var turn_fore := Quaternion((hand.origin - fore.origin).normalized(), (wrist - fore.origin).normalized())
	skeleton.set_bone_global_pose(_left[1], Transform3D(Basis(turn_fore) * fore.basis, fore.origin))
	# Cup the fore-end from below: fingers wrap to the right, thumb ahead.
	hand = skeleton.get_bone_global_pose(_left[2])
	var inverse := transform.basis.inverse()
	var fingers := (inverse * Vector3(1.0, 0.25, -0.35)).normalized()
	var thumb := (inverse * Vector3(0.0, 0.2, -1.0)).normalized()
	var x_axis := fingers.cross(thumb).normalized()
	var z_axis := x_axis.cross(fingers).normalized()
	var scale_h := hand.basis.get_scale()
	skeleton.set_bone_global_pose(_left[2], Transform3D(Basis(x_axis * scale_h.x, fingers * scale_h.y, z_axis * scale_h.z), hand.origin))
	curl_left(1.0)


## Closes the left fingers around a fore-end (0 = pose, 1 = closed).
func curl_left(amount: float) -> void:
	for finger: String in ["index", "middle", "ring", "pinky"]:
		for joint in [1, 2, 3]:
			var bone := skeleton.find_bone("DEF-f_%s.0%d.L" % [finger, joint])
			if bone < 0:
				continue
			var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
			skeleton.set_bone_pose_rotation(bone, rest * Quaternion(Vector3.RIGHT, amount * CURL[joint - 1]))
