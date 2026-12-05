class_name WaxCrosses
extends Node3D
## Side quest "Les absents" (docs/STORY.md): six wax crosses, one for each
## sailor the sea never gave back, lie where they were last seen. Picked up
## with [E], they are carried to the ossuary of the absent in the parish
## close and laid on its shelf; each one laid gives its name and a line of
## its story. All six: the "last sacrament of the sea", a second chance
## that comes back every round (Player.blessed), and an achievement.
## Short and readable on purpose, beside the long secret quest.

const REACH := 1.7
const OSSUARY_REACH := 3.0
## [name, line, where the cross lies]. Everyone here is fictional.
const ABSENTS := [
	["Yann Calvez", "Mousse du Notre-Dame-de-Rumengol, 1911, quinze ans. Il avait promis de rapporter un coquillage rose.", Vector3(-9.0, 0.03, -15.0)],
	["Jeanne Le Ru", "Goémonière, emportée par une lame à la grève en 1928. Sa fourche est encore pendue au mur du café.", Vector3(-7.4, 1.17, 104.3)],
	["Corentin Abgrall", "Patron du Saint-Yves, perdu corps et biens en 1947 avec ses cinq hommes. Le seul à ne pas être revenu.", Vector3(29.0, 0.03, -2.0)],
	["Hervé Kerdreux", "Fils de la conserverie, 1959. On dit qu'il est parti chercher la sardine plus loin, là où elle était allée.", Vector3(-43.0, 0.9, 84.0)],
	["Soizic Morvan", "Sœur de l'éclusier, tombée de la digue un soir de brume, 1966. Le registre de la marée s'arrête ce soir-là pendant trois jours.", Vector3(14.0, 0.03, -36.0)],
	["Le scaphandrier", "1973. Personne n'a osé graver son nom. Il est descendu chercher l'eau de la Fosse ; il est le seul à remonter, toutes les dix marées.", Vector3(-29.5, 0.03, 13.5)],
]

## Crosses picked up and not yet laid, and those laid at the ossuary.
var carried: Array[int] = []
var laid: Array[int] = []
var _crosses: Array[Node3D] = []
var _shelf: Node3D
var _wax: StandardMaterial3D


func setup(shelf: Node3D) -> void:
	_shelf = shelf
	_wax = StandardMaterial3D.new()
	_wax.albedo_color = Color(0.93, 0.88, 0.74)
	_wax.roughness = 0.55
	# A soft glow of its own, so a cross reads in the dark without a lamp.
	_wax.emission_enabled = true
	_wax.emission = Color(1.0, 0.86, 0.6)
	_wax.emission_energy_multiplier = 0.35
	for i in ABSENTS.size():
		var cross := _cross_mesh()
		cross.position = ABSENTS[i][2]
		cross.rotation = Vector3(-PI / 2.0, 0.6 * i, 0.0)
		cross.name = "WaxCross%d" % i
		add_child(cross)
		_crosses.append(cross)


func is_done() -> bool:
	return laid.size() == ABSENTS.size()


## The cross within reach, or -1.
func cross_near(at: Vector3) -> int:
	for i in ABSENTS.size():
		if carried.has(i) or laid.has(i):
			continue
		var p: Vector3 = ABSENTS[i][2]
		if Vector2(at.x - p.x, at.z - p.z).length() < REACH and absf(at.y - p.y) < 2.0:
			return i
	return -1


func at_ossuary(at: Vector3) -> bool:
	return Vector2(at.x - EnclosZone.OSSUARY.x, at.z - EnclosZone.OSSUARY.z).length() < OSSUARY_REACH


func pick(i: int) -> bool:
	if i < 0 or carried.has(i) or laid.has(i):
		return false
	carried.append(i)
	_crosses[i].visible = false
	return true


## Lays every cross carried; returns the lines to read (name and story).
func lay() -> PackedStringArray:
	var lines: PackedStringArray = []
	for i in carried:
		laid.append(i)
		var on_shelf := _cross_mesh()
		on_shelf.position = Vector3(-0.5 + laid.size() * 0.16, 1.05, 0.05)
		_shelf.add_child(on_shelf)
		lines.append("%s — %s" % [Lang.t(ABSENTS[i][0]), Lang.t(ABSENTS[i][1])])
	carried.clear()
	return lines


func to_dict() -> Dictionary:
	return {"carried": carried.duplicate(), "laid": laid.duplicate()}


## From a save: the laid crosses go back on the shelf, the carried ones
## stay carried. Unknown or repeated ids are ignored.
func restore(data: Variant) -> void:
	if not data is Dictionary:
		return
	for i in _ids((data as Dictionary).get("laid", [])):
		pick(i)
	lay()
	for i in _ids((data as Dictionary).get("carried", [])):
		pick(i)


static func _ids(list: Variant) -> Array[int]:
	var out: Array[int] = []
	if list is Array:
		for id: Variant in list:
			var i := int(id)
			if i >= 0 and i < ABSENTS.size() and not out.has(i):
				out.append(i)
	return out


func _cross_mesh() -> Node3D:
	var cross := Node3D.new()
	for spec: Array in [[Vector3(0.05, 0.34, 0.03), Vector3.ZERO], [Vector3(0.2, 0.05, 0.03), Vector3(0, 0.07, 0)]]:
		var part := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = spec[0]
		part.mesh = box
		part.position = spec[1]
		part.material_override = _wax
		cross.add_child(part)
	return cross
