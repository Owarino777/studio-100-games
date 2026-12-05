extends SceneTree
## Renders models side by side on a grey ground, to check each one (era,
## scale, look) before placing it (STORY.md, "Objets").
## Usage: godot --path . --resolution 1600x700 --script res://tools/lineup_models.gd -- <out.png> res://a.gltf ...
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.35, 0.38, 0.42)
	env.environment.ambient_light_color = Color(1, 1, 1)
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(sun)
	var x := 0.0
	for path in args.slice(1):
		var n := (load(path) as PackedScene).instantiate() as Node3D
		root.add_child(n)
		n.position = Vector3(x, 0, 0)
		x += 2.6
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(x / 2.0 - 1.3, 2.2, 9.0), Vector3(x / 2.0 - 1.3, 0.8, 0))
	cam.fov = 60
	for k in 20:
		await process_frame
	root.get_texture().get_image().save_png(args[0])
	quit(0)
