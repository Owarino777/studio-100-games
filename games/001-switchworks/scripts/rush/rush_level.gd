class_name RushLevel
extends RefCounted
## Validated rail network for one Rush level, in grid units (1.0 = one cell).
## The network is a tree rooted at the depot: switches have one entry and two
## exits, stations are leaves. Edge geometry is baked into dense polylines with
## rounded corners so the view and the simulation share exactly the same path.

const COLORS: PackedStringArray = ["coral", "teal", "sun", "plum", "sky"]
const NODE_TYPES: PackedStringArray = ["depot", "switch", "station"]
const CORNER_RADIUS := 0.5
const CURVE_STEPS := 10
const CHAPTERS: PackedStringArray = ["archipel", "port"]
## Station footprint (half extents, cells) when there is room around it.
const STATION_HALF := Vector2(0.95, 0.85)
const STATION_MIN_HALF := 0.47
## Water kept between a quay and any track passing by (rails are ~0.25 wide).
const TRACK_CLEARANCE := 0.4
## A train stops this far (in cells) before a raised bridge.
const BRIDGE_STOP := 0.55

var id := ""
var title := ""
var subtitle := ""
var cols := 9
var rows := 12
var colors := PackedStringArray()
var speed := 1.5
var spawn_interval := 4.0
var trains_total := 10
var seed_value := 1
var tutorial := false
## Endless levels never end in a win; speed ramps up until three mistakes.
var endless := false
## Optional id of the level whose win unlocks this one (default: previous level).
var unlock_after := ""
## Chapter (menu tab and decor). The first level of a chapter needs `unlock_stars`.
var chapter := "archipel"
var unlock_stars := 0
## Probability that a spawned train is an express (faster, double points).
var express_chance := 0.0
## Optional contextual hint: {text, at ("bridge", "depot" or a switch id), seconds}.
var hint: Dictionary = {}
## node id -> {type: String, pos: Vector2, color: String, state: int}
var nodes: Dictionary = {}
## Each edge: {from, to, points: PackedVector2Array, cum: PackedFloat32Array, length: float}
var edges: Array[Dictionary] = []
## node id -> Array[int] of outgoing edge indices (order defines switch states).
var out_edges: Dictionary = {}
var in_edge: Dictionary = {}
var depot_id := ""
## station id -> Array of {switch: String, state: int} met on the way from the depot.
var station_routes: Dictionary = {}
## station id -> {edge index: true} for every edge between the depot and the station.
var station_edges: Dictionary = {}
var errors := PackedStringArray()
var _station_half_cache: Dictionary = {}


static func load_all(path: String) -> Array[RushLevel]:
	var result: Array[RushLevel] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("RushLevel: cannot open %s" % path)
		return result
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or int((parsed as Dictionary).get("schema_version", 0)) != 1:
		push_error("RushLevel: unsupported level file %s" % path)
		return result
	for entry: Variant in (parsed as Dictionary).get("levels", []):
		var level := RushLevel.from_dict(entry if entry is Dictionary else {})
		if level.is_valid():
			result.append(level)
		else:
			push_error("RushLevel %s invalid: %s" % [level.id, ", ".join(level.errors)])
	return result


## Daily challenge: an endless run on a network picked from the date, with
## express trains. Same date gives the same run; the record is kept per date.
static func daily(path: String, date: String) -> RushLevel:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return RushLevel.new()
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	var pool: Array[Dictionary] = []
	for entry: Variant in (parsed as Dictionary).get("levels", []):
		var raw: Dictionary = entry
		var switches := 0
		for node: Variant in (raw.get("nodes", {}) as Dictionary).values():
			if (node as Dictionary).get("type") == "switch":
				switches += 1
		if not raw.get("endless", false) and switches >= 3:
			pool.append(raw)
	if pool.is_empty():
		return RushLevel.new()
	var key := absi(hash(date))
	var data: Dictionary = pool[key % pool.size()].duplicate(true)
	data.merge({
		"id": "daily-" + date, "title": "Défi du jour", "subtitle": date, "endless": true,
		"speed": 1.7, "spawn_interval": 2.9, "trains_total": 200, "seed": key % 1000000 + 1,
		"tutorial": false, "unlock_after": "rush-05", "unlock_stars": 0,
		"express_chance": clampf(float(data.get("express_chance", 0.0)), 0.25, 0.6),
	}, true)
	data.erase("hint")
	return RushLevel.from_dict(data)


static func from_dict(data: Dictionary) -> RushLevel:
	var level := RushLevel.new()
	level._parse(data)
	if level.errors.is_empty():
		level._validate_topology()
	if level.errors.is_empty():
		level._bake_geometry()
		level._resolve_bridges()
		level._compute_routes()
	return level


## True while the drawbridge on `edge_index` is raised (trains must wait).
func bridge_raised(edge_index: int, at_time: float) -> bool:
	var bridge: Variant = edges[edge_index].get("bridge")
	if bridge == null:
		return false
	return fposmod(at_time + float(bridge["offset"]), float(bridge["period"])) < float(bridge["open"])


## 0..1 progress through the current raised or lowered phase, for the timer ring.
func bridge_phase(edge_index: int, at_time: float) -> float:
	var bridge: Dictionary = edges[edge_index]["bridge"]
	var t := fposmod(at_time + float(bridge["offset"]), float(bridge["period"]))
	var open := float(bridge["open"])
	return t / open if t < open else (t - open) / (float(bridge["period"]) - open)


## Half extents of a station's island or quay, shrunk so that neighbouring
## stations never overlap (playtest: quays drawn on top of each other).
func station_half(station_id: String) -> Vector2:
	if _station_half_cache.has(station_id):
		return _station_half_cache[station_id]
	var pos: Vector2 = nodes[station_id]["pos"]
	var half := STATION_HALF
	# Keep a 0.3-cell water gap with neighbouring stations...
	for other_id: String in nodes:
		if other_id == station_id or nodes[other_id]["type"] != "station":
			continue
		var delta: Vector2 = (nodes[other_id]["pos"] as Vector2) - pos
		if absf(delta.y) < STATION_HALF.y * 2.0 + 0.3 and absf(delta.x) < STATION_HALF.x * 2.0 + 0.3:
			if absf(delta.x) >= absf(delta.y):
				half.x = maxf(STATION_MIN_HALF, minf(half.x, absf(delta.x) / 2.0 - 0.15))
			else:
				half.y = maxf(STATION_MIN_HALF, minf(half.y, absf(delta.y) / 2.0 - 0.15))
	# ...and clear water around tracks that do not end here.
	var center := pos + Vector2(0, -0.2)
	for edge: Dictionary in edges:
		if edge["to"] == station_id or not edge.has("points"):
			continue
		for p: Vector2 in edge["points"]:
			var d := p - center
			if absf(d.y) < half.y + TRACK_CLEARANCE and absf(d.x) < half.x + TRACK_CLEARANCE:
				if absf(d.x) >= STATION_MIN_HALF + TRACK_CLEARANCE:
					half.x = absf(d.x) - TRACK_CLEARANCE
				else:
					half.y = maxf(STATION_MIN_HALF, absf(d.y) - TRACK_CLEARANCE)
	_station_half_cache[station_id] = half
	return half


## Footprint centre: the post office sits slightly above its node.
func station_rect(station_id: String) -> Rect2:
	var half := station_half(station_id)
	var center: Vector2 = (nodes[station_id]["pos"] as Vector2) + Vector2(0, -0.2)
	return Rect2(center - half, half * 2.0)


func bridge_edges() -> Array[int]:
	var result: Array[int] = []
	for i in edges.size():
		if edges[i].get("bridge") != null:
			result.append(i)
	return result


func is_valid() -> bool:
	return errors.is_empty()


func switch_ids() -> PackedStringArray:
	var result := PackedStringArray()
	for node_id: String in nodes:
		if nodes[node_id]["type"] == "switch":
			result.append(node_id)
	result.sort()
	return result


func station_for_color(color: String) -> String:
	var all := stations_for_color(color)
	return all[0] if not all.is_empty() else ""


## Several islands may share a colour: any of them is a correct delivery.
func stations_for_color(color: String) -> PackedStringArray:
	var result := PackedStringArray()
	for node_id: String in nodes:
		if nodes[node_id]["type"] == "station" and nodes[node_id]["color"] == color:
			result.append(node_id)
	result.sort()
	return result


## Position and unit direction at distance `s` along edge `edge_index`.
func sample(edge_index: int, s: float) -> Array:
	var edge: Dictionary = edges[edge_index]
	var points: PackedVector2Array = edge["points"]
	var cum: PackedFloat32Array = edge["cum"]
	s = clampf(s, 0.0, edge["length"])
	var lo := 0
	var hi := cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if cum[mid] <= s:
			lo = mid
		else:
			hi = mid
	var span := cum[hi] - cum[lo]
	var t := 0.0 if span <= 0.0 else (s - cum[lo]) / span
	var direction := (points[hi] - points[lo]).normalized()
	return [points[lo].lerp(points[hi], t), direction]


func _parse(data: Dictionary) -> void:
	id = str(data.get("id", ""))
	title = str(data.get("title", id))
	subtitle = str(data.get("subtitle", ""))
	cols = int(data.get("cols", 9))
	rows = int(data.get("rows", 12))
	speed = float(data.get("speed", 1.5))
	spawn_interval = float(data.get("spawn_interval", 4.0))
	trains_total = int(data.get("trains_total", 10))
	seed_value = int(data.get("seed", 1))
	tutorial = bool(data.get("tutorial", false))
	endless = bool(data.get("endless", false))
	unlock_after = str(data.get("unlock_after", ""))
	chapter = str(data.get("chapter", "archipel"))
	unlock_stars = int(data.get("unlock_stars", 0))
	express_chance = float(data.get("express_chance", 0.0))
	var raw_hint: Variant = data.get("hint", null)
	if raw_hint is Dictionary:
		hint = {"text": str(raw_hint.get("text", "")), "at": str(raw_hint.get("at", "depot")),
			"seconds": float(raw_hint.get("seconds", 8.0))}
		if hint["text"].is_empty() or hint["text"].length() > 32 or hint["seconds"] < 1.0 or hint["seconds"] > 30.0:
			errors.append("hint needs 1-32 characters and 1-30 seconds")
	if not CHAPTERS.has(chapter):
		errors.append("unknown chapter %s" % chapter)
	if express_chance < 0.0 or express_chance > 0.6:
		errors.append("express_chance must be within 0..0.6")
	if unlock_stars < 0:
		errors.append("unlock_stars must be >= 0")
	if id.is_empty():
		errors.append("missing id")
	if cols < 3 or rows < 3 or cols > 20 or rows > 30:
		errors.append("grid size out of range")
	if speed <= 0.2 or speed > 6.0:
		errors.append("speed out of range")
	if spawn_interval < 1.0:
		errors.append("spawn_interval below 1s is not playable")
	if trains_total < 1 or trains_total > 200:
		errors.append("trains_total out of range")
	for color: Variant in data.get("colors", []):
		if not COLORS.has(str(color)):
			errors.append("unknown color %s" % color)
		colors.append(str(color))
	if colors.size() < 1:
		errors.append("no colors")
	var raw_nodes: Variant = data.get("nodes", {})
	if not raw_nodes is Dictionary:
		errors.append("nodes must be an object")
		return
	for node_id: String in raw_nodes:
		var raw: Dictionary = raw_nodes[node_id] if raw_nodes[node_id] is Dictionary else {}
		var kind := str(raw.get("type", ""))
		if not NODE_TYPES.has(kind):
			errors.append("node %s has unknown type" % node_id)
			continue
		var pos := _vec(raw.get("pos", null))
		if pos.x < 0 or pos.y < 0 or pos.x >= cols or pos.y >= rows:
			errors.append("node %s outside grid" % node_id)
		nodes[node_id] = {
			"type": kind,
			"pos": pos,
			"color": str(raw.get("color", "")),
			"state": clampi(int(raw.get("state", 0)), 0, 1),
		}
		out_edges[node_id] = []
		if kind == "depot":
			if not depot_id.is_empty():
				errors.append("more than one depot")
			depot_id = node_id
		if kind == "station" and not colors.has(nodes[node_id]["color"]):
			errors.append("station %s color not in level colors" % node_id)
	if depot_id.is_empty():
		errors.append("no depot")
	for raw_edge: Variant in data.get("edges", []):
		var e: Dictionary = raw_edge if raw_edge is Dictionary else {}
		var from := str(e.get("from", ""))
		var to := str(e.get("to", ""))
		if not nodes.has(from) or not nodes.has(to) or from == to:
			errors.append("edge %s->%s references unknown nodes" % [from, to])
			continue
		var via: Array[Vector2] = []
		for point: Variant in e.get("via", []):
			var p := _vec(point)
			if p.x < 0 or p.y < 0 or p.x >= cols or p.y >= rows:
				errors.append("edge %s->%s leaves the grid" % [from, to])
			via.append(p)
		if in_edge.has(to):
			errors.append("node %s has more than one entry" % to)
		in_edge[to] = edges.size()
		(out_edges[from] as Array).append(edges.size())
		var bridge: Variant = e.get("bridge", null)
		if bridge != null and not bridge is Dictionary:
			errors.append("edge %s->%s bridge must be an object" % [from, to])
			bridge = null
		edges.append({"from": from, "to": to, "via": via, "bridge_raw": bridge})


func _validate_topology() -> void:
	for node_id: String in nodes:
		var kind: String = nodes[node_id]["type"]
		var outs: int = (out_edges[node_id] as Array).size()
		var has_in := in_edge.has(node_id)
		match kind:
			"depot":
				if outs != 1 or has_in:
					errors.append("depot must have one exit and no entry")
			"switch":
				if outs != 2 or not has_in:
					errors.append("switch %s needs one entry and two exits" % node_id)
			"station":
				if outs != 0 or not has_in:
					errors.append("station %s needs one entry and no exit" % node_id)
	for color: String in colors:
		if station_for_color(color).is_empty():
			errors.append("color %s has no station" % color)
	if not errors.is_empty():
		return
	var seen := {depot_id: true}
	var stack: Array[String] = [depot_id]
	while not stack.is_empty():
		var current: String = stack.pop_back()
		for edge_index: int in out_edges[current]:
			var next: String = edges[edge_index]["to"]
			if seen.has(next):
				errors.append("cycle through %s" % next)
				return
			seen[next] = true
			stack.append(next)
	if seen.size() != nodes.size():
		errors.append("some nodes are unreachable from the depot")


func _bake_geometry() -> void:
	# Raw corner lists first: a switch's exits need the entry direction.
	var raw: Array[PackedVector2Array] = []
	for edge: Dictionary in edges:
		var pts := PackedVector2Array([nodes[edge["from"]]["pos"]])
		for p: Vector2 in edge["via"]:
			pts.append(p)
		pts.append(nodes[edge["to"]]["pos"])
		raw.append(pts)
	for i in edges.size():
		var edge: Dictionary = edges[i]
		var pts: PackedVector2Array = raw[i].duplicate()
		var from_node: Dictionary = nodes[edge["from"]]
		var to_node: Dictionary = nodes[edge["to"]]
		if from_node["type"] == "switch":
			var entry: PackedVector2Array = raw[in_edge[edge["from"]]]
			var in_dir := (entry[entry.size() - 1] - entry[entry.size() - 2]).normalized()
			pts.insert(0, pts[0] - in_dir * CORNER_RADIUS)
		if to_node["type"] == "switch":
			var last := pts.size() - 1
			var dir := (pts[last] - pts[last - 1]).normalized()
			pts[last] = pts[last] - dir * CORNER_RADIUS
		var dense := _round_corners(pts)
		var cum := PackedFloat32Array([0.0])
		for k in range(1, dense.size()):
			cum.append(cum[k - 1] + dense[k].distance_to(dense[k - 1]))
		edge["points"] = dense
		edge["cum"] = cum
		edge["length"] = cum[cum.size() - 1]


func _resolve_bridges() -> void:
	for i in edges.size():
		var edge: Dictionary = edges[i]
		var raw: Variant = edge.get("bridge_raw")
		edge["bridge"] = null
		if raw == null:
			continue
		var pos := _vec((raw as Dictionary).get("pos", null))
		var points: PackedVector2Array = edge["points"]
		var cum: PackedFloat32Array = edge["cum"]
		var best := INF
		var best_s := 0.0
		for k in range(1, points.size()):
			var closest := Geometry2D.get_closest_point_to_segment(pos, points[k - 1], points[k])
			var d := closest.distance_to(pos)
			if d < best:
				best = d
				best_s = cum[k - 1] + points[k - 1].distance_to(closest)
		var period := float(raw.get("period", 0.0))
		var open := float(raw.get("open", 0.0))
		var label := "%s->%s" % [edge["from"], edge["to"]]
		if best > 0.2:
			errors.append("bridge on %s is not on the track" % label)
		if best_s < BRIDGE_STOP + 1.0 or best_s > edge["length"] - 0.6:
			errors.append("bridge on %s is too close to an end" % label)
		if period < 3.0 or open < 0.8 or open > period - 1.5:
			errors.append("bridge on %s has an unplayable cycle" % label)
		edge["bridge"] = {"s": best_s, "pos": pos, "period": period, "open": open, "offset": float(raw.get("offset", 0.0)),
			"light": _bridge_light(i, best_s)}


## Signal light beside the bridge, on the side farthest from other tracks.
func _bridge_light(edge_index: int, s: float) -> Vector2:
	var pose: Array = sample(edge_index, s)
	var normal := Vector2(-(pose[1] as Vector2).y, (pose[1] as Vector2).x)
	var best := Vector2.ZERO
	var best_clearance := -1.0
	for side: float in [1.0, -1.0]:
		var candidate: Vector2 = pose[0] + normal * side * 0.62
		var clearance := INF
		for other in edges.size():
			if other == edge_index:
				continue
			for p: Vector2 in edges[other]["points"]:
				clearance = minf(clearance, p.distance_to(candidate))
		if clearance > best_clearance:
			best_clearance = clearance
			best = candidate
	return best


func _round_corners(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	var n := pts.size()
	for i in range(1, n - 1):
		var a := pts[i - 1]
		var b := pts[i]
		var c := pts[i + 1]
		var d_in := (b - a).normalized()
		var d_out := (c - b).normalized()
		if d_in.dot(d_out) > 0.999:
			out.append(b)
			continue
		var limit_in := b.distance_to(a) * (1.0 if i - 1 == 0 else 0.5)
		var limit_out := b.distance_to(c) * (1.0 if i + 1 == n - 1 else 0.5)
		var r := minf(CORNER_RADIUS, minf(limit_in, limit_out))
		var p0 := b - d_in * r
		var p2 := b + d_out * r
		if out[out.size() - 1].distance_to(p0) > 0.001:
			out.append(p0)
		for step in range(1, CURVE_STEPS + 1):
			var t := float(step) / CURVE_STEPS
			out.append(p0.lerp(b, t).lerp(b.lerp(p2, t), t))
	if out[out.size() - 1].distance_to(pts[n - 1]) > 0.001:
		out.append(pts[n - 1])
	return out


func _compute_routes() -> void:
	for node_id: String in nodes:
		if nodes[node_id]["type"] != "station":
			continue
		var route: Array[Dictionary] = []
		var on_path := {}
		var current: String = node_id
		while in_edge.has(current):
			var edge_index: int = in_edge[current]
			on_path[edge_index] = true
			var parent: String = edges[edge_index]["from"]
			if nodes[parent]["type"] == "switch":
				route.push_front({"switch": parent, "state": (out_edges[parent] as Array).find(edge_index)})
			current = parent
		station_routes[node_id] = route
		station_edges[node_id] = on_path


static func _vec(value: Variant) -> Vector2:
	if value is Array and (value as Array).size() == 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2(-1, -1)
