extends SceneTree
## Core checks for MARÉE NOIRE: weapon data, TTK table, fire clock at several
## frame rates, reload, recoil recovery, disc spread, ADS sensitivity, rounds.
## Usage: godot --headless --path . --script res://tests/core_runner.gd

const WEAPONS := "res://data/weapons.json"
const TARGET_HPS: Array[float] = [150.0, 290.0, 664.0]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	var weapons := WeaponData.load_all(WEAPONS)
	_expect(weapons.size() == 4, "four weapons load")
	_test_validation()
	_print_ttk(weapons)
	for weapon in weapons:
		_test_ttk_band(weapon)
		_test_fire_clock(weapon)
		_test_reload(weapon)
		_test_recoil_recovery(weapon)
		_test_falloff(weapon)
	_test_semi_auto_needs_clicks(weapons[0])
	_test_spread()
	_test_rounds()
	_test_ammo(weapons)
	_test_hit_sounds()
	_test_economy()
	_test_economy_curve(weapons)
	_test_objectives()
	_test_cosmetics()
	_test_lang()
	_test_targeting()
	_test_story_radio()
	_test_rules_reference()
	_expect(RoundRules.is_guardian_round(10) and RoundRules.is_guardian_round(20) and not RoundRules.is_guardian_round(5), "the Guardian every tenth round")
	_expect(RoundRules.is_fog_night(5) and RoundRules.is_fog_night(10) and not RoundRules.is_fog_night(3) and not RoundRules.is_fog_night(0), "a fog night every fifth round")
	if OS.get_cmdline_user_args().has("--force-failure"):
		_expect(false, "deliberate failure proves non-zero exit")
	print("CORE_TESTS passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## Playtest 7: the start did not say what to do first.
func _test_objectives() -> void:
	var state := {"kills": 0, "repaired": false, "damaged": false, "points": 0, "quay_open": false,
		"quay_cost": 750, "lab_open": false, "lab_cost": 1000, "powered": false}
	_expect(String(Objectives.current(state).text).contains("tête"), "first order: hold the courtyard")
	state.kills = 3
	state.damaged = true
	_expect(Objectives.current(state).target == "breach", "a torn barricade asks to be mended")
	state.repaired = true
	state.points = 300
	_expect(String(Objectives.current(state).text).contains("300 / 750"), "then earn the quay gate, with progress")
	state.points = 800
	_expect(Objectives.current(state).target == "quay", "enough points: go to the gate")
	state.quay_open = true
	state.lab_open = true
	_expect(Objectives.current(state).target == "breaker", "lab open: bring the power back")
	state.powered = true
	state.basin_open = false
	state.basin_cost = 1250
	state.points = 1300
	_expect(Objectives.current(state).target == "basin", "power back: the tide basin is next")
	state.basin_open = true
	state.dike_open = false
	state.dike_cost = 1500
	state.points = 200
	_expect(String(Objectives.current(state).text).contains("Digue"), "then the dike to the lighthouse")
	state.dike_open = true
	_expect(Objectives.current(state).is_empty(), "then silence: the secret is never spelt out")
	_expect(Objectives.bearing(Vector3.FORWARD, Vector3.RIGHT) == "à droite" and Objectives.bearing(Vector3.FORWARD, Vector3.BACK) == "derrière", "bearing in words")


func _test_validation() -> void:
	var base := {"id": "x", "damage": 10, "rate": 5, "mag": 10, "reload": 1, "recoil": [[1, 0]]}
	_expect(WeaponData.from_dict(base).errors.is_empty(), "reference weapon is valid")
	for bad: Dictionary in [{"rate": 0}, {"mag": 0}, {"head": 9}, {"recoil": []}, {"falloff_min": 0}, {"ads_fov": 120}]:
		var d := base.duplicate(true)
		d.merge(bad, true)
		_expect(not WeaponData.from_dict(d).errors.is_empty(), "rejects %s" % bad)


func _print_ttk(weapons: Array[WeaponData]) -> void:
	for weapon in weapons:
		for hp in TARGET_HPS:
			var body := WeaponData.ttk(hp, weapon.damage * weapon.pellets, weapon.rate)
			var head := WeaponData.ttk(hp, weapon.damage * weapon.pellets * weapon.head, weapon.rate)
			print("TTK %s hp=%d body=%d shots %.2fs head=%d shots %.2fs" % [weapon.id, hp, body.x, body.y, head.x, head.y])


## Round 1 target: kills under ~0.9 s to the body, headshots clearly better.
func _test_ttk_band(weapon: WeaponData) -> void:
	# A shotgun shot counts all its pellets (point blank).
	var shot := weapon.damage * weapon.pellets
	var body := WeaponData.ttk(150.0, shot, weapon.rate)
	var head := WeaponData.ttk(150.0, shot * weapon.head, weapon.rate)
	_expect(body.y <= 0.9, "%s round-1 body TTK %.2fs <= 0.9s" % [weapon.id, body.y])
	_expect(head.x <= maxf(1.0, body.x / 2.0), "%s headshots need at most half the shots" % weapon.id)


func _test_fire_clock(weapon: WeaponData) -> void:
	if not weapon.auto:
		return
	for fps: float in [30.0, 60.0, 144.0]:
		var state := WeaponState.new(weapon)
		state.ammo = 100000
		var fired := 0
		var steps := int(10.0 * fps)
		for i in steps:
			fired += state.update(1.0 / fps, true, i == 0)
		var expected := weapon.rate * 10.0
		_expect(absf(fired - expected) <= 1.0, "%s fires %d rounds in 10s at %d FPS (expected %d)" % [weapon.id, fired, fps, expected])


func _test_semi_auto_needs_clicks(weapon: WeaponData) -> void:
	var state := WeaponState.new(weapon)
	var fired := 0
	for i in 120:
		fired += state.update(1.0 / 60.0, true, i == 0)
	_expect(fired == 1, "semi-auto fires once per click (%d)" % fired)
	var spam := WeaponState.new(weapon)
	var clicks := 0
	for i in 60:
		clicks += spam.update(1.0 / 60.0, true, true)
	# Shots at t = 0 and t = 1 s both count: rate + 1 over a closed second.
	_expect(clicks <= ceili(weapon.rate) + 1 and clicks >= floori(weapon.rate), "semi-auto capped at %.0f/s when spamming (%d)" % [weapon.rate, clicks])


func _test_reload(weapon: WeaponData) -> void:
	var state := WeaponState.new(weapon)
	state.ammo = 1
	_expect(state.start_reload(), "%s reload starts" % weapon.id)
	var during := state.update(weapon.reload * 0.5, true, true)
	_expect(during == 0 and state.reloading, "%s cannot fire while reloading" % weapon.id)
	state.update(weapon.reload, false, false)
	_expect(not state.reloading and state.ammo == weapon.mag, "%s magazine refilled" % weapon.id)
	_expect(state.reserve == weapon.reserve - (weapon.mag - 1), "%s reserve pays for the reload" % weapon.id)
	var empty := WeaponState.new(weapon)
	empty.reserve = 0
	empty.ammo = 0
	_expect(not empty.start_reload() and empty.update(0.1, true, true) == 0, "%s dry when no ammo left" % weapon.id)


func _test_recoil_recovery(weapon: WeaponData) -> void:
	var state := WeaponState.new(weapon)
	var peak := 0.0
	for i in 30:
		state.update(1.0 / 60.0, true, i == 0)
		peak = maxf(peak, state.recoil.x)
	_expect(peak > 0.5, "%s recoil kicks up (%.2f)" % [weapon.id, peak])
	for i in 60:
		state.update(1.0 / 60.0, false, false)
	_expect(state.recoil.length() < 0.01, "%s recoil returns to zero after 1s idle" % weapon.id)


func _test_falloff(weapon: WeaponData) -> void:
	_expect(weapon.damage_at(1.0) == weapon.damage, "%s full damage up close" % weapon.id)
	_expect(is_equal_approx(weapon.damage_at(500.0), weapon.damage * weapon.falloff_min), "%s floor damage far away" % weapon.id)


func _test_spread() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var inside := true
	var centre_hits := 0
	for i in 4000:
		var p := WeaponState.sample_disc(rng, 2.0)
		inside = inside and p.length() <= 2.0001
		if p.length() < 1.0:
			centre_hits += 1
	_expect(inside, "spread samples stay in the disc")
	_expect(absf(centre_hits / 4000.0 - 0.25) < 0.03, "disc sampling is uniform (%.3f in inner half radius)" % (centre_hits / 4000.0))
	var ratio := WeaponState.ads_sensitivity_ratio(90.0, 55.0)
	_expect(absf(ratio - tan(deg_to_rad(27.5))) < 0.0001, "ADS sensitivity follows tan(fov/2) ratio (%.3f)" % ratio)


func _test_rounds() -> void:
	_expect(RoundRules.drowned_health(1) == 150.0, "round 1 drowned has 150 HP")
	var previous := 0.0
	var rising := true
	for r in range(1, 31):
		rising = rising and RoundRules.drowned_health(r) > previous
		previous = RoundRules.drowned_health(r)
	_expect(rising, "drowned health rises every round")
	_expect(RoundRules.drowned_speed(1, 0.0) < RoundRules.drowned_speed(12, 0.0), "drowned get faster")
	_expect(RoundRules.drowned_speed(2, 0.0) == RoundRules.drowned_speed(2, 0.99), "no runners in early rounds")
	_expect(RoundRules.spawn_interval(40) >= 0.6, "spawn interval has a floor")


## Owner: "make a way to get ammo back". Drops must help an empty player
## more than a full one, and never overfill the pouches.
func _test_ammo(weapons: Array[WeaponData]) -> void:
	_expect(AmmoRules.drop_chance(0.0) > 0.5 and AmmoRules.drop_chance(1.0) < 0.1, "empty pouches make drops likely, full ones rare")
	_expect(AmmoRules.drop_chance(0.2) > AmmoRules.drop_chance(0.6), "drop chance rises as ammo runs out")
	_expect(AmmoRules.roll(0.99, 0.0, 1.0, true) == "crate" and AmmoRules.roll(0.99, 0.0, 1.0, false) == "", "crate only while available this round")
	var rifle := WeaponState.new(weapons[1])
	rifle.reserve = 0
	var added := AmmoRules.refill(rifle, "box")
	_expect(added == rifle.data.mag and rifle.reserve == rifle.data.mag, "a box adds one magazine (%d)" % added)
	rifle.reserve = rifle.data.reserve - 5
	_expect(AmmoRules.refill(rifle, "box") == 5 and rifle.reserve == rifle.data.reserve, "a box never overfills the reserve")
	rifle.ammo = 0
	rifle.reserve = 0
	AmmoRules.refill(rifle, "crate")
	_expect(rifle.ammo == rifle.data.mag and rifle.reserve == rifle.data.reserve, "the crate refills magazine and reserve")
	var states: Array = [WeaponState.new(weapons[0]), WeaponState.new(weapons[1])]
	_expect(is_equal_approx(AmmoRules.ammo_fraction(states), 1.0), "fresh weapons count as full")


## Owner: a shrill bell on every hit. Hit sounds must stay low-pitched:
## zero crossings per second well below a 2 kHz tone.
func _test_hit_sounds() -> void:
	_expect(Sfx.get_stream("step") is AudioStreamOggVorbis, "footsteps are recordings, not the shrill synthesised step")
	for sound: String in ["hit", "head"]:
		var wav := Sfx.get_stream(sound) as AudioStreamWAV
		var data := wav.data
		var crossings := 0
		var last := 0
		for i in range(0, data.size() - 1, 2):
			var v := data.decode_s16(i)
			if (v >= 0) != (last >= 0):
				crossings += 1
			last = v
		var seconds := data.size() / 2.0 / wav.mix_rate
		var rate := crossings / 2.0 / seconds
		_expect(rate < 1500.0, "%s sound is a dull impact, not a high tone (%.0f Hz)" % [sound, rate])


## The first door should open early in round 2, not in round 1.
func _test_economy() -> void:
	_expect(Economy.reward(false, false) == 10 and Economy.reward(true, true) > Economy.reward(true, false), "hits pay, headshot kills pay more")
	var per_kill := Economy.reward(true, false) + 3 * Economy.reward(false, false)
	var round_one := RoundRules.drowned_count(1) * per_kill
	var two_rounds := round_one + RoundRules.drowned_count(2) * per_kill
	_expect(Economy.DOOR_QUAY < Economy.DOOR_LAB and Economy.CAFE < Economy.TONIQUE, "prices rise as the station opens")
	_expect(round_one < Economy.DOOR_QUAY and two_rounds >= Economy.DOOR_QUAY, "quay gate costs more than round 1 pays (%d), less than two rounds (%d)" % [round_one, two_rounds])


## Five rounds played with the starting pistol only (the worst case):
## every Drowned of the round killed with body shots, one in four by a
## headshot, no misses paid, a few planks repaired. The start must never
## block the player: rifle after round 1, the quay by round 2, the lab and a
## remedy by round 4.
func _test_economy_curve(weapons: Array[WeaponData]) -> void:
	var pistol := weapons[0]
	var total := 0
	var totals: Array[int] = []
	for r in range(1, 6):
		var hits := ceili(RoundRules.drowned_health(r) / pistol.damage) - 1
		var count := RoundRules.drowned_count(r)
		var heads := count / 4
		var earned := count * hits * Economy.HIT + (count - heads) * Economy.reward(true, false) + heads * Economy.reward(true, true)
		earned += 5 * Economy.REPAIR
		total += earned
		totals.append(total)
		print("ECON round %d: %d Drowned x %d hits, +%d -> %d points" % [r, count, hits + 1, earned, total])
	_expect(totals[0] >= Economy.WALL_RIFLE, "the rifle is affordable after round 1 (%d)" % totals[0])
	_expect(totals[1] >= Economy.WALL_RIFLE + Economy.DOOR_QUAY, "rifle and quay gate by round 2 (%d)" % totals[1])
	_expect(totals[3] >= Economy.WALL_RIFLE + Economy.DOOR_QUAY + Economy.DOOR_LAB + Economy.CAFE, "lab and a remedy by round 4 (%d)" % totals[3])
	var everything := Economy.WALL_RIFLE + Economy.WALL_SHOTGUN + Economy.WALL_SMG + Economy.DOOR_QUAY + Economy.DOOR_LAB \
		+ Economy.TONIQUE + Economy.CAFE + Economy.SEA_CHEST
	_expect(totals[2] < everything, "round 3 cannot buy everything: choices matter (%d < %d)" % [totals[2], everything])


## The rules match data/rules_reference.json (the contract for any port;
## a balance change means running tools/export_rules.gd on purpose).
func _test_rules_reference() -> void:
	var expected: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/rules_reference.json"))
	var actual: Variant = JSON.parse_string(JSON.stringify(preload("res://tools/export_rules.gd").build()))
	_expect(expected is Dictionary and expected == actual, "rounds, prices and rewards match data/rules_reference.json (run tools/export_rules.gd after a deliberate change)")
	_expect(expected is Dictionary and (expected.rounds as Array).size() == 30, "the reference covers rounds 1 to 30")


## Languages: the English table loads whole, placeholders kept.
## Co-op prep: which player a Drowned goes for (pure rule, same on a server).
## The Brest radio speaks at its rounds only, after the intro on round 1;
## the six absent have a name, a line and a place each.
func _test_story_radio() -> void:
	_expect(StoryRadio.message(1).begins_with("RADIO") and StoryRadio.message(3).is_empty(), "the Brest radio speaks at round 1, not round 3")
	_expect(StoryRadio.delay(1) > StoryRadio.delay(2), "round 1's message waits for the intro")
	var ok := WaxCrosses.ABSENTS.size() == 6
	for spec: Array in WaxCrosses.ABSENTS:
		ok = ok and not str(spec[0]).is_empty() and str(spec[1]).length() > 20 and spec[2] is Vector3
	_expect(ok, "six absent, each with a name, a story and a place")


func _test_targeting() -> void:
	var at := Vector3.ZERO
	var positions: Array[Vector3] = [Vector3(10, 0, 0), Vector3(4, 0, 0), Vector3(-3, 0, 0)]
	_expect(Targeting.choose(at, positions, [true, true, true] as Array[bool]) == 2, "the nearest player is chosen")
	_expect(Targeting.choose(at, positions, [true, true, false] as Array[bool]) == 1, "a downed player is never chosen")
	_expect(Targeting.choose(at, positions, [false, false, false] as Array[bool]) == -1, "nobody standing: no prey")
	_expect(Targeting.choose(at, positions, [true, true, true] as Array[bool], 1) == 1, "keeps its prey when another is only a little closer")
	_expect(Targeting.choose(at, positions, [true, true, true] as Array[bool], 0) == 2, "turns to a player clearly closer")
	_expect(Targeting.choose(at, [Vector3(2, 30, 0), Vector3(5, 0, 0)] as Array[Vector3], [true, true] as Array[bool]) == 0, "distance is measured on the ground (a player up the lighthouse is not 'further')")
	_expect(Targeting.choose(at, [] as Array[Vector3], [] as Array[bool]) == -1, "no players: no prey")


func _test_lang() -> void:
	_expect(Lang.same_placeholders("Gagnez %d points (%d / %d)", "Earn %d points (%d / %d)") and not Lang.same_placeholders("%d min %02d s", "%d min"), "placeholders are compared in order")
	var table := Lang.load_table("res://data/i18n/en.json", "en")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/i18n/en.json")).messages
	_expect(table != null and table.get_message_count() == raw.size(), "the English table loads whole (%d / %d)" % [table.get_message_count() if table != null else 0, raw.size()])


## Cosmetics: data validated at the boundary; a bad finish is dropped.
func _test_cosmetics() -> void:
	var good := Cosmetics.catalog()
	_expect(good.finishes.has("origine") and good.finishes.size() >= 5, "the finish catalogue loads (%d finishes)" % good.finishes.size())
	var bad := Cosmetics.parse('{"packs": {}, "finishes": {"x": {"title": "X", "source": "pack:none", "metal": [1,1,1], "frame": [1,1,1], "wood": [1,1,1], "roughness": 0.5, "metallic": 0.5}, "y": {"title": "Y", "source": "default", "metal": [1,1], "frame": [1,1,1], "wood": [1,1,1], "roughness": 0.5, "metallic": 0.5}, "z": {"title": "Z", "source": "achievement:GUARDIAN", "metal": [2,0,0], "frame": [0,0,0], "wood": [1,1,1], "roughness": 3, "metallic": 0}}}')
	_expect(not bad.finishes.has("x") and not bad.finishes.has("y"), "a finish from an unknown pack or with a bad colour is dropped")
	_expect(bad.finishes.has("z") and is_equal_approx(bad.finishes.z.roughness, 1.0) and is_equal_approx((bad.finishes.z.metal as Color).r, 1.0), "values out of range are clamped")
	_expect(Cosmetics.parse("not json").finishes.is_empty(), "broken JSON gives an empty catalogue, no crash")
	_expect(not Platform.owns_dlc(0) and not Platform.open_store(0), "without a store nothing is owned or opened")


func _expect(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + message)
		print("FAIL: " + message)
