class_name RunHistory
extends RefCounted
## "Revoir l'historique de ses parties" (playtest 7): every finished night is
## kept in user://maree_history.json, newest first, at most KEEP entries.

const PATH := "user://maree_history.json"
const KEEP := 50
const ENDS := {"englouti": "Englouti", "phare": "Phare éteint", "abandon": "Abandon"}


static func load_all(path: String = PATH) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Array:
		return []
	return (parsed as Array).filter(func(e: Variant) -> bool: return e is Dictionary and ENDS.has(str(e.get("end", ""))))


static func add(entry: Dictionary, path: String = PATH) -> void:
	var runs := load_all(path)
	runs.push_front(entry)
	if runs.size() > KEEP:
		runs.resize(KEEP)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(runs, "\t"))


static func entry(end: String, round_number: int, kills: int, headshots: int, seconds: float, quest_stage: int) -> Dictionary:
	return {"date": Time.get_datetime_string_from_system(false, true), "end": end, "round": round_number,
		"kills": kills, "headshots": headshots, "seconds": int(seconds), "quest": quest_stage}


static func best_round(runs: Array) -> int:
	var best := 0
	for run: Dictionary in runs:
		best = maxi(best, int(run.get("round", 0)))
	return best


## One line per night, for the menu.
static func describe(run: Dictionary) -> String:
	var seconds := int(run.get("seconds", 0))
	var quest := int(run.get("quest", 0))
	return Lang.t("%s  ·  %s  ·  manche %d  ·  %d Noyés (%d tête)  ·  %d min%s") % [
		str(run.get("date", "")).substr(0, 16), Lang.t(ENDS.get(str(run.get("end", "")), "?")), int(run.get("round", 0)),
		int(run.get("kills", 0)), int(run.get("headshots", 0)), seconds / 60,
		Lang.t("  ·  secret %d/7") % quest if quest > 0 else ""]
