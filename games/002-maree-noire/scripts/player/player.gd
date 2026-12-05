class_name Player
extends CharacterBody3D
## First-person controller with hitscan weapons. Look angles stay the player's;
## recoil is a separate offset that decays (fps-shooter skill rules).

## The Rhum de l'Écluse saved the player from a killing blow.
## Back on your feet: "rhum" (Rhum de l'Écluse) or "absents" (the crosses).
signal second_chance(source: String)
signal shot_hit(headshot: bool, killed: bool)
signal hurt(amount: float, from: Vector3)
signal died
signal weapon_changed(weapon: WeaponState)
## The set of weapons in hand changed (bought, swapped, drawn from the chest).
signal inventory_changed
## Every change of points, with its reason (the ledger a server would keep).
signal points_changed(delta: int, reason: String)

const LAYER_PLAYER := 2
const HIP_FOV_H := 90.0
const WALK := 4.6
const SPRINT := 7.0
const JUMP := 4.8
const GRAVITY := 14.0
const MAX_HEALTH := 100.0
const REGEN_DELAY := 4.0
const REGEN_RATE := 40.0
## Two weapons in hand; buying a third replaces the one held.
const MAX_WEAPONS := 2
## Weapons carried: two, three with the Lambig de l'Aïeul.
var max_weapons := MAX_WEAPONS
const START_WEAPON := "pistol"

const BASE_SENSITIVITY := 0.0022
var sensitivity := BASE_SENSITIVITY
var health := MAX_HEALTH
## Raised by the Tonique du Marin.
var max_health := MAX_HEALTH
## Wading in the basin's water slows the player (0.5); 1 elsewhere.
var speed_scale := 1.0
## Sel de Fosse changes these (health back sooner and faster, faster sprint).
var regen_delay := REGEN_DELAY
var regen_rate := REGEN_RATE
var sprint_speed := SPRINT
## Seconds of grace after the Rhum de l'Écluse got the player back up.
var _spared := 0.0
## The six wax crosses laid (WaxCrosses): back on your feet once a round.
var blessed := false
var blessing_ready := false
## Remedies drunk this life (ids).
var remedies: Array[String] = []
var alive := true
var weapons: Array[WeaponState] = []
## Every weapon of the game by id (data/weapons.json).
var arsenal := {}
var current := 0
## Weapon held before the last switch, for the quick-swap key.
var previous := 1
var aiming := false
var aim_blend := 0.0
var input_enabled := true
var kills := 0
## Earned by hits and kills, spent on doors (Economy).
var points := 0
## Last transactions, newest last (debugging, and what a server would audit).
var ledger: Array[String] = []
const LEDGER_KEEP := 64
## 2 while a "Double prime" is running.
var point_scale := 1
var headshots := 0

var head := Node3D.new()
var camera := Camera3D.new()
var viewmodel: Viewmodel
var _yaw := 0.0
var _pitch := 0.0
var _since_hurt := 99.0
var _bob := 0.0
var _step_timer := 0.0
var _trigger_was := false
var _switching := 0.0
var _rng := RandomNumberGenerator.new()
var _audio: Array[AudioStreamPlayer] = []
var _audio_next := 0
var _shake := 0.0
## Horizontal field of view at the hip (Options), and the accessibility switch.
var hip_fov := HIP_FOV_H
var reduced_motion := false
## Gamepad look: degrees a second at full deflection, times the setting.
const PAD_LOOK := 200.0
var pad_sensitivity := 1.0


func _ready() -> void:
	collision_layer = LAYER_PLAYER
	collision_mask = 1 | 4 | StationArena.LAYER_PLAYER_CLIP
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0, 0.9, 0)
	add_child(shape)
	head.position = Vector3(0, 1.62, 0)
	add_child(head)
	camera.near = 0.03
	camera.far = 400.0
	camera.current = true
	head.add_child(camera)
	viewmodel = Viewmodel.new()
	camera.add_child(viewmodel)
	for i in 6:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_audio.append(player)
	for data in WeaponData.load_all("res://data/weapons.json"):
		arsenal[data.id] = data
	weapons.append(WeaponState.new(arsenal[START_WEAPON]))
	_rng.randomize()
	_yaw = rotation.y
	viewmodel.show_weapon(weapons[current].data.id)
	weapon_changed.emit(weapons[current])
	get_viewport().size_changed.connect(update_fov)
	update_fov()


func _unhandled_input(event: InputEvent) -> void:
	if not alive or not input_enabled or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		var scale := WeaponState.ads_sensitivity_ratio(hip_fov, weapons[current].data.ads_fov) if aiming else 1.0
		scale = lerpf(1.0, scale, aim_blend)
		_yaw -= motion.relative.x * sensitivity * scale
		_pitch = clampf(_pitch - motion.relative.y * sensitivity * scale, deg_to_rad(-89), deg_to_rad(89))
		viewmodel.add_sway(motion.relative)
	handle_action(event)


## Weapon keys, wheel and reload (separate from look so tests can drive it).
func handle_action(event: InputEvent) -> void:
	if event.is_action_pressed("weapon_1"):
		switch_to(0)
	elif event.is_action_pressed("weapon_2"):
		switch_to(1)
	elif event.is_action_pressed("weapon_next"):
		switch_to(wrapi(current + 1, 0, weapons.size()))
	elif event.is_action_pressed("weapon_prev"):
		switch_to(wrapi(current - 1, 0, weapons.size()))
	elif event.is_action_pressed("weapon_swap"):
		switch_to(previous)
	elif event.is_action_pressed("reload") and weapons[current].start_reload():
		_reload_sounds(weapons[current].reload_time())
		viewmodel.play_reload(weapons[current].reload_time())


## Points go up and down only through earn() and spend(): one place to check
## and log them, the place a networked server keeps for itself
## (docs/STANDARDS.md, "Réseau").
func earn(amount: int, reason: String) -> void:
	if amount <= 0:
		return
	points += amount
	_log(amount, reason)


func can_afford(cost: int) -> bool:
	return cost >= 0 and points >= cost


## Takes the cost if the player has it; false and nothing taken otherwise.
func spend(cost: int, reason: String) -> bool:
	if not can_afford(cost):
		return false
	points -= cost
	_log(-cost, reason)
	return true


func _log(delta: int, reason: String) -> void:
	ledger.append("%+d %s" % [delta, reason])
	if ledger.size() > LEDGER_KEEP:
		ledger.pop_front()
	points_changed.emit(delta, reason)


## Permanent effect of a remedy until death.
func apply_remedy(remedy_id: String) -> void:
	if remedies.has(remedy_id):
		return
	remedies.append(remedy_id)
	match remedy_id:
		"tonique":
			max_health = Economy.TONIQUE_HEALTH
			health = max_health
		"cafe":
			for weapon in weapons:
				weapon.reload_scale = Economy.CAFE_RELOAD
		"sel":
			regen_delay = Economy.SEL_REGEN_DELAY
			regen_rate = Economy.SEL_REGEN_RATE
			sprint_speed = Economy.SEL_SPRINT
		"lambig":
			max_weapons = Economy.LAMBIG_WEAPONS


func owns(id: String) -> bool:
	return weapons.any(func(w: WeaponState) -> bool: return w.data.id == id)


## Wall racks and the sea chest: a new weapon goes in a free hand, or
## replaces the one held; an owned weapon gets its ammunition back.
func give_weapon(id: String) -> void:
	if not arsenal.has(id):
		return
	for weapon in weapons:
		if weapon.data.id == id:
			weapon.ammo = weapon.data.mag
			weapon.reserve = weapon.data.reserve
			return
	var state := WeaponState.new(arsenal[id])
	viewmodel.set_upgraded(id, false)
	if remedies.has("cafe"):
		state.reload_scale = Economy.CAFE_RELOAD
	var index := weapons.size()
	if weapons.size() < max_weapons:
		weapons.append(state)
	else:
		index = current
		weapons[current] = state
	previous = current if current != index else previous
	current = index
	_switching = 0.35
	viewmodel.switch_to(id)
	inventory_changed.emit()
	weapon_changed.emit(state)


## Tide bench: the weapon held becomes its upgraded version, full of ammo.
func upgrade_current() -> bool:
	var weapon := weapons[current]
	if weapon.data.upgraded:
		return false
	weapon.data = weapon.data.upgraded_copy()
	weapon.ammo = weapon.data.mag
	weapon.reserve = weapon.data.reserve
	weapon.reloading = false
	viewmodel.set_upgraded(weapon.data.id, true)
	inventory_changed.emit()
	weapon_changed.emit(weapon)
	return true


func switch_to(index: int) -> void:
	if index == current or index < 0 or index >= weapons.size() or _switching > 0.0:
		return
	previous = current
	current = index
	_switching = 0.35
	viewmodel.switch_to(weapons[current].data.id)
	weapon_changed.emit(weapons[current])


func take_damage(amount: float, from: Vector3) -> void:
	if not alive or _spared > 0.0:
		return
	health -= amount
	_since_hurt = 0.0
	_shake = 0.25
	_play("hurt")
	hurt.emit(amount, from)
	if health <= 0.0 and remedies.has("rhum"):
		# Rhum de l'Écluse: back on your feet once, then it must be bought again.
		remedies.erase("rhum")
		health = max_health * 0.6
		_spared = 2.5
		second_chance.emit("rhum")
		return
	if health <= 0.0 and blessed and blessing_ready:
		# The last sacrament of the sea: once a round, it comes back.
		blessing_ready = false
		health = max_health * 0.6
		_spared = 2.5
		second_chance.emit("absents")
		return
	if health <= 0.0:
		health = 0.0
		alive = false
		died.emit()


func _physics_process(delta: float) -> void:
	_since_hurt += delta
	_spared = maxf(_spared - delta, 0.0)
	if alive and _since_hurt > regen_delay:
		health = minf(health + regen_rate * delta, max_health)
	var wish := Vector2.ZERO
	var sprinting := false
	if alive and input_enabled:
		_pad_look(delta)
		wish = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		sprinting = Input.is_action_pressed("sprint") and wish.y < 0.0 and not aiming
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var speed := (sprint_speed if sprinting else WALK) * (0.6 if aiming else 1.0) * speed_scale
	var direction := (Basis(Vector3.UP, _yaw) * Vector3(wish.x, 0, wish.y)).limit_length(1.0)
	var accel := 12.0 if is_on_floor() else 3.0
	velocity.x = move_toward(velocity.x, direction.x * speed, accel * speed * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, accel * speed * delta)
	move_and_slide()
	var moving := Vector2(velocity.x, velocity.z).length() > 0.5 and is_on_floor()
	_update_weapon(delta, moving, sprinting)
	_update_view(delta, moving, sprinting)


func _update_weapon(delta: float, moving: bool, sprinting: bool) -> void:
	var weapon := weapons[current]
	var trigger := alive and input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
		and Input.is_action_pressed("fire") and _switching <= 0.0 and not sprinting and not viewmodel.is_hammering()
	var pressed := trigger and not _trigger_was
	_trigger_was = trigger
	aiming = alive and input_enabled and Input.is_action_pressed("aim") and not sprinting
	aim_blend = move_toward(aim_blend, 1.0 if aiming else 0.0, delta * 6.0)
	_switching = maxf(_switching - delta, 0.0)
	var was_reloading := weapon.reloading
	var empty_click := pressed and weapon.ammo == 0
	var shots := weapon.update(delta, trigger, pressed)
	if weapon.reloading and not was_reloading and not empty_click:
		_reload_sounds(weapon.reload_time())
		viewmodel.play_reload(weapon.reload_time())
	if empty_click and shots == 0 and not weapon.reloading:
		_play("dry")
	for i in shots:
		_fire_one(weapon, moving)
	for other in weapons:
		if other != weapon:
			other.update(delta, false, false)


func _fire_one(weapon: WeaponState, moving: bool) -> void:
	var pitch := 1.12 if weapon.data.id == "smg" else 1.0
	_play(weapon.data.id, pitch * _rng.randf_range(0.94, 1.06))
	viewmodel.kick(weapon.data.kick, weapon.ammo == 0)
	var spread_deg := weapon.spread(aim_blend > 0.5, moving)
	var offset := WeaponState.sample_disc(_rng, deg_to_rad(spread_deg))
	var basis := camera.global_transform.basis
	var aim := (-basis.z + basis.x * offset.x + basis.y * offset.y).normalized()
	# Each Drowned hit by this shot: [headshot, alive before the shot].
	var struck := {}
	for pellet in weapon.data.pellets:
		var dir := aim
		if weapon.data.pellets > 1:
			var cone := WeaponState.sample_disc(_rng, deg_to_rad(weapon.data.pellet_spread))
			dir = (aim + basis.x * cone.x + basis.y * cone.y).normalized()
		_trace(weapon, dir, struck, pellet < 3)
	# One reward, one kill count and one hit sound per Drowned per shot, so a
	# shotgun does not farm points pellet by pellet.
	for drowned: Drowned in struck:
		var info: Array = struck[drowned]
		var headshot: bool = info[0]
		var killed: bool = info[1] and drowned.dead
		if killed:
			kills += 1
			headshots += 1 if headshot else 0
		earn(Economy.reward(killed, headshot) * point_scale, "head" if headshot else ("kill" if killed else "hit"))
		_play("head" if headshot else "hit")
		shot_hit.emit(headshot, killed)


func _trace(weapon: WeaponState, dir: Vector3, struck: Dictionary, tracer: bool) -> void:
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * weapon.data.weapon_range, 1 | 4, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end: Vector3 = hit["position"] if not hit.is_empty() else origin + dir * weapon.data.weapon_range
	if tracer:
		Effects.tracer(_fx_root(), viewmodel.muzzle_position(), end)
	if hit.is_empty():
		return
	var collider: Object = hit["collider"]
	if collider is Drowned:
		var drowned := collider as Drowned
		var headshot: bool = int(hit["shape"]) == Drowned.HEAD_SHAPE
		if not struck.has(drowned):
			struck[drowned] = [false, not drowned.dead]
		if headshot:
			struck[drowned][0] = true
		var amount := weapon.data.damage_at(origin.distance_to(end)) * (weapon.data.head if headshot else 1.0)
		drowned.take_hit(amount, headshot, dir)
		Effects.flesh(_fx_root(), end, hit["normal"])
	else:
		Effects.impact(_fx_root(), end, hit["normal"])
		if collider.has_method("shot"):
			collider.call("shot")


## Effects live in the scene root (or the parent when loaded by a test).
func _fx_root() -> Node:
	var scene := get_tree().current_scene
	return scene if scene != null else get_parent()


func _update_view(delta: float, moving: bool, sprinting: bool) -> void:
	var weapon := weapons[current]
	rotation.y = _yaw
	var recoil := weapon.recoil
	head.rotation.x = _pitch + deg_to_rad(recoil.x)
	head.rotation.y = deg_to_rad(recoil.y)
	if moving:
		_bob += delta * (11.0 if sprinting else 8.0)
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.32 if sprinting else 0.45
			_play("step", _rng.randf_range(0.93, 1.05), -9.0)
	var bob_amount := 0.0 if not moving else (0.012 if aim_blend > 0.5 else 0.035)
	if reduced_motion:
		bob_amount *= 0.25
		_shake = 0.0
	head.position.y = 1.62 + sin(_bob) * bob_amount
	_shake = maxf(_shake - delta, 0.0)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.05
	camera.v_offset = randf_range(-1, 1) * _shake * 0.05
	var ads_v := _vertical_fov(weapon.data.ads_fov)
	camera.fov = lerpf(_vertical_fov(hip_fov), ads_v, aim_blend) + (4.0 if sprinting and not reduced_motion else 0.0)
	viewmodel.update_pose(delta, aim_blend, moving, sprinting, _bob, wall_block())


## How much a wall right ahead crowds the weapon (0 = free, 1 = against
## it): the viewmodel tucks back instead of poking through.
func wall_block() -> float:
	var origin := camera.global_position
	var forward := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * Viewmodel.TUCK_RANGE, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	var distance := origin.distance_to(hit["position"])
	return clampf(1.0 - (distance - 0.25) / (Viewmodel.TUCK_RANGE - 0.25), 0.0, 1.0)


func update_fov() -> void:
	camera.fov = _vertical_fov(hip_fov)


## Right stick: a squared response curve (fine aim near the centre, fast
## turns at full tilt), slowed while aiming like the mouse.
func _pad_look(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick == Vector2.ZERO:
		return
	var curve := stick * stick.length()
	var scale := lerpf(1.0, WeaponState.ads_sensitivity_ratio(hip_fov, weapons[current].data.ads_fov), aim_blend)
	var speed := deg_to_rad(PAD_LOOK) * pad_sensitivity * scale * delta
	_yaw -= curve.x * speed
	_pitch = clampf(_pitch - curve.y * speed * 0.75, deg_to_rad(-89), deg_to_rad(89))


## Horizontal FOV setting -> Camera3D vertical FOV at the current aspect.
func _vertical_fov(horizontal: float) -> float:
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(horizontal) / 2.0) / aspect))


## A click as the magazine is released, the slide or bolt racked once the
## new one is seated (in step with the hand in Viewmodel.play_reload).
func _reload_sounds(duration: float) -> void:
	_play("dry", 0.8, -8.0)
	get_tree().create_timer(duration * 0.7, false).timeout.connect(func() -> void:
		if alive:
			_play("reload"))


func _play(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var player := _audio[_audio_next]
	_audio_next = (_audio_next + 1) % _audio.size()
	player.stream = Sfx.get_stream(sound)
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()
