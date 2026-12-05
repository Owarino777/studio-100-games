class_name SeaChest
extends StaticBody3D
## "La caisse de bord": a sailor's sea chest that draws a random weapon.
## Pay, the lid opens in a shaft of light, weapons cycle as they rise and
## slow down, it settles on one; take it with [E] before it sinks back.
## Built from primitives (no download). Faces the node's +Z.

signal drawn(weapon_id: String)
## Sank and rose elsewhere (the navigation must be rebaked).
signal moved(chest: SeaChest)

const SPIN_TIME := 3.2
const OFFER_TIME := 8.0
const REACH := 2.4
const POOL := ["rifle", "shotgun", "smg", "pistol"]
## After this many draws the chest sinks and rises somewhere else.
const MOVE_AFTER := 4

enum State { CLOSED, SPINNING, OFFERING, MOVING }

var state := State.CLOSED
var result := ""
var uses := 0
## Where it can rise: [position, yaw, door] (door null = always open).
var spots: Array = []
var rng := RandomNumberGenerator.new()
var _lid := Node3D.new()
var _display := Node3D.new()
var _models := {}
var _glow := OmniLight3D.new()
var _beam: MeshInstance3D
var _timer := 0.0
var _switch := 0.0


func _ready() -> void:
	rng.randomize()
	collision_layer = StationArena.LAYER_WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.15, 0.6, 0.65)
	shape.shape = box
	shape.position = Vector3(0, 0.3, 0)
	add_child(shape)
	var paint := _material(Color(0.1, 0.16, 0.24), 0.75)
	var brass: Material = WeaponModels.palette().brass
	var rope := _material(Color(0.55, 0.45, 0.3), 0.95)
	_part(self, Vector3(1.1, 0.5, 0.6), Vector3(0, 0.25, 0), paint)
	for x: float in [-0.53, 0.53]:
		for z: float in [-0.28, 0.28]:
			_part(self, Vector3(0.06, 0.5, 0.06), Vector3(x, 0.25, z), brass)
	for x: float in [-0.58, 0.58]:
		var handle := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.05
		torus.outer_radius = 0.07
		handle.mesh = torus
		handle.material_override = rope
		handle.position = Vector3(x, 0.32, 0)
		handle.rotation.z = PI / 2.0
		add_child(handle)
	# Lid hinged at the back edge.
	_lid.position = Vector3(0, 0.5, -0.3)
	add_child(_lid)
	_part(_lid, Vector3(1.12, 0.1, 0.62), Vector3(0, 0.05, 0.3), paint)
	_part(_lid, Vector3(1.14, 0.03, 0.06), Vector3(0, 0.1, 0.58), brass)
	var sign := Label3D.new()
	sign.text = Lang.t("CAISSE DE BORD\n%d") % Economy.SEA_CHEST
	sign.font_size = 36
	sign.pixel_size = 0.0035
	sign.modulate = Color(0.95, 0.88, 0.7)
	sign.outline_modulate = Color(0.04, 0.03, 0.02)
	sign.position = Vector3(0, 0.27, 0.305)
	add_child(sign)
	# What rises out of it: every weapon, bare, shown one at a time.
	_display.position = Vector3(0, 0.45, 0)
	add_child(_display)
	for id: String in POOL:
		var info := WeaponModels.build(id, false)
		var model: Node3D = info.root
		model.rotation.y = PI / 2.0
		model.visible = false
		_display.add_child(model)
		_models[id] = model
	_glow.light_color = Color(0.75, 0.95, 1.0)
	_glow.omni_range = 4.0
	_glow.light_energy = 0.0
	_glow.position = Vector3(0, 1.0, 0)
	add_child(_glow)
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.35
	cyl.height = 6.0
	_beam.mesh = cyl
	var light_mat := StandardMaterial3D.new()
	light_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light_mat.albedo_color = Color(0.4, 0.75, 0.85, 0.12)
	light_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam.material_override = light_mat
	_beam.position = Vector3(0, 3.4, 0)
	_beam.visible = false
	add_child(_beam)


func can_reach(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() < REACH


func prompt(points: int) -> String:
	match state:
		State.CLOSED:
			if points < Economy.SEA_CHEST:
				return Lang.t("Caisse de bord  ·  %d points (il vous en manque %d)") % [Economy.SEA_CHEST, Economy.SEA_CHEST - points]
			return Lang.t("[E]  Ouvrir la caisse de bord  ·  %d points") % Economy.SEA_CHEST
		State.OFFERING:
			return Lang.t("[E]  Prendre : %s") % Lang.t(title(result))
	return ""


## Starts a draw (the caller pays). `exclude`: weapons already in hand.
func open(exclude: Array) -> void:
	if state != State.CLOSED:
		return
	var choices := POOL.filter(func(id: String) -> bool: return not exclude.has(id))
	if choices.is_empty():
		choices = POOL.duplicate()
	result = choices[rng.randi() % choices.size()]
	state = State.SPINNING
	_timer = 0.0
	_switch = 0.0
	_beam.visible = true
	var tween := create_tween()
	tween.tween_property(_lid, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_glow, "light_energy", 2.5, 0.5)
	tween.parallel().tween_property(_display, "position:y", 1.05, SPIN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## The player takes the offered weapon.
func take() -> String:
	if state != State.OFFERING:
		return ""
	var id := result
	_close()
	drawn.emit(id)
	_after_draw()
	return id


func _process(delta: float) -> void:
	if state == State.CLOSED:
		return
	_timer += delta
	_display.rotation.y += delta * 1.5
	if state == State.SPINNING:
		# Cycle fast, then slower and slower, like a roulette.
		_switch -= delta
		if _switch <= 0.0:
			_switch = lerpf(0.06, 0.4, clampf(_timer / SPIN_TIME, 0.0, 1.0))
			_show(POOL[rng.randi() % POOL.size()])
		if _timer >= SPIN_TIME:
			state = State.OFFERING
			_timer = 0.0
			_show(result)
	elif state == State.OFFERING and _timer >= OFFER_TIME:
		_close()
		_after_draw()


func _after_draw() -> void:
	uses += 1
	var open_spots := _open_spots()
	if uses < MOVE_AFTER or open_spots.size() < 2:
		return
	uses = 0
	state = State.MOVING
	var here := Vector2(position.x, position.z)
	var choices := open_spots.filter(func(spot: Array) -> bool: return Vector2(spot[0].x, spot[0].z).distance_to(here) > 1.0)
	var spot: Array = choices[rng.randi() % choices.size()]
	var tween := create_tween()
	tween.tween_interval(0.8)
	tween.tween_property(self, "position:y", -1.1, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		position = Vector3(spot[0].x, -1.1, spot[0].z)
		rotation.y = spot[1])
	tween.tween_property(self, "position:y", 0.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		state = State.CLOSED
		moved.emit(self))


func _open_spots() -> Array:
	return spots.filter(func(spot: Array) -> bool: return spot[2] == null or (spot[2] as PaidDoor).is_open)


func _show(id: String) -> void:
	for key: String in _models:
		(_models[key] as Node3D).visible = key == id


func _close() -> void:
	state = State.CLOSED
	_show("")
	_beam.visible = false
	var tween := create_tween()
	tween.tween_property(_display, "position:y", 0.45, 0.4)
	tween.parallel().tween_property(_lid, "rotation:x", 0.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_glow, "light_energy", 0.0, 0.6)


static func title(id: String) -> String:
	return {"pistol": "Pistolet de service", "rifle": "Fusil de bord", "shotgun": "Fusil de chasse", "smg": "Pistolet-mitrailleur"}.get(id, id)


func _part(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	parent.add_child(mesh)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat
