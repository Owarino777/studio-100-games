class_name SaveGame
extends RefCounted
## "Fermer et reprendre plus tard" (playtest 7). One run is saved at the
## start of every round, when the window closes and on the way back to the
## title; it resumes at the start of that round (the Drowned in the street
## are not saved, like a checkpoint). Death deletes it.
## Writes are atomic: a temporary file, then a rename, so a crash mid-write
## never leaves a broken save. A version number allows migrations.

const PATH := "user://maree_run.json"
const VERSION := 1
const WEAPON_IDS := ["pistol", "rifle", "shotgun", "smg"]


static func exists(path: String = PATH) -> bool:
	return not read(path).is_empty()


static func write(data: Dictionary, path: String = PATH) -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_warning("save: cannot write %s" % tmp)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


## The saved run, validated; {} when there is none or it is unusable.
static func read(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {}
	return validate(parsed)


static func erase(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Data from disk is checked at the boundary: unknown weapons, negative or
## absurd numbers and wrong types make the save unusable rather than crash.
static func validate(data: Dictionary) -> Dictionary:
	if int(data.get("version", 0)) != VERSION:
		return {}
	var round_number := int(data.get("round", 0))
	if round_number < 1 or round_number > 999:
		return {}
	if int(data.get("points", -1)) < 0 or int(data.get("points", 0)) > 10000000:
		return {}
	var weapons: Variant = data.get("weapons", [])
	if not weapons is Array or (weapons as Array).is_empty() or (weapons as Array).size() > Economy.LAMBIG_WEAPONS:
		return {}
	for weapon: Variant in weapons:
		if not weapon is Dictionary or not WEAPON_IDS.has(str(weapon.get("id", ""))):
			return {}
		if int(weapon.get("ammo", -1)) < 0 or int(weapon.get("reserve", -1)) < 0:
			return {}
	var quest: Variant = data.get("quest", {})
	if not quest is Dictionary or int(quest.get("stage", 0)) < 0 or int(quest.get("stage", 0)) > 7:
		return {}
	for key in ["remedies", "doors"]:
		if not data.get(key, []) is Array:
			return {}
	if not data.get("crosses", {}) is Dictionary or not data.get("job", {}) is Dictionary:
		return {}
	return data
