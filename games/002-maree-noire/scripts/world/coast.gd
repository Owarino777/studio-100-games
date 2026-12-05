class_name Coast
extends RefCounted
## The land and sea around the station (playtest 7: "trop carré, trop plat",
## dark voids behind the breaches). Kerlann is a granite point: the station
## sits inside an old coastal fort, on a rocky foreshore, below a cliff.
## Photogrammetry rocks and cliffs from Poly Haven (CC0), decimated by
## tools/decimate_rocks.py to ~20k triangles each. Everything here is scenery
## outside the playable area: no collision, no navigation.

const ROCKS := "res://assets/polyhaven/rocks/%s/%s.gltf"
## [model, position, yaw, scale]
const PIECES := [
	# North: the foreshore the Drowned walk up from, then the sea.
	["coast_rocks_01", Vector3(-6.0, -1.2, -52.0), 0.3, 1.0],
	["coast_line_01", Vector3(47.0, -1.3, -47.0), 2.2, 1.0],
	# The lighthouse stands on its own reef.
	["coast_rocks_03", Vector3(35.0, -2.0, -59.0), 0.9, 1.1],
	# South: the cliff behind the village, at the back of the cove (lot 6
	# moved it from z = 34, where the village now stands).
	["coastal_cliff_01", Vector3(0.0, -0.5, 122.0), PI, 2.0],
	# West: the cliff path behind the lab ends against rock (moved north so
	# it stops at the glacis wall, the cannery's cove beyond).
	["coastal_cliff_01", Vector3(-48.0, -0.5, -46.0), PI / 2.0, 1.6],
	# North-west corner, between foreshore and cliff.
	["coast_rocks_03", Vector3(-38.0, -0.6, -34.0), 2.6, 0.9],
]


static func build(arena: StationArena) -> void:
	_ground(arena)
	for spec: Array in PIECES:
		var scene := load(ROCKS % [spec[0], spec[0]]) as PackedScene
		if scene == null:
			push_warning("missing rock %s" % spec[0])
			continue
		var rock := scene.instantiate() as Node3D
		rock.position = spec[1]
		rock.rotation.y = spec[2]
		rock.scale = Vector3.ONE * float(spec[3])
		arena.add_child(rock)
	_sea(arena)


## Rough rock ground beyond the station's concrete, so the land does not
## end in a straight edge in the fog.
static func _ground(arena: StationArena) -> void:
	var rock := arena.pbr("seaside_rock", 0.12, Color(0.55, 0.55, 0.55))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(170, 130)
	ground.mesh = plane
	ground.material_override = rock
	# South of the station, round the village up to the cliff (no
	# collision: out of reach); west of x = -80 is the cannery's cove.
	ground.position = Vector3(5, -0.06, 81)
	arena.add_child(ground)
	var west := MeshInstance3D.new()
	var west_plane := PlaneMesh.new()
	west_plane.size = Vector2(40, 76)
	west.mesh = west_plane
	west.material_override = rock
	west.position = Vector3(-62, -0.05, -22)
	arena.add_child(west)


## One sea for the whole bay, moving: scrolling ripples in the normal and a
## slow swell of the surface, dark green-grey like the Iroise at night.
static func _sea(arena: StationArena) -> void:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.012, 0.03, 0.035);
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.08 + TIME * 0.6) * 0.18 + sin(w.z * 0.11 - TIME * 0.45) * 0.14;
}
void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 uv = w.xz * 0.05;
	vec3 a = texture(ripples, uv + vec2(TIME * 0.012, TIME * 0.008)).rgb;
	vec3 b = texture(ripples, uv * 1.7 - vec2(TIME * 0.009, -TIME * 0.011)).rgb;
	NORMAL_MAP = normalize(mix(a, b, 0.5));
	NORMAL_MAP_DEPTH = 0.6;
	ALBEDO = deep;
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}"""
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	noise.fractal_octaves = 3
	var normal := NoiseTexture2D.new()
	normal.noise = noise
	normal.seamless = true
	normal.as_normal_map = true
	normal.bump_strength = 6.0
	normal.width = 256
	normal.height = 256
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("ripples", normal)
	arena.mats["sea"] = mat
	# The bay spans x -170..250, z -270..30; it is cut around the tide
	# basin's pit and lock (dry at low tide, below sea level behind the
	# outer gates). The swell is computed in world space: seams match.
	var bay := Rect2(-170, -270, 420, 300)
	# The cove west of the cannery's slip (lot 6), on its own.
	var cove := MeshInstance3D.new()
	var cove_plane := PlaneMesh.new()
	cove_plane.size = Vector2(90, 116)
	cove_plane.subdivide_width = 18
	cove_plane.subdivide_depth = 23
	cove.mesh = cove_plane
	cove.material_override = mat
	cove.position = Vector3(-125, -1.2, 88)
	arena.add_child(cove)
	var hole := Rect2(BasinZone.PIT_X0, BasinZone.PIT_N, BasinZone.SEA_GATE_X - BasinZone.PIT_X0, BasinZone.PIT_S - BasinZone.PIT_N)
	for part: Rect2 in [Rect2(bay.position.x, bay.position.y, bay.size.x, hole.position.y - bay.position.y),
			Rect2(bay.position.x, hole.end.y, bay.size.x, bay.end.y - hole.end.y),
			Rect2(bay.position.x, hole.position.y, hole.position.x - bay.position.x, hole.size.y),
			Rect2(hole.end.x, hole.position.y, bay.end.x - hole.end.x, hole.size.y)]:
		var sea := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = part.size
		plane.subdivide_width = maxi(int(part.size.x / 5.0), 1)
		plane.subdivide_depth = maxi(int(part.size.y / 5.0), 1)
		sea.mesh = plane
		sea.material_override = mat
		sea.position = Vector3(part.get_center().x, -1.2, part.get_center().y)
		arena.add_child(sea)
