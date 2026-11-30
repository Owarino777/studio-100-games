extends SceneTree
## Bakes a lean Drowned character from the Quaternius Universal Animation
## Libraries (CC0): the rigged mannequin as a scene plus only the animations
## the game uses. Keeps the repository small (no full 15 MB libraries).
## Sources (not committed): build/asset_sources/ual1.glb, ual2.glb
## Usage: godot --headless --path . --script res://tools/bake_drowned.gd

const OUT := "res://assets/quaternius/"
const WANTED := {
	"ual2": ["Zombie_Walk_Fwd", "Zombie_Idle", "Zombie_Scratch", "Hit_Knockback"],
	"ual1": ["Death01", "Hit_Head", "Hit_Chest"],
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
			_own(body, body)
	var packed := PackedScene.new()
	packed.pack(body)
	var a := ResourceSaver.save(packed, OUT + "drowned_body.scn", ResourceSaver.FLAG_COMPRESS)
	var b := ResourceSaver.save(library, OUT + "drowned_anims.res", ResourceSaver.FLAG_COMPRESS)
	print("BAKE body=%s anims=%s (%d animations)" % [error_string(a), error_string(b), library.get_animation_list().size()])
	quit(0 if a == OK and b == OK else 1)


func _own(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_own(child, owner_node)
