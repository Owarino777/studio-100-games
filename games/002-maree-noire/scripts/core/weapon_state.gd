class_name WeaponState
extends RefCounted
## Runtime state of one weapon: ammo, reload, scheduled fire clock, recoil
## offset and spread bloom. No nodes, so it is testable at any frame rate.

const IDLE_BEFORE_RECOVERY := 0.08
const BLOOM_DECAY := 6.0

var data: WeaponData
var ammo := 0
var reserve := 0
var reloading := false
var reload_left := 0.0
## Below 1 when a remedy speeds reloads up (Café de Quart).
var reload_scale := 1.0
## Recoil offset in degrees (x = pitch up, y = yaw); decays to zero, never
## written into the player's look angles.
var recoil := Vector2.ZERO
var bloom := 0.0
var shots_fired := 0

var _time := 0.0
var _next_shot := 0.0
var _since_shot := 99.0
var _pattern_index := 0


func _init(weapon: WeaponData) -> void:
	data = weapon
	ammo = weapon.mag
	reserve = weapon.reserve


func reload_time() -> float:
	return data.reload * reload_scale


func can_reload() -> bool:
	return not reloading and ammo < data.mag and reserve > 0


func start_reload() -> bool:
	if not can_reload():
		return false
	reloading = true
	reload_left = reload_time()
	return true


## Advances time. Returns how many shots leave the barrel this frame.
## `pressed` is the trigger edge (semi-auto); `held` is the trigger state.
func update(dt: float, held: bool, pressed: bool) -> int:
	_time += dt
	_since_shot += dt
	var shots := 0
	if reloading:
		reload_left -= dt
		if reload_left <= 0.0:
			var take := mini(data.mag - ammo, reserve)
			ammo += take
			reserve -= take
			reloading = false
	elif ammo > 0 and (held if data.auto else pressed):
		var interval := 1.0 / data.rate
		# Idle gap: do not bank shots, but never reset a running clock to "now".
		if _next_shot < _time - interval:
			_next_shot = _time - dt
		var budget := 1 if not data.auto else 1000
		while _next_shot <= _time and ammo > 0 and shots < budget:
			ammo -= 1
			shots += 1
			_next_shot += interval
			_on_shot()
	if shots == 0 and _since_shot > IDLE_BEFORE_RECOVERY:
		recoil = recoil.move_toward(Vector2.ZERO, data.recoil_recovery * dt)
		_pattern_index = 0 if recoil == Vector2.ZERO else _pattern_index
	bloom = move_toward(bloom, 0.0, BLOOM_DECAY * dt * (0.0 if _since_shot < 0.12 else 1.0))
	if ammo == 0 and not reloading and reserve > 0 and _since_shot > 0.25:
		start_reload()
	return shots


## Cone half-angle in degrees for the next shot.
func spread(aiming: bool, moving: bool) -> float:
	var base := data.spread_ads if aiming else data.spread_hip
	if moving:
		base += data.spread_move * (0.35 if aiming else 1.0)
	return minf(base + bloom, data.spread_max)


## Uniform direction offset inside a cone: sample a disc, not a square.
static func sample_disc(rng: RandomNumberGenerator, radius: float) -> Vector2:
	var r := radius * sqrt(rng.randf())
	return Vector2.from_angle(rng.randf() * TAU) * r


## Look sensitivity multiplier when zoomed (same FOV axis for both).
static func ads_sensitivity_ratio(hip_fov: float, ads_fov: float) -> float:
	return tan(deg_to_rad(ads_fov) / 2.0) / tan(deg_to_rad(hip_fov) / 2.0)


func _on_shot() -> void:
	shots_fired += 1
	_since_shot = 0.0
	var step: Vector2 = data.recoil[_pattern_index % data.recoil.size()]
	recoil += step
	_pattern_index += 1
	bloom = minf(bloom + data.spread_per_shot, data.spread_max)
