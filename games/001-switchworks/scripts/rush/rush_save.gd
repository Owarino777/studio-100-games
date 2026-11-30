class_name RushSave
extends RefCounted
## Local progress: stars and best score per level plus settings. Versioned
## schema, validated on load, written atomically (temp file then rename).

const SCHEMA := 1
const DEFAULT_PATH := "user://switchworks_rush.json"

var path := DEFAULT_PATH
var stars: Dictionary = {}
var best: Dictionary = {}
var sound := true
var music := true
var reduced_motion := false


func _init(save_path: String = DEFAULT_PATH) -> void:
	path = save_path


func load_file() -> void:
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or int((parsed as Dictionary).get("schema", 0)) != SCHEMA:
		push_warning("RushSave: ignoring unreadable save")
		return
	var data: Dictionary = parsed
	for key: Variant in (data.get("stars", {}) as Dictionary):
		stars[str(key)] = clampi(int(data["stars"][key]), 0, 3)
	for key: Variant in (data.get("best", {}) as Dictionary):
		best[str(key)] = maxi(0, int(data["best"][key]))
	var settings: Dictionary = data.get("settings", {}) if data.get("settings", {}) is Dictionary else {}
	sound = bool(settings.get("sound", true))
	music = bool(settings.get("music", true))
	reduced_motion = bool(settings.get("reduced_motion", false))


func save_file() -> bool:
	var payload := {
		"schema": SCHEMA,
		"stars": stars,
		"best": best,
		"settings": {"sound": sound, "music": music, "reduced_motion": reduced_motion},
	}
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_warning("RushSave: cannot write %s" % tmp)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	return err == OK


func record(level_id: String, earned_stars: int, score: int) -> void:
	stars[level_id] = maxi(int(stars.get(level_id, 0)), earned_stars)
	best[level_id] = maxi(int(best.get(level_id, 0)), score)


func total_stars() -> int:
	var total := 0
	for key: String in stars:
		total += int(stars[key])
	return total


func is_unlocked(levels: Array[RushLevel], index: int) -> bool:
	if index == 0:
		return true
	if levels[index].unlock_stars > 0:
		return total_stars() >= levels[index].unlock_stars
	var gate := levels[index].unlock_after if not levels[index].unlock_after.is_empty() else levels[index - 1].id
	return int(stars.get(gate, 0)) > 0
