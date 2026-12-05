class_name WeaponData
extends RefCounted
## One weapon as validated data. Angles are in degrees, distances in metres.

var id := ""
var display_name := ""
## The weapon's name in the data (French), before any "Grande Marée".
var base_name := ""
var damage := 0.0
var head := 1.0
var rate := 1.0
var auto := false
var mag := 1
var reserve := 0
var reload := 1.0
var weapon_range := 50.0
var falloff_start := 20.0
var falloff_end := 40.0
var falloff_min := 1.0
var spread_hip := 1.0
var spread_ads := 0.1
var spread_move := 1.0
var spread_per_shot := 0.2
var spread_max := 3.0
## Per-shot recoil steps [pitch, yaw], repeated; learnable instead of random.
var recoil: Array[Vector2] = []
var recoil_recovery := 10.0
var ads_fov := 60.0
var kick := 0.05
## Shotguns: pellets per shot, spread as a cone (degrees) around the aim.
var pellets := 1
var pellet_spread := 0.0
var errors := PackedStringArray()
## Set on the copy made by the tide bench.
var upgraded := false


static func load_all(path: String) -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("WeaponData: cannot open %s" % path)
		return result
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or int((parsed as Dictionary).get("schema_version", 0)) != 1:
		push_error("WeaponData: unsupported file %s" % path)
		return result
	for entry: Variant in (parsed as Dictionary).get("weapons", []):
		var weapon := WeaponData.from_dict(entry if entry is Dictionary else {})
		if weapon.errors.is_empty():
			result.append(weapon)
		else:
			push_error("Weapon %s invalid: %s" % [weapon.id, ", ".join(weapon.errors)])
	return result


static func from_dict(d: Dictionary) -> WeaponData:
	var w := WeaponData.new()
	w.id = str(d.get("id", ""))
	w.display_name = str(d.get("name", w.id))
	w.base_name = w.display_name
	w.damage = float(d.get("damage", 0))
	w.head = float(d.get("head", 1.0))
	w.rate = float(d.get("rate", 0))
	w.auto = bool(d.get("auto", false))
	w.mag = int(d.get("mag", 0))
	w.reserve = int(d.get("reserve", 0))
	w.reload = float(d.get("reload", 0))
	w.weapon_range = float(d.get("range", 50))
	w.falloff_start = float(d.get("falloff_start", 20))
	w.falloff_end = float(d.get("falloff_end", 40))
	w.falloff_min = float(d.get("falloff_min", 1.0))
	w.spread_hip = float(d.get("spread_hip", 1.0))
	w.spread_ads = float(d.get("spread_ads", 0.1))
	w.spread_move = float(d.get("spread_move", 1.0))
	w.spread_per_shot = float(d.get("spread_per_shot", 0.2))
	w.spread_max = float(d.get("spread_max", 3.0))
	for step: Variant in d.get("recoil", []):
		if step is Array and (step as Array).size() == 2:
			w.recoil.append(Vector2(float(step[0]), float(step[1])))
	w.recoil_recovery = float(d.get("recoil_recovery", 10.0))
	w.ads_fov = float(d.get("ads_fov", 60.0))
	w.kick = float(d.get("kick", 0.05))
	w.pellets = int(d.get("pellets", 1))
	w.pellet_spread = float(d.get("pellet_spread", 0.0))
	if w.pellets < 1 or w.pellets > 20:
		w.errors.append("pellets out of 1-20")
	if w.id.is_empty():
		w.errors.append("missing id")
	if w.damage <= 0.0 or w.rate <= 0.0 or w.rate > 30.0:
		w.errors.append("damage and rate must be positive (rate <= 30/s)")
	if w.mag < 1 or w.reload <= 0.0:
		w.errors.append("magazine and reload must be positive")
	if w.head < 1.0 or w.head > 6.0:
		w.errors.append("head multiplier out of 1-6")
	if w.falloff_min <= 0.0 or w.falloff_min > 1.0 or w.falloff_end < w.falloff_start:
		w.errors.append("invalid falloff")
	if w.recoil.is_empty():
		w.errors.append("recoil pattern required")
	if w.ads_fov < 20.0 or w.ads_fov > 90.0:
		w.errors.append("ads_fov out of 20-90")
	return w


## The tide bench's version: more damage, bigger magazine and reserve.
func upgraded_copy() -> WeaponData:
	var w := WeaponData.new()
	for prop in get_property_list():
		if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			w.set(prop["name"], get(prop["name"]))
	w.damage = damage * Economy.UPGRADE_DAMAGE
	w.mag = ceili(mag * Economy.UPGRADE_AMMO)
	w.reserve = ceili(reserve * Economy.UPGRADE_AMMO)
	w.display_name = "%s « Grande Marée »" % display_name
	w.upgraded = true
	return w


func damage_at(distance: float) -> float:
	if distance <= falloff_start:
		return damage
	var t := clampf((distance - falloff_start) / maxf(falloff_end - falloff_start, 0.01), 0.0, 1.0)
	return damage * lerpf(1.0, falloff_min, t)


## Shots needed and time to kill from the first shot (t = 0).
static func ttk(hp: float, per_shot: float, rounds_per_second: float) -> Vector2:
	var shots := ceili(hp / per_shot)
	return Vector2(shots, (shots - 1) / rounds_per_second)


## The name the player reads, in their language.
func shown_name() -> String:
	var name := Lang.t(base_name if not base_name.is_empty() else display_name)
	return Lang.t("%s « Grande Marée »") % name if upgraded else name
