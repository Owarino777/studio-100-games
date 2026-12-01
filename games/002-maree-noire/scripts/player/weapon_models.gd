class_name WeaponModels
extends RefCounted
## First-person weapons modelled from primitives at real scale (metres,
## -Z forward, origin at the trigger). Period pieces for a 1974 French
## coastal station: a service pistol after the M1911 and a service rifle
## after the MAS 49. Each build returns its moving parts for the viewmodel:
## slide / bolt (cycles on each shot), magazine (reload), muzzle, ejection
## port, and the sight line used to aim down the sights.
## Also a pump shotgun (French hunting gun of the period) and a submachine
## gun after the MAT 49. `hands = false` builds the bare weapon for wall racks
## and the sea chest.

const WOOD_SHADER := """shader_type spatial;
uniform vec3 light_wood : source_color = vec3(0.32, 0.18, 0.09);
uniform vec3 dark_wood : source_color = vec3(0.13, 0.065, 0.03);
varying vec3 p;
void vertex() { p = VERTEX; }
float hash(vec3 v) { return fract(sin(dot(v, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 v) {
	vec3 i = floor(v); vec3 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y);
	return mix(a, b, f.z);
}
void fragment() {
	// Long grain along the piece, with varnish that wore off in places.
	float warp = noise(p * vec3(50.0, 50.0, 5.0)) * 5.0;
	float grain = sin(p.y * 260.0 + p.x * 140.0 + warp) * 0.5 + 0.5;
	float fine = noise(p * vec3(500.0, 500.0, 25.0));
	float g = grain * 0.65 + fine * 0.35;
	float worn = smoothstep(0.62, 0.8, noise(p * 40.0 + 7.0));
	ALBEDO = mix(dark_wood, light_wood, g) * mix(1.0, 1.25, worn);
	ROUGHNESS = mix(0.32, 0.7, worn) + fine * 0.1;
	SPECULAR = 0.5;
}"""

static var _materials := {}


static func build(id: String, hands: bool = true) -> Dictionary:
	match id:
		"rifle":
			return rifle(hands)
		"shotgun":
			return shotgun(hands)
		"smg":
			return smg(hands)
	return pistol(hands)


## Returns {root, cycler, cycle_travel, mag, muzzle, ejection, sight_y, eye_z}.
static func pistol(hands: bool = true) -> Dictionary:
	var m := _palette()
	var root := Node3D.new()
	# Slide: moves back on each shot, locks back when empty.
	var slide := Node3D.new()
	root.add_child(slide)
	_box(slide, Vector3(0.024, 0.03, 0.215), Vector3(0, 0.035, -0.07), m.blued)
	for k in 7:
		for side: float in [-1.0, 1.0]:
			_box(slide, Vector3(0.002, 0.022, 0.0022), Vector3(side * 0.0121, 0.035, 0.03 - k * 0.0055), m.dark)
	_box(slide, Vector3(0.002, 0.012, 0.032), Vector3(0.0121, 0.041, -0.028), m.bore)
	_box(slide, Vector3(0.003, 0.008, 0.006), Vector3(0, 0.054, -0.168), m.blued)
	for side: float in [-1.0, 1.0]:
		_box(slide, Vector3(0.007, 0.008, 0.006), Vector3(side * 0.0055, 0.0535, 0.028), m.blued)
	_cyl(slide, 0.0098, 0.006, Vector3(0, 0.033, -0.179), m.blued)
	_cyl(slide, 0.0045, 0.004, Vector3(0, 0.033, -0.181), m.bore)
	# Frame, dust cover, trigger guard, trigger, hammer, slide stop.
	_box(root, Vector3(0.022, 0.014, 0.11), Vector3(0, 0.014, -0.115), m.blued)
	_box(root, Vector3(0.022, 0.022, 0.08), Vector3(0, 0.012, -0.015), m.blued)
	_torus(root, 0.013, 0.017, Vector3(0, -0.006, -0.035), m.blued, Vector3(0, 0, PI / 2.0), Vector3(1, 1, 1.25))
	_box(root, Vector3(0.006, 0.014, 0.004), Vector3(0, -0.004, -0.028), m.dark, Vector3(0.2, 0, 0))
	_box(root, Vector3(0.008, 0.016, 0.009), Vector3(0, 0.049, 0.043), m.blued, Vector3(-0.6, 0, 0))
	_box(root, Vector3(0.003, 0.006, 0.022), Vector3(-0.0125, 0.019, -0.045), m.blued)
	# Grip, raked back, with chequered walnut panels and grip safety.
	var grip := Node3D.new()
	grip.position = Vector3(0, 0.0, 0.012)
	grip.rotation.x = -0.32
	root.add_child(grip)
	_box(grip, Vector3(0.023, 0.1, 0.036), Vector3(0, -0.05, 0.0), m.blued)
	for side: float in [-1.0, 1.0]:
		_box(grip, Vector3(0.004, 0.078, 0.03), Vector3(side * 0.0125, -0.05, 0.0), m.wood)
	_box(grip, Vector3(0.02, 0.026, 0.01), Vector3(0, -0.004, 0.022), m.blued)
	var mag := Node3D.new()
	grip.add_child(mag)
	# Body hidden inside the grip; seen only while the hand carries it.
	_box(mag, Vector3(0.019, 0.095, 0.03), Vector3(0, -0.052, 0.0), m.dark)
	_box(mag, Vector3(0.022, 0.007, 0.034), Vector3(0, -0.103, 0.0), m.dark)
	if hands:
		_hand_pistol(root, grip, m)
	return {"root": root, "cycler": slide, "cycle_travel": 0.028, "mag": mag, "mag_drop": Vector3(0, -0.14, 0.02),
		"muzzle": Vector3(0, 0.033, -0.2), "ejection": Vector3(0.016, 0.042, -0.028), "sight_y": 0.0575, "eye_z": 0.38, "scale": 1.0,
		"grip": Vector3(0, -0.045, 0.03)}


static func rifle(hands: bool = true) -> Dictionary:
	var m := _palette()
	var root := Node3D.new()
	# Walnut: butt and wrist, fore-end, upper handguard.
	_box(root, Vector3(0.034, 0.05, 0.13), Vector3(0, -0.028, 0.08), m.wood, Vector3(0.12, 0, 0))
	_box(root, Vector3(0.04, 0.115, 0.15), Vector3(0, -0.075, 0.2), m.wood, Vector3(0.12, 0, 0))
	_box(root, Vector3(0.042, 0.042, 0.33), Vector3(0, -0.012, -0.235), m.wood)
	_box(root, Vector3(0.034, 0.02, 0.25), Vector3(0, 0.021, -0.24), m.wood)
	# Receiver, top cover, barrel bands, barrel, front sight, muzzle.
	_box(root, Vector3(0.032, 0.042, 0.17), Vector3(0, 0.012, -0.025), m.parkerized)
	_cyl(root, 0.016, 0.16, Vector3(0, 0.031, -0.03), m.parkerized)
	for z: float in [-0.14, -0.33]:
		_cyl(root, 0.027, 0.012, Vector3(0, 0.004, z), m.blued)
	_cyl(root, 0.0085, 0.24, Vector3(0, 0.012, -0.5), m.blued)
	_box(root, Vector3(0.018, 0.022, 0.026), Vector3(0, 0.026, -0.535), m.blued)
	for side: float in [-1.0, 1.0]:
		_box(root, Vector3(0.0025, 0.024, 0.014), Vector3(side * 0.0085, 0.046, -0.535), m.blued)
	_box(root, Vector3(0.0022, 0.016, 0.0025), Vector3(0, 0.044, -0.535), m.blued)
	_cyl(root, 0.0115, 0.055, Vector3(0, 0.012, -0.645), m.parkerized)
	_cyl(root, 0.006, 0.004, Vector3(0, 0.012, -0.674), m.bore)
	# Rear aperture sight on the receiver: the eye looks through the ring.
	_box(root, Vector3(0.02, 0.014, 0.022), Vector3(0, 0.045, 0.045), m.parkerized)
	_torus(root, 0.0048, 0.0068, Vector3(0, 0.0585, 0.05), m.parkerized, Vector3(PI / 2.0, 0, 0))
	# Bolt carrier with its handle on the right: cycles on each shot.
	var bolt := Node3D.new()
	root.add_child(bolt)
	_box(bolt, Vector3(0.012, 0.014, 0.06), Vector3(0.012, 0.024, 0.01), m.blued)
	_cyl(bolt, 0.004, 0.028, Vector3(0.029, 0.02, -0.02), m.blued, Vector3(0, 0, PI / 2.0))
	_sphere(bolt, 0.0062, Vector3(0.044, 0.02, -0.02), m.blued)
	_box(root, Vector3(0.002, 0.012, 0.045), Vector3(0.0165, 0.03, -0.035), m.bore)
	# Trigger guard and trigger, sling swivel.
	_torus(root, 0.013, 0.017, Vector3(0, -0.028, 0.0), m.blued, Vector3(0, 0, PI / 2.0), Vector3(1, 1, 1.4))
	_box(root, Vector3(0.006, 0.016, 0.004), Vector3(0, -0.022, 0.004), m.dark, Vector3(0.2, 0, 0))
	_torus(root, 0.006, 0.009, Vector3(0, -0.04, -0.32), m.blued, Vector3(0, 0, PI / 2.0))
	# Detachable box magazine, slightly raked forward.
	var mag := Node3D.new()
	mag.position = Vector3(0, -0.01, -0.095)
	mag.rotation.x = 0.12
	root.add_child(mag)
	_box(mag, Vector3(0.026, 0.11, 0.058), Vector3(0, -0.055, 0.0), m.blued)
	_box(mag, Vector3(0.03, 0.008, 0.064), Vector3(0, -0.112, 0.0), m.dark)
	_box(mag, Vector3(0.012, 0.006, 0.05), Vector3(0, 0.003, 0.0), m.brass)
	if hands:
		_hand_rifle(root, m)
	return {"root": root, "cycler": bolt, "cycle_travel": 0.04, "mag": mag, "mag_drop": Vector3(0, -0.18, 0.03),
		"muzzle": Vector3(0, 0.012, -0.68), "ejection": Vector3(0.02, 0.032, -0.035), "sight_y": 0.0585, "eye_z": 0.2, "scale": 0.78,
		"grip": Vector3(0, -0.04, 0.07), "support": Vector3(0, -0.045, -0.26)}


## Pump-action hunting shotgun: walnut stock and fore-end, the fore-end
## pumps back after each shot; reload feeds a shell into the loading port.
static func shotgun(hands: bool = true) -> Dictionary:
	var m := _palette()
	var root := Node3D.new()
	_box(root, Vector3(0.034, 0.05, 0.13), Vector3(0, -0.03, 0.08), m.wood, Vector3(0.15, 0, 0))
	_box(root, Vector3(0.04, 0.12, 0.16), Vector3(0, -0.085, 0.2), m.wood, Vector3(0.15, 0, 0))
	_box(root, Vector3(0.036, 0.052, 0.15), Vector3(0, 0.012, -0.035), m.blued)
	_box(root, Vector3(0.002, 0.02, 0.05), Vector3(0.0185, 0.02, -0.03), m.bore)
	_cyl(root, 0.0115, 0.5, Vector3(0, 0.03, -0.36), m.blued)
	_cyl(root, 0.0095, 0.42, Vector3(0, 0.006, -0.32), m.blued)
	_cyl(root, 0.0075, 0.004, Vector3(0, 0.03, -0.612), m.bore)
	_sphere(root, 0.0032, Vector3(0, 0.0435, -0.598), m.brass)
	_torus(root, 0.013, 0.017, Vector3(0, -0.02, 0.0), m.blued, Vector3(0, 0, PI / 2.0), Vector3(1, 1, 1.4))
	_box(root, Vector3(0.006, 0.016, 0.004), Vector3(0, -0.015, 0.004), m.dark, Vector3(0.2, 0, 0))
	var pump := Node3D.new()
	root.add_child(pump)
	_box(pump, Vector3(0.042, 0.036, 0.16), Vector3(0, 0.006, -0.25), m.wood)
	for k in 5:
		for side: float in [-1.0, 1.0]:
			_box(pump, Vector3(0.002, 0.03, 0.006), Vector3(side * 0.0215, 0.006, -0.31 + k * 0.025), m.dark)
	# One red shell, fed into the port on reload.
	var shell := Node3D.new()
	shell.position = Vector3(0, -0.012, -0.03)
	root.add_child(shell)
	_cyl(shell, 0.0095, 0.05, Vector3.ZERO, _shell_material())
	_cyl(shell, 0.0098, 0.012, Vector3(0, 0, 0.028), m.brass)
	shell.visible = false
	if hands:
		_box(root, Vector3(0.05, 0.07, 0.065), Vector3(0.006, -0.04, 0.06), m.glove, Vector3(0.15, 0, 0))
		_capsule(root, 0.009, 0.045, Vector3(0.014, -0.02, 0.012), m.glove, Vector3(PI / 2.0, 0, 0))
		_box(pump, Vector3(0.058, 0.05, 0.075), Vector3(-0.004, -0.02, -0.25), m.glove)
		_forearm(root, Vector3(0.01, -0.07, 0.085), Vector3(0.06, -0.2, 0.3), m)
		_forearm(root, Vector3(-0.02, -0.06, -0.24), Vector3(-0.16, -0.24, 0.05), m)
	return {"root": root, "cycler": pump, "cycle_travel": 0.07, "mag": shell, "mag_drop": Vector3(0, -0.07, 0.02),
		"muzzle": Vector3(0, 0.03, -0.62), "ejection": Vector3(0.022, 0.025, -0.03), "sight_y": 0.047, "eye_z": 0.38, "scale": 0.85,
		"shell": true, "grip": Vector3(0, -0.04, 0.07), "support": Vector3(0, -0.02, -0.25)}


## Submachine gun after the French MAT 49: tubular stamped receiver,
## perforated barrel jacket, upright magazine, wire stock.
static func smg(hands: bool = true) -> Dictionary:
	var m := _palette()
	var root := Node3D.new()
	_cyl(root, 0.022, 0.3, Vector3(0, 0.022, -0.07), m.parkerized)
	_cyl(root, 0.016, 0.13, Vector3(0, 0.022, -0.285), m.parkerized)
	for k in 4:
		_cyl(root, 0.0165, 0.008, Vector3(0, 0.022, -0.245 - k * 0.028), m.dark)
	_cyl(root, 0.007, 0.03, Vector3(0, 0.022, -0.36), m.blued)
	_cyl(root, 0.004, 0.004, Vector3(0, 0.022, -0.376), m.bore)
	_box(root, Vector3(0.002, 0.014, 0.04), Vector3(0.0225, 0.028, -0.04), m.bore)
	# Sights: flip rear sight, front post between two ears.
	_box(root, Vector3(0.014, 0.014, 0.008), Vector3(0, 0.048, 0.06), m.parkerized)
	_box(root, Vector3(0.0025, 0.016, 0.004), Vector3(0, 0.051, -0.33), m.parkerized)
	for side: float in [-1.0, 1.0]:
		_box(root, Vector3(0.0025, 0.018, 0.01), Vector3(side * 0.007, 0.05, -0.33), m.parkerized)
	var grip := Node3D.new()
	grip.position = Vector3(0, 0.0, 0.03)
	grip.rotation.x = -0.28
	root.add_child(grip)
	_box(grip, Vector3(0.026, 0.09, 0.034), Vector3(0, -0.045, 0.0), m.dark)
	_torus(root, 0.012, 0.016, Vector3(0, -0.012, -0.01), m.parkerized, Vector3(0, 0, PI / 2.0), Vector3(1, 1, 1.3))
	_box(root, Vector3(0.006, 0.014, 0.004), Vector3(0, -0.008, -0.008), m.dark, Vector3(0.2, 0, 0))
	# Wire stock folded out to the shoulder.
	for side: float in [-1.0, 1.0]:
		var rod := _cyl(root, 0.004, 0.24, Vector3(side * 0.016, -0.02, 0.18), m.blued)
		rod.rotation.x = PI / 2.0 + 0.2
	_box(root, Vector3(0.04, 0.075, 0.012), Vector3(0, -0.06, 0.3), m.blued)
	var bolt := Node3D.new()
	root.add_child(bolt)
	_cyl(bolt, 0.0035, 0.02, Vector3(-0.03, 0.026, -0.06), m.blued, Vector3(0, 0, PI / 2.0))
	_sphere(bolt, 0.005, Vector3(-0.04, 0.026, -0.06), m.blued)
	var mag := Node3D.new()
	mag.position = Vector3(0, -0.005, -0.14)
	root.add_child(mag)
	_box(mag, Vector3(0.024, 0.06, 0.04), Vector3(0, -0.02, 0.0), m.parkerized)
	_box(mag, Vector3(0.018, 0.17, 0.032), Vector3(0, -0.1, 0.0), m.blued)
	_box(mag, Vector3(0.022, 0.008, 0.036), Vector3(0, -0.186, 0.0), m.dark)
	if hands:
		_box(grip, Vector3(0.04, 0.07, 0.05), Vector3(0.006, -0.048, 0.008), m.glove)
		_capsule(root, 0.0085, 0.045, Vector3(0.016, -0.004, -0.03), m.glove, Vector3(PI / 2.0, 0, 0))
		_box(mag, Vector3(0.052, 0.06, 0.055), Vector3(-0.004, -0.05, 0.0), m.glove)
		_forearm(root, Vector3(0.012, -0.075, 0.08), Vector3(0.06, -0.2, 0.3), m)
		_forearm(root, Vector3(-0.02, -0.07, -0.14), Vector3(-0.15, -0.24, 0.12), m)
	return {"root": root, "cycler": bolt, "cycle_travel": 0.03, "mag": mag, "mag_drop": Vector3(0, -0.2, 0.03),
		"muzzle": Vector3(0, 0.022, -0.38), "ejection": Vector3(0.026, 0.03, -0.04), "sight_y": 0.0555, "eye_z": 0.36, "scale": 0.95,
		"grip": Vector3(0, -0.05, 0.03), "support": Vector3(0, -0.07, -0.14)}


static func _shell_material() -> StandardMaterial3D:
	if not _materials.has("shell"):
		_materials.shell = _metal(Color(0.55, 0.08, 0.05), 0.5, 0.0, null)
	return _materials.shell


## Brass case for the ejection animation.
static func casing() -> MeshInstance3D:
	var case := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0048
	mesh.bottom_radius = 0.0048
	mesh.height = 0.022
	mesh.radial_segments = 8
	mesh.rings = 1
	case.mesh = mesh
	case.material_override = _palette().brass
	case.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return case


## Gloved right hand wrapped round the grip, index along the frame; left hand
## cupping it; forearms in a navy wool pea coat (1970s coastal service).
static func _hand_pistol(root: Node3D, grip: Node3D, m: Dictionary) -> void:
	_box(grip, Vector3(0.038, 0.07, 0.05), Vector3(0.006, -0.05, 0.012), m.glove)
	for k in 3:
		_capsule(grip, 0.0095, 0.052, Vector3(0.004, -0.03 - k * 0.019, -0.026), m.glove, Vector3(0, 0, PI / 2.0))
	_capsule(root, 0.0085, 0.05, Vector3(0.016, 0.006, -0.04), m.glove, Vector3(PI / 2.0, 0, 0))
	_capsule(root, 0.009, 0.05, Vector3(-0.017, 0.014, -0.02), m.glove, Vector3(PI / 2.0, 0, 0))
	_box(grip, Vector3(0.03, 0.06, 0.048), Vector3(-0.024, -0.056, -0.004), m.glove, Vector3(0, 0.3, 0))
	_forearm(root, Vector3(0.012, -0.075, 0.075), Vector3(0.05, -0.2, 0.3), m)
	_forearm(root, Vector3(-0.035, -0.08, 0.06), Vector3(-0.12, -0.22, 0.28), m)


static func _hand_rifle(root: Node3D, m: Dictionary) -> void:
	# Right hand on the wrist of the stock, left hand under the fore-end.
	_box(root, Vector3(0.05, 0.07, 0.065), Vector3(0.006, -0.04, 0.06), m.glove, Vector3(0.12, 0, 0))
	_capsule(root, 0.009, 0.045, Vector3(0.014, -0.02, 0.012), m.glove, Vector3(PI / 2.0, 0, 0))
	_box(root, Vector3(0.06, 0.05, 0.08), Vector3(-0.004, -0.045, -0.26), m.glove)
	for k in 3:
		_capsule(root, 0.0095, 0.05, Vector3(0.022, -0.02, -0.29 + k * 0.02), m.glove, Vector3(0, 0, PI / 2.2))
	_forearm(root, Vector3(0.01, -0.07, 0.085), Vector3(0.06, -0.2, 0.3), m)
	_forearm(root, Vector3(-0.02, -0.07, -0.24), Vector3(-0.16, -0.24, 0.05), m)


static func _forearm(root: Node3D, wrist: Vector3, elbow: Vector3, m: Dictionary) -> void:
	var arm := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	var length := wrist.distance_to(elbow)
	mesh.top_radius = 0.03
	mesh.bottom_radius = 0.042
	mesh.height = length
	mesh.radial_segments = 12
	arm.mesh = mesh
	arm.material_override = m.sleeve
	root.add_child(arm)
	var axis := (elbow - wrist).normalized()
	arm.basis = Basis(Quaternion(Vector3.DOWN, axis)) if not axis.is_equal_approx(Vector3.UP) else Basis()
	arm.position = (wrist + elbow) / 2.0
	# Cuff: a ring of the glove at the wrist.
	_cyl_at(root, 0.031, 0.025, wrist + axis * 0.012, m.glove, axis)


static func _palette() -> Dictionary:
	if not _materials.is_empty():
		return _materials
	var wear := NoiseTexture2D.new()
	wear.width = 128
	wear.height = 128
	wear.seamless = true
	var noise := FastNoiseLite.new()
	noise.frequency = 0.08
	wear.noise = noise
	_materials.blued = _metal(Color(0.07, 0.075, 0.085), 0.34, 0.9, wear)
	_materials.parkerized = _metal(Color(0.11, 0.12, 0.105), 0.62, 0.55, null)
	_materials.dark = _metal(Color(0.04, 0.04, 0.045), 0.5, 0.6, null)
	_materials.bore = _metal(Color(0.01, 0.01, 0.01), 0.9, 0.0, null)
	_materials.brass = _metal(Color(0.78, 0.58, 0.26), 0.28, 1.0, null)
	_materials.glove = _metal(Color(0.055, 0.042, 0.033), 0.62, 0.0, null)
	_materials.sleeve = _metal(Color(0.035, 0.045, 0.07), 0.95, 0.0, null)
	var wood := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = WOOD_SHADER
	wood.shader = shader
	_materials.wood = wood
	return _materials


static func _metal(color: Color, roughness: float, metallic: float, wear: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if wear != null:
		# Handling wear: roughness varies, so highlights break up like real use.
		mat.roughness_texture = wear
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE * 60.0
	return mat


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _place(parent, chamfered_box(size), pos, mat, rot)


static var _chamfer_cache := {}


## Box with every edge bevelled (2-3 mm at real scale): flat-shaded bevels
## catch the light like machined steel instead of the sharp "block" look.
static func chamfered_box(size: Vector3) -> Mesh:
	var key := "%.4f_%.4f_%.4f" % [size.x, size.y, size.z]
	if _chamfer_cache.has(key):
		return _chamfer_cache[key]
	var h := size / 2.0
	var r := minf(0.003, minf(h.x, minf(h.y, h.z)) * 0.35)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Corner points: p(c, axis) is corner c pushed in on the two other axes.
	var pt := func(sx: float, sy: float, sz: float, axis: int) -> Vector3:
		var v := Vector3(sx * (h.x - r), sy * (h.y - r), sz * (h.z - r))
		v[axis] = [sx, sy, sz][axis] * h[axis]
		return v
	for axis in 3:
		for sign_value: float in [-1.0, 1.0]:
			# Main face.
			var quad: Array[Vector3] = []
			for a_sign: float in [-1.0, 1.0]:
				for b_sign: float in [-1.0, 1.0]:
					var signs := [0.0, 0.0, 0.0]
					signs[axis] = sign_value
					signs[(axis + 1) % 3] = a_sign
					signs[(axis + 2) % 3] = b_sign
					quad.append(pt.call(signs[0], signs[1], signs[2], axis))
			_quad(st, quad[0], quad[1], quad[3], quad[2])
	# Edge bevels: between faces of axes i and j, running along axis k.
	for k in 3:
		var i := (k + 1) % 3
		var j := (k + 2) % 3
		for si: float in [-1.0, 1.0]:
			for sj: float in [-1.0, 1.0]:
				var corners: Array[Vector3] = []
				for sk: float in [-1.0, 1.0]:
					var signs := [0.0, 0.0, 0.0]
					signs[i] = si
					signs[j] = sj
					signs[k] = sk
					corners.append(pt.call(signs[0], signs[1], signs[2], i))
					corners.append(pt.call(signs[0], signs[1], signs[2], j))
				_quad(st, corners[0], corners[1], corners[3], corners[2])
	# Corner triangles.
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_tri(st, pt.call(sx, sy, sz, 0), pt.call(sx, sy, sz, 1), pt.call(sx, sy, sz, 2))
	st.generate_normals()
	var mesh := st.commit()
	_chamfer_cache[key] = mesh
	return mesh


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


## Adds a triangle facing away from the box centre (convex shape).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	if normal.dot(a + b + c) < 0.0:
		var t := b
		b = c
		c = t
	# Godot's front faces wind clockwise: emit in reverse.
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)


## Cylinder along Z (barrels, bushings) unless rotated.
static func _cyl(parent: Node3D, radius: float, length: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3(PI / 2.0, 0, 0)) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 14
	mesh.rings = 1
	return _place(parent, mesh, pos, mat, rot)


static func _cyl_at(parent: Node3D, radius: float, length: float, pos: Vector3, mat: Material, axis: Vector3) -> void:
	var part := _cyl(parent, radius, length, pos, mat, Vector3.ZERO)
	part.basis = Basis(Quaternion(Vector3.UP, axis))


static func _capsule(parent: Node3D, radius: float, length: float, pos: Vector3, mat: Material, rot: Vector3) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 3
	return _place(parent, mesh, pos, mat, rot)


static func _sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	return _place(parent, mesh, pos, mat, Vector3.ZERO)


static func _torus(parent: Node3D, inner: float, outer: float, pos: Vector3, mat: Material, rot: Vector3, scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 16
	mesh.ring_segments = 6
	var part := _place(parent, mesh, pos, mat, rot)
	part.scale = scale_vec
	return part


static func _place(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	part.rotation = rot
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
