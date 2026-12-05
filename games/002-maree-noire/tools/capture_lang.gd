extends SceneTree
## Real-render shots of the game in one language: title, Options, in-game
## HUD with a prompt, a page, the achievements. For checking a translation
## and for store screenshots in that language.
## godot --path . --resolution 1600x900 --script res://tools/capture_lang.gd -- <out_dir> <locale>

var game: MareeGame


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	# Never the player's own settings file.
	GameSettings.file = "user://tests_settings.cfg"
	GameSettings.load_once()
	GameSettings.language = args[1] if args.size() > 1 else "en"
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	game.save_enabled = false
	root.add_child(game)
	call_deferred("_run", args[0])


func _run(out_dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	FileAccess.open(out_dir.path_join(".gdignore"), FileAccess.WRITE)
	var lang := GameSettings.language
	await create_timer(1.0).timeout
	game.menu.show_title()
	await _shot(out_dir, lang + "-title")
	game.menu.show_options(game.menu.show_title)
	await _shot(out_dir, lang + "-options")
	game.menu.show_keys()
	await _shot(out_dir, lang + "-keys")
	game.menu.show_interface()
	await _shot(out_dir, lang + "-interface")
	game.menu.show_video()
	await _shot(out_dir, lang + "-video")
	game.menu.close()
	paused = false
	game.start_round(1)
	var note: QuestNote = game.quest.notes[0]
	game.player.global_position = note.global_position + Vector3(0, -1.4, 1.2)
	game.player._yaw = 0.0
	await create_timer(2.0).timeout
	await _shot(out_dir, lang + "-hud")
	# A customised crosshair and two sounds shown on screen.
	GameSettings.crosshair = 3
	GameSettings.crosshair_colour = 2
	GameSettings.sound_cues = true
	var basis := game.player.global_transform.basis
	game.hud.sound_cue("Grognement", game.player.global_position + basis.z * 4.0 - basis.x * 2.0, true, Hud.GROAN_REACH)
	game.hud.sound_cue("Corne de brume", game.audio.foghorn.global_position)
	await _shot(out_dir, lang + "-hud-custom")
	GameSettings.crosshair = 0
	GameSettings.crosshair_colour = 0
	GameSettings.sound_cues = false
	game.quest.read(note)
	await _shot(out_dir, lang + "-note")
	game.hud.hide_note()
	game.menu.show_achievements(game.achievements.describe(), game.achievements.done.size(), Achievements.LIST.size())
	await _shot(out_dir, lang + "-achievements")
	print("MAREE_CAPTURE done")
	quit(0)


func _shot(out_dir: String, shot: String) -> void:
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png(out_dir.path_join(shot + ".png"))
	print("MAREE_CAPTURE %s" % shot)
