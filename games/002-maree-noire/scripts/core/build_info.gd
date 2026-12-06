class_name BuildInfo
extends RefCounted
## Which build this is: the game's version, and for an exported build the
## commit and date written by tools/MareeNoire.ps1 -Action Export into
## data/build_info.json (not in git). Shown on the title menu, written in
## every bug report and telemetry session, so a report names its build.

const VERSION := "0.15.0"
const FILE := "res://data/build_info.json"

static var _info: Dictionary = {}


static func info() -> Dictionary:
	if _info.is_empty():
		_info = {"version": VERSION, "commit": "dev", "date": ""}
		# Only an exported build: from the editor the file is the last
		# export's, older than the code running (playtest 17's journal
		# named a commit of the day before).
		if OS.has_feature("template") and FileAccess.file_exists(FILE):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			if data is Dictionary:
				_info["commit"] = str((data as Dictionary).get("commit", "dev")).left(12)
				_info["date"] = str((data as Dictionary).get("date", "")).left(25)
	return _info


## "0.15.0 (1a2b3c4)" or "0.15.0 (dev)".
static func label() -> String:
	var i := info()
	return "%s (%s)" % [i["version"], str(i["commit"]).left(7)]
