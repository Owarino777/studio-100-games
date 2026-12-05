extends SceneTree
## Drives the real scene and saves rendered frames (not mock-ups).
## Usage: godot --path . --resolution 1600x900 --script res://tools/capture.gd -- <out_dir>

var out_dir := "res://artifacts/captures"
var game: MareeGame


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	FileAccess.open(out_dir.path_join(".gdignore"), FileAccess.WRITE)
	# Never the player's own settings file.
	GameSettings.file = "user://tests_settings.cfg"
	GameSettings.load_once()
	GameSettings.language = "fr"
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate() as MareeGame
	game.auto_start = false
	game.save_enabled = false
	root.add_child(game)
	call_deferred("_run")


func _run() -> void:
	await _wait(1.5)
	await _shot("00-title")
	game.menu.close()
	paused = false
	game.start_round(1)
	_look(Vector3(0, 0.1, 12), Vector3(2, 2.5, -10))
	await _wait(2.5)
	await _shot("01-courtyard")
	for p: Vector3 in [Vector3(-1.5, 0.1, 1), Vector3(1.2, 0.1, -0.5), Vector3(3.5, 0.1, 2.5), Vector3(-4, 0.1, -1)]:
		var d := game.spawn_drowned(p)
		d.global_position = p
	_look(Vector3(0, 0.1, 9), Vector3(0, 1.4, 0))
	await _wait(1.6)
	await _shot("02-drowned-approach")
	var target: Drowned = game.drowned_alive[0]
	for candidate: Drowned in game.drowned_alive:
		if candidate.global_position.distance_to(game.player.global_position) < target.global_position.distance_to(game.player.global_position):
			target = candidate
	game.player.aim_blend = 1.0
	_look(game.player.global_position, target.global_position + Vector3(0, 1.66, 0))
	game.player._fire_one(game.player.weapons[0], false)
	await _wait(0.02)
	await _shot("03-headshot")
	game.player.give_weapon("rifle")
	await _wait(0.5)
	game.player.aim_blend = 0.0
	_look(game.player.global_position, Vector3(-6, 1.5, -16))
	for i in 6:
		game.player._fire_one(game.player.weapons[1], false)
		await _wait(0.03)
	await _shot("04-rifle-wall")
	game.player.take_damage(70.0, game.player.global_position + Vector3(0, 0, -1))
	await _wait(0.1)
	await _shot("05-low-health")
	game.player.health = Player.MAX_HEALTH
	# Ragdoll death: a Drowned shot down mid-stride, seen 1 s later.
	var victim := game.spawn_drowned(Vector3(2, 0.1, 3))
	victim.global_position = Vector3(2, 0.1, 3)
	await _wait(0.8)
	victim.take_hit(10000.0, true, Vector3(0.3, 0, -1).normalized())
	_look(Vector3(2.5, 0.1, 7.5), victim.global_position + Vector3(0, 0.2, 0))
	await _wait(1.2)
	await _shot("06-ragdoll")
	# Outfit lineup, standing still under the lamps.
	for d: Drowned in game.drowned_alive.duplicate():
		d.queue_free()
	game.drowned_alive.clear()
	var x := -2.4
	for outfit_name: String in Drowned.OUTFITS:
		Drowned.force_outfit = outfit_name
		var d := game.spawn_drowned(Vector3(x, 0.1, 2))
		d.global_position = Vector3(x, 0.1, 2)
		d.target = null
		x += 1.6
	Drowned.force_outfit = ""
	_look(Vector3(0, 0.1, 6.2), Vector3(0, 1.1, 2))
	await _wait(1.0)
	await _shot("07-outfits")
	# Zone 2: the quay gate with its price, then the quay itself.
	for d: Drowned in game.drowned_alive.duplicate():
		d.queue_free()
	game.drowned_alive.clear()
	game.player.points = 420
	_look(Vector3(13.2, 0.1, QuayZone.GATE_Z + 0.4), Vector3(16, 1.4, QuayZone.GATE_Z))
	await _wait(0.4)
	await _shot("11-quay-gate")
	game.player.points = 2000
	game.shop.try_open(game.arena.quay_door)
	await _wait(2.0)
	_look(Vector3(17.5, 0.1, -9.5), Vector3(30, 1.2, 1.0))
	await _wait(0.4)
	await _shot("12-quay")
	_look(Vector3(22.0, 0.1, 7.5), Vector3(32, 0.2, -10.0))
	await _wait(0.4)
	await _shot("13-quay-edge")
	_look(Vector3(27.5, 0.1, 9.0), Vector3(35.0, 0.5, 1.0))
	await _wait(0.4)
	await _shot("13b-trawler")
	# Zone 4: the tide basin through the quay's watertight door.
	game.player.points = 2000
	game.shop.try_open(game.arena.basin.quay_door)
	await _wait(2.0)
	_look(Vector3(BasinZone.QUAY_DOOR_X, 0.1, -17.2), Vector3(27.0, -1.0, -30.0))
	await _wait(0.4)
	await _shot("27-basin")
	_look(Vector3(21.5, BasinZone.FLOOR_Y + 0.1, -31.0), Vector3(28.0, -1.2, -23.0))
	await _wait(0.4)
	await _shot("28-basin-pit")
	_look(Vector3(25.0, 0.1, -31.0), Vector3(33.5, 1.2, -36.5))
	await _wait(0.4)
	await _shot("29-lock-keeper")
	_look(Vector3(33.5, BasinZone.ROOF_TOP + 0.1, -37.5), Vector3(22.0, -1.0, -24.0))
	await _wait(0.4)
	await _shot("30-basin-from-roof")
	# Zone 5: the dike to the lighthouse, the keeper's porch.
	game.player.points = 2000
	game.shop.try_open(game.arena.dike.gate)
	await _wait(2.0)
	_look(Vector3(DikeZone.GATE_X, 0.1, -37.5), Vector3(32.0, 6.0, -48.0))
	await _wait(0.4)
	await _shot("32-dike")
	_look(Vector3(31.0, 0.1, -45.5), Vector3(27.5, 1.2, -50.5))
	await _wait(0.4)
	await _shot("33-keeper-porch")
	# The lighthouse: its door, the stair, the lantern and the lens, the view.
	var door := Lighthouse._dir(Lighthouse.DOOR_ANGLE)
	_look(Lighthouse.AT + door * 7.5 + Vector3(0, 0.1, 0), Lighthouse.AT + Vector3(0, 1.6, 0))
	await _wait(0.4)
	await _shot("35-lighthouse-door")
	var climb := Lighthouse.STAIR_START + 50.5 * Lighthouse.TREAD
	_look(Lighthouse._p(climb, 1.3, Lighthouse.RISE * 51 + 0.05), Lighthouse._p(climb + 0.8, 1.3, Lighthouse.RISE * 51 + 2.2))
	await _wait(0.4)
	await _shot("36-lighthouse-stair")
	var lens_side := Lighthouse.lantern_door()
	_look(Lighthouse._p(lens_side, 1.9, Lighthouse.GALLERY_Y + 0.05), Lighthouse.AT + Vector3(0, Lighthouse.GALLERY_Y + 1.7, 0))
	await _wait(0.4)
	await _shot("37-lighthouse-lens")
	_look(Lighthouse._p(lens_side, 3.7, Lighthouse.GALLERY_Y + 0.05), Vector3(10.0, 0.0, -10.0))
	await _wait(0.4)
	await _shot("38-lighthouse-gallery")
	# The Guardian of the Fosse, held still for the picture.
	_look(Vector3(0.0, 0.1, 10.0), Vector3(1.0, 1.8, 3.0))
	var guardian := game.spawn_guardian(Vector3(1.0, 0.2, 3.5))
	guardian.speed = 0.0
	await _wait(1.2)
	await _shot("34-guardian")
	guardian.take_hit(guardian.max_health * 2.0, false, Vector3.FORWARD)
	await _wait(0.3)
	_look(Vector3(-2.0, Dressing.RAMPART_Y + 0.1, 14.8), Vector3(-14.0, 2.0, 14.8))
	await _wait(0.4)
	await _shot("31-wall-walk")
	# Zone 3: the lab, dark then powered; machine room; a remedy cabinet.
	game.player.points = 5000
	game.shop.try_open(game.arena.lab.door)
	await _wait(2.0)
	_look(Vector3(-17.8, 0.1, 9.5), Vector3(-29.3, 1.6, 7.0))
	await _wait(0.4)
	await _shot("14-lab-dark")
	game.restore_power()
	await _wait(0.5)
	await _shot("15-lab-tanks")
	_look(Vector3(-21.0, 0.1, -3.0), Vector3(-26.0, 1.2, -13.0))
	await _wait(0.4)
	await _shot("16-lab-machines")
	_look(Vector3(-19.2, 0.1, 12.6), Vector3(-19.2, 1.3, 15.2))
	await _wait(0.4)
	await _shot("17-remedy")
	# Tide bench, then the upgraded weapon in hand.
	var bench := game.arena.lab.bench
	_look(bench.global_position + Vector3(-2.2, 0.1, 0.6), bench.global_position + Vector3(0, 1.1, 0))
	await _wait(0.4)
	await _shot("21-bench")
	game.player.points = 5000
	game.shop.try_upgrade()
	_look(Vector3(-22.0, 0.1, -4.0), Vector3(-26.0, 1.4, -12.0))
	await _wait(1.0)
	await _shot("22-upgraded")
	# Secret quest step 2: a radio set, then the lighthouse answering in red.
	var courtyard_radio: RadioSet = game.arena.radios[1]
	_look(courtyard_radio.global_position + Vector3(0.4, -1.0, -1.6), courtyard_radio.global_position + Vector3(0, 0.25, 0))
	await _wait(0.4)
	await _shot("23-radio")
	for radio: RadioSet in game.arena.radios:
		game.tune_radio(radio)
	_look(Vector3(4.0, 0.1, 4.0), Vector3(34.0, 20.0, -48.0))
	await _wait(1.5)
	await _shot("24-red-lighthouse")
	# The long quest: a typed page read on screen, then the marked Drowned.
	var note: QuestNote = game.quest.notes[1]
	_look(note.global_position + note.global_basis.z * 1.0 + Vector3(0, -1.5, 0), note.global_position)
	await _wait(0.3)
	game.quest.read(note)
	await _wait(0.3)
	await _shot("25-note")
	game.hud.hide_note()
	game.quest.on_round(4)
	var marked := game.quest.marked
	marked.global_position = Vector3(-20.0, 0.1, 6.0)
	marked.target = null
	marked.speed = 0.0
	_look(Vector3(-20.0, 0.1, 10.5), Vector3(-20.0, 1.3, 6.0))
	await _wait(1.0)
	await _shot("26-marked")
	# Lot 2: a wall rack, the sea chest mid-draw, a Drowned at a barricade.
	_look(Vector3(7.4, 0.1, -5.2), Vector3(5.0, 1.35, -6.0))
	await _wait(0.4)
	await _shot("18-wall-rack")
	game.player.points = 2000
	_look(Vector3(-7.4, 0.1, -12.6), Vector3(-8.0, 1.0, -15.3))
	await _wait(0.2)
	game.shop.try_chest()
	await _wait(1.6)
	await _shot("19-sea-chest")
	var tearing := game.spawn_drowned(Vector3(0.5, 0.1, -20.0))
	tearing.global_position = Vector3(0.5, 0.1, -20.0)
	_look(Vector3(-1.5, 0.1, -10.5), Vector3(0, 1.0, -16.5))
	await _wait(4.5)
	await _shot("20-barricade")
	game.menu.close()
	Input.action_press("controls")
	await _wait(0.2)
	await _shot("09-tab-controls")
	Input.action_release("controls")
	game.pause_game()
	await _wait(0.3)
	await _shot("10-pause")
	game.menu.show_options(game.menu.show_pause)
	await _wait(0.2)
	await _shot("10b-options")
	game.menu.show_video()
	await _wait(0.2)
	await _shot("10f-video")
	game.menu.show_input()
	await _wait(0.2)
	await _shot("10g-input")
	game.menu.show_extras()
	await _wait(0.2)
	await _shot("10c-extras")
	var ach := game.achievements
	game.menu.show_achievements(ach.describe(), ach.done.size(), Achievements.LIST.size())
	await _wait(0.2)
	await _shot("10d-achievements")
	game.show_locker()
	await _wait(0.2)
	await _shot("10e-locker")
	# The held weapons in a finish (Laiton de scaphandrier).
	game.menu.close()
	paused = false
	game.player.viewmodel.apply_finish(Cosmetics.spec("scaphandrier"))
	_look(Vector3(-2.0, 0.1, 8.0), Vector3(-2.0, 1.2, 0.0))
	await _wait(0.5)
	await _shot("39-finish-brass")
	print("MAREE_CAPTURE done -> %s" % out_dir)
	quit(0)


func _look(from: Vector3, at: Vector3) -> void:
	var player := game.player
	player.global_position = from
	var d := at - (from + Vector3(0, 1.62, 0))
	player._yaw = atan2(-d.x, -d.z)
	player._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player._update_view(0.0, false, false)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await process_frame
	await process_frame
	var image := root.get_texture().get_image()
	image.save_png(out_dir.path_join(shot_name + ".png"))
	print("MAREE_CAPTURE %s" % shot_name)
