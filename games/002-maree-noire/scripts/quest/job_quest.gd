class_name JobQuest
extends Node3D
## Side quest "Les feux de Job" (docs/STORY.md). Job Le Bihan, the old
## skipper who refused the evacuation bus, keeps fires burning in the
## village for the men still at sea. He is never seen: a voice from the
## dark, his things, a lantern going away on the water.
##  1 heard: on entering the village, he calls out. Three of his fires are
##    cold and he can no longer walk; there is lamp oil at the cannery.
##  2 the oil can is carried: the three fires can be lit again. A lit fire
##    makes the Drowned walking by it hesitate (FIRE_SLOW), for good.
##  3 the three fires burn: one lantern is still out on the calvary,
##    the one for his son Yves, the lighthouse keeper on duty since the 12th.
##  4 the lantern is lit: his book is at the lifeboat house.
##  5 the book is read: he has left in the punt for the lighthouse; his
##    lantern is seen rowing away beyond the slip. Achievement.
## Short and readable, like the wax crosses; every line he says goes in
## the notebook so the way is never lost.

signal stage_changed(stage: int)

const MET := 1
const FUEL := 2
const LANTERN := 3
const BOOK := 4
const DONE := 5
## The three fires that start cold: in the street at the alley's mouth,
## on the square by the calvary, on the square's east side.
const FIRES := [Vector3(8.3, 0.0, 46.0), Vector3(-5.4, 0.0, 71.8), Vector3(17.5, 0.0, 86.0)]
## Yves's lantern, on the calvary's top step (BourgDressing._square).
const LANTERN_AT := Vector3(2.2, 0.9, 77.8)
## The oil can, against the cannery's boiler (CanneryDressing._works).
const CAN_AT := Vector3(-31.9, 0.0, 65.0)
## His corner in the lifeboat house, along the west wall north of the
## side door: a straw mattress, a crate for a table, his book on it.
const CORNER := Vector3(50.8, 0.0, 29.6)
## On the crate's lid (wooden_crate_01 is 0.35 m high, 0.83 m long).
const BOOK_AT := Vector3(51.3, 0.355, 31.85)
const REACH := 1.8
const LANTERN_REACH := 2.4
const FIRE_RADIUS := 3.5
const FIRE_SLOW := 0.55
## The way into the village from the fort gate: past the checkpoint.
const VILLAGE_Z := 30.0
const VOICE := "Job, dans le noir"
const LINES := {
	"meet": "Hé, le gendarme ! Non, ne me cherche pas. Mes feux meurent et ma jambe ne me porte plus. Il y a un bidon de pétrole à la conserverie, contre la chaudière. Rallume-les, sinon ils remontent jusqu'ici.",
	"fire1": "Voilà. Le feu, ils n'aiment pas : ils hésitent, ils tournent autour. Ça te laisse le temps.",
	"fire2": "Encore un. En 51, j'ai allumé toute la grève pour mon frère René. Il n'est jamais rentré.",
	"fire3": "Il reste une lanterne sur le calvaire, la mienne. Elle est pour Yves, mon fils. Il est de quart au phare depuis le 12.",
	"lantern": "Merci, petit. Maintenant je peux aller le chercher : les feux tiendront sans moi. Mon livre est à l'abri du canot. Lis-le, tu comprendras.",
}
const ORDER := ["meet", "fire1", "fire2", "fire3", "lantern"]
const BOOK_TITLE := "Livre de Job Le Bihan"
const BOOK_TEXT := "13 novembre. Le car est parti à six heures. Je suis resté : il faut quelqu'un pour les feux, et Yves est là-bas sur sa roche avec Quéméneur.\nOn a toujours allumé la grève pour ceux qui rentrent de nuit. Ceux de la Fosse ne rentrent pas : ils suivent le phare. Le feu les fait hésiter. Ce n'est pas de la peur, c'est qu'ils reconnaissent quelque chose.\nLa croix sans nom du scaphandrier, c'est moi qui l'ai taillée. Personne ne savait son nom. Je l'ai posée au labo, là où il est descendu.\n14 novembre. Le phare a viré au rouge et Yves ne répond plus. Je prends la plate.\nSi le gendarme lit ceci : garde les feux.\n— Job Le Bihan, patron du Bel-Espoir"
## The punt's way from the slip to the lighthouse's rock, in seconds.
const ROW := [Vector3(56.5, -1.25, 5.0), Vector3(54.0, -1.25, -8.0), Vector3(46.0, -1.25, -30.0), Vector3(41.5, -1.25, -41.0)]
const ROW_TIME := 75.0

var game: MareeGame
var stage := 0
var fuel := false
## Indices into FIRES lit again by the player.
var lit: Array[int] = []
var heard: Array[String] = []
var fires: Array[Brazier] = []
var lantern: Brazier
var can: Node3D
var book: QuestNote
var boat: Node3D
## The punt's hull and crew, bobbing inside `boat` (which the tween moves).
var _bob: Node3D
var _oars: Array[Node3D] = []
var _t := 0.0
## The banner waits for the book's page to close (it showed behind it).
var _cue := false


func setup(owner_game: MareeGame) -> void:
	game = owner_game
	var arena := game.arena
	for at: Vector3 in FIRES:
		var fire := _nearest("fires", at, 0.6)
		fires.append(fire)
		if fire != null:
			fire.set_lit(false)
	lantern = _nearest("lanterns", LANTERN_AT, 0.3)
	if lantern != null:
		lantern.set_lit(false)
	var d := BourgDressing.helper(arena)
	can = d.put("metal_jerrycan", CAN_AT, 0.4, false)
	_corner(d)
	d.finish()


func _nearest(group: String, at: Vector3, within: float) -> Brazier:
	for node in game.get_tree().get_nodes_in_group(group):
		if node is Brazier and (node as Brazier).global_position.distance_to(at) < within:
			return node
	return null


## His corner: a straw mattress and a grey blanket thrown back, a crate
## with his oil lamp still burning, a mug, his tobacco tin, his book.
func _corner(d: BourgDressing) -> void:
	var arena := game.arena
	var mattress := d.piece(Vector3(0.85, 0.16, 1.95), CORNER + Vector3(0, 0.08, 0), BourgDressing.hessian())
	mattress.name = "JobMattress"
	var wool := StandardMaterial3D.new()
	wool.albedo_color = Color(0.3, 0.29, 0.27)
	wool.roughness = 1.0
	var blanket := d.piece(Vector3(0.9, 0.05, 1.1), CORNER + Vector3(0.05, 0.19, 0.4), wool)
	blanket.rotation = Vector3(0.0, 0.12, 0.04)
	var fold := d.piece(Vector3(0.9, 0.09, 0.3), CORNER + Vector3(0.08, 0.22, -0.2), wool)
	fold.rotation.y = 0.1
	# A rolled sack for a pillow at the north end, his sea boots left by it
	# (he went in his clogs).
	var pillow := MeshInstance3D.new()
	var roll := CapsuleMesh.new()
	roll.radius = 0.1
	roll.height = 0.7
	pillow.mesh = roll
	pillow.material_override = BourgDressing.hessian()
	pillow.rotation.z = PI / 2.0
	pillow.position = CORNER + Vector3(0, 0.24, -0.78)
	arena.add_child(pillow)
	d.put("rubber_boots", CORNER + Vector3(0.75, 0.0, -0.75), 1.3, false)
	d.put("wooden_crate_01", BOOK_AT + Vector3(0.0, -0.355, 0.0), PI / 2.0, true)
	# The same hurricane lantern as those on the calvary, still burning.
	d.put("Lantern_01", BOOK_AT + Vector3(0.02, 0.0, -0.3), 0.4, false)
	var flame := Brazier.new()
	flame.setup(arena, BOOK_AT + Vector3(0.02, 0.13, -0.3), true)
	flame.remove_from_group("lanterns")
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
	mug.position = BOOK_AT + Vector3(0.08, 0.05, 0.25)
	arena.add_child(mug)
	d.piece(Vector3(0.07, 0.025, 0.1), BOOK_AT + Vector3(-0.1, 0.0125, 0.3), tin)
	# The book, open, held by its own page node so it reads like the
	# station's documents ([E], the notebook).
	book = QuestNote.new()
	book.position = BOOK_AT
	arena.add_child(book)
	book.setup("job", BOOK_TITLE, BOOK_TEXT)
	for child in book.get_children():
		(child as Node3D).visible = false
	var cover := StandardMaterial3D.new()
	cover.albedo_color = Color(0.2, 0.12, 0.07)
	cover.roughness = 0.7
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.8, 0.76, 0.64)
	paper.roughness = 0.95
	for side: float in [-1.0, 1.0]:
		var half := MeshInstance3D.new()
		var board := BoxMesh.new()
		board.size = Vector3(0.15, 0.008, 0.22)
		half.mesh = board
		half.material_override = cover
		half.position = Vector3(side * 0.076, 0.004, 0)
		half.rotation.z = side * 0.06
		book.add_child(half)
		var pages := MeshInstance3D.new()
		var leaf := BoxMesh.new()
		leaf.size = Vector3(0.14, 0.012, 0.205)
		pages.mesh = leaf
		pages.material_override = paper
		pages.position = Vector3(side * 0.072, 0.013, 0)
		pages.rotation.z = side * 0.06
		book.add_child(pages)
	book.rotation.y = 0.15


func to_dict() -> Dictionary:
	return {"stage": stage, "fuel": fuel, "lit": lit.duplicate(), "heard": heard.duplicate()}


## From a save: the fires lit stay lit, the can stays carried; a punt that
## had left does not row again (the lantern is already out of sight).
func restore(data: Variant) -> void:
	if not data is Dictionary:
		return
	var saved := data as Dictionary
	stage = clampi(int(saved.get("stage", 0)), 0, DONE)
	fuel = bool(saved.get("fuel", false)) and stage >= MET
	for id: Variant in saved.get("lit", []):
		var i := int(id)
		if i >= 0 and i < FIRES.size() and not lit.has(i):
			_light_fire(i)
	for key: Variant in saved.get("heard", []):
		if LINES.has(str(key)) and not heard.has(str(key)):
			heard.append(str(key))
	if fuel or stage >= FUEL:
		can.visible = false
	if stage >= BOOK and lantern != null:
		lantern.set_lit(true)


func update(delta: float) -> void:
	_t += delta
	var at := game.player.global_position
	if stage == 0 and at.z > VILLAGE_Z and MapArea.zone_at(at) in ["Bourg", "Place et café"]:
		_set_stage(MET)
		say("meet")
	# The Drowned hesitate by a lit fire.
	for drowned: Drowned in game.drowned_alive:
		for i in lit:
			var p: Vector3 = FIRES[i]
			if Vector2(drowned.global_position.x - p.x, drowned.global_position.z - p.z).length() < FIRE_RADIUS:
				drowned.fire_slow = 0.3
	if _cue and not game.hud.note_panel.visible:
		_cue = false
		game.hud.show_banner(Lang.t("Une lanterne s'éloigne sur l'eau"))
	if boat != null:
		_row(delta)


## [prompt, action] for [E] here, or [].
func interaction(at: Vector3) -> Array:
	if stage == 0:
		return []
	if can.visible and _flat(at, CAN_AT) < REACH:
		return ["[E]  Prendre le bidon de pétrole", take_can]
	for i in FIRES.size():
		if lit.has(i) or _flat(at, FIRES[i]) > REACH:
			continue
		if fuel:
			return ["[E]  Rallumer le brasero", light_fire.bind(i)]
		return ["Brasero éteint  ·  il faut du pétrole", _no_fuel]
	if stage == LANTERN and _flat(at, LANTERN_AT) < LANTERN_REACH:
		return ["[E]  Rallumer la lanterne d'Yves", light_lantern]
	if stage >= BOOK and book.can_reach(at):
		return [Lang.t("[E]  Lire : %s") % Lang.t(BOOK_TITLE), read_book]
	return []


func take_can() -> void:
	if fuel or not can.visible:
		return
	fuel = true
	can.visible = false
	game.audio.play_one("pickup", -4.0)
	game.hud.show_pickup(Lang.t("BIDON DE PÉTROLE"))
	_set_stage(FUEL)


func light_fire(i: int) -> void:
	if not fuel or lit.has(i):
		return
	_light_fire(i)
	game.audio.play_one("ignite", -2.0)
	say(["fire1", "fire2", "fire3"][mini(lit.size() - 1, 2)])
	if lit.size() == FIRES.size():
		_set_stage(LANTERN)


func _light_fire(i: int) -> void:
	lit.append(i)
	if fires[i] != null:
		fires[i].set_lit(true)


func light_lantern() -> void:
	if stage != LANTERN:
		return
	if lantern != null:
		lantern.set_lit(true)
	game.audio.play_one("cork", -8.0)
	say("lantern")
	_set_stage(BOOK)


func read_book() -> void:
	if game.hud.note_panel.visible:
		game.hud.hide_note()
		return
	game.read_note(book)
	game.audio.play_one("page", -6.0)
	game.hud.show_note(BOOK_TITLE, BOOK_TEXT)
	if stage == BOOK:
		_set_stage(DONE)
		_depart()
		game.achievements.unlock("JOB")
		_cue = true


func _no_fuel() -> void:
	game.hud.show_pickup(Lang.t("Du pétrole : à la conserverie, contre la chaudière"))


## His voice from the dark, typed like the radio; kept in the notebook.
func say(key: String) -> void:
	if not heard.has(key):
		heard.append(key)
	game.hud.show_intro("%s — %s" % [Lang.t(VOICE).to_upper(), Lang.t(LINES[key])])
	print("MAREE_JOB %s" % key)


## Notebook pages: what he said, in order, then his book once read.
func journal() -> Array:
	var pages := []
	for key: String in ORDER:
		if heard.has(key):
			pages.append([VOICE, LINES[key]])
	if stage >= DONE:
		pages.append([BOOK_TITLE, BOOK_TEXT])
	return pages


func _set_stage(value: int) -> void:
	if value <= stage:
		return
	stage = value
	stage_changed.emit(stage)
	game.telemetry.track("job", {"stage": stage, "round": game.round_number})
	print("MAREE_JOB_STAGE %d" % stage)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------ the punt

## Job rows away to the lighthouse: a tarred punt, a dark hunched figure,
## his lantern on the stern; seen from the slip, gone at the rock.
func _depart() -> void:
	boat = Node3D.new()
	boat.name = "JobPunt"
	game.arena.add_child(boat)
	boat.global_position = ROW[0]
	_bob = Node3D.new()
	boat.add_child(_bob)
	BoatHull.build(_bob, Vector3.ZERO, 3.4, 1.25, 0.5, 0.0, Color(0.16, 0.13, 0.1), Color(0.1, 0.09, 0.08), Color(0.08, 0.07, 0.06))
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color(0.05, 0.055, 0.07)
	coat.roughness = 0.9
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.22
	capsule.height = 0.8
	body.mesh = capsule
	body.material_override = coat
	body.position = Vector3(0, 0.62, 0.15)
	body.rotation.x = 0.35
	_bob.add_child(body)
	var head := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.22
	head.mesh = ball
	head.material_override = coat
	head.position = Vector3(0, 1.0, 0.0)
	_bob.add_child(head)
	var cap := MeshInstance3D.new()
	var brim := CylinderMesh.new()
	brim.top_radius = 0.1
	brim.bottom_radius = 0.13
	brim.height = 0.06
	cap.mesh = brim
	cap.material_override = coat
	cap.position = Vector3(0, 1.1, -0.02)
	_bob.add_child(cap)
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.6, 0.5, 0.1)
		_bob.add_child(pivot)
		var oar := MeshInstance3D.new()
		var shaft := BoxMesh.new()
		shaft.size = Vector3(2.2, 0.04, 0.05)
		oar.mesh = shaft
		oar.material_override = BourgDressing.wood()
		oar.position = Vector3(side * 0.7, -0.25, 0)
		oar.rotation.z = side * -0.25
		pivot.add_child(oar)
		_oars.append(pivot)
	# His lantern on the stern thwart, and its glow on the water.
	var flame := Brazier.new()
	flame.setup(game.arena, boat.global_position + Vector3(0, 0.62, 1.2), true)
	flame.remove_from_group("lanterns")
	flame.reparent(_bob, true)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.36)
	glow.light_energy = 1.0
	glow.omni_range = 7.0
	glow.position = Vector3(0, 0.9, 1.2)
	_bob.add_child(glow)
	var tween := boat.create_tween()
	var legs := ROW.size() - 1
	var total := 0.0
	for k in legs:
		total += (ROW[k + 1] as Vector3).distance_to(ROW[k])
	for k in legs:
		var a: Vector3 = ROW[k]
		var b: Vector3 = ROW[k + 1]
		tween.tween_callback(func() -> void: boat.rotation.y = atan2(-(b - a).x, -(b - a).z))
		tween.tween_property(boat, "position", b, ROW_TIME * a.distance_to(b) / total)
	tween.tween_callback(func() -> void:
		boat.queue_free()
		boat = null
		print("MAREE_JOB_ASHORE"))


## Bobbing on the swell; the oars sweep in a slow stroke.
func _row(_delta: float) -> void:
	_bob.position.y = 0.06 * sin(_t * 1.3)
	_bob.rotation.z = 0.04 * sin(_t * 0.9)
	var stroke := sin(_t * 1.6)
	for pivot in _oars:
		pivot.rotation.y = stroke * 0.45 * signf(pivot.position.x)
		pivot.rotation.x = 0.12 * cos(_t * 1.6)
