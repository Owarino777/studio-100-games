class_name RoundDirector
extends RefCounted
## The night itself: rounds and the low tide between them, spawning the
## Drowned (fog nights, the Guardian, the quest's final wave), what they
## leave behind when they fall, and the bonuses (double prime, the wave).
## The numbers live in RoundRules and AmmoRules; this runs them. In a
## networked game the host runs it alone (docs/STANDARDS.md, "Réseau").

var game: MareeGame
var number := 0
var alive: Array[Drowned] = []
var to_spawn := 0
var spawn_timer := 0.0
## Seconds of low tide left before the next round.
var intermission := 0.0
## Drowned of the quest's final wave still to come.
var final_pending := 0
## One full crate per round, one glass float per round.
var crate_available := true
var wave_available := true
var fog_night := false
var guardian_pending := false
var foghorn_timer := 40.0


func _init(owner_game: MareeGame) -> void:
	game = owner_game


func start_round(round_number: int) -> void:
	number = round_number
	game.telemetry.round_started(round_number)
	for at: int in [2, 5, 10, 20]:
		if round_number >= at:
			game.achievements.unlock("ROUND_1" if at == 2 else "ROUND_%d" % at)
	game.achievements.save()
	to_spawn = RoundRules.drowned_count(round_number)
	crate_available = true
	wave_available = true
	game.repair_points_round = 0
	game.player.blessing_ready = game.player.blessed
	var news := StoryRadio.message(round_number)
	if not news.is_empty() and game.is_inside_tree():
		game.get_tree().create_timer(StoryRadio.delay(round_number)).timeout.connect(func() -> void:
			game.audio.play_radio("static")
			game.hud.show_intro(Lang.t(news))
			print("MAREE_RADIO %d" % round_number))
	spawn_timer = 1.0
	game.hud.round_label.text = MareeGame.roman(round_number)
	# Spring tide floods the basin's pit for the whole round.
	var spring := game.quest.is_spring_tide(round_number)
	game.arena.basin.set_tide(spring)
	guardian_pending = RoundRules.is_guardian_round(round_number)
	fog_night = RoundRules.is_fog_night(round_number)
	game.arena.set_fog_night(fog_night)
	if fog_night:
		# Fog night: the foghorn sounds all night long.
		foghorn_timer = 4.0
		game.hud.show_banner(Lang.t("Nuit de brume · Manche %d") % round_number)
		game.audio.bell.play()
	elif spring:
		# Spring tide: the harbour bell rings three times (quest hint).
		game.hud.show_banner(Lang.t("Grande marée · Manche %d") % round_number)
		game.audio.spring_bell.play()
	else:
		game.hud.show_banner(Lang.t("Manche %d") % round_number)
		game.audio.bell.play()
	game.quest.on_round(round_number)
	game.save_run()
	print("MAREE_ROUND %d" % round_number)


## Final wave of the quest: a flood of Drowned on top of the round.
func start_final_wave(count: int) -> void:
	final_pending += count
	to_spawn += count
	spawn_timer = 0.5
	intermission = 0.0


## Every frame of a running night: foghorn, low tide, spawning.
func update(delta: float) -> void:
	foghorn_timer -= delta
	if foghorn_timer <= 0.0:
		foghorn_timer = game.rng.randf_range(18.0, 30.0) if fog_night else game.rng.randf_range(70.0, 130.0)
		game.audio.foghorn.play()
		game.hud.sound_cue("Corne de brume", game.audio.foghorn.global_position)
	if intermission > 0.0:
		intermission -= delta
		if intermission <= 0.0:
			start_round(number + 1)
		return
	var player := game.player
	if to_spawn > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0 and alive.size() < RoundRules.MAX_ALIVE:
			spawn_timer = RoundRules.spawn_interval(number)
			if guardian_pending:
				guardian_pending = false
				spawn_guardian(game.arena.pick_spawn(player.camera.global_position, game.rng))
			var at := game.arena.pick_spawn(player.camera.global_position, game.rng)
			# The final: every other one climbs the tower to the gallery.
			if final_pending > 0 and final_pending % 2 == 0 and Lighthouse.is_up(player.global_position):
				at = Lighthouse.climb_spawn(player.global_position)
			var spawned := spawn_drowned(at)
			if final_pending > 0:
				final_pending -= 1
				spawned.set_meta("final", true)
				spawn_timer = 0.5
			to_spawn -= 1
	elif alive.is_empty() and number > 0:
		intermission = 6.0
		game.arena.basin.set_tide(false)
		if fog_night:
			fog_night = false
			game.arena.set_fog_night(false)
			game.achievements.unlock("FOG")
		game.hud.show_banner("Marée basse")


func spawn_drowned(at: Vector3) -> Drowned:
	var rng := game.rng
	var drowned := Drowned.new()
	drowned.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.add_child(drowned)
	drowned.global_position = at + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5))
	var speed := RoundRules.drowned_speed(maxi(number, 1), rng.randf()) * (RoundRules.FOG_SPEED if fog_night else 1.0)
	game.register(drowned, "Drowned")
	drowned.setup(RoundRules.drowned_health(maxi(number, 1)), speed, game.players)
	drowned.barricades = game.arena.barricades
	drowned.died.connect(_on_drowned_died)
	drowned.stuck.connect(_on_drowned_stuck)
	alive.append(drowned)
	return drowned


## The boss: one big Drowned, announced by the foghorn.
func spawn_guardian(at: Vector3) -> Drowned:
	var guardian := spawn_drowned(at)
	guardian.make_guardian(RoundRules.GUARDIAN_HEALTH)
	guardian.speed = RoundRules.GUARDIAN_SPEED
	game.audio.foghorn.play()
	game.hud.sound_cue("Corne de brume", game.audio.foghorn.global_position)
	game.hud.show_banner("Le Gardien de la Fosse")
	print("MAREE_GUARDIAN up")
	return guardian


## A Drowned stuck on the way comes back in at a hidden entry; where it
## stuck goes in the session journal (tools/telemetry_report.py).
func _on_drowned_stuck(drowned: Drowned) -> void:
	var at := drowned.global_position
	game.telemetry.track("stuck", {"zone": MapArea.zone_at(at), "x": snappedf(at.x, 0.1), "y": snappedf(at.y, 0.1), "z": snappedf(at.z, 0.1), "round": number})
	print("MAREE_STUCK %s %s" % [MapArea.zone_at(at), str(at.snapped(Vector3.ONE * 0.1))])
	drowned.global_position = game.arena.pick_spawn(game.player.camera.global_position, game.rng)
	drowned.velocity = Vector3.ZERO


func _on_drowned_died(drowned: Drowned, headshot: bool) -> void:
	var player := game.player
	var rng := game.rng
	alive.erase(drowned)
	print("MAREE_KILL head=%s" % headshot)
	game.achievements.add("kills")
	if headshot:
		game.achievements.add("headshots")
	if drowned.guardian:
		player.earn(Economy.GUARDIAN_BOUNTY * player.point_scale, "guardian")
		game.hud.show_banner("Le Gardien retourne à la Fosse")
		game.achievements.unlock("GUARDIAN")
		crate_available = true
		drop_ammo("crate", drowned.global_position)
		print("MAREE_GUARDIAN down")
		return
	if drowned.has_meta("final"):
		game.quest.on_final_kill()
	var kind := AmmoRules.roll(rng.randf(), rng.randf(), AmmoRules.ammo_fraction(player.weapons), crate_available)
	if game.double_time <= 0.0 and rng.randf() < Economy.DOUBLE_CHANCE:
		kind = "double"
	elif number >= 2 and wave_available and rng.randf() < Economy.WAVE_CHANCE:
		kind = "wave"
		wave_available = false
	# The last Drowned of a fog night leaves a full crate behind.
	if fog_night and to_spawn == 0 and alive.is_empty():
		crate_available = true
		kind = "crate"
	if not kind.is_empty():
		drop_ammo(kind, drowned.global_position)


func drop_ammo(kind: String, at: Vector3) -> AmmoPickup:
	if kind == "crate":
		crate_available = false
	var pickup := AmmoPickup.new()
	pickup.kind = kind
	pickup.player = game.player
	pickup.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.register(pickup, "Pickup")
	game.add_child(pickup)
	# On the quays never below the ground; in the basin's pit, on its floor.
	pickup.global_position = Vector3(at.x, at.y if BasinZone.in_pit(at) else maxf(at.y, 0.0), at.z)
	pickup.collected.connect(func(p: AmmoPickup) -> void:
		game.audio.pickup.play()
		if p.kind == "double":
			start_double_prime()
			return
		if p.kind == "wave":
			sweep_wave()
			return
		game.hud.show_pickup("CAISSE DE LA MARINE · MUNITIONS PLEINES" if p.kind == "crate" else "+ MUNITIONS"))
	return pickup


## "Lame de fond": a wave sweeps every Drowned standing; a flat bounty.
func sweep_wave() -> void:
	for drowned: Drowned in alive.duplicate():
		drowned.take_hit(1000000.0, false, Vector3.LEFT)
	game.player.earn(Economy.WAVE_BOUNTY, "wave")
	game.audio.wave.play()
	game.hud.show_banner("Lame de fond")
	game.achievements.unlock("WAVE")
	print("MAREE_WAVE")


func start_double_prime() -> void:
	game.double_time = Economy.DOUBLE_TIME
	game.player.point_scale = 2
	game.hud.show_banner("Double prime")
	print("MAREE_DOUBLE on")
