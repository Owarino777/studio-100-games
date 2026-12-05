class_name QuestDirector
extends Node
## "Ce que le phare appelle", the secret quest. Stages:
##  0 start - 1 power back (breaker) - 2 radios in the right order (the
##  lighthouse turns red) - 3 the marked Drowned's vial, killed by the sea -
##  4 the vial in the tide bench at high tide - 5 the three lens shards -
##  6 the lens mounted in the lighthouse's lantern (up the dike and the
##  tower's stair): final wave, some climbing the tower - 7 done.
## Hints are typed pages pinned in the station (QuestNote); none gives the
## answer outright. All state lives here; MareeGame asks for interactions.

signal stage_changed(stage: int)

const STAGE_DONE := 7
## Every third round is a spring tide: the bell rings three times.
const TIDE_EVERY := 3
const MARKED_HEALTH := 3.0
const FINAL_WAVE := 24
const CASIERS_X := [-26.0, -24.7, -23.4]
## The right locker: "as many as the tanks still standing".
const RIGHT_CASIER := 2
const BEAM_SPOT := Vector3(-11.5, 0.2, 12.5)
const NOTES := [
	["mecanicien", "Rapport du chef mécanicien", "12 novembre 1974. La tempête a fait sauter le disjoncteur général. Tant qu'il n'est pas réarmé, la station reste aveugle et sourde. La salle des machines est derrière les cuves.\n— R. Le Goff", Vector3(-1.6, 1.5, -2.47), 0.0],
	["radio", "Journal de veille radio", "Les trois postes ne s'accordent que dans l'ordre où l'on écoute les Noyés : d'abord ceux qui dorment, puis ceux qui veillent sur la cour, enfin ceux que la mer rend.\nLe phare ne répond qu'à qui sait écouter.", Vector3(-29.5, 1.5, 0.22), 0.0],
	["gardien", "Carnet du gardien de phare", "Certains ont les yeux du phare. S'il en tombe un loin de l'eau, il revient à la marée suivante.\nIl faut le rendre à la mer. Sur le quai, et nulle part ailleurs.", Vector3(21.0, 1.5, 9.98), PI],
	["docteur", "Notes du Dr Kerhervé", "L'eau de la Fosse reste inerte à marée basse. Quand la cloche du port sonne trois fois, l'établi s'éveille : c'est là, et seulement là, qu'il faut l'y déposer.", Vector3(-20.0, 1.5, -0.22), PI],
	["lettre", "Lettre déchirée", "…la lentille a éclaté en trois. Un éclat est resté là-haut, sur le toit des filets. Un autre dort dans le casier qui compte les cuves encore debout. Le dernier, le phare le montrera du doigt quand il aura retrouvé sa voix…", Vector3(-10.0, 1.5, 15.68), PI],
	["port", "Consigne du port", "En cas d'extinction du phare de Kerlann, ne pas toucher au feu rouge du quai : la lentille de secours se remonte à la lanterne, par la digue.", Vector3(27.0, 1.6, -15.68), 0.0],
	["ecluse", "Registre de l'éclusier", "13 novembre 1974. Coefficient 112. La porte aval a tenu, mais ce qui suinte entre les vantaux est tiède, et noir comme de l'encre. Ça vient de la Fosse.\nIls sont remontés par le chenal pendant la nuit. La vanne de chasse vide le bassin d'un coup : personne en bas quand on l'ouvre.\n— J. Morvan, éclusier", Vector3(31.42, 1.5, -37.0), PI / 2.0],
	["quart", "Livre de quart de Kerlann", "14 novembre 1974, 0 h 40. La lentille a éclaté quand le feu a viré au rouge. Sans elle, le phare tourne à vide. Avec elle, il appelle, et ce qui dort dans la Fosse répond.\nLa lentille de secours se monte ici, sur son socle. Ne pas rester seul quand il se rallume.\n— Y. Le Bihan, gardien de phare", Vector3(32.017, 21.55, -46.855), 2.094],
]

var game: MareeGame
var stage := 0
var notes: Array[QuestNote] = []
var found: Array[String] = []
var has_vial := false
var shards: Array[String] = []
var shard_nodes: Array[QuestShard] = []
var marked: Drowned
var final_left := 0
var searched: Array[int] = []


func setup(owner_game: MareeGame) -> void:
	game = owner_game
	var arena := game.arena
	for spec: Array in NOTES:
		var note := QuestNote.new()
		note.position = spec[3]
		note.rotation.y = spec[4]
		arena.add_child(note)
		note.setup(spec[0], spec[1], spec[2])
		notes.append(note)
	# Lockers in the tank room: a third cabinet and chalked numbers.
	LabZone.casier(arena, CASIERS_X[2])
	for i in CASIERS_X.size():
		var number := Label3D.new()
		number.text = ["I", "II", "III"][i]
		number.font = UiTheme.STENCIL
		number.font_size = 72
		number.pixel_size = 0.004
		number.modulate = Color(0.9, 0.9, 0.85, 0.8)
		number.position = Vector3(CASIERS_X[i], 1.15, 15.62)
		number.rotation.y = PI
		arena.add_child(number)


func to_dict() -> Dictionary:
	return {"stage": stage, "found": found.duplicate(), "has_vial": has_vial, "shards": shards.duplicate(), "searched": searched.duplicate()}


## Back from a save: the station looks as the player left it. A final wave
## in progress starts again from the beacon (stage 5).
func restore(data: Dictionary) -> void:
	var saved := mini(int(data.get("stage", 0)), STAGE_DONE)
	if saved == 6:
		saved = 5
	for id: Variant in data.get("found", []):
		if not found.has(str(id)):
			found.append(str(id))
	has_vial = bool(data.get("has_vial", false))
	for id: Variant in data.get("searched", []):
		searched.append(int(id))
	stage = saved
	if stage >= 2:
		for radio in game.arena.radios:
			radio.set_tuned(true)
		game.arena.lighthouse_red()
	if stage >= 4 and stage < STAGE_DONE:
		_wake_shards()
		for id: Variant in data.get("shards", []):
			if not shards.has(str(id)):
				shards.append(str(id))
		for node in shard_nodes:
			if shards.has(node.id):
				node.queue_free()
	if stage >= STAGE_DONE:
		game.arena.lighthouse.mount_lens()
		_light_at_peace()
	stage_changed.emit(stage)


## It is over: the light turns white again.
func _light_at_peace() -> void:
	var arena := game.arena
	arena.lighthouse_beam.light_color = Color(1.0, 0.92, 0.75)
	arena.lighthouse_lantern.material_override = arena.mats["lamp"]


func set_stage(value: int) -> void:
	if value <= stage:
		return
	stage = value
	stage_changed.emit(stage)
	print("MAREE_QUEST %d" % stage)
	if stage == 4:
		_wake_shards()


func is_spring_tide(round_number: int) -> bool:
	return round_number > 0 and round_number % TIDE_EVERY == 0


## Called at each round start: the marked Drowned walks again.
func on_round(round_number: int) -> void:
	if stage == 2 and not has_vial and not is_instance_valid(marked):
		var at := game.arena.pick_spawn(game.player.camera.global_position, game.rng)
		marked = game.spawn_drowned(at)
		marked.make_marked(MARKED_HEALTH)
		marked.died.connect(_on_marked_died, CONNECT_ONE_SHOT)


func _on_marked_died(drowned: Drowned, _headshot: bool) -> void:
	var at := drowned.global_position
	if at.x > QuayZone.X0 and at.x < QuayZone.EDGE + 0.5 and at.z > QuayZone.NORTH and at.z < QuayZone.SOUTH:
		var vial := game.drop_ammo("vial", at)
		vial.collected.connect(func(_p: AmmoPickup) -> void:
			has_vial = true
			set_stage(3)
			game.hud.show_banner("Une fiole tiède"))
	else:
		game.hud.show_pickup("Il retournera à la mer…")


## [prompt, action] for what [E] does here, or [] (MareeGame asks first).
func interaction(at: Vector3) -> Array:
	# The lens first: the keeper's log hangs a step away.
	if stage == 5 and Lighthouse.at_lens(at):
		return ["[E]  Monter la lentille de secours", light_beacon]
	for note in notes:
		if note.can_reach(at):
			return [Lang.t("[E]  Lire : %s") % Lang.t(note.title), read.bind(note)]
	var bench := game.arena.lab.bench
	if has_vial and bench.can_reach(at):
		return ["[E]  Déposer la fiole", use_vial]
	for shard in shard_nodes:
		if is_instance_valid(shard) and shard.visible and shard.can_pick(at):
			return ["[E]  Ramasser l'éclat de verre", pick_shard.bind(shard)]
	if stage >= 4 and Vector2(at.x - CASIERS_X[1], at.z - 15.35).length() < 2.6 and at.x < -16.3:
		var nearest := 0
		for i in CASIERS_X.size():
			if absf(at.x - CASIERS_X[i]) < absf(at.x - CASIERS_X[nearest]):
				nearest = i
		if not searched.has(nearest + 1) and not shards.has("casier"):
			return [Lang.t("[E]  Fouiller le casier %s") % ["I", "II", "III"][nearest], search.bind(nearest + 1)]
	return []


func read(note: QuestNote) -> void:
	if game.hud.note_panel.visible:
		game.hud.hide_note()
		return
	if not found.has(note.id):
		found.append(note.id)
	game.read_note(note)
	game.hud.show_note(note.title, note.text)


func journal() -> Array:
	var pages := []
	for note in notes:
		if found.has(note.id):
			pages.append([note.title, note.text])
	return pages


func use_vial() -> void:
	if not is_spring_tide(game.round_number):
		game.hud.show_pickup("L'établi reste froid")
		return
	has_vial = false
	game.arena.lab.bench.flash()
	game.hud.show_banner("La fiole s'éclaire")
	set_stage(4)


func _wake_shards() -> void:
	var arena := game.arena
	# On the net store's roof: shoot it down.
	var roof := QuestShard.new()
	arena.add_child(roof)
	roof.setup("toit")
	roof.global_position = Vector3(23.5, 4.2, 10.4)
	roof.fall_to = Vector3(20.5, 0.2, 8.6)
	shard_nodes.append(roof)
	# Where the lighthouse points once it has its voice back.
	var spot := QuestShard.new()
	arena.add_child(spot)
	spot.setup("phare")
	spot.global_position = BEAM_SPOT
	shard_nodes.append(spot)
	var beam := arena.lighthouse_beam
	beam.get_parent().set_meta("stopped", true)
	(beam.get_parent() as Node3D).look_at(BEAM_SPOT, Vector3.UP)
	beam.rotation_degrees = Vector3.ZERO
	beam.spot_range = 120.0


func search(number: int) -> void:
	searched.append(number)
	if number != RIGHT_CASIER:
		game.hud.show_pickup("Vide.")
		return
	_add_shard("casier")


func pick_shard(shard: QuestShard) -> void:
	_add_shard(shard.id)
	shard.queue_free()


func _add_shard(shard_id: String) -> void:
	if shards.has(shard_id):
		return
	shards.append(shard_id)
	game.hud.show_pickup(Lang.t("ÉCLAT DE LENTILLE  %d / 3") % shards.size())
	if shards.size() == 3:
		set_stage(5)


## The final wave: the lens is up, the light turns again and calls;
## everything comes out of the sea, some climbing the tower.
func light_beacon() -> void:
	if stage != 5:
		return
	set_stage(6)
	game.arena.lighthouse.mount_lens()
	var beam := game.arena.lighthouse_beam
	var pivot := beam.get_parent() as Node3D
	pivot.remove_meta("stopped")
	pivot.basis = Basis.IDENTITY
	beam.rotation_degrees = Vector3(-6, 0, 0)
	beam.spot_range = 90.0
	final_left = FINAL_WAVE
	game.start_final_wave(FINAL_WAVE)
	game.hud.show_banner("Le phare appelle")


func on_final_kill() -> void:
	if stage != 6:
		return
	final_left -= 1
	if final_left <= 0:
		set_stage(STAGE_DONE)
		_light_at_peace()
		game.show_ending()
