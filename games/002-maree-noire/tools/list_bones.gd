extends SceneTree
## Prints each skeleton's bones (index, parent, global rest position) and the
## skeleton's transform, to write bone maps for retargeting.
## Usage: godot --headless --path . --script res://tools/list_bones.gd -- <scene>...


func _initialize() -> void:
	for path in OS.get_cmdline_user_args():
		var root_node := (load(path) as PackedScene).instantiate() as Node3D
		for skel: Skeleton3D in root_node.find_children("*", "Skeleton3D", true, false):
			print("SKEL %s node=%s global=%s" % [path.get_file(), skel.name, skel.transform])
			for b in skel.get_bone_count():
				var p := skel.get_bone_parent(b)
				print("  %d %s <- %s  %s" % [b, skel.get_bone_name(b), skel.get_bone_name(p) if p >= 0 else "-", skel.get_bone_global_rest(b).origin])
		root_node.free()
	quit(0)
