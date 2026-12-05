class_name Objectives
extends RefCounted
## The "consigne" line under the round number (playtest 7: at the start the
## player did not know what to do first). It follows the usual path of the
## genre: hold, mend the breaches, earn, open the station, bring the power
## back. Then it falls silent: the secret quest is never spelt out.
## Pure function of a state snapshot, so it is tested without a scene.

## State keys: kills, repaired, damaged, points, quay_open, quay_cost,
## lab_open, lab_cost, powered, basin_open, basin_cost. Returns {text, target} where target is the
## id of a place in the world ("" when none), or {} once nothing is left.
static func current(state: Dictionary) -> Dictionary:
	if int(state.kills) == 0:
		return {"text": "Tenez la cour : visez la tête des Noyés", "target": ""}
	if bool(state.damaged) and not bool(state.repaired):
		return {"text": "Reclouez les planches arrachées  [E] maintenu", "target": "breach"}
	if not bool(state.quay_open):
		var cost := int(state.quay_cost)
		if int(state.points) < cost:
			return {"text": Lang.t("Gagnez %d points pour ouvrir la grille du Quai  (%d / %d)") % [cost, int(state.points), cost], "target": ""}
		return {"text": "Ouvrez la grille du Quai  [E]", "target": "quay"}
	if not bool(state.lab_open):
		var cost := int(state.lab_cost)
		if int(state.points) < cost:
			return {"text": Lang.t("Gagnez %d points pour le rideau du Laboratoire  (%d / %d)") % [cost, int(state.points), cost], "target": ""}
		return {"text": "Ouvrez le rideau de fer du Laboratoire  [E]", "target": "lab"}
	if not bool(state.powered):
		return {"text": "Réarmez le disjoncteur de la salle des machines", "target": "breaker"}
	if state.has("basin_open") and not bool(state.basin_open):
		var cost := int(state.basin_cost)
		if int(state.points) < cost:
			return {"text": Lang.t("Gagnez %d points pour la porte étanche du Bassin  (%d / %d)") % [cost, int(state.points), cost], "target": ""}
		return {"text": "Ouvrez une porte étanche du Bassin de marée  [E]", "target": "basin"}
	if state.has("dike_open") and not bool(state.dike_open):
		var cost := int(state.dike_cost)
		if int(state.points) < cost:
			return {"text": Lang.t("Gagnez %d points pour la grille de la Digue  (%d / %d)") % [cost, int(state.points), cost], "target": ""}
		return {"text": "Ouvrez la grille de la Digue, au fond du Bassin  [E]", "target": "dike"}
	return {}


## Where the target lies from the player's view, in words.
static func bearing(view_forward: Vector3, to_target: Vector3) -> String:
	var f := Vector2(view_forward.x, view_forward.z).normalized()
	var t := Vector2(to_target.x, to_target.z).normalized()
	var angle := rad_to_deg(f.angle_to(t))
	if absf(angle) <= 35.0:
		return "devant"
	if absf(angle) >= 145.0:
		return "derrière"
	# Godot: -Z forward, +X right; angle_to is positive towards +X here.
	return "à droite" if angle > 0.0 else "à gauche"
