extends SceneTree
## Prints each Poly Haven model's bounds (size and centre, metres), to place
## it without guessing. Usage: godot --headless --path . --script res://tools/model_bounds.gd -- id ...


func _initialize() -> void:
	for id: String in OS.get_cmdline_user_args():
		var scene := load("res://assets/polyhaven/models/%s/%s_1k.gltf" % [id, id]) as PackedScene
		if scene == null:
			print("BOUNDS %s missing" % id)
			continue
		var node := scene.instantiate() as Node3D
		root.add_child(node)
		var box := PaidDoor.bounds(node)
		print("BOUNDS %s size=%s centre=%s" % [id, box.size, box.get_center()])
		node.queue_free()
	quit(0)
