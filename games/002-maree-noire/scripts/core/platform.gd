class_name Platform
extends RefCounted
## The one place that talks to a store (docs/STANDARDS.md, "Plateformes").
## Today: Steam through the GodotSteam extension when it is in the build,
## nothing otherwise; the rest of the game asks this class, never Steam.
## Purchases are never made or trusted by the game itself: a paid pack is a
## Steam DLC, and Steam's ownership answer is the authority.

static var _steam: Object
static var _checked := false


static func steam() -> Object:
	if not _checked:
		_checked = true
		if Engine.has_singleton("Steam"):
			_steam = Engine.get_singleton("Steam")
	return _steam


static func name() -> String:
	return "Steam" if steam() != null else "hors ligne"


static func set_achievement(id: String) -> void:
	var s := steam()
	if s != null:
		s.call("setAchievement", id)
		s.call("storeStats")


## A Steam DLC owned and installed; false without Steam or with no id yet.
static func owns_dlc(app_id: int) -> bool:
	var s := steam()
	return s != null and app_id > 0 and bool(s.call("isDLCInstalled", app_id))


## Opens the pack's store page in the Steam overlay; false when it cannot.
static func open_store(app_id: int) -> bool:
	var s := steam()
	if s == null or app_id <= 0:
		return false
	s.call("activateGameOverlayToStore", app_id, 0)
	return true
