class_name Drizzle
extends Node3D
## Breton drizzle (le crachin) on fog nights: drops falling slantwise with the
## sea wind around the camera, stopped by roofs (a height field of the scene
## seen from above, so the lab, the huts and the lighthouse stay dry), a real
## rain recording that dims under cover, and outdoor ground that turns glossy
## as it soaks (with screen-space reflections, the lamps shine in it).
## Visual only: the rules (RoundRules.is_fog_night) do not change.

## Box of falling drops around the camera.
const AREA := Vector3(30.0, 16.0, 30.0)
const FALL_SPEED := 9.0
## From the sea (east), slightly from the north.
const WIND := Vector3(-1.8, 0.0, 0.7)
## Drops per quality preset (Basse to Ultra).
const AMOUNTS: Array[int] = [1200, 2600, 4500, 6500]
## Roughness factor of soaked ground (1.0 is dry).
const WET_ROUGHNESS := 0.3
## Wet ground is darker (water fills the pores).
const WET_DARKEN := 0.72
const SOAK_TIME := 25.0
const RAIN_DB := -9.0
const COVERED_DB := -9.0

var particles := GPUParticles3D.new()
var collision := GPUParticlesCollisionHeightField3D.new()
var sound := AudioStreamPlayer.new()
## What the drops follow (the player's camera).
var follow: Node3D
## 0 dry to 1 full drizzle; eases towards the target.
var strength := 0.0
var raining := false
var covered := false
var _wet: Array[StandardMaterial3D] = []
var _dry_albedo: Array[Color] = []
var _wetness := 0.0
var _cover_check := 0.0


func _ready() -> void:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(AREA.x / 2.0, 0.5, AREA.z / 2.0)
	process.direction = (Vector3.DOWN * FALL_SPEED + WIND).normalized()
	process.spread = 4.0
	process.initial_velocity_min = FALL_SPEED * 0.85
	process.initial_velocity_max = FALL_SPEED * 1.1
	process.gravity = Vector3.ZERO
	# Each drop stretched along its fall.
	process.particle_flag_align_y = true
	process.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	process.collision_use_scale = true
	particles.process_material = process
	var drop := BoxMesh.new()
	drop.size = Vector3(0.007, 0.36, 0.007)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.66, 0.72, 0.8, 0.2)
	mat.roughness = 0.15
	# A faint glow of their own so drops read away from the lamps too.
	mat.emission_enabled = true
	mat.emission = Color(0.05, 0.06, 0.075)
	drop.material = mat
	particles.draw_pass_1 = drop
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.lifetime = AREA.y / FALL_SPEED
	particles.preprocess = particles.lifetime
	particles.local_coords = false
	particles.fixed_fps = 0
	particles.visibility_aabb = AABB(Vector3(-AREA.x, -AREA.y * 1.5, -AREA.z), AREA * 2.0 + Vector3(0, AREA.y, 0))
	particles.emitting = false
	add_child(particles)
	collision.size = Vector3(AREA.x + 12.0, 44.0, AREA.z + 12.0)
	collision.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	collision.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	collision.follow_camera_enabled = true
	# The player's own arms and weapon are not a roof.
	collision.cull_mask = 0xFFFFF & ~(1 << (Viewmodel.LAYER_VIEWMODEL - 1))
	add_child(collision)
	sound.stream = Sfx.get_stream("rain")
	sound.volume_db = -60.0
	add_child(sound)


## Outdoor materials that soak (their roughness is scaled down).
func soak(materials: Array) -> void:
	for m: Variant in materials:
		if m is StandardMaterial3D and not _wet.has(m):
			_wet.append(m)
			_dry_albedo.append((m as StandardMaterial3D).albedo_color)


func set_quality(level: int) -> void:
	particles.amount = AMOUNTS[clampi(level, 0, AMOUNTS.size() - 1)]


func set_raining(on: bool) -> void:
	raining = on
	if on:
		particles.emitting = true
		if not sound.playing:
			sound.play()


func _process(delta: float) -> void:
	strength = move_toward(strength, 1.0 if raining else 0.0, delta / 6.0)
	_wetness = move_toward(_wetness, 1.0 if raining else 0.0, delta / SOAK_TIME)
	for i in _wet.size():
		_wet[i].roughness = lerpf(1.0, WET_ROUGHNESS, _wetness)
		_wet[i].albedo_color = _dry_albedo[i] * Color(1, 1, 1).lerp(Color(WET_DARKEN, WET_DARKEN, WET_DARKEN), _wetness)
	particles.amount_ratio = strength
	if strength <= 0.0:
		particles.emitting = false
		sound.stop()
		return
	if follow != null:
		# Upwind and above, so the drops cross the view as they fall.
		var drift := WIND * particles.lifetime * 0.5
		particles.global_position = follow.global_position + Vector3(-drift.x, AREA.y * 0.6, -drift.z)
		_cover_check -= delta
		if _cover_check <= 0.0:
			_cover_check = 0.4
			covered = is_covered(follow.global_position)
	var target_db := RAIN_DB + linear_to_db(maxf(strength, 0.001)) + (COVERED_DB if covered else 0.0)
	sound.volume_db = move_toward(sound.volume_db, target_db, delta * 20.0)


## A roof (any world geometry) straight above.
func is_covered(at: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at + Vector3(0, 40.0, 0), StationArena.LAYER_WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
