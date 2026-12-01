extends SceneTree
## Prints the bounds of imported models, to place them in code.
## Usage: godot --headless --path . --script res://tools/measure_models.gd -- res://a.glb ...

func _initialize() -> void:
	for path in OS.get_cmdline_user_args():
		var scene := load(path) as PackedScene
		if scene == null:
			print("MEASURE %s missing" % path)
			continue
		var node := scene.instantiate() as Node3D
		root.add_child(node)
		var box := _bounds(node, Transform3D.IDENTITY)
		print("MEASURE %s size=%s center=%s" % [path.get_file(), box.size, box.get_center()])
		# Modular kits: one line per top-level piece.
		var top: Node = node
		while top.get_child_count() == 1:
			top = top.get_child(0)
		if top.get_child_count() > 1:
			for child in top.get_children():
				var b := _bounds(child, Transform3D.IDENTITY)
				print("  PIECE %s size=%s center=%s" % [child.name, b.size, b.get_center()])
		node.free()
	quit(0)


func _bounds(node: Node, xform: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	var local := xform * ((node as Node3D).transform if node is Node3D else Transform3D.IDENTITY)
	if node is MeshInstance3D:
		result = local * (node as MeshInstance3D).get_aabb()
		first = false
	for child in node.get_children():
		var b := _bounds(child, local)
		if b.size == Vector3.ZERO:
			continue
		result = b if first else result.merge(b)
		first = false
	return result
