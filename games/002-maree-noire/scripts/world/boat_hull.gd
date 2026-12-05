class_name BoatHull
extends RefCounted
## A double-ended wooden hull lofted in code (the Breton canots and the
## lifeboat are double-ended): stations along the length, a U section
## pinched to a point at bow and stern, the sheer rising at the ends.
## Painted by height with vertex colours: antifouling below the waterline,
## the topsides, a band under the gunwale. Open (both sides drawn), so the
## inside shows from above; turned keel up for boats laid on the shore.
## Replaces the lifeboat's old upturned prism (it read as a white wedge).

const STATIONS := 18
const RIBS := 12


## A hull `length` x `beam`, `depth` from keel to gunwale amidships; its
## keel's middle at `at` (or its gunwale, keel up, when `upturned`).
static func build(parent: Node, at: Vector3, length: float, beam: float, depth: float, yaw: float,
		top: Color, band: Color, bottom: Color, upturned: bool = false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: Array = []
	for i in STATIONS + 1:
		var t := lerpf(-1.0, 1.0, float(i) / STATIONS)
		var half := beam / 2.0 * pow(maxf(1.0 - pow(absf(t), 2.2), 0.0), 0.55)
		var sheer := depth * (1.0 + 0.22 * t * t)
		var row: Array[Vector3] = []
		for j in RIBS + 1:
			var u := lerpf(-1.0, 1.0, float(j) / RIBS)
			var y := sheer * pow(absf(u), 2.4) + depth * 0.02
			row.append(Vector3(half * u, y, t * length / 2.0))
		grid.append(row)
	for i in STATIONS:
		for j in RIBS:
			var a: Vector3 = grid[i][j]
			var b: Vector3 = grid[i + 1][j]
			var c: Vector3 = grid[i + 1][j + 1]
			var d: Vector3 = grid[i][j + 1]
			for v: Vector3 in [a, b, c, a, c, d]:
				var h := v.y / depth
				st.set_color(bottom if h < 0.32 else (band if h > 0.84 else top))
				st.add_vertex(v)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = _paint()
	var basis := Basis(Vector3.UP, yaw)
	if upturned:
		basis = basis * Basis(Vector3.FORWARD, PI)
	node.transform = Transform3D(basis, at + (Vector3(0, depth * 1.1, 0) if upturned else Vector3.ZERO))
	node.name = "Hull"
	parent.add_child(node)
	node.add_to_group("dressing")
	# Gunwale capping, thwarts inside (not on a boat laid keel up).
	if not upturned:
		for k in 3:
			var thwart := MeshInstance3D.new()
			var box := BoxMesh.new()
			var z := (k - 1) * length * 0.25
			# Inside the planking at the thwart's height (it poked through).
			var width := 2.0 * inner_half(z / (length / 2.0), 0.72 * depth, beam, depth) - 0.06
			box.size = Vector3(width, 0.05, 0.22)
			thwart.mesh = box
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.36, 0.26, 0.16)
			wood.roughness = 0.8
			thwart.material_override = wood
			thwart.position = Vector3(0, depth * 0.72, z)
			node.add_child(thwart)
	return node


## The hull's half-width at station `t` (-1 bow to 1 stern) and height `y`
## above the keel: where a thwart or a name must stop.
static func inner_half(t: float, y: float, beam: float, depth: float) -> float:
	var half := beam / 2.0 * pow(maxf(1.0 - pow(absf(t), 2.2), 0.0), 0.55)
	var sheer := depth * (1.0 + 0.22 * t * t)
	return half * pow(clampf((y - depth * 0.02) / sheer, 0.0, 1.0), 1.0 / 2.4)


static var _shader: Shader


## Painted outside (vertex colours), bare varnished wood inside.
static func _paint() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec3 inside = vec3(0.26, 0.17, 0.1);
	ALBEDO = FRONT_FACING ? COLOR.rgb : inside;
	ROUGHNESS = FRONT_FACING ? 0.6 : 0.8;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}"""
	var material := ShaderMaterial.new()
	material.shader = _shader
	return material
