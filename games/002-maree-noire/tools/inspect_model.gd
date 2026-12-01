extends SceneTree
## Prints the materials of an imported model (texture slots, factors).
func _initialize() -> void:
	for path in OS.get_cmdline_user_args():
		var node := (load(path) as PackedScene).instantiate()
		for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			for s in mesh.mesh.get_surface_count():
				var m := mesh.mesh.surface_get_material(s) as StandardMaterial3D
				if m:
					print("MAT %s albedo=%s tex=%s rough=%s metal=%s metaltex=%s normal=%s ao=%s" % [path.get_file(), m.albedo_color, m.albedo_texture != null, m.roughness, m.metallic, m.metallic_texture != null, m.normal_enabled, m.ao_enabled])
			print("MESH verts=%d" % mesh.mesh.surface_get_array_len(0))
		node.free()
	quit(0)
