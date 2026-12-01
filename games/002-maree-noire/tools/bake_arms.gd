extends SceneTree
## Bakes the first-person arms from the Quaternius Universal Animation
## Library 1 (CC0): the mannequin frozen in its "Pistol_Aim_Neutral" pose
## (two hands closed on a grip, real fingers), with each vertex's bind-pose
## position in CUSTOM0 for the glove and sleeve shader.
## Source (not committed): build/asset_sources/ual1.glb
## Usage: godot --headless --path . --script res://tools/bake_arms.gd

const OUT := "res://assets/quaternius/arms_body.scn"
const POSE := "Pistol_Aim_Neutral"


func _initialize() -> void:
	var scene := load("res://build/asset_sources/ual1.glb") as PackedScene
	if scene == null:
		push_error("missing ual1.glb")
		quit(1)
		return
	var root := scene.instantiate() as Node3D
	get_root().add_child(root)
	var player := root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.play(POSE)
	player.seek(0.0, true)
	player.advance(0.0)
	var skeleton := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# Keep the posed bones as the scene's saved pose.
	var poses: Array[Transform3D] = []
	for i in skeleton.get_bone_count():
		poses.append(skeleton.get_bone_pose(i))
	player.stop()
	player.get_parent().remove_child(player)
	player.free()
	for i in poses.size():
		skeleton.set_bone_pose(i, poses[i])
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mesh.mesh = _with_rest_positions(mesh.mesh)
	get_root().remove_child(root)
	_own(root, root)
	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, OUT, ResourceSaver.FLAG_COMPRESS)
	print("BAKE arms=%s" % error_string(err))
	root.free()
	quit(0 if err == OK else 1)


func _with_rest_positions(source: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var rest := PackedFloat32Array()
		for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			rest.append_array([v.x, v.y, v.z])
		arrays[Mesh.ARRAY_CUSTOM0] = rest
		var flags: int = (source.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) \
			| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return out


func _own(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_own(child, owner_node)
