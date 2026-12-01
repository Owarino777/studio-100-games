extends SceneTree
## Bakes a lean Drowned character from the Quaternius Universal Animation
## Libraries (CC0): the rigged mannequin as a scene plus only the animations
## the game uses. Keeps the repository small (no full 15 MB libraries).
## Sources (not committed): build/asset_sources/ual1.glb, ual2.glb
## Usage: godot --headless --path . --script res://tools/bake_drowned.gd

const OUT := "res://assets/quaternius/"
## Only animations authored on the UAL2 mannequin rig: UAL1 clips target a
## different rig (Rig/Skeleton3D, DEF- bones) and silently did nothing.
## Deaths are physical (ragdoll), not animated.
const WANTED := {
	"ual2": ["Zombie_Walk_Fwd", "Zombie_Idle", "Zombie_Scratch", "Hit_Knockback"],
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var library := AnimationLibrary.new()
	var body: Node3D
	for source: String in WANTED:
		var scene := load("res://build/asset_sources/%s.glb" % source) as PackedScene
		if scene == null:
			push_error("missing source %s.glb" % source)
			quit(1)
			return
		var root_node := scene.instantiate() as Node3D
		var player := root_node.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for anim_name: String in WANTED[source]:
			var anim := player.get_animation(anim_name)
			if anim == null:
				push_error("missing animation %s in %s" % [anim_name, source])
				quit(1)
				return
			library.add_animation(anim_name, anim.duplicate(true))
		if source == "ual2":
			body = root_node
			player.get_parent().remove_child(player)
			player.free()
			for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
				mesh.mesh = _with_rest_positions(mesh.mesh)
			_own(body, body)
	var packed := PackedScene.new()
	packed.pack(body)
	var a := ResourceSaver.save(packed, OUT + "drowned_body.scn", ResourceSaver.FLAG_COMPRESS)
	var b := ResourceSaver.save(library, OUT + "drowned_anims.res", ResourceSaver.FLAG_COMPRESS)
	print("BAKE body=%s anims=%s (%d animations)" % [error_string(a), error_string(b), library.get_animation_list().size()])
	quit(0 if a == OK and b == OK else 1)


## Copies each vertex's bind-pose position into CUSTOM0, so the clothing
## shader paints the body, not the animated pose (a corpse lying down kept
## turning "all trousers" when regions used the skinned position).
func _with_rest_positions(source: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var rest := PackedFloat32Array()
		for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			rest.append_array([v.x, v.y, v.z])
		arrays[Mesh.ARRAY_CUSTOM0] = rest
		var flags: int = (source.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) 			| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		out.surface_set_material(surface, source.surface_get_material(surface))
	return out


func _own(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_own(child, owner_node)
