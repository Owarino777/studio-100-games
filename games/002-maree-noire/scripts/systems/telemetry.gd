class_name Telemetry
extends Node
## What happened in each play session, kept on this computer only
## (user://telemetry/, one JSON object per line). Nothing is sent anywhere:
## a tester sends a file, or a bug report (Pause > Signaler un bug), if they
## choose to. tools/telemetry_report.py sums the files up (where the night
## ends, which doors are bought and when, frame times per round).
## Also: a session that did not close cleanly is noted at the next start
## (a crash or a killed process), and Godot's Debugger > Monitors shows
## the game's own gauges ("maree/...").
## Off in tests and tools (save_enabled false): never their noise.

## Tests point it elsewhere: the user folder is shared with the player's
## own runs (docs/HANDOFF.md).
static var dir := "user://telemetry/"
const KEEP := 30
const FLAG := "open.flag"
## Frame-time buckets in milliseconds for the slowest 1 %.
const BUCKETS := [4.0, 8.0, 12.0, 16.7, 20.0, 25.0, 33.3, 50.0, 100.0, 1000.0]

var enabled := true
var path := ""
## The last events in memory, for a bug report.
var recent: Array[String] = []
var _game: MareeGame
var _file: FileAccess
var _frames := 0
var _frame_sum := 0.0
var _worst := 0.0
var _hist: Array[int] = []
var _alive_max := 0
var _earned := 0
var _pending_unclean := ""
var _gauges: Array[String] = []


func setup(game: MareeGame, on: bool) -> void:
	_game = game
	enabled = on
	_hist.resize(BUCKETS.size())
	_hist.fill(0)
	_monitors()
	if not enabled:
		return
	DirAccess.make_dir_recursive_absolute(dir)
	if FileAccess.file_exists(dir + FLAG):
		var last := FileAccess.get_file_as_string(dir + FLAG).strip_edges()
		_pending_unclean = last
	_rotate()
	path = dir + "session_%d_%d.jsonl" % [int(Time.get_unix_time_from_system()), Time.get_ticks_msec()]
	_file = FileAccess.open(path, FileAccess.WRITE)
	var flag := FileAccess.open(dir + FLAG, FileAccess.WRITE)
	if flag != null:
		flag.store_string(path.get_file())
	track("session", {
		"build": BuildInfo.info(), "os": OS.get_name(), "os_version": OS.get_version(),
		"gpu": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(),
		"screen": str(DisplayServer.window_get_size()), "quality": GameSettings.QUALITIES[GameSettings.quality],
		"language": GameSettings.language,
	})
	if not _pending_unclean.is_empty():
		track("previous_session_unclean", {"file": _pending_unclean})
	game.player.points_changed.connect(_on_points)



## One event: a line of JSON with the time into the session.
func track(event: String, data: Dictionary = {}) -> void:
	var line := {"t": snappedf(Time.get_ticks_msec() / 1000.0, 0.1), "event": event}
	line.merge(data)
	var text := JSON.stringify(line)
	recent.append(text)
	if recent.size() > 40:
		recent.pop_front()
	if enabled and _file != null:
		_file.store_line(text)
		_file.flush()


## A new round: the last one's frame times and crowd, then the start.
func round_started(number: int) -> void:
	if _frames > 0:
		track("perf", {"round": number - 1, "avg_ms": snappedf(_frame_sum / _frames * 1000.0, 0.01),
			"p99_ms": _p99(), "worst_ms": snappedf(_worst * 1000.0, 0.1), "alive_max": _alive_max, "earned": _earned})
	_frames = 0
	_frame_sum = 0.0
	_worst = 0.0
	_hist.fill(0)
	_alive_max = 0
	_earned = 0
	track("round", {"round": number, "zone": where()})


func died(round_number: int) -> void:
	var at := _game.player.global_position
	track("death", {"round": round_number, "zone": where(), "x": snappedf(at.x, 0.1), "z": snappedf(at.z, 0.1),
		"kills": _game.player.kills, "alive": _game.rounds.alive.size()})


## Called once a frame while the night runs.
func frame(delta: float, alive: int) -> void:
	_frames += 1
	_frame_sum += delta
	_worst = maxf(_worst, delta)
	_alive_max = maxi(_alive_max, alive)
	var ms := delta * 1000.0
	for i in BUCKETS.size():
		if ms <= BUCKETS[i]:
			_hist[i] += 1
			break


func where() -> String:
	return MapArea.zone_at(_game.player.global_position)


## A clean exit: the next start will not report this session as unclean.
func close() -> void:
	track("session_end", {"round": _game.round_number})
	if enabled and FileAccess.file_exists(dir + FLAG):
		DirAccess.remove_absolute(dir + FLAG)


func _on_points(delta: int, reason: String) -> void:
	if delta < 0:
		track("spend", {"points": -delta, "for": reason, "round": _game.round_number, "zone": where()})
	else:
		_earned += delta


func _p99() -> float:
	var target := ceili(_frames * 0.01)
	var seen := 0
	for i in range(BUCKETS.size() - 1, -1, -1):
		seen += _hist[i]
		if seen >= target:
			return BUCKETS[i]
	return BUCKETS[0]


## Keeps the newest sessions only.
func _rotate() -> void:
	var files := Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.begins_with("session_"))
	files.sort()
	while files.size() >= KEEP:
		DirAccess.remove_absolute(dir + str(files.pop_front()))


func _monitors() -> void:
	var gauges := {
		"maree/noyes_vivants": func() -> int: return _game.rounds.alive.size() if is_instance_valid(_game) else 0,
		"maree/manche": func() -> int: return _game.round_number if is_instance_valid(_game) else 0,
		"maree/points": func() -> int: return _game.player.points if is_instance_valid(_game) else 0,
		"maree/navigation_recalculee": func() -> int: return 1 if is_instance_valid(_game) and _game.arena.baking else 0,
	}
	for id: String in gauges:
		if Performance.has_custom_monitor(id):
			Performance.remove_custom_monitor(id)
		Performance.add_custom_monitor(id, gauges[id])
		_gauges.append(id)


## The gauges call into this node: they go with it (a gauge left on a
## freed node crashed the engine at exit).
func _exit_tree() -> void:
	for id: String in _gauges:
		if Performance.has_custom_monitor(id):
			Performance.remove_custom_monitor(id)
	_gauges.clear()
