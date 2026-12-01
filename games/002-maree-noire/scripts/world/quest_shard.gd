class_name QuestShard
extends StaticBody3D
## A shard of the lighthouse lens: a cold glint of glass. Some can be shot
## down from where they are stuck; once on the ground, [E] picks it up.

signal shot_down(shard: QuestShard)

const REACH := 1.8

var id := ""
## Where it lands when shot down (null: it can be picked up where it is).
var fall_to: Variant = null
var _glint := OmniLight3D.new()


func setup(shard_id: String) -> void:
	id = shard_id
	collision_layer = StationArena.LAYER_WORLD
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	shape.shape = sphere
	add_child(shape)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.95, 1.0, 0.7)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic_specular = 1.0
	glass.roughness = 0.02
	glass.emission_enabled = true
	glass.emission = Color(0.6, 0.85, 1.0)
	glass.emission_energy_multiplier = 1.5
	var piece := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.16, 0.22, 0.05)
	piece.mesh = prism
	piece.material_override = glass
	piece.rotation = Vector3(0.3, 0.6, 0.4)
	add_child(piece)
	_glint.light_color = Color(0.7, 0.9, 1.0)
	_glint.light_energy = 0.8
	_glint.omni_range = 1.6
	add_child(_glint)


func _process(delta: float) -> void:
	rotate_y(delta * 0.8)
	_glint.light_energy = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.004)


## Hit by a bullet: drops to the ground where it can be picked up.
func shot() -> void:
	if fall_to == null:
		return
	var target: Vector3 = fall_to
	fall_to = null
	var tween := create_tween()
	tween.tween_property(self, "global_position", target, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	shot_down.emit(self)


func can_pick(at: Vector3) -> bool:
	return fall_to == null and Vector2(at.x - global_position.x, at.z - global_position.z).length() < REACH \
		and absf(at.y - global_position.y) < 2.0
