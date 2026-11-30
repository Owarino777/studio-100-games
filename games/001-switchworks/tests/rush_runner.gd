extends SceneTree
## Rush checks: level data validation, geometry continuity, simulation rules,
## solvability with perfect play, determinism, save robustness and UI layout.
## Usage: godot --headless --path . --script res://tests/rush_runner.gd

const LEVELS_PATH := "res://data/rush_levels.json"
const DT := 1.0 / 60.0
const SIZES: Array[Vector2i] = [Vector2i(360, 640), Vector2i(412, 915), Vector2i(768, 1024)]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_levels_load()
	_test_validation_rejects_bad_data()
	_test_geometry_continuity()
	_test_no_overlap()
	_test_reaction_time()
	_test_difficulty_curve()
	_test_autopilot_wins_every_level()
	_test_idle_player_loses()
	_test_determinism()
	_test_toggle_rules()
	_test_twin_stations()
	_test_bridge_stops_and_queues()
	_test_express()
	_test_spacing_invariant()
	_test_trains_enter_stations()
	_test_endless()
	_test_daily()
	_test_save()
	for screen: Vector2i in SIZES:
		await _test_ui(screen)
	if OS.get_cmdline_user_args().has("--force-failure"):
		_expect(false, "deliberate failure proves non-zero exit")
	print("RUSH_TESTS passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _levels() -> Array[RushLevel]:
	return RushLevel.load_all(LEVELS_PATH)


func _test_levels_load() -> void:
	var levels := _levels()
	_expect(levels.size() == 21, "21 levels load (got %d)" % levels.size())
	var port_levels := levels.filter(func(l: RushLevel) -> bool: return l.chapter == "port")
	_expect(port_levels.size() == 10, "chapter 2 has ten levels")
	_expect(port_levels[0].unlock_stars == 15, "chapter 2 opens at 15 stars")
	_expect(port_levels[0].hint.get("at") == "bridge" and port_levels[2].hint.get("at") == "depot",
		"first bridge and first express levels teach with a hint")
	var bridged := port_levels.filter(func(l: RushLevel) -> bool: return not l.bridge_edges().is_empty()).size()
	var express := port_levels.filter(func(l: RushLevel) -> bool: return l.express_chance > 0.0).size()
	_expect(bridged >= 7 and express >= 7, "chapter 2 uses bridges (%d) and express trains (%d)" % [bridged, express])
	_expect(levels[levels.size() - 1].endless, "endless mode is listed last")
	var ids := {}
	for level in levels:
		_expect(level.is_valid(), "%s is valid" % level.id)
		_expect(not ids.has(level.id), "%s id is unique" % level.id)
		ids[level.id] = true
		_expect(level.switch_ids().size() >= 1, "%s has at least one switch" % level.id)


func _test_validation_rejects_bad_data() -> void:
	var base := {
		"id": "t", "colors": ["coral", "teal"], "cols": 5, "rows": 5,
		"nodes": {
			"d": {"type": "depot", "pos": [2, 4]},
			"s": {"type": "switch", "pos": [2, 2]},
			"a": {"type": "station", "pos": [0, 0], "color": "coral"},
			"b": {"type": "station", "pos": [4, 0], "color": "teal"},
		},
		"edges": [{"from": "d", "to": "s"}, {"from": "s", "to": "a", "via": [[0, 2]]}, {"from": "s", "to": "b", "via": [[4, 2]]}],
	}
	_expect(RushLevel.from_dict(base).is_valid(), "reference level is valid")
	var cases := {
		"no depot": func(d: Dictionary) -> void: d["nodes"].erase("d"),
		"switch with one exit": func(d: Dictionary) -> void: d["edges"].pop_back(),
		"unknown colour": func(d: Dictionary) -> void: d["colors"].append("mauve"),
		"colour without station": func(d: Dictionary) -> void:
			d["colors"].append("sun"),
		"node outside grid": func(d: Dictionary) -> void: d["nodes"]["a"]["pos"] = [9, 0],
		"two entries": func(d: Dictionary) -> void: d["edges"].append({"from": "s", "to": "a"}),
		"too fast spawn": func(d: Dictionary) -> void: d["spawn_interval"] = 0.2,
		"edge to unknown node": func(d: Dictionary) -> void: d["edges"].append({"from": "a", "to": "zz"}),
		"unknown chapter": func(d: Dictionary) -> void: d["chapter"] = "lune",
		"express chance too high": func(d: Dictionary) -> void: d["express_chance"] = 0.9,
		"bridge off the track": func(d: Dictionary) -> void:
			d["edges"][1]["bridge"] = {"pos": [3, 3], "period": 6, "open": 2},
		"hint too long": func(d: Dictionary) -> void:
			d["hint"] = {"text": "Un texte beaucoup trop long pour une bulle d'aide", "at": "d"},
		"bridge cycle unplayable": func(d: Dictionary) -> void:
			d["edges"][1]["bridge"] = {"pos": [0, 1], "period": 3, "open": 2.5},
	}
	for label: String in cases:
		var data: Dictionary = base.duplicate(true)
		(cases[label] as Callable).call(data)
		_expect(not RushLevel.from_dict(data).is_valid(), "rejects %s" % label)


func _test_geometry_continuity() -> void:
	for level in _levels():
		for i in level.edges.size():
			var edge: Dictionary = level.edges[i]
			_expect(edge["length"] > 0.1, "%s edge %d has length" % [level.id, i])
			var end_point: Vector2 = edge["points"][edge["points"].size() - 1]
			for next: int in level.out_edges[edge["to"]]:
				var start: Vector2 = level.edges[next]["points"][0]
				_expect(end_point.distance_to(start) < 0.001, "%s rails connect at %s" % [level.id, edge["to"]])


## Rough pressure index: trains per second scaled by decisions and twists.
func _pressure(level: RushLevel) -> float:
	return level.speed / level.spawn_interval * (1.0 + 0.12 * level.switch_ids().size()) \
		* (1.0 + 0.5 * level.express_chance) * (1.0 + 0.1 * level.bridge_edges().size())


## Playtest: level 5 was a wall. Difficulty must climb in small steps and a
## new chapter must restart gentler than the end of the previous one.
func _test_difficulty_curve() -> void:
	var levels := _levels()
	var previous: RushLevel = null
	for level in levels:
		if level.endless:
			continue
		if previous != null and previous.chapter == level.chapter:
			var ratio := _pressure(level) / _pressure(previous)
			_expect(ratio <= 1.25 and ratio >= 0.85, "%s -> %s difficulty step x%.2f (0.85-1.25)" % [previous.id, level.id, ratio])
		elif previous != null:
			_expect(_pressure(level) <= _pressure(previous) * 0.8, "%s restarts gentler than %s" % [level.id, previous.id])
		previous = level


## Every decision point must leave time to react at the level's base speed.
func _test_reaction_time() -> void:
	for level in _levels():
		for i in level.edges.size():
			var edge: Dictionary = level.edges[i]
			if level.nodes[edge["to"]]["type"] != "switch":
				continue
			var seconds: float = edge["length"] / level.speed
			var floor_s := 1.2 if edge["from"] == level.depot_id else 0.8
			_expect(seconds >= floor_s, "%s: %.2fs to reach %s (>= %.1fs)" % [level.id, seconds, edge["to"], floor_s])
		var sim := RushSim.new(level)
		var first_spawn := 0.0
		while sim.spawned == 0:
			sim.step(DT)
		first_spawn = sim.time
		_expect(first_spawn >= 3.0, "%s: first train waits for the banner (%.1fs)" % [level.id, first_spawn])


## Playtest: "les éléments ne doivent pas se chevaucher". Static layout check
## on every level, in grid units: quays, switches, bridges, lights, tracks.
func _test_no_overlap() -> void:
	for level in _levels() + [RushLevel.daily(LEVELS_PATH, "2026-11-30")]:
		var stations: Array[String] = []
		for node_id: String in level.nodes:
			if level.nodes[node_id]["type"] == "station":
				stations.append(node_id)
		var issues: Array[String] = []
		for i in stations.size():
			for j in range(i + 1, stations.size()):
				if level.station_rect(stations[i]).grow(-0.01).intersects(level.station_rect(stations[j])):
					issues.append("quays %s/%s" % [stations[i], stations[j]])
		for station_id in stations:
			var rect: Rect2 = level.station_rect(station_id).grow(0.3)
			for edge: Dictionary in level.edges:
				if edge["to"] == station_id:
					continue
				for p: Vector2 in edge["points"]:
					if rect.has_point(p):
						issues.append("track %s->%s along quay %s" % [edge["from"], edge["to"], station_id])
						break
		for switch_id in level.switch_ids():
			var disc := Rect2((level.nodes[switch_id]["pos"] as Vector2) - Vector2(0.4, 0.4), Vector2(0.8, 0.8))
			for station_id in stations:
				if disc.intersects(level.station_rect(station_id)):
					issues.append("switch %s on quay %s" % [switch_id, station_id])
		for edge_index in level.bridge_edges():
			var bridge: Dictionary = level.edges[edge_index]["bridge"]
			var center: Vector2 = level.sample(edge_index, bridge["s"])[0]
			# At least 0.4 cell of visible water between a bridge and a quay.
			var span := Rect2(center - Vector2(0.5, 0.5), Vector2(1.0, 1.0)).grow(0.4)
			var light: Vector2 = bridge["light"]
			for station_id in stations:
				if span.intersects(level.station_rect(station_id)) or level.station_rect(station_id).grow(0.2).has_point(light):
					issues.append("bridge %d touches quay %s" % [edge_index, station_id])
			for switch_id in level.switch_ids():
				if center.distance_to(level.nodes[switch_id]["pos"]) < 1.0 or light.distance_to(level.nodes[switch_id]["pos"]) < 0.65:
					issues.append("bridge %d too close to %s" % [edge_index, switch_id])
			for other in level.edges.size():
				if other == edge_index:
					continue
				for p: Vector2 in level.edges[other]["points"]:
					if p.distance_to(light) < 0.4:
						issues.append("light of bridge %d on track %d" % [edge_index, other])
						break
		_expect(issues.is_empty(), "%s has no overlapping elements %s" % [level.id, issues])


func _play(level: RushLevel, perfect: bool, seconds: float) -> RushSim:
	var sim := RushSim.new(level)
	var t := 0.0
	while sim.state == "playing" and t < seconds:
		if perfect:
			sim.autopilot()
		sim.step(DT)
		t += DT
	return sim


func _test_autopilot_wins_every_level() -> void:
	for level in _levels():
		if level.endless:
			continue
		var sim := _play(level, true, 600.0)
		_expect(sim.state == "won", "%s is solvable with perfect play" % level.id)
		_expect(sim.delivered_ok == level.trains_total and sim.delivered_bad == 0, "%s delivers every parcel" % level.id)
		_expect(sim.stars() == 3, "%s perfect play earns 3 stars" % level.id)
		var duration := sim.time
		_expect(duration > 20.0 and duration < 120.0, "%s session lasts %.0fs (20-120s target)" % [level.id, duration])


func _test_idle_player_loses() -> void:
	var levels := _levels()
	var sim := _play(levels[2], false, 600.0)
	_expect(sim.state == "lost", "doing nothing on level 3 loses")
	_expect(sim.hearts == 0 and sim.delivered_bad == RushSim.MAX_HEARTS, "three mistakes end the run")
	_expect(not sim.last_mistake.is_empty() and sim.last_mistake["color"] != sim.last_mistake["station_color"], "the decisive mistake is recorded")
	var text := RushGame.mistake_text(sim.last_mistake)
	_expect(text.contains(RushPalette.MAIL_NAMES[sim.last_mistake["color"]]) and text.contains("île"), "defeat screen names the colours: %s" % text)


func _test_determinism() -> void:
	var level := _levels()[3]
	var a := RushSim.new(level)
	var b := RushSim.new(level)
	var log_a: Array = []
	var log_b: Array = []
	for frame in 3000:
		if frame % 97 == 0:
			a.toggle_switch("s2")
			b.toggle_switch("s2")
		log_a.append_array(a.step(DT))
		log_b.append_array(b.step(DT))
	_expect(str(log_a) == str(log_b) and a.score == b.score, "same inputs give the same run")


func _test_toggle_rules() -> void:
	var level := _levels()[0]
	var sim := RushSim.new(level)
	var before: int = sim.switch_state["s1"]
	_expect(sim.toggle_switch("s1") and sim.switch_state["s1"] == 1 - before, "toggle flips a switch")
	_expect(not sim.toggle_switch("nope"), "unknown switch is ignored")
	sim.state = "won"
	_expect(not sim.toggle_switch("s1"), "switches lock after the run")
	var queue_sim := RushSim.new(level)
	_expect(queue_sim.queue.size() == RushSim.QUEUE_SIZE, "upcoming queue is filled")
	var first: String = queue_sim.queue[0]
	var events := []
	while events.is_empty():
		events = queue_sim.step(DT).filter(func(e: Dictionary) -> bool: return e["type"] == "spawn")
	_expect(events[0]["color"] == first, "queue preview predicts the next train")


func _test_twin_stations() -> void:
	var level: RushLevel = null
	for candidate in _levels():
		if candidate.id == "rush-06":
			level = candidate
	_expect(level != null and level.stations_for_color("coral").size() == 2, "level 6 has two coral stations")
	if level == null:
		return
	var sim := RushSim.new(level)
	var oks: Array = []
	for frame in 4000:
		sim.switch_state["s1"] = 1
		sim.switch_state["s3"] = 1
		for event: Dictionary in sim.step(DT):
			if event["type"] == "delivered" and event["ok"]:
				oks.append(event)
		if sim.state != "playing":
			break
	_expect(not oks.is_empty() and oks.all(func(e: Dictionary) -> bool: return e["color"] == "coral" and e["station"] == "d"),
		"the second coral island also accepts coral parcels")


func _bridge_level(extra: Dictionary = {}) -> RushLevel:
	var data := {
		"id": "bridge-test", "colors": ["coral", "teal"], "cols": 5, "rows": 9, "speed": 1.5,
		"spawn_interval": 1.2, "trains_total": 4, "seed": 3,
		"nodes": {
			"d": {"type": "depot", "pos": [2, 8]},
			"s": {"type": "switch", "pos": [2, 2]},
			"a": {"type": "station", "pos": [0, 0], "color": "coral"},
			"b": {"type": "station", "pos": [4, 0], "color": "teal"},
		},
		"edges": [
			{"from": "d", "to": "s", "bridge": {"pos": [2, 5], "period": 100, "open": 90}},
			{"from": "s", "to": "a", "via": [[0, 2]]},
			{"from": "s", "to": "b", "via": [[4, 2]]},
		],
	}
	data.merge(extra, true)
	return RushLevel.from_dict(data)


func _test_bridge_stops_and_queues() -> void:
	var level := _bridge_level()
	_expect(level.is_valid() and level.bridge_edges().size() == 1, "bridge level is valid")
	if not level.is_valid():
		return
	var sim := RushSim.new(level)
	while sim.time < 12.0:
		sim.step(DT)
	var stop: float = level.edges[0]["bridge"]["s"] - RushLevel.BRIDGE_STOP
	var lead: Dictionary = sim.trains[0]
	_expect(absf(lead["dist"] - stop) < 0.01 and lead["waiting"], "first train waits before the raised bridge")
	_expect(sim.trains.size() >= 2, "more trains have left the depot")
	for i in range(1, sim.trains.size()):
		_expect(sim.trains[i - 1]["dist"] - sim.trains[i]["dist"] >= RushSim.FOLLOW_GAP - 0.01, "train %d queues behind the one ahead" % i)
	sim.time = 95.0
	for frame in 30:
		sim.step(DT)
	_expect(sim.trains[0]["dist"] > stop + 0.3 and not sim.trains[0]["waiting"], "train moves on once the bridge is down")


func _test_express() -> void:
	var level := _bridge_level({"express_chance": 0.6, "trains_total": 20, "spawn_interval": 3.0})
	level.edges[0]["bridge"] = null
	var sim := RushSim.new(level)
	var express_seen := 0
	var predicted: bool = sim.queue_express[0]
	var prediction_ok := true
	var doubled := true
	while sim.state == "playing" and sim.time < 200.0:
		sim.autopilot()
		for event: Dictionary in sim.step(DT):
			if event["type"] == "spawn":
				prediction_ok = prediction_ok and event["express"] == predicted
				predicted = sim.queue_express[0]
				if event["express"]:
					express_seen += 1
			if event["type"] == "delivered" and event["ok"] and event["express"]:
				doubled = doubled and event["points"] >= RushSim.BASE_POINTS * RushSim.EXPRESS_POINTS
	_expect(express_seen > 0 and express_seen < 20, "some but not all trains are express (%d)" % express_seen)
	_expect(prediction_ok, "the queue preview announces express trains")
	_expect(doubled, "express deliveries score double")
	_expect(sim.state == "won", "express level is solvable with perfect play")
	var solo := RushSim.new(_bridge_level({"express_chance": 0.0}))
	solo.trains.append({"id": 1, "color": "coral", "express": true, "waiting": false, "route": [0], "route_start": [0.0], "dist": 0.0, "gone": false})
	solo.trains.append({"id": 2, "color": "teal", "express": false, "waiting": false, "route": [0], "route_start": [0.0], "dist": -50.0, "gone": false})
	solo.level.edges[0]["bridge"] = null
	solo._spawn_timer = 999.0
	solo.step(0.1)
	_expect(absf(solo.trains[0]["dist"] - 0.1 * 1.5 * RushSim.EXPRESS_SPEED) < 0.001, "express moves 1.5x faster")


## No locomotive ever drives into the train ahead, on any level.
func _test_spacing_invariant() -> void:
	for level in _levels():
		var sim := RushSim.new(level)
		var worst := INF
		while sim.state == "playing" and sim.time < (60.0 if level.endless else 400.0):
			sim.autopilot()
			sim.step(DT)
			for a: Dictionary in sim.trains:
				for b: Dictionary in sim.trains:
					if a != b and a["dist"] > b["dist"] and sim._blocks(a, b):
						worst = minf(worst, a["dist"] - b["dist"])
		_expect(worst >= RushSim.FOLLOW_GAP - 0.01, "%s keeps trains apart (min gap %.2f)" % [level.id, worst])


func _test_trains_enter_stations() -> void:
	var level := _levels()[0]
	var sim := RushSim.new(level)
	var delivered_at := -1.0
	while sim.state == "playing" and sim.time < 30.0:
		sim.autopilot()
		for event: Dictionary in sim.step(DT):
			if event["type"] == "delivered" and delivered_at < 0.0:
				delivered_at = sim.time
				_expect(sim.trains.size() >= 1 and sim.car_pose(sim.trains[0], 0) == null and sim.car_pose(sim.trains[0], 1) != null,
					"on arrival the locomotive is inside and the wagon still visible")
		if delivered_at > 0.0 and sim.time > delivered_at + 1.0:
			break
	_expect(delivered_at > 0.0 and sim.delivered_ok == 1, "first parcel delivered once, not per car")


func _test_daily() -> void:
	var a := RushLevel.daily(LEVELS_PATH, "2026-11-30")
	var b := RushLevel.daily(LEVELS_PATH, "2026-11-30")
	_expect(a.is_valid() and a.endless and a.id == "daily-2026-11-30", "daily challenge builds for a date")
	_expect(a.seed_value == b.seed_value and a.edges.size() == b.edges.size(), "same date gives the same challenge")
	_expect(a.express_chance >= 0.25 and a.unlock_after == "rush-05", "daily has express trains and opens after level 5")
	var variety := {}
	for day in range(1, 29):
		var level := RushLevel.daily(LEVELS_PATH, "2026-12-%02d" % day)
		variety["%d-%d" % [level.seed_value, level.edges.size()]] = true
	_expect(variety.size() >= 20, "daily challenge changes over a month (%d variants)" % variety.size())
	var sim := _play(a, true, 120.0)
	_expect(sim.state == "playing" and sim.delivered_ok > 25, "perfect play survives two minutes of the daily challenge")


func _test_endless() -> void:
	var level: RushLevel = null
	for candidate in _levels():
		if candidate.endless:
			level = candidate
	_expect(level != null, "endless level exists")
	if level == null:
		return
	var sim := _play(level, true, 150.0)
	_expect(sim.state == "playing", "perfect play survives 150s of endless mode")
	_expect(sim.speed_factor() > 1.5, "endless speed ramps up (x%.2f)" % sim.speed_factor())
	_expect(sim.delivered_ok > 40, "endless keeps spawning (%d delivered)" % sim.delivered_ok)


func _test_save() -> void:
	var path := "user://rush_test_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var save := RushSave.new(path)
	save.load_file()
	_expect(save.stars.is_empty() and save.sound, "missing save gives defaults")
	save.record("rush-01", 2, 900)
	save.record("rush-01", 1, 400)
	save.reduced_motion = true
	_expect(save.save_file(), "save writes")
	var again := RushSave.new(path)
	again.load_file()
	_expect(again.stars.get("rush-01") == 2 and again.best.get("rush-01") == 900, "best stars and score are kept")
	_expect(again.reduced_motion and again.music, "settings persist")
	var levels := _levels()
	_expect(again.is_unlocked(levels, 1) and not again.is_unlocked(levels, 2), "next level unlocks after a win only")
	var endless_index := levels.size() - 1
	_expect(not again.is_unlocked(levels, endless_index), "endless stays locked before level 5")
	again.record("rush-05", 1, 10)
	_expect(again.is_unlocked(levels, endless_index), "winning level 5 unlocks endless mode")
	var port_first := levels.find(levels.filter(func(l: RushLevel) -> bool: return l.chapter == "port")[0])
	_expect(not again.is_unlocked(levels, port_first), "chapter 2 locked under 15 stars")
	for i in 5:
		again.record("rush-%02d" % (i + 1), 3, 100)
	_expect(again.total_stars() == 15 and again.is_unlocked(levels, port_first), "15 stars open chapter 2")
	_expect(not again.is_unlocked(levels, port_first + 1), "port 2 still needs port 1")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var broken := RushSave.new(path)
	broken.load_file()
	_expect(broken.stars.is_empty(), "corrupt save is ignored without crash")
	var tampered := FileAccess.open(path, FileAccess.WRITE)
	tampered.store_string(JSON.stringify({"schema": 1, "stars": {"rush-01": 99}, "best": {"rush-01": -5}}))
	tampered.close()
	var clamped := RushSave.new(path)
	clamped.load_file()
	_expect(clamped.stars["rush-01"] == 3 and clamped.best["rush-01"] == 0, "out-of-range values are clamped")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_ui(screen: Vector2i) -> void:
	var viewport := SubViewport.new()
	viewport.size = screen
	root.add_child(viewport)
	var game := (load("res://scenes/rush.tscn") as PackedScene).instantiate() as RushGame
	game.save = RushSave.new("user://rush_ui_test.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save.path))
	viewport.add_child(game)
	for i in 3:
		await process_frame
	var tag := "%dx%d" % [screen.x, screen.y]
	var buttons := game._level_list.get_children()
	_expect(buttons.size() == 10, "menu grid lists ten levels at %s" % tag)
	_expect(not (buttons[0] as Button).disabled and (buttons[1] as Button).disabled, "fresh save: only level 1 open at %s" % tag)
	_expect(game._endless_button.disabled, "fresh save: endless locked at %s" % tag)
	_expect(game._daily_button.disabled and game._daily_index() == game.levels.size() - 2, "fresh save: daily challenge listed but locked at %s" % tag)
	var port_tab: Button = game._chapter_tabs["port"]
	_expect(port_tab.disabled and port_tab.text.contains("0/15"), "fresh save: port tab shows the star goal at %s" % tag)
	_expect(buttons.all(func(b: Node) -> bool: return b.name.begins_with("Level")), "archipel tab lists its own levels at %s" % tag)
	for tile in buttons:
		_expect((tile as Control).size.x >= 44.0 and (tile as Control).size.y >= 44.0, "level tile is a 44px+ touch target at %s" % tag)
	var sheet := game._level_list.get_parent().get_parent() as Control
	_expect(sheet.get_global_rect().size.y < screen.y * 0.62, "level sheet leaves the demo visible at %s" % tag)
	_expect(sheet.get_global_rect().position.y > 110.0, "level sheet does not cover the logo at %s" % tag)
	_expect(Rect2(Vector2.ZERO, Vector2(screen)).encloses(sheet.get_global_rect()), "level sheet fits the screen at %s" % tag)
	_expect(game._level_info.text.begins_with("1 · "), "info line describes the focused level at %s" % tag)
	(buttons[1] as Button).mouse_entered.emit()
	_expect(game._level_info.text.contains("Verrouillée"), "hovering a locked level explains why at %s" % tag)
	var tooltips := game.find_children("*", "Control", true, false).filter(func(n: Control) -> bool: return not n.tooltip_text.is_empty())
	_expect(tooltips.is_empty(), "no desktop-only tooltips at %s" % tag)
	(buttons[0] as Button).pressed.emit()
	for i in 3:
		await process_frame
	_expect(game.mode == "play" and game._hud.visible, "level starts from the menu at %s" % tag)
	var hud_bottom := game._hud.get_global_rect().end.y
	_expect(game._hud.get_global_rect().end.x <= screen.x + 0.5, "HUD fits horizontally at %s" % tag)
	for node_id: String in game.board.level.nodes:
		var at := game.board.to_px(game.board.level.nodes[node_id]["pos"])
		_expect(at.y - game.board.cell * 1.3 > hud_bottom - 1.0 and at.x > 0 and at.x < screen.x,
			"%s is visible below the HUD at %s" % [node_id, tag])
	var depot_px := game.board.to_px(game.board.level.nodes[game.board.level.depot_id]["pos"])
	_expect(depot_px.y + game.board.cell * 1.2 <= screen.y, "parcel queue below the depot stays on screen at %s" % tag)
	_expect(game.board.cell >= 34.0, "touch cell >= 34px (%.0f) at %s" % [game.board.cell, tag])
	var before: int = game.sim.switch_state["s1"]
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = game.board.switch_screen_position("s1") + Vector2(game.board.cell * 0.5, 0)
	game.board._gui_input(tap)
	_expect(game.sim.switch_state["s1"] == 1 - before, "tapping near a switch flips it at %s" % tag)
	tap.position = Vector2(5, screen.y - 5)
	game.board._gui_input(tap)
	_expect(game.sim.switch_state["s1"] == 1 - before, "tapping empty water does nothing at %s" % tag)
	game._set_paused(true)
	var t := game.sim.time
	for i in 5:
		await process_frame
	_expect(game._pause_layer.visible and game.sim.time == t, "pause freezes the simulation at %s" % tag)
	game._set_paused(false)
	game.sim.hearts = 1
	game.sim.state = "lost"
	game.sim.last_mistake = {"color": "plum", "station_color": "teal"}
	game._show_results()
	await process_frame
	await process_frame
	var panel := game._results_layer.get_child(1).get_child(0) as Control
	_expect(Rect2(Vector2.ZERO, Vector2(screen)).encloses(panel.get_global_rect()), "defeat panel with explanation fits the screen at %s" % tag)
	_expect(game._results_layer.visible and not game._next_button.visible, "loss shows results without 'next' at %s" % tag)
	game.show_menu()
	await process_frame
	_expect(game._menu.visible and not game._hud.visible, "menu returns at %s" % tag)
	viewport.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://rush_ui_test.json"))
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + message)
		print("FAIL: " + message)
