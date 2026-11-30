class_name RushSim
extends RefCounted
## Deterministic real-time simulation for one Rush level. No rendering here:
## step() advances time and returns gameplay events for the view and audio.

const MAX_HEARTS := 3
const CAR_GAP := 0.62
const CARS := 2
## Long enough for the level banner to fade and the player to read the first parcel.
const FIRST_SPAWN := 3.2
const QUEUE_SIZE := 3
const BASE_POINTS := 100
## Minimum distance (cells) between a train and the locomotive of the one behind.
const FOLLOW_GAP := 1.5
const EXPRESS_SPEED := 1.5
const EXPRESS_POINTS := 2

var level: RushLevel
var switch_state: Dictionary = {}
## Each train: {id, color, express, route: Array[int], route_start: Array[float], dist, gone, waiting}
var trains: Array[Dictionary] = []
var queue: Array[String] = []
## Parallel to `queue`: whether that upcoming train is an express.
var queue_express: Array[bool] = []
var spawned := 0
var delivered_ok := 0
var delivered_bad := 0
var hearts := MAX_HEARTS
var score := 0
var combo := 0
var best_combo := 0
var time := 0.0
var state := "playing"
var toggles := 0
## Last wrong delivery: {color, station_color}; shown on the defeat screen.
var last_mistake: Dictionary = {}

var _spawn_timer := FIRST_SPAWN
var _spawn_period := FIRST_SPAWN
var _next_id := 1
var _bag: Array[String] = []
var _rng := RandomNumberGenerator.new()
## Separate stream so adding express trains never changes colour sequences.
var _express_rng := RandomNumberGenerator.new()


func _init(rush_level: RushLevel) -> void:
	level = rush_level
	_rng.seed = level.seed_value
	_express_rng.seed = level.seed_value * 31 + 7
	for node_id: String in level.nodes:
		if level.nodes[node_id]["type"] == "switch":
			switch_state[node_id] = int(level.nodes[node_id]["state"])
	while queue.size() < QUEUE_SIZE:
		_enqueue()


func toggle_switch(node_id: String) -> bool:
	if state != "playing" or not switch_state.has(node_id):
		return false
	switch_state[node_id] = 1 - int(switch_state[node_id])
	toggles += 1
	return true


## 0 right after a departure, 1 when the next train leaves the depot.
func spawn_progress() -> float:
	if not level.endless and spawned >= level.trains_total:
		return 0.0
	return clampf(1.0 - _spawn_timer / maxf(_spawn_period, 0.01), 0.0, 1.0)


func remaining_to_spawn() -> int:
	return -1 if level.endless else level.trains_total - spawned


## Endless mode accelerates by up to +90 % over three minutes.
func speed_factor() -> float:
	return 1.0 + minf(time / 200.0, 0.9) if level.endless else 1.0


func progress() -> float:
	return float(delivered_ok + delivered_bad) / float(level.trains_total)


func stars() -> int:
	if state != "won":
		return 0
	return clampi(MAX_HEARTS - delivered_bad, 1, 3)


func step(dt: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state != "playing":
		return events
	time += dt
	_spawn_timer -= dt
	if _spawn_timer <= 0.0 and _depot_blocked():
		_spawn_timer = 0.0
	elif _spawn_timer <= 0.0 and (level.endless or spawned < level.trains_total):
		_spawn(events)
		var ramp := 1.0 / speed_factor() if level.endless else lerpf(1.0, 0.82, float(spawned) / float(level.trains_total))
		_spawn_period = level.spawn_interval * ramp
		_spawn_timer += _spawn_period
	# Leaders move first so followers queue behind their updated position.
	var ordered: Array[Dictionary] = trains.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["dist"] > b["dist"])
	for train: Dictionary in ordered:
		var amount: float = level.speed * speed_factor() * dt * (EXPRESS_SPEED if train["express"] else 1.0)
		var limit := INF
		for other: Dictionary in trains:
			if other != train and other["dist"] > train["dist"] and _blocks(other, train):
				limit = minf(limit, float(other["dist"]) - FOLLOW_GAP)
		var target := maxf(float(train["dist"]), minf(float(train["dist"]) + amount, limit))
		var before: float = train["dist"]
		_advance(train, target - before, events)
		train["waiting"] = float(train["dist"]) - before < amount * 0.3
		if state != "playing":
			break
	var alive: Array[Dictionary] = []
	for train: Dictionary in trains:
		if not train["gone"]:
			alive.append(train)
	trains = alive
	if state == "playing" and not level.endless and spawned >= level.trains_total and trains.is_empty():
		state = "won"
		events.append({"type": "won"})
	return events


## Position/direction of car `car_index` (0 = locomotive) or null while inside the depot.
func car_pose(train: Dictionary, car_index: int) -> Variant:
	var s: float = train["dist"] - car_index * CAR_GAP
	if s < 0.0:
		return null
	var route: Array = train["route"]
	var starts: Array = train["route_start"]
	var k := route.size() - 1
	while k > 0 and s < starts[k]:
		k -= 1
	var edge: Dictionary = level.edges[route[k]]
	if s - starts[k] >= edge["length"] - 0.02 and level.nodes[edge["to"]]["type"] == "station":
		return null
	return level.sample(route[k], s - starts[k])


## A queue reaching the depot holds the next departure.
func _depot_blocked() -> bool:
	for train: Dictionary in trains:
		if float(train["dist"]) < FOLLOW_GAP:
			return true
	return false


## True when `leader`'s last car is on track that `follower` is about to use.
func _blocks(leader: Dictionary, follower: Dictionary) -> bool:
	var tail_s: float = float(leader["dist"]) - (CARS - 1) * CAR_GAP
	var route: Array = leader["route"]
	var starts: Array = leader["route_start"]
	var k := route.size() - 1
	while k > 0 and tail_s < starts[k]:
		k -= 1
	var tail_edge: int = route[k]
	if (follower["route"] as Array).has(tail_edge):
		return true
	var current: int = follower["route"][follower["route"].size() - 1]
	var node_id: String = level.edges[current]["to"]
	if level.nodes[node_id]["type"] != "switch":
		return false
	return level.out_edges[node_id][int(switch_state[node_id])] == tail_edge


## Next switch this train will reach, or "" when it only has a station ahead.
func next_switch(train: Dictionary) -> String:
	var edge_index: int = train["route"][train["route"].size() - 1]
	var target: String = level.edges[edge_index]["to"]
	return target if level.nodes[target]["type"] == "switch" else ""


func distance_to_edge_end(train: Dictionary) -> float:
	var k: int = train["route"].size() - 1
	return level.edges[train["route"][k]]["length"] - (train["dist"] - train["route_start"][k])


## Perfect play used by the menu demo and tests: each switch serves the train
## that will reach it first.
func autopilot() -> void:
	var claimed := {}
	var ordered: Array[Dictionary] = trains.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return distance_to_edge_end(a) < distance_to_edge_end(b))
	for train: Dictionary in ordered:
		var upcoming := next_switch(train)
		if upcoming.is_empty() or claimed.has(upcoming):
			continue
		claimed[upcoming] = true
		var current_edge: int = train["route"][train["route"].size() - 1]
		for target: String in level.stations_for_color(train["color"]):
			if not level.station_edges[target].has(current_edge):
				continue
			for hop: Dictionary in level.station_routes[target]:
				if hop["switch"] == upcoming:
					switch_state[upcoming] = hop["state"]
			break


func _spawn(events: Array[Dictionary]) -> void:
	var color: String = queue.pop_front()
	var express: bool = queue_express.pop_front()
	_enqueue()
	var first_edge: int = level.out_edges[level.depot_id][0]
	trains.append({
		"id": _next_id,
		"color": color,
		"express": express,
		"waiting": false,
		"route": [first_edge],
		"route_start": [0.0],
		"dist": 0.0,
		"gone": false,
	})
	_next_id += 1
	spawned += 1
	events.append({"type": "spawn", "color": color, "express": express})


func _advance(train: Dictionary, amount: float, events: Array[Dictionary]) -> void:
	var old_dist: float = train["dist"]
	train["dist"] += amount
	while true:
		var k: int = train["route"].size() - 1
		var edge_index: int = train["route"][k]
		var edge: Dictionary = level.edges[edge_index]
		var local: float = train["dist"] - train["route_start"][k]
		var bridge: Variant = edge.get("bridge")
		if bridge != null and level.bridge_raised(edge_index, time):
			var stop: float = float(bridge["s"]) - RushLevel.BRIDGE_STOP
			if old_dist - float(train["route_start"][k]) <= stop + 0.001 and local > stop:
				train["dist"] = float(train["route_start"][k]) + stop
				return
		if local < edge["length"]:
			return
		var node_id: String = edge["to"]
		var node: Dictionary = level.nodes[node_id]
		if node["type"] == "station":
			# Count the delivery when the locomotive arrives; keep the train
			# visible until its last car has entered the station.
			if not train.get("arrived", false):
				train["arrived"] = true
				_deliver(train, node_id, node["color"] == train["color"], events)
			if local >= edge["length"] + (CARS - 1) * CAR_GAP:
				train["gone"] = true
			return
		var chosen: int = level.out_edges[node_id][int(switch_state[node_id])]
		train["route"].append(chosen)
		train["route_start"].append(float(train["route_start"][k]) + edge["length"])
		events.append({"type": "pass", "switch": node_id})


func _deliver(train: Dictionary, station_id: String, ok: bool, events: Array[Dictionary]) -> void:
	var points := 0
	if ok:
		delivered_ok += 1
		combo += 1
		best_combo = maxi(best_combo, combo)
		points = BASE_POINTS * (1 + mini(combo - 1, 8) / 2) * (EXPRESS_POINTS if train["express"] else 1)
		score += points
	else:
		delivered_bad += 1
		combo = 0
		last_mistake = {"color": train["color"], "station_color": level.nodes[station_id]["color"]}
		hearts -= 1
	events.append({
		"type": "delivered",
		"station": station_id,
		"color": train["color"],
		"ok": ok,
		"express": train["express"],
		"points": points,
		"combo": combo,
	})
	if hearts <= 0:
		state = "lost"
		events.append({"type": "lost"})


func _enqueue() -> void:
	queue.append(_draw_color())
	queue_express.append(level.express_chance > 0.0 and _express_rng.randf() < level.express_chance)


func _draw_color() -> String:
	if _bag.is_empty():
		for color: String in level.colors:
			_bag.append(color)
			_bag.append(color)
		for i in range(_bag.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var tmp := _bag[i]
			_bag[i] = _bag[j]
			_bag[j] = tmp
	return _bag.pop_back()
