extends SceneTree
## Lists the animations (length, loop mode) of the asset sources and of the
## baked library, to choose and check the subset the game keeps.
## Usage: godot --headless --path . --script res://tools/list_anims.gd


func _initialize() -> void:
	for source: String in ["ual1", "ual2"]:
		var path := "res://build/asset_sources/%s.glb" % source
		if not ResourceLoader.exists(path):
			continue
		var root_node := (load(path) as PackedScene).instantiate()
		var player := root_node.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var names: Array[String] = []
		for anim_name in player.get_animation_list():
			names.append(anim_name)
		print("%s: %s" % [source, ", ".join(names)])
		root_node.free()
	var lib := load("res://assets/quaternius/drowned_anims.res") as AnimationLibrary
	for anim_name in lib.get_animation_list():
		var anim := lib.get_animation(anim_name)
		print("baked %s length=%.2f loop=%d" % [anim_name, anim.length, anim.loop_mode])
	quit(0)
