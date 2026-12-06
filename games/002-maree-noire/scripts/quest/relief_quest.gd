class_name ReliefQuest
extends Node3D
## Side quest "La relève" (docs/STORY.md), the sequel to "Les feux de Job".
## Job has rowed to the lighthouse to fetch his son Yves, the second
## keeper; neither is ever seen up close. Once the player reaches the
## lighthouse's terrace after Job's quest:
##  1 called: Job's voice from the reef. Yves has barricaded himself in
##    the keeper's house and opens to no one; Job left the Bel-Espoir's
##    lantern on the east parapet (his leg will not take him over it).
##  2 the lantern is carried.
##  3 it is set down at the keeper's door: Yves answers through it, and
##    will not open while the Drowned climb: hold until the low tide.
##  4 at the low tide he draws the bar: the door opens a crack, his log
##    lies on the doorstep.
##  5 the log is read (what became of Fañch Quéméneur): the two of them
##    row home, two lanterns on the water; the two fire pots on the
##    terrace are lit (the Drowned hesitate where they climb up), and
##    Yves's things join Job's corner at the lifeboat house. Achievement.

signal stage_changed(stage: int)

const CALLED := 1
const CARRIED := 2
const HOLD := 3
const OPEN := 4
const DONE := 5
## The Bel-Espoir's lantern on the east parapet's coping (0.6 m high).
const PARAPET_LANTERN := Vector3(40.2, 0.6, -45.2)
## The keeper's door (Lighthouse._house) and its doorstep.
const DOOR := Lighthouse.AT + Lighthouse.HOUSE + Vector3(-0.4, 0.0, Lighthouse.HOUSE_SIZE.z / 2.0)
const DOORSTEP := DOOR + Vector3(0.0, 0.0, 0.55)
## Where the lantern is set down: west of the door, clear of its swing.
const LANTERN_DOWN := DOOR + Vector3(-0.8, 0.015, 0.32)
## His log, slid out onto the doorstep.
const LOG_AT := DOOR + Vector3(-0.12, 0.016, 0.62)
## The door opens outwards on its east hinge, a crack.
const DOOR_OPEN := 0.45
## The terrace's two fire pots, by the places the Drowned climb over the
## parapets (DikeZone.SPAWNS): north-east, and north of the house.
const TERRACE_FIRES := [Vector3(39.35, 0.0, -50.8), Vector3(29.5, 0.0, -53.2)]
const REACH := 1.6
const DOOR_REACH := 1.2
## Yves opens only with the player near enough to hear him.
const HEARING := 30.0
const VOICE_JOB := "Job, sur les rochers"
const VOICE_YVES := "Yves, derrière la porte"
const LINES := {
	"call": [VOICE_JOB, "Gendarme ! Par ici, sur les rochers. J'ai échoué la plate sur le récif et ma jambe ne passe plus le parapet. Yves s'est enfermé chez le gardien : il ne m'ouvre pas, il croit que tout ce qui frappe vient de la mer. J'ai posé ma lanterne sur le parapet, côté est. Porte-la devant sa porte : celle du Bel-Espoir, il la connaît depuis qu'il est petit."],
	"door": [VOICE_YVES, "La lanterne du Bel-Espoir… Papa est là ? Et vous, qui êtes-vous ? Un gendarme. Ils sont dans les rochers, je les entends gratter. Je n'ouvre pas tant qu'ils montent. Tenez jusqu'à la marée basse."],
	"open": [VOICE_YVES, "La mer redescend. J'ai tiré la barre. Ne me demandez pas de sortir tout de suite. Mon livre est sur le seuil : lisez-le. Il faut que quelqu'un sache, pour Fañch."],
	"home": [VOICE_JOB, "Je l'ai, gendarme. On rentre au bourg tant que la mer est basse. Yves a mis le reste du pétrole dans les deux feux de la terrasse : là où ils montent, ils hésiteront."],
}
const ORDER := ["call", "door", "open", "home"]
const LOG_TITLE := "Livre de quart d'Yves Le Bihan"
const LOG_TEXT := "13 novembre. Le car du bourg est passé à six heures. On ne quitte pas un phare : Fañch et moi, on reste. Papa aussi, je le connais, à cause de ses feux.\n14 novembre, 0 h 40. Le feu a viré au rouge et la lentille a éclaté. Fañch est descendu sur les rochers chercher les éclats avec la lampe-tempête. Une lame l'a pris sous mes yeux.\n14 novembre, marée du soir. Fañch est remonté par les rochers. Il avait la lumière du phare dans les yeux. Il a frappé à la porte comme on frappe chez soi. Je n'ai pas ouvert.\nDepuis, ils frappent tous. Je compte les coups jusqu'à la marée basse.\nS'il revient, rendez-le à la mer, sur le quai, comme il l'écrivait dans son carnet.\n— Y. Le Bihan, second gardien"

var game: MareeGame
var stage := 0
## Yves opens at the low tide after this round.
var hold_round := 0
var heard: Array[String] = []
var lantern: Node3D
var lantern_down: Node3D
var log_book: QuestNote
var fires: Array[Brazier] = []
var door_pivot: Node3D
## The dark of the house behind the door, and the lamplight on the step.
var _inside: MeshInstance3D
var _spill: OmniLight3D
var _cue := false
var _corner_done := false


func setup(owner_game: MareeGame) -> void:
	game = owner_game
	var arena := game.arena
	var d := BourgDressing.helper(arena)
	lantern = _lantern(d, PARAPET_LANTERN, 0.6)
	lantern.visible = false
	lantern_down = _lantern(d, LANTERN_DOWN, -0.3)
	lantern_down.visible = false
	for at: Vector3 in TERRACE_FIRES:
		var fire := Brazier.new()
		fire.setup(arena, at)
		fire.set_lit(false)
		fires.append(fire)
	d.finish()
	_door()
	log_book = JobQuest.open_book(arena, LOG_AT, "yves", LOG_TITLE, LOG_TEXT)
	log_book.rotation.y = -0.35
	log_book.visible = false


## The same hurricane lantern as on the calvary, with its own small flame.
func _lantern(d: BourgDressing, at: Vector3, yaw: float) -> Node3D:
	var holder := Node3D.new()
	game.arena.add_child(holder)
	holder.global_position = at
	var model := d.put("Lantern_01", at, yaw, false)
	model.reparent(holder, true)
	var flame := Brazier.new()
	flame.setup(game.arena, at + Vector3(0, 0.13, 0), true)
	flame.remove_from_group("lanterns")
	flame.reparent(holder, true)
	return holder


## The keeper's door, hung on its east hinge so it can open outwards; the
## dark of the house and a lamp's light are shown only once it opens. A
## thin collider keeps the open door solid.
func _door() -> void:
	var door: MeshInstance3D = game.arena.lighthouse.keeper_door
	door_pivot = Node3D.new()
	door_pivot.name = "KeeperDoorHinge"
	game.arena.add_child(door_pivot)
	door_pivot.global_position = door.global_position + Vector3(Lighthouse.DOOR_W / 2.0, 0, 0)
	door.reparent(door_pivot, true)
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(Lighthouse.DOOR_W, 2.0, 0.08)
	shape.shape = box
	body.add_child(shape)
	body.position = door.position
	door_pivot.add_child(body)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.012, 0.01, 0.008)
	dark.emission_enabled = true
	dark.emission = Color(0.9, 0.48, 0.16)
	dark.emission_energy_multiplier = 0.06
	dark.roughness = 1.0
	_inside = MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(Lighthouse.DOOR_W - 0.04, 1.96, 0.01)
	_inside.mesh = plane
	_inside.material_override = dark
	_inside.position = DOOR + Vector3(0, 0.98, 0.005)
	_inside.visible = false
	game.arena.add_child(_inside)
	_spill = OmniLight3D.new()
	_spill.light_color = Color(1.0, 0.66, 0.32)
	_spill.light_energy = 1.3
	_spill.omni_range = 4.0
	_spill.position = DOOR + Vector3(-0.1, 0.9, 0.55)
	_spill.visible = false
	game.arena.add_child(_spill)


func to_dict() -> Dictionary:
	return {"stage": stage, "hold_round": hold_round, "heard": heard.duplicate()}


## From a save: the lantern where it was, the door as it was; a punt that
## had gone home lies at the slip.
func restore(data: Variant) -> void:
	if not data is Dictionary:
		return
	var saved := data as Dictionary
	stage = clampi(int(saved.get("stage", 0)), 0, DONE)
	hold_round = maxi(0, int(saved.get("hold_round", 0)))
	for key: Variant in saved.get("heard", []):
		if LINES.has(str(key)) and not heard.has(str(key)):
			heard.append(str(key))
	lantern.visible = stage == CALLED
	lantern_down.visible = stage >= HOLD and stage < DONE
	if stage >= OPEN:
		_open_door(false)
	if stage >= DONE:
		_finish(false)


func update(_delta: float) -> void:
	var at := game.player.global_position
	if stage == 0 and game.job.stage == JobQuest.DONE and MapArea.zone_at(at) == "Digue et Phare" and at.z < DikeZone.CAUSE_N:
		_set_stage(CALLED)
		lantern.visible = true
		say("call")
	if stage == HOLD and _tide_low() and at.distance_to(DOOR) < HEARING:
		_set_stage(OPEN)
		_open_door(true)
		say("open")
	if stage == DONE:
		JobQuest.hesitate(game.drowned_alive, TERRACE_FIRES)
	if _cue and not game.hud.note_panel.visible:
		_cue = false
		game.hud.show_banner(Lang.t("Deux lanternes sur l'eau"))


## The low tide after the round Yves asked the player to hold.
func _tide_low() -> bool:
	return game.round_number >= hold_round and game.rounds.intermission > 0.0


## [prompt, action] for [E] here, or [].
func interaction(at: Vector3) -> Array:
	if stage == CALLED and _flat(at, PARAPET_LANTERN) < REACH:
		return ["[E]  Prendre la lanterne du Bel-Espoir", take_lantern]
	var at_door := _flat(at, DOORSTEP) < DOOR_REACH
	if at_door and stage == CARRIED:
		return ["[E]  Poser la lanterne devant la porte du gardien", set_lantern]
	if at_door and stage == HOLD:
		return ["Porte barrée  ·  Yves attend la marée basse", _wait]
	if stage >= OPEN and log_book.can_reach(at):
		return [Lang.t("[E]  Lire : %s") % Lang.t(LOG_TITLE), read_log]
	if at_door and stage < HOLD:
		return ["Porte barrée de l'intérieur", _barred]
	return []


func take_lantern() -> void:
	if stage != CALLED:
		return
	lantern.visible = false
	game.audio.play_one("pickup", -4.0)
	game.hud.show_pickup(Lang.t("LANTERNE DU BEL-ESPOIR"))
	_set_stage(CARRIED)


func set_lantern() -> void:
	if stage != CARRIED:
		return
	lantern_down.visible = true
	game.audio.play_one("cork", -8.0)
	# A round in progress is the one to hold; at low tide, the next one.
	hold_round = game.round_number + (1 if game.rounds.intermission > 0.0 or game.round_number == 0 else 0)
	say("door")
	_set_stage(HOLD)


func read_log() -> void:
	if game.hud.note_panel.visible:
		game.hud.hide_note()
		return
	game.read_note(log_book)
	game.audio.play_one("page", -6.0)
	game.hud.show_note(LOG_TITLE, LOG_TEXT)
	if stage == OPEN:
		_set_stage(DONE)
		_finish(true)
		game.achievements.unlock("RELIEF")
		_cue = true


func _wait() -> void:
	say("door")


func _barred() -> void:
	game.audio.play_one("creak", -10.0)
	game.hud.show_pickup(Lang.t("Personne ne répond. On entend bouger à l'intérieur."))


## Yves draws the bar: the door swings out a crack, the lamp inside.
func _open_door(animated: bool) -> void:
	_inside.visible = true
	_spill.visible = true
	log_book.visible = true
	if animated:
		game.audio.play_one("creak", -4.0)
		door_pivot.create_tween().tween_property(door_pivot, "rotation:y", DOOR_OPEN, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		door_pivot.rotation.y = DOOR_OPEN


## The log read: the fires on the terrace burn, the lantern goes with
## them, the punt rows home and Yves's things join his father's corner.
func _finish(animated: bool) -> void:
	lantern_down.visible = false
	for fire in fires:
		fire.set_lit(true)
	if animated:
		game.audio.play_one("ignite", -6.0)
		say("home")
		game.job.row_home()
	else:
		game.job.home_now()
	_corner()


## At the lifeboat house, by Job's straw mattress: a second blanket
## folded on the floor with a keeper's cap on it, a second mug.
func _corner() -> void:
	if _corner_done:
		return
	_corner_done = true
	var d := BourgDressing.helper(game.arena)
	var wool := StandardMaterial3D.new()
	wool.albedo_color = Color(0.17, 0.19, 0.25)
	wool.roughness = 1.0
	# Folded in two, the upper half a little shorter.
	var folded := d.piece(Vector3(0.5, 0.05, 0.85), JobQuest.CORNER + Vector3(0.95, 0.025, 0.3), wool)
	folded.name = "YvesBlanket"
	var fold := d.piece(Vector3(0.48, 0.04, 0.6), JobQuest.CORNER + Vector3(0.95, 0.07, 0.4), wool)
	fold.rotation.y = 0.04
	var navy := StandardMaterial3D.new()
	navy.albedo_color = Color(0.06, 0.07, 0.11)
	navy.roughness = 0.8
	var cap := MeshInstance3D.new()
	var crown := CylinderMesh.new()
	crown.top_radius = 0.115
	crown.bottom_radius = 0.1
	crown.height = 0.07
	cap.mesh = crown
	cap.material_override = navy
	cap.position = JobQuest.CORNER + Vector3(0.95, 0.09 + 0.035, 0.42)
	game.arena.add_child(cap)
	cap.add_to_group("dressing")
	var peak := d.piece(Vector3(0.14, 0.012, 0.07), cap.position + Vector3(0, -0.029, 0.13), navy)
	peak.rotation.x = 0.15
	var badge := StandardMaterial3D.new()
	badge.albedo_color = Color(0.62, 0.46, 0.2)
	badge.metallic = 0.9
	badge.roughness = 0.35
	d.piece(Vector3(0.04, 0.03, 0.006), cap.position + Vector3(0, 0.005, 0.104), badge)
	var tin := StandardMaterial3D.new()
	tin.albedo_color = Color(0.42, 0.36, 0.3)
	tin.metallic = 0.6
	tin.roughness = 0.5
	var mug := MeshInstance3D.new()
	var cup := CylinderMesh.new()
	cup.top_radius = 0.045
	cup.bottom_radius = 0.04
	cup.height = 0.1
	mug.mesh = cup
	mug.material_override = tin
	mug.position = Vector3(JobQuest.CORNER.x + 0.2, 0.05, 31.0)
	game.arena.add_child(mug)
	mug.add_to_group("dressing")
	d.finish()


## A voice through the door or from the reef, typed like the radio; kept
## in the notebook.
func say(key: String) -> void:
	if not heard.has(key):
		heard.append(key)
	var line: Array = LINES[key]
	game.hud.show_intro("%s — %s" % [Lang.t(line[0]).to_upper(), Lang.t(line[1])])
	print("MAREE_RELIEF %s" % key)


## Notebook pages: what they said, in order, then Yves's log once read.
func journal() -> Array:
	var pages := []
	for key: String in ORDER:
		if heard.has(key):
			pages.append([LINES[key][0], LINES[key][1]])
	if stage >= DONE:
		pages.append([LOG_TITLE, LOG_TEXT])
	return pages


func _set_stage(value: int) -> void:
	if value <= stage:
		return
	stage = value
	stage_changed.emit(stage)
	game.telemetry.track("relief", {"stage": stage, "round": game.round_number})
	print("MAREE_RELIEF_STAGE %d" % stage)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
