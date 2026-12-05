class_name Cosmetics
extends RefCounted
## Weapon finishes (data/cosmetics.json): earned by playing (an achievement)
## or from a supporter pack sold as a Steam DLC. Cosmetic only: a finish
## never changes damage, ammo or progression (docs/MONETIZATION.md). No
## random rewards, no premium currency, no timers.

const PATH := "res://data/cosmetics.json"
const DEFAULT := "origine"

static var _catalog := {}


## The validated catalogue: {finishes: {id: spec}, packs: {id: spec}}.
## Bad entries are dropped with a warning, never trusted half-way.
static func catalog() -> Dictionary:
	if _catalog.is_empty():
		_catalog = parse(FileAccess.get_file_as_string(PATH))
	return _catalog


static func parse(text: String) -> Dictionary:
	var out := {"finishes": {}, "packs": {}}
	var root: Variant = JSON.parse_string(text)
	if not root is Dictionary:
		push_warning("cosmetics: not a JSON object")
		return out
	var packs: Variant = (root as Dictionary).get("packs", {})
	if packs is Dictionary:
		for id: String in packs:
			var p: Variant = packs[id]
			if p is Dictionary and p.get("title") is String:
				out.packs[id] = {"title": p.title, "text": str(p.get("text", "")), "steam_dlc": int(p.get("steam_dlc", 0))}
	var finishes: Variant = (root as Dictionary).get("finishes", {})
	if finishes is Dictionary:
		for id: String in finishes:
			var spec: Variant = finishes[id]
			if not _valid(spec, out.packs):
				push_warning("cosmetics: finish %s ignored" % id)
				continue
			out.finishes[id] = {"title": spec.title, "source": spec.source,
				"metal": _color(spec.metal), "frame": _color(spec.frame), "wood": _color(spec.wood),
				"roughness": clampf(float(spec.roughness), 0.0, 1.0), "metallic": clampf(float(spec.metallic), 0.0, 1.0)}
	return out


static func _valid(spec: Variant, packs: Dictionary) -> bool:
	if not spec is Dictionary or not spec.get("title") is String or not spec.get("source") is String:
		return false
	for key: String in ["metal", "frame", "wood"]:
		if not spec.get(key) is Array or (spec[key] as Array).size() != 3:
			return false
	if not (spec.get("roughness") is float or spec.get("roughness") is int) or not (spec.get("metallic") is float or spec.get("metallic") is int):
		return false
	var source: String = spec.source
	if source == "default" or source.begins_with("achievement:") and Achievements.LIST.has(source.trim_prefix("achievement:")):
		return true
	return source.begins_with("pack:") and packs.has(source.trim_prefix("pack:"))


static func _color(rgb: Array) -> Color:
	return Color(clampf(float(rgb[0]), 0.0, 1.0), clampf(float(rgb[1]), 0.0, 1.0), clampf(float(rgb[2]), 0.0, 1.0))


static func ids() -> Array:
	return catalog().finishes.keys()


static func spec(id: String) -> Dictionary:
	return catalog().finishes.get(id, catalog().finishes.get(DEFAULT, {}))


## Is this finish the player's? Earned ones by their achievement; pack ones
## only when the store says the DLC is owned.
static func owned(id: String, achievements: Achievements) -> bool:
	var finish: Dictionary = catalog().finishes.get(id, {})
	if finish.is_empty():
		return false
	var source: String = finish.source
	if source == "default":
		return true
	if source.begins_with("achievement:"):
		return achievements != null and achievements.is_done(source.trim_prefix("achievement:"))
	var pack: Dictionary = catalog().packs.get(source.trim_prefix("pack:"), {})
	return not pack.is_empty() and Platform.owns_dlc(int(pack.steam_dlc))


## The Steam DLC that sells this finish (0: earned, or no store page yet).
static func store_app(id: String) -> int:
	var source: String = spec(id).get("source", "")
	if not source.begins_with("pack:"):
		return 0
	return int(catalog().packs.get(source.trim_prefix("pack:"), {}).get("steam_dlc", 0))


## How a locked finish is obtained, in words.
static func how_to_get(id: String) -> String:
	var source: String = spec(id).get("source", "")
	if source.begins_with("achievement:"):
		var ach: Array = Achievements.LIST.get(source.trim_prefix("achievement:"), [])
		return Lang.t("Succès « %s »") % Lang.t(ach[0]) if not ach.is_empty() and not ach[2] else Lang.t("Succès secret")
	if source.begins_with("pack:"):
		return Lang.t(String(catalog().packs.get(source.trim_prefix("pack:"), {}).get("title", "Pack de soutien")))
	return ""
