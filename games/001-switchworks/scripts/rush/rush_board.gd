class_name RushBoard
extends Control
## Full-bleed view of a Rush level: animated lagoon, islands, bridges, rails,
## stations, switches, trains and feedback effects. Taps near a switch emit
## `switch_tapped`. Three layers keep the expensive static rails cached.

signal switch_tapped(switch_id: String)

const P := preload("res://scripts/rush/rush_palette.gd")
const HIT_RADIUS := 0.95

var level: RushLevel
var sim: RushSim
var interactive := true
var reduced_motion := false
## Screen-space insets reserved for HUD; the grid is fitted between them.
var inset_top := 96.0
var inset_bottom := 24.0

var cell := 40.0
var origin := Vector2.ZERO
var time := 0.0

var _water := Control.new()
var _static := Control.new()
var _actors := Control.new()
var _islands: Array[Dictionary] = []
var _islets: Array[Dictionary] = []
var _boats: Array[Dictionary] = []
var _waves: Array[Vector3] = []
var _particles: Array[Dictionary] = []
var _floaters: Array[Dictionary] = []
var _station_fx: Dictionary = {}
var _switch_angle: Dictionary = {}
var _switch_bump: Dictionary = {}
var _smoke_timer := 0.0
var _shake := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	for layer: Control in [_water, _static, _actors]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(layer)
	_water.draw.connect(_draw_water)
	_static.draw.connect(_draw_static)
	_actors.draw.connect(_draw_actors)
	resized.connect(_relayout)


func setup(rush_level: RushLevel, rush_sim: RushSim) -> void:
	level = rush_level
	sim = rush_sim
	_particles.clear()
	_floaters.clear()
	_station_fx.clear()
	_switch_angle.clear()
	_switch_bump.clear()
	_rng.seed = level.seed_value * 7919
	_build_decor()
	_relayout()


func to_px(grid: Vector2) -> Vector2:
	return origin + (grid + Vector2(0.5, 0.5)) * cell


func switch_screen_position(switch_id: String) -> Vector2:
	return to_px(level.nodes[switch_id]["pos"])


func refresh_static() -> void:
	_static.queue_redraw()


func handle_events(events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		match event["type"]:
			"delivered":
				var station: Dictionary = level.nodes[event["station"]]
				var at := to_px(station["pos"]) + Vector2(0, -0.25 * cell)
				_station_fx[event["station"]] = {"t": 0.0, "ok": event["ok"]}
				if event["ok"]:
					_burst(at, P.mail(event["color"]), 26 if not reduced_motion else 8)
					var label := "+%d" % event["points"]
					if event["combo"] >= 3:
						label += "  x%d" % event["combo"]
					_floaters.append({"pos": at + Vector2(0, -0.6 * cell), "text": label, "color": P.INK, "life": 1.1})
				else:
					_burst(at, P.BAD, 14 if not reduced_motion else 4)
					_floaters.append({"pos": at + Vector2(0, -0.6 * cell), "text": "Mauvais quai !", "color": P.BAD, "life": 1.3})
					if not reduced_motion:
						_shake = 0.35
			"pass":
				_switch_bump[event["switch"]] = 0.0
			"spawn":
				if event.get("express", false):
					var depot_at := to_px(level.nodes[level.depot_id]["pos"])
					_floaters.append({"pos": depot_at + Vector2(0, -cell * 1.2), "text": "Express x2 !", "color": P.INK, "life": 1.2})


func bump_switch(switch_id: String) -> void:
	_switch_bump[switch_id] = 0.0


func _process(delta: float) -> void:
	if level == null:
		return
	time += delta
	for p: Dictionary in _particles:
		p["life"] -= delta
		p["vel"] += Vector2(0, p["gravity"]) * delta
		p["pos"] += p["vel"] * delta
		p["rot"] += p["spin"] * delta
	_particles = _particles.filter(func(p: Dictionary) -> bool: return p["life"] > 0.0)
	for f: Dictionary in _floaters:
		f["life"] -= delta
		f["pos"] += Vector2(0, -32.0 * delta)
	_floaters = _floaters.filter(func(f: Dictionary) -> bool: return f["life"] > 0.0)
	for key: String in _station_fx.keys():
		_station_fx[key]["t"] += delta
		if _station_fx[key]["t"] > 0.8:
			_station_fx.erase(key)
	for key: String in _switch_bump.keys():
		_switch_bump[key] += delta
		if _switch_bump[key] > 0.35:
			_switch_bump.erase(key)
	for boat: Dictionary in _boats:
		boat["x"] = fposmod(boat["x"] + boat["speed"] * delta + 1.5, level.cols + 3.0) - 1.5
	if sim != null and not reduced_motion:
		_smoke_timer -= delta
		if _smoke_timer <= 0.0:
			_smoke_timer = 0.11
			for train: Dictionary in sim.trains:
				var pose: Variant = sim.car_pose(train, 0)
				if pose != null:
					_particles.append({"pos": to_px(pose[0]) + pose[1] * cell * 0.12, "vel": Vector2(randf_range(-6, 6), -14),
						"gravity": -4.0, "life": 0.9, "max": 0.9, "color": Color(1, 1, 1, 0.55), "size": cell * 0.09,
						"rot": 0.0, "spin": 0.0, "kind": "smoke"})
	_shake = maxf(0.0, _shake - delta)
	var offset := Vector2.ZERO
	if _shake > 0.0:
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.0 * _shake / 0.35
	_static.position = offset
	_actors.position = offset
	_water.queue_redraw()
	_actors.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not interactive or level == null:
		return
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	var best_id := ""
	var best_dist := HIT_RADIUS * cell
	for switch_id: String in level.switch_ids():
		var d := to_px(level.nodes[switch_id]["pos"]).distance_to(press.position)
		if d < best_dist:
			best_dist = d
			best_id = switch_id
	if not best_id.is_empty():
		accept_event()
		switch_tapped.emit(best_id)


func _relayout() -> void:
	if level == null:
		return
	var avail := Vector2(size.x - 8.0, size.y - inset_top - inset_bottom)
	# 0.9 extra column keeps edge islands and houses fully on screen.
	# 0.8 extra row below the depot holds the parcel queue and counter.
	cell = floorf(minf(avail.x / (level.cols + 0.9), avail.y / (level.rows + 0.8)))
	cell = maxf(cell, 12.0)
	var grid := Vector2(level.cols, level.rows + 0.8) * cell
	origin = Vector2((size.x - grid.x) / 2.0, inset_top + (avail.y - grid.y) / 2.0).floor()
	_static.queue_redraw()


# ---------------------------------------------------------------- decor

func _build_decor() -> void:
	_islands.clear()
	_islets.clear()
	_boats.clear()
	_waves.clear()
	for node_id: String in level.nodes:
		var node: Dictionary = level.nodes[node_id]
		if node["type"] == "depot":
			continue
		var half := level.station_half(node_id) if node["type"] == "station" else Vector2(0.62, 0.62)
		_islands.append({"pos": node["pos"] + (Vector2(0, -0.2) if node["type"] == "station" else Vector2.ZERO),
			"r": minf(half.x, half.y), "half": half, "phase": _rng.randf() * TAU, "bushes": node["type"] == "station"})
	var track_points: Array[Vector2] = []
	for edge: Dictionary in level.edges:
		for p: Vector2 in edge["points"]:
			track_points.append(p)
	for y in range(0, level.rows - 1):
		for x in range(-1, level.cols + 1):
			if _rng.randf() > 0.16:
				continue
			var pos := Vector2(x, y) + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3))
			var clear := true
			for p: Vector2 in track_points:
				if p.distance_to(pos) < 1.0:
					clear = false
					break
			for isl: Dictionary in _islands:
				if (isl["pos"] as Vector2).distance_to(pos) < isl["r"] + 0.9:
					clear = false
			if clear:
				_islets.append({"pos": pos, "r": _rng.randf_range(0.2, 0.42), "kind": _rng.randi_range(0, 2), "phase": _rng.randf() * TAU})
	for i in 2:
		_boats.append({"x": _rng.randf_range(0, level.cols), "y": _rng.randf_range(1.0, level.rows - 3.0),
			"speed": _rng.randf_range(0.12, 0.22) * (1 if i == 0 else -1)})
	for i in 70:
		_waves.append(Vector3(_rng.randf_range(-1, level.cols + 1), _rng.randf_range(-3, level.rows + 2), _rng.randf() * TAU))


# ---------------------------------------------------------------- water

func _draw_water() -> void:
	var c := _water
	var r := Rect2(Vector2.ZERO, size)
	var deep := P.PORT_SEA_DEEP if _is_port() else P.SEA_DEEP
	var light := P.PORT_SEA_LIGHT if _is_port() else P.SEA_LIGHT
	c.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]),
		PackedColorArray([deep, deep, light, light]))
	if level == null:
		return
	for w: Vector3 in _waves:
		var drift := 0.0 if reduced_motion else sin(time * 0.6 + w.z) * 0.18
		var center := to_px(Vector2(w.x + drift, w.y))
		var span := cell * 0.22
		var alpha := 0.06 + 0.06 * (0.5 + 0.5 * sin(time * 0.8 + w.z))
		c.draw_arc(center, span, PI * 1.15, PI * 1.85, 8, Color(1, 1, 1, alpha), 2.0, true)
		c.draw_arc(center + Vector2(span * 1.25, 0), span, PI * 1.15, PI * 1.85, 8, Color(1, 1, 1, alpha), 2.0, true)
	for boat: Dictionary in _boats:
		_draw_boat(c, to_px(Vector2(boat["x"], boat["y"])), boat["speed"] > 0)


func _draw_boat(c: Control, at: Vector2, right: bool) -> void:
	var s := cell * 0.32
	var dir := 1.0 if right else -1.0
	var bob := 0.0 if reduced_motion else sin(time * 2.0 + at.y) * 1.5
	at.y += bob
	c.draw_line(at + Vector2(-dir * s * 1.6, s * 0.35), at + Vector2(-dir * s * 4.0, s * 0.35), Color(1, 1, 1, 0.18), 3.0, true)
	var hull := PackedVector2Array([at + Vector2(-s, 0), at + Vector2(s, 0), at + Vector2(s * 0.7, s * 0.5), at + Vector2(-s * 0.7, s * 0.5)])
	_fill(c, hull, Color("f3efe6"))
	_fill(c, PackedVector2Array([at + Vector2(0, -s * 1.5), at + Vector2(0, -s * 0.1), at + Vector2(dir * s * 0.9, -s * 0.1)]), Color("ff8a65"))
	c.draw_line(at + Vector2(0, -s * 1.5), at, P.INK, 1.5, true)


# ---------------------------------------------------------------- static

func _draw_static() -> void:
	if level == null:
		return
	var c := _static
	for isl: Dictionary in _islands:
		_draw_island(c, isl)
	for islet: Dictionary in _islets:
		_draw_islet(c, islet)
	_draw_depot_land(c)
	for edge: Dictionary in level.edges:
		var pts := _px_points(edge["points"])
		c.draw_polyline(_offset_points(pts, Vector2(cell * 0.06, cell * 0.12)), P.SHADOW, cell * 0.5, true)
	for edge: Dictionary in level.edges:
		var pts := _px_points(edge["points"])
		c.draw_polyline(pts, P.DECK_DARK, cell * 0.5, true)
		c.draw_polyline(pts, P.DECK, cell * 0.4, true)
	for edge_index in level.edges.size():
		_draw_sleepers(c, edge_index)
	for edge: Dictionary in level.edges:
		var pts := _px_points(edge["points"])
		for side: float in [-1.0, 1.0]:
			var rail := _parallel(pts, side * cell * 0.12)
			c.draw_polyline(rail, P.RAIL, maxf(2.0, cell * 0.06), true)
			c.draw_polyline(_offset_points(rail, Vector2(-0.5, -0.8)), Color(P.RAIL_SHINE, 0.55), maxf(1.0, cell * 0.02), true)
	for node_id: String in level.nodes:
		if level.nodes[node_id]["type"] == "switch":
			var at := to_px(level.nodes[node_id]["pos"])
			c.draw_circle(at + Vector2(cell * 0.05, cell * 0.1), cell * 0.46, P.SHADOW, true, -1.0, true)


func _is_port() -> bool:
	return level != null and level.chapter == "port"


func _water_at(y: float) -> Color:
	var t := clampf(y / maxf(size.y, 1.0), 0.0, 1.0)
	return (P.PORT_SEA_DEEP if _is_port() else P.SEA_DEEP).lerp(P.PORT_SEA_LIGHT if _is_port() else P.SEA_LIGHT, t)


func _draw_island(c: Control, isl: Dictionary) -> void:
	var center := to_px(isl["pos"])
	var r: float = isl["r"] * cell
	var phase: float = isl["phase"]
	if _is_port():
		_draw_quay(c, center, (isl["half"] as Vector2) * cell, isl["bushes"], phase)
		return
	# Elliptic island matching the station footprint, so narrow stations keep
	# land under the post office without touching their neighbours.
	var half: Vector2 = isl["half"]
	r = maxf(half.x, half.y) * cell
	var stretch := half / maxf(half.x, half.y)
	c.draw_colored_polygon(_stretched(_blob(center, r * 1.15, phase), center, stretch), Color(P.SHALLOW, 0.32))
	c.draw_colored_polygon(_stretched(_blob(center + Vector2(0, r * 0.1), r * 1.0, phase), center, stretch), P.SAND_DARK)
	_fill(c, _stretched(_blob(center, r * 0.94, phase), center, stretch), P.SAND)
	_fill(c, _stretched(_blob(center + Vector2(0, -r * 0.08), r * 0.72, phase + 1.0), center, stretch), P.GRASS)
	c.draw_colored_polygon(_stretched(_blob(center + Vector2(-r * 0.15, -r * 0.25), r * 0.4, phase + 2.0), center, stretch), Color(1, 1, 1, 0.10))
	if isl["bushes"]:
		r = minf(half.x, half.y) * cell
		for k in 3:
			var a := phase + k * 2.1
			var at := center + Vector2.from_angle(a) * r * 0.72 * Vector2(stretch.x / minf(stretch.x, stretch.y), 1.0)
			c.draw_circle(at + Vector2(0, r * 0.06), r * 0.15, P.GRASS_DARK.darkened(0.2), true, -1.0, true)
			c.draw_circle(at, r * 0.15, P.GRASS_DARK, true, -1.0, true)
			c.draw_circle(at + Vector2(-r * 0.04, -r * 0.05), r * 0.06, Color(1, 1, 1, 0.25), true, -1.0, true)


## Stone quay with paving seams and bollards; stations get a container stack.
func _draw_quay(c: Control, center: Vector2, half: Vector2, cargo: bool, phase: float) -> void:
	var side := half * 2.0
	var r := minf(half.x, half.y)
	_fill(c, P.rounded_rect(center, side + Vector2(r * 0.3, r * 0.3), r * 0.4), Color(P.SHALLOW, 0.22))
	_fill(c, P.rounded_rect(center + Vector2(0, r * 0.16), side, r * 0.22), P.QUAY_DARK)
	_fill(c, P.rounded_rect(center, side, r * 0.22), P.QUAY)
	for k in range(1, 4):
		var y := center.y - side.y / 2.0 + side.y * k / 4.0
		c.draw_line(Vector2(center.x - side.x * 0.45, y), Vector2(center.x + side.x * 0.45, y), P.QUAY_SEAM, 1.5, true)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := center + corner * (side / 2.0 - Vector2(r * 0.18, r * 0.18))
		c.draw_circle(at + Vector2(0, 1.5), r * 0.09, Color(0, 0, 0, 0.25), true, -1.0, true)
		c.draw_circle(at, r * 0.09, P.BOLLARD, true, -1.0, true)
	# Containers only where the quay is wide enough to hold them beside the office.
	if cargo and half.x >= cell * 0.8:
		var colors: Array[Color] = [Color("c4553f"), Color("2f7f8f"), Color("d29a2c")]
		for k in 2:
			var at := center + Vector2((-0.62 if k == 0 else 0.62) * r, r * 0.42)
			var tint: Color = colors[int(absf(phase * 10.0 + k)) % colors.size()]
			_fill(c, P.rounded_rect(at + Vector2(1.5, 2.5), Vector2(r * 0.5, r * 0.36), 2.0), P.SHADOW)
			_fill(c, P.rounded_rect(at, Vector2(r * 0.5, r * 0.36), 2.0), tint)
			for line in 3:
				var x := at.x - r * 0.15 + line * r * 0.15
				c.draw_line(Vector2(x, at.y - r * 0.13), Vector2(x, at.y + r * 0.13), tint.darkened(0.25), 1.2, true)


func _draw_islet(c: Control, islet: Dictionary) -> void:
	var center := to_px(islet["pos"])
	var r: float = islet["r"] * cell
	if _is_port():
		_draw_port_islet(c, center, r, islet)
		return
	match islet["kind"]:
		0:
			c.draw_colored_polygon(_blob(center, r * 1.4, islet["phase"]), Color(P.SHALLOW, 0.25))
			_fill(c, _blob(center + Vector2(0, r * 0.15), r, islet["phase"]), Color("6f7d86"))
			_fill(c, _blob(center, r * 0.92, islet["phase"]), Color("9aa8ae"))
		1:
			c.draw_colored_polygon(_blob(center, r * 1.5, islet["phase"]), Color(P.SHALLOW, 0.28))
			_fill(c, _blob(center, r, islet["phase"]), P.SAND)
			c.draw_circle(center + Vector2(0, -r * 0.2), r * 0.45, P.GRASS_DARK, true, -1.0, true)
		_:
			c.draw_circle(center, r * 0.5, Color(1, 1, 1, 0.10), false, 2.0, true)
			c.draw_circle(center, r * 0.9, Color(1, 1, 1, 0.06), false, 2.0, true)


## Harbour clutter: buoys, small barges with containers, ripples.
func _draw_port_islet(c: Control, center: Vector2, r: float, islet: Dictionary) -> void:
	match islet["kind"]:
		0:
			c.draw_circle(center, r * 0.9, Color(1, 1, 1, 0.08), false, 2.0, true)
			c.draw_circle(center + Vector2(1, 2), r * 0.42, Color(0, 0, 0, 0.2), true, -1.0, true)
			c.draw_circle(center, r * 0.42, Color("f2b134"), true, -1.0, true)
			c.draw_arc(center, r * 0.42, PI * 0.15, PI * 0.85, 10, P.PAPER, r * 0.18, true)
		1:
			_fill(c, P.rounded_rect(center + Vector2(2, 3), Vector2(r * 2.6, r * 1.0), r * 0.4), P.SHADOW)
			_fill(c, P.rounded_rect(center, Vector2(r * 2.6, r * 1.0), r * 0.4), Color("3d4757"))
			_fill(c, P.rounded_rect(center + Vector2(-r * 0.5, 0), Vector2(r * 0.8, r * 0.6), 2.0), Color("c4553f"))
			_fill(c, P.rounded_rect(center + Vector2(r * 0.45, 0), Vector2(r * 0.8, r * 0.6), 2.0), Color("2f7f8f"))
		_:
			c.draw_circle(center, r * 0.5, Color(1, 1, 1, 0.10), false, 2.0, true)
			c.draw_circle(center, r * 0.9, Color(1, 1, 1, 0.06), false, 2.0, true)


func _draw_depot_land(c: Control) -> void:
	var depot := to_px(level.nodes[level.depot_id]["pos"])
	var land := Rect2(Vector2(-20, depot.y - cell * 0.75), Vector2(size.x + 40, size.y))
	var top := PackedVector2Array()
	for i in 33:
		var x := lerpf(land.position.x, land.end.x, i / 32.0)
		top.append(Vector2(x, land.position.y + sin(i * 1.3 + level.seed_value) * cell * 0.12))
	var shallow := top.duplicate()
	for i in shallow.size():
		shallow[i].y -= cell * 0.3
	shallow.append(Vector2(land.end.x, size.y + 10))
	shallow.append(Vector2(land.position.x, size.y + 10))
	c.draw_colored_polygon(shallow, Color(P.SHALLOW, 0.32))
	var sand := top.duplicate()
	sand.append(Vector2(land.end.x, size.y + 10))
	sand.append(Vector2(land.position.x, size.y + 10))
	if _is_port():
		_draw_port_shore(c, depot, land)
		return
	_fill(c, sand, P.SAND)
	var grass := top.duplicate()
	for i in grass.size():
		grass[i].y += cell * 0.22
	grass.append(Vector2(land.end.x, size.y + 10))
	grass.append(Vector2(land.position.x, size.y + 10))
	_fill(c, grass, P.GRASS)
	# Shore decor: trees and parcel stacks, kept clear of the depot and its sign.
	var rng := RandomNumberGenerator.new()
	rng.seed = level.seed_value
	var x := cell * 0.4
	while x < size.x:
		var y := land.position.y + cell * rng.randf_range(0.65, 2.6)
		var clear := absf(x - depot.x) > cell * 3.4 and y < size.y - cell * 0.3
		if clear and rng.randf() < 0.75:
			var r := cell * rng.randf_range(0.22, 0.34)
			c.draw_circle(Vector2(x + r * 0.2, y + r * 0.35), r, P.SHADOW, true, -1.0, true)
			c.draw_circle(Vector2(x, y), r, P.GRASS_DARK, true, -1.0, true)
			c.draw_circle(Vector2(x - r * 0.25, y - r * 0.3), r * 0.55, P.GRASS.lightened(0.12), true, -1.0, true)
		x += cell * rng.randf_range(0.55, 1.0)


## Straight paved quay with bollards, container stacks and a crane.
func _draw_port_shore(c: Control, depot: Vector2, land: Rect2) -> void:
	var top := land.position.y + cell * 0.1
	var body := PackedVector2Array([Vector2(land.position.x, top), Vector2(land.end.x, top),
		Vector2(land.end.x, size.y + 10), Vector2(land.position.x, size.y + 10)])
	_fill(c, body, P.QUAY)
	c.draw_rect(Rect2(land.position.x, top, land.size.x, cell * 0.16), P.QUAY_DARK)
	var x := cell * 0.5
	while x < size.x:
		c.draw_circle(Vector2(x, top + cell * 0.35), cell * 0.08, P.BOLLARD, true, -1.0, true)
		x += cell * 1.4
	var y := top + cell * 0.7
	while y < size.y:
		c.draw_line(Vector2(0, y), Vector2(size.x, y), P.QUAY_SEAM, 1.5, true)
		y += cell * 0.55
	var rng := RandomNumberGenerator.new()
	rng.seed = level.seed_value
	var colors: Array[Color] = [Color("c4553f"), Color("2f7f8f"), Color("d29a2c"), Color("6c5bb5")]
	for side: float in [-1.0, 1.0]:
		var base_x := depot.x + side * cell * 4.1
		for k in 3:
			var at := Vector2(base_x + side * k * cell * 0.62, top + cell * (0.95 + 0.35 * (k % 2)))
			# Fully on screen and clear of the "SUIVANTS" queue / "RESTE" counter.
			if at.x < cell * 0.35 or at.x > size.x - cell * 0.35 or absf(at.x - depot.x) < cell * 3.75:
				continue
			var tint: Color = colors[rng.randi_range(0, colors.size() - 1)]
			_fill(c, P.rounded_rect(at + Vector2(2, 3), Vector2(cell * 0.55, cell * 0.36), 2.0), P.SHADOW)
			_fill(c, P.rounded_rect(at, Vector2(cell * 0.55, cell * 0.36), 2.0), tint)


func _draw_sleepers(c: Control, edge_index: int) -> void:
	var length: float = level.edges[edge_index]["length"]
	var spacing := 0.2
	var s := spacing * 0.5
	while s < length:
		var pose: Array = level.sample(edge_index, s)
		var at := to_px(pose[0])
		var n := Vector2(-pose[1].y, pose[1].x) * cell * 0.2
		c.draw_line(at - n, at + n, P.DECK_DARK, maxf(2.0, cell * 0.07), true)
		s += spacing


# ---------------------------------------------------------------- actors

func _draw_actors() -> void:
	if level == null:
		return
	var c := _actors
	_draw_switches(c)
	_draw_depot_back(c)
	_draw_bridges(c)
	if sim != null:
		for train: Dictionary in sim.trains:
			_draw_train(c, train)
	# Stations after trains: locomotives disappear inside the post office.
	for node_id: String in level.nodes:
		if level.nodes[node_id]["type"] == "station":
			_draw_station(c, node_id)
	_draw_depot_front(c)
	for p: Dictionary in _particles:
		var k: float = p["life"] / p["max"]
		if p["kind"] == "smoke":
			c.draw_circle(p["pos"], p["size"] * (1.8 - k), Color(p["color"], p["color"].a * k), true, -1.0, true)
		else:
			var pts := P.rounded_rect(p["pos"], Vector2(p["size"], p["size"] * 0.55), 1.0, p["rot"])
			c.draw_colored_polygon(pts, Color(p["color"], minf(1.0, k * 2.0)))
	var font := P.font(900)
	for f: Dictionary in _floaters:
		var alpha := clampf(f["life"] * 2.0, 0.0, 1.0)
		var fs := int(cell * 0.5)
		var w := font.get_string_size(f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at: Vector2 = f["pos"] - Vector2(w / 2.0, 0)
		c.draw_string_outline(font, at, f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(1, 1, 1, alpha))
		c.draw_string(font, at, f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(f["color"], alpha))
	if level.tutorial and sim != null and sim.toggles == 0 and sim.state == "playing":
		_draw_tutorial_hint(c)
	elif not level.hint.is_empty() and sim != null and sim.state == "playing" and sim.time < level.hint["seconds"]:
		_draw_bubble(c, _hint_anchor(), level.hint["text"])


## Drawbridges: lowered = steel girders over the gap; raised = open water with
## two tilted leaves. A signal light and ring show the time to the next change.
func _draw_bridges(c: Control) -> void:
	var now := sim.time if sim != null else time
	for edge_index: int in level.bridge_edges():
		var bridge: Dictionary = level.edges[edge_index]["bridge"]
		var pose: Array = level.sample(edge_index, bridge["s"])
		var at := to_px(pose[0])
		var d: Vector2 = pose[1]
		var n := Vector2(-d.y, d.x)
		var angle := d.angle()
		var span := cell * 0.9
		var raised := level.bridge_raised(edge_index, now)
		if raised:
			# Open gap: water shows through, both leaves stand up, a striped
			# barrier marks where trains stop.
			_fill(c, P.rounded_rect(at, Vector2(span, cell * 0.8), 3.0, angle), _water_at(at.y))
			for side: float in [-1.0, 1.0]:
				var leaf_at := at + d * side * span * 0.5
				_fill(c, P.rounded_rect(leaf_at + Vector2(cell * 0.1, cell * 0.18), Vector2(span * 0.28, cell * 0.8), 3.0, angle), P.SHADOW)
				_fill(c, P.rounded_rect(leaf_at, Vector2(span * 0.28, cell * 0.8), 3.0, angle), P.STEEL)
				_fill(c, P.rounded_rect(leaf_at - d * side * span * 0.06, Vector2(span * 0.12, cell * 0.8), 2.0, angle), P.STEEL_LIGHT)
			var bar_at := at - d * (RushLevel.BRIDGE_STOP - 0.12) * cell
			var half := n * cell * 0.42
			c.draw_line(bar_at - half + Vector2(1, 2), bar_at + half + Vector2(1, 2), P.SHADOW, cell * 0.14, true)
			for k in 4:
				var a := bar_at - half + half * 2.0 * k / 4.0
				var b := bar_at - half + half * 2.0 * (k + 1) / 4.0
				c.draw_line(a, b, P.SIGNAL_RED if k % 2 == 0 else P.PAPER, cell * 0.12, true)
		else:
			for side: float in [-1.0, 1.0]:
				var a := at + n * side * cell * 0.3 - d * span / 2.0
				var b := at + n * side * cell * 0.3 + d * span / 2.0
				c.draw_line(a, b, P.STEEL, cell * 0.08, true)
				for k in 4:
					var t := (k + 0.5) / 4.0
					c.draw_line(a.lerp(b, t), a.lerp(b, t) - n * side * cell * 0.1, P.STEEL_LIGHT, 1.5, true)
		var light_at := to_px(bridge["light"])
		var phase := level.bridge_phase(edge_index, now)
		var light := P.SIGNAL_RED if raised else P.SIGNAL_GREEN
		c.draw_circle(light_at + Vector2(1, 2), cell * 0.2, Color(0, 0, 0, 0.25), true, -1.0, true)
		c.draw_circle(light_at, cell * 0.2, P.INK, true, -1.0, true)
		c.draw_arc(light_at, cell * 0.2, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - phase), 24, P.PAPER, cell * 0.05, true)
		var glow := 0.75 + 0.25 * sin(time * 8.0) if raised and not reduced_motion else 1.0
		c.draw_circle(light_at, cell * 0.11, Color(light, glow), true, -1.0, true)


func _draw_switches(c: Control) -> void:
	for switch_id: String in level.switch_ids():
		var node: Dictionary = level.nodes[switch_id]
		var at := to_px(node["pos"])
		var state: int = sim.switch_state[switch_id] if sim != null else int(node["state"])
		var outs: Array = level.out_edges[switch_id]
		# Light the active branch, dim the blocked one.
		for k in 2:
			var edge: Dictionary = level.edges[outs[k]]
			var segment := PackedVector2Array()
			var s := 0.0
			while s <= minf(1.1, edge["length"]):
				segment.append(to_px(level.sample(outs[k], s)[0]))
				s += 0.1
			if k == state:
				c.draw_polyline(segment, Color(1, 1, 1, 0.9), cell * 0.12, true)
			else:
				c.draw_polyline(segment, Color(P.INK, 0.45), cell * 0.36, true)
		var target_dir: Vector2 = level.sample(outs[state], minf(0.9, level.edges[outs[state]]["length"]))[0] - node["pos"]
		var target := target_dir.angle()
		var shown: float = _switch_angle.get(switch_id, target)
		shown = target if reduced_motion else lerp_angle(shown, target, 0.35)
		_switch_angle[switch_id] = shown
		# Ring in the colour of the train about to reach this switch.
		if sim != null:
			for train: Dictionary in sim.trains:
				if sim.next_switch(train) == switch_id and sim.distance_to_edge_end(train) < 2.2:
					var urgency := 1.0 - sim.distance_to_edge_end(train) / 2.2
					var pulse := 0.5 + 0.5 * sin(time * 12.0)
					c.draw_circle(at, cell * (0.5 + 0.08 * pulse), Color(P.mail(train["color"]), 0.35 + 0.5 * urgency), false, cell * 0.1, true)
					break
		var bump: float = _switch_bump.get(switch_id, 1.0)
		var scale := 1.0 + (0.18 * (1.0 - bump / 0.35) if bump < 0.35 and not reduced_motion else 0.0)
		var r := cell * 0.36 * scale
		c.draw_circle(at, r + 3.0, P.INK, true, -1.0, true)
		c.draw_circle(at, r, P.PAPER, true, -1.0, true)
		c.draw_circle(at + Vector2(0, r * 0.25), r * 0.8, Color(0, 0, 0, 0.05), true, -1.0, true)
		var d := Vector2.from_angle(shown)
		var n := Vector2(-d.y, d.x)
		var tip := at + d * r * 0.72
		var tail := at - d * r * 0.45
		c.draw_line(tail, tip - d * r * 0.2, P.INK, r * 0.28, true)
		_fill(c, PackedVector2Array([tip, tip - d * r * 0.5 + n * r * 0.42, tip - d * r * 0.5 - n * r * 0.42]), P.INK)


func _draw_station(c: Control, station_id: String) -> void:
	var node: Dictionary = level.nodes[station_id]
	var color := P.mail(node["color"])
	var at := to_px(node["pos"]) + Vector2(0, -cell * 0.2)
	var scale := 1.0
	var fx: Variant = _station_fx.get(station_id)
	if fx != null and not reduced_motion:
		var t: float = fx["t"]
		scale = 1.0 + 0.22 * sin(minf(t / 0.3, 1.0) * PI) if fx["ok"] else 1.0
		if not fx["ok"]:
			at.x += sin(t * 60.0) * 3.0 * (1.0 - t / 0.8)
	var w := cell * 0.95 * scale
	var h := cell * 0.62 * scale
	_fill(c, P.rounded_rect(at + Vector2(cell * 0.06, cell * 0.12), Vector2(w, h), cell * 0.1), P.SHADOW)
	_fill(c, P.rounded_rect(at, Vector2(w, h), cell * 0.1), P.PAPER)
	_fill(c, P.rounded_rect(at + Vector2(0, h * 0.32), Vector2(w, h * 0.36), cell * 0.08), Color("eadfca"))
	var door := P.rounded_rect(at + Vector2(0, h * 0.2), Vector2(w * 0.34, h * 0.6), cell * 0.06)
	_fill(c, door, P.INK.lightened(0.15))
	var roof := PackedVector2Array([at + Vector2(-w * 0.62, -h * 0.28), at + Vector2(-w * 0.38, -h * 0.95),
		at + Vector2(w * 0.38, -h * 0.95), at + Vector2(w * 0.62, -h * 0.28)])
	_fill(c, roof, color.darkened(0.25))
	var roof_top := PackedVector2Array([at + Vector2(-w * 0.58, -h * 0.36), at + Vector2(-w * 0.36, -h * 0.95),
		at + Vector2(w * 0.36, -h * 0.95), at + Vector2(w * 0.58, -h * 0.36)])
	_fill(c, roof_top, color)
	var badge := at + Vector2(0, -h * 0.98)
	c.draw_circle(badge + Vector2(0, 2), cell * 0.27, Color(0, 0, 0, 0.18), true, -1.0, true)
	c.draw_circle(badge, cell * 0.27, P.PAPER, true, -1.0, true)
	c.draw_circle(badge, cell * 0.22, color, true, -1.0, true)
	_fill(c, P.shape_points(P.SHAPES[node["color"]], badge, cell * 0.11), P.PAPER)
	if fx != null:
		var t: float = fx["t"]
		var ring := Color(P.GOOD if fx["ok"] else P.BAD, 1.0 - t / 0.8)
		c.draw_circle(at, cell * (0.5 + t * 1.2), ring, false, cell * 0.08 * (1.0 - t / 0.8) + 1.0, true)


func _draw_depot_back(c: Control) -> void:
	var at := to_px(level.nodes[level.depot_id]["pos"]) + Vector2(0, cell * 0.15)
	_fill(c, P.rounded_rect(at + Vector2(0, cell * 0.1), Vector2(cell * 0.95, cell * 0.7), cell * 0.3), Color("23303f"))


func _draw_depot_front(c: Control) -> void:
	var at := to_px(level.nodes[level.depot_id]["pos"]) + Vector2(0, cell * 0.15)
	var w := cell * 1.6
	var body := P.rounded_rect(at + Vector2(0, cell * 0.42), Vector2(w, cell * 0.55), cell * 0.14)
	_fill(c, P.rounded_rect(at + Vector2(cell * 0.05, cell * 0.52), Vector2(w, cell * 0.55), cell * 0.14), P.SHADOW)
	_fill(c, body, Color("b5543c"))
	_fill(c, P.rounded_rect(at + Vector2(0, cell * 0.25), Vector2(w * 1.06, cell * 0.16), cell * 0.06), Color("8e3b2a"))
	c.draw_arc(at + Vector2(0, cell * 0.18), cell * 0.5, PI, TAU, 24, Color("d9cbb3"), cell * 0.16, true)
	if sim == null:
		return
	# Upcoming parcels queue up towards the depot: the box touching the depot
	# leaves next, and its ring fills until departure.
	var font := P.font(900)
	var fs := int(cell * 0.3)
	var label_pos := at + Vector2(-w * 0.5 - cell * 2.6, cell * 0.25)
	c.draw_string(font, label_pos + Vector2(0, -cell * 0.05), "SUIVANTS", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(P.INK, 0.75))
	for i in range(sim.queue.size() - 1, -1, -1):
		var color: String = sim.queue[i]
		var slot := sim.queue.size() - 1 - i
		var box_at := label_pos + Vector2(cell * 0.3 + slot * cell * 0.62, cell * 0.42)
		var sz := cell * (0.6 if i == 0 else 0.4)
		if i == 0:
			box_at.x += cell * 0.1
			var progress := sim.spawn_progress()
			c.draw_circle(box_at, sz * 0.78, Color(P.PAPER, 0.9), true, -1.0, true)
			c.draw_arc(box_at, sz * 0.78, -PI / 2.0, -PI / 2.0 + TAU * progress, 32, P.mail(color).darkened(0.25), cell * 0.07, true)
		_fill(c, P.rounded_rect(box_at + Vector2(1, 2), Vector2(sz, sz), 4.0), P.SHADOW)
		_fill(c, P.rounded_rect(box_at, Vector2(sz, sz), 4.0), P.mail(color) if i == 0 else Color(P.mail(color), 0.75))
		_fill(c, P.shape_points(P.SHAPES[color], box_at, sz * 0.24), P.PAPER)
		if sim.queue_express[i]:
			var badge := box_at + Vector2(sz * 0.45, -sz * 0.45)
			c.draw_circle(badge, cell * 0.15, P.INK, true, -1.0, true)
			_fill(c, P.bolt_points(badge, cell * 0.11), P.GOLD)
	var chevron := at + Vector2(-w * 0.5 - cell * 0.12, cell * 0.62)
	_fill(c, PackedVector2Array([chevron + Vector2(-cell * 0.12, -cell * 0.14), chevron, chevron + Vector2(-cell * 0.12, cell * 0.14)]), Color(P.INK, 0.6))
	if sim.remaining_to_spawn() > 0:
		var right := at + Vector2(w * 0.5 + cell * 0.3, cell * 0.25)
		c.draw_string(font, right + Vector2(0, -cell * 0.05), "RESTE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(P.INK, 0.75))
		c.draw_string(font, right + Vector2(0, cell * 0.5), str(sim.remaining_to_spawn()), HORIZONTAL_ALIGNMENT_LEFT, -1, int(cell * 0.5), P.INK)


func _draw_train(c: Control, train: Dictionary) -> void:
	var color := P.mail(train["color"])
	var shape: int = P.SHAPES[train["color"]]
	for car in range(RushSim.CARS - 1, -1, -1):
		var pose: Variant = sim.car_pose(train, car)
		if pose == null:
			continue
		var at := to_px(pose[0])
		var angle: float = (pose[1] as Vector2).angle()
		var d := Vector2.from_angle(angle)
		var car_len := cell * (0.6 if car == 0 else 0.52)
		var wid := cell * 0.38
		_fill(c, P.rounded_rect(at + Vector2(cell * 0.06, cell * 0.12), Vector2(car_len, wid), cell * 0.12, angle), P.SHADOW)
		_fill(c, P.rounded_rect(at, Vector2(car_len * 0.92, wid * 1.12), cell * 0.08, angle), Color("2a2f3a"))
		if car == 0:
			_fill(c, P.rounded_rect(at, Vector2(car_len, wid), cell * 0.14, angle), color.darkened(0.2))
			_fill(c, P.rounded_rect(at + d * cell * 0.04, Vector2(car_len * 0.9, wid * 0.82), cell * 0.12, angle), color)
			_fill(c, P.rounded_rect(at - d * car_len * 0.22, Vector2(car_len * 0.36, wid * 0.86), cell * 0.06, angle), color.darkened(0.3))
			_fill(c, P.shape_points(shape, at - d * car_len * 0.22, wid * 0.22), P.PAPER)
			c.draw_circle(at + d * car_len * 0.2, wid * 0.16, Color("2a2f3a"), true, -1.0, true)
			c.draw_circle(at + d * car_len * 0.42, wid * 0.1, Color("fff3b0"), true, -1.0, true)
			if train["express"]:
				_fill(c, P.bolt_points(at + d * car_len * 0.02, wid * 0.34), P.GOLD)
				if not train["waiting"] and not reduced_motion:
					var side_dir := Vector2(-d.y, d.x)
					for k in 3:
						var off := side_dir * (k - 1) * wid * 0.3
						c.draw_line(at - d * car_len * (0.7 + 0.1 * k) + off, at - d * car_len * (1.15 + 0.1 * k) + off, Color(1, 1, 1, 0.45), 2.0, true)
			if train["waiting"]:
				var blink := 1.0 if reduced_motion else 0.55 + 0.45 * sin(time * 10.0)
				c.draw_circle(at - d * car_len * 0.46, wid * 0.13, Color(P.SIGNAL_RED, blink), true, -1.0, true)
		else:
			_fill(c, P.rounded_rect(at, Vector2(car_len, wid), cell * 0.08, angle), color.darkened(0.15))
			_fill(c, P.rounded_rect(at, Vector2(car_len * 0.78, wid * 0.78), cell * 0.05, angle), P.KRAFT)
			c.draw_line(at - d * car_len * 0.39, at + d * car_len * 0.39, P.KRAFT_DARK, cell * 0.05, true)
			_fill(c, P.shape_points(shape, at, wid * 0.2), color.darkened(0.1))


func _draw_tutorial_hint(c: Control) -> void:
	var switch_id := level.switch_ids()[0]
	var at := to_px(level.nodes[switch_id]["pos"])
	var pulse := 0.5 + 0.5 * sin(time * 5.0)
	c.draw_circle(at, cell * (0.7 + pulse * 0.25), Color(1, 1, 1, 0.65 - pulse * 0.4), false, 4.0, true)
	var font := P.font(900)
	var text := "Touchez le levier !"
	var fs := int(cell * 0.42)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var box := Rect2(at + Vector2(-w / 2.0 - 12, cell * 0.9), Vector2(w + 24, fs + 18))
	_fill(c, P.rounded_rect(box.get_center() + Vector2(0, 3), box.size, 12), P.SHADOW)
	_fill(c, P.rounded_rect(box.get_center(), box.size, 12), P.PAPER)
	_fill(c, PackedVector2Array([at + Vector2(0, cell * 0.62), at + Vector2(-9, cell * 0.92), at + Vector2(9, cell * 0.92)]), P.PAPER)
	c.draw_string(font, box.position + Vector2(12, fs + 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, P.INK)


func _hint_anchor() -> Vector2:
	var at: String = level.hint["at"]
	if at == "bridge" and not level.bridge_edges().is_empty():
		var edge_index: int = level.bridge_edges()[0]
		return to_px(level.sample(edge_index, level.edges[edge_index]["bridge"]["s"])[0])
	if level.nodes.has(at):
		return to_px(level.nodes[at]["pos"])
	return to_px(level.nodes[level.depot_id]["pos"])


## Speech bubble pointing at `at`; opens upwards in the lower part of the screen.
func _draw_bubble(c: Control, at: Vector2, text: String) -> void:
	var font := P.font(900)
	var fs := int(cell * 0.42)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var up := at.y > size.y * 0.55
	var dir := -1.0 if up else 1.0
	var box_size := Vector2(w + 24, fs + 18)
	var center := at + Vector2(0, dir * (cell * 0.9 + box_size.y / 2.0))
	center.x = clampf(center.x, box_size.x / 2.0 + 6.0, size.x - box_size.x / 2.0 - 6.0)
	var pulse := 0.5 + 0.5 * sin(time * 5.0)
	c.draw_circle(at, cell * (0.6 + pulse * 0.2), Color(1, 1, 1, 0.6 - pulse * 0.35), false, 4.0, true)
	_fill(c, P.rounded_rect(center + Vector2(0, 3), box_size, 12), P.SHADOW)
	_fill(c, P.rounded_rect(center, box_size, 12), P.PAPER)
	var tip := at + Vector2(0, dir * cell * 0.55)
	_fill(c, PackedVector2Array([tip, tip + Vector2(-9, dir * cell * 0.36), tip + Vector2(9, dir * cell * 0.36)]), P.PAPER)
	c.draw_string(font, center - box_size / 2.0 + Vector2(12, fs + 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, P.INK)


# ---------------------------------------------------------------- helpers

func _burst(at: Vector2, color: Color, count: int) -> void:
	for i in count:
		var angle := randf_range(-PI, 0.0)
		var speed := randf_range(80.0, 220.0)
		var tint := color if i % 3 != 0 else P.GOLD
		_particles.append({"pos": at, "vel": Vector2.from_angle(angle) * speed, "gravity": 380.0,
			"life": randf_range(0.6, 1.0), "max": 1.0, "color": tint, "size": cell * randf_range(0.14, 0.24),
			"rot": randf() * TAU, "spin": randf_range(-10, 10), "kind": "confetti"})


func _fill(c: Control, pts: PackedVector2Array, color: Color) -> void:
	c.draw_colored_polygon(pts, color)
	var closed := pts.duplicate()
	closed.append(pts[0])
	c.draw_polyline(closed, color, 1.0, true)


func _blob(center: Vector2, radius: float, phase: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		var wobble := 1.0 + 0.07 * sin(a * 3.0 + phase) + 0.04 * sin(a * 5.0 + phase * 1.7)
		pts.append(center + Vector2.from_angle(a) * radius * wobble)
	return pts


func _stretched(points: PackedVector2Array, center: Vector2, stretch: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(center + (p - center) * stretch)
	return out


func _px_points(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(to_px(p))
	return out


func _offset_points(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p + offset)
	return out


func _parallel(points: PackedVector2Array, distance: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for i in n:
		var a := points[maxi(i - 1, 0)]
		var b := points[mini(i + 1, n - 1)]
		var d := (b - a).normalized()
		out.append(points[i] + Vector2(-d.y, d.x) * distance)
	return out
