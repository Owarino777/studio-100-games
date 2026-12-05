class_name WallBuy
extends Node3D
## A weapon rack on a wall: the real weapon hung on a painted board with its
## price. Buy it with [E]; buying it again refills its ammunition at half
## price. The board faces the node's +Z.

const REACH := 2.2

var weapon_id := ""
var title := ""
var cost := 0


func setup(id: String, weapon_title: String, price: int) -> void:
	weapon_id = id
	title = weapon_title
	cost = price
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.13, 0.2, 0.17)
	paint.roughness = 0.85
	var board := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.15, 0.5, 0.035)
	board.mesh = box
	board.material_override = paint
	add_child(board)
	# The bare weapon, barrel to the left, a little proud of the board.
	var info := WeaponModels.build(id, false)
	var model: Node3D = info.root
	model.rotation.y = -PI / 2.0
	model.position = Vector3(0.18 if id == "pistol" else 0.05, -0.02, 0.06)
	add_child(model)
	var sign := Label3D.new()
	sign.text = "%s\n%d" % [Lang.t(title).to_upper(), cost]
	sign.font_size = 40
	sign.pixel_size = 0.0035
	sign.modulate = Color(0.95, 0.88, 0.7)
	sign.outline_modulate = Color(0.04, 0.03, 0.02)
	sign.position = Vector3(0, 0.42, 0.03)
	add_child(sign)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.82, 0.6)
	light.light_energy = 0.7
	light.omni_range = 2.2
	light.position = Vector3(0, 0.5, 0.6)
	add_child(light)


func ammo_cost() -> int:
	return cost / 2


func can_reach(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() < REACH


func price_for(player: Player) -> int:
	return ammo_cost() if player.owns(weapon_id) else cost


func prompt(player: Player) -> String:
	var owned := player.owns(weapon_id)
	if owned:
		for weapon in player.weapons:
			if weapon.data.id == weapon_id and weapon.reserve >= weapon.data.reserve and weapon.ammo >= weapon.data.mag:
				return Lang.t("%s  ·  munitions pleines") % Lang.t(title)
	var price := price_for(player)
	var verb := "Munitions" if owned else "Acheter"
	if player.points < price:
		return Lang.t("%s : %s  ·  %d points (il vous en manque %d)") % [Lang.t(verb), Lang.t(title), price, price - player.points]
	return Lang.t("[E]  %s : %s  ·  %d points") % [Lang.t(verb), Lang.t(title), price]
