class_name BugReport
extends RefCounted
## Pause > Signaler un bug: everything a tester needs to send, written to
## user://reports/ and copied to the clipboard (nothing is sent by the
## game): build, system, settings, where and when in the night, the last
## points and events. In French: it is read by the developer.


## Tests point it elsewhere (the user folder is the player's own).
static var dir := "user://reports/"


static func write(game: MareeGame) -> String:
	var at := game.player.global_position
	var lines: PackedStringArray = [
		"MARÉE NOIRE — rapport de bug",
		"Version : %s %s" % [BuildInfo.label(), BuildInfo.info()["date"]],
		"Système : %s %s · %s · %s" % [OS.get_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), OS.get_processor_name()],
		"Réglages : qualité %s, écran %s, langue %s" % [GameSettings.QUALITIES[GameSettings.quality], str(DisplayServer.window_get_size()), GameSettings.language],
		"Partie : manche %d, %d Noyés debout, %d points, zone %s, position (%.1f, %.1f, %.1f)" % [game.round_number, game.rounds.alive.size(), game.player.points, MapArea.zone_at(at), at.x, at.y, at.z],
		"",
		"Ce qui s'est passé (à compléter) :",
		"Ce que j'attendais :",
		"",
		"Derniers points :",
	]
	lines.append_array(game.player.ledger.slice(-15))
	lines.append("")
	lines.append("Derniers événements :")
	lines.append_array(game.telemetry.recent.slice(-20))
	var text := "\n".join(lines)
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir + "bug_%d.txt" % int(Time.get_unix_time_from_system())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
	DisplayServer.clipboard_set(text)
	game.telemetry.track("bug_report", {"file": path.get_file()})
	print("MAREE_REPORT %s" % path)
	return path
