class_name Lighthouse
extends RefCounted
## The Kerlann light on its reef, north-east of the station (playtest 7:
## still a plain cylinder). A Breton granite tower of the 19th century:
## a plinth on the rocks, a tapering shaft with small windows, a corbelled
## gallery with its railing, the glazed lantern room with its mullions,
## a dome with a vent ball, and the keeper's house at the foot. Scenery
## only (out of reach): no collision. The lamp itself (beam, glowing bulb)
## is added by StationArena so the quest can turn it red.

const AT := Vector3(34.0, 0.0, -48.0)
const BASE_Y := -0.6
const SHAFT_H := 20.0
## Centre of the lantern room (plinth top + shaft + gallery + half the glazing).
## The keeper's house, north-west of the tower on the rock terrace.
const HOUSE := Vector3(-7.0, 0.0, -4.1)
const HOUSE_SIZE := Vector3(4.0, 3.0, 3.0)
const LAMP_Y := BASE_Y + 2.4 + SHAFT_H + 2.4


static func build(arena: StationArena) -> void:
	var granite: Material = arena._mats["wall"]
	var dark: Material = arena._mats["metal"]
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.12, 0.14, 0.13)
	paint.roughness = 0.55
	paint.metallic = 0.5
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.8, 0.78, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	# Plinth on the reef, then the tapering shaft.
	_cyl(arena, 3.6, 3.9, 2.4, AT + Vector3(0, BASE_Y + 1.2, 0), granite, 24)
	var shaft_bottom := BASE_Y + 2.4
	_cyl(arena, 2.1, 2.9, SHAFT_H, AT + Vector3(0, shaft_bottom + SHAFT_H / 2.0, 0), granite, 28)
	# Small windows climbing the shaft on the station side.
	for k in 5:
		var y := shaft_bottom + 3.0 + k * 3.4
		var t := (y - shaft_bottom) / SHAFT_H
		var radius := lerpf(2.9, 2.1, t)
		var angle := PI * 0.75 + k * 0.5
		var dir := Vector3(sin(angle), 0, cos(angle))
		var window := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.45, 0.8, 0.12)
		window.mesh = box
		window.material_override = paint
		window.position = AT + dir * (radius - 0.02) + Vector3(0, y, 0)
		window.rotation.y = angle
		arena.add_child(window)
	# Corbelled gallery: a stepped stone ring, then the railing.
	var top := shaft_bottom + SHAFT_H
	_cyl(arena, 2.4, 2.1, 0.5, AT + Vector3(0, top - 0.25, 0), granite, 28)
	_cyl(arena, 2.9, 2.6, 0.4, AT + Vector3(0, top + 0.2, 0), granite, 28)
	var rail := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 2.78
	ring.outer_radius = 2.84
	ring.rings = 32
	rail.mesh = ring
	rail.material_override = paint
	rail.position = AT + Vector3(0, top + 1.4, 0)
	arena.add_child(rail)
	for k in 20:
		var angle := TAU * k / 20.0
		var post := MeshInstance3D.new()
		var bar := BoxMesh.new()
		bar.size = Vector3(0.05, 1.0, 0.05)
		post.mesh = bar
		post.material_override = paint
		post.position = AT + Vector3(sin(angle) * 2.8, top + 0.9, cos(angle) * 2.8)
		arena.add_child(post)
	# Lantern room: low wall, glazing with mullions, dome, vent ball.
	_cyl(arena, 1.65, 1.65, 0.8, AT + Vector3(0, top + 0.8, 0), paint, 16)
	_cyl(arena, 1.55, 1.55, 2.4, AT + Vector3(0, top + 2.4, 0), glass, 16)
	for k in 8:
		var angle := TAU * k / 8.0
		var mullion := MeshInstance3D.new()
		var bar := BoxMesh.new()
		bar.size = Vector3(0.07, 2.4, 0.07)
		mullion.mesh = bar
		mullion.material_override = paint
		mullion.position = AT + Vector3(sin(angle) * 1.56, top + 2.4, cos(angle) * 1.56)
		arena.add_child(mullion)
	var dome := MeshInstance3D.new()
	var half := SphereMesh.new()
	half.radius = 1.75
	half.height = 1.75
	half.is_hemisphere = true
	dome.mesh = half
	dome.material_override = paint
	dome.position = AT + Vector3(0, top + 3.6, 0)
	arena.add_child(dome)
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.56
	ball.mesh = sphere
	ball.material_override = paint
	ball.position = AT + Vector3(0, top + 5.55, 0)
	arena.add_child(ball)
	_cyl(arena, 0.03, 0.03, 1.4, AT + Vector3(0, top + 6.4, 0), dark, 6)
	# The keeper's house at the foot, on the station side.
	var house := AT + HOUSE
	_box(arena, HOUSE_SIZE, house + Vector3(0, HOUSE_SIZE.y / 2.0, 0), granite)
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(HOUSE_SIZE.z + 0.3, 1.4, HOUSE_SIZE.x + 0.3)
	roof.mesh = prism
	roof.material_override = paint
	roof.position = house + Vector3(0, HOUSE_SIZE.y + 0.7, 0)
	roof.rotation.y = PI / 2.0
	arena.add_child(roof)
	_box(arena, Vector3(0.5, 1.0, 0.5), house + Vector3(1.3, HOUSE_SIZE.y + 1.2, -0.6), granite)
	# Door and windows on the south front, towards the causeway.
	_box(arena, Vector3(0.9, 2.0, 0.08), house + Vector3(-0.4, 1.0, HOUSE_SIZE.z / 2.0 + 0.02), paint)
	_box(arena, Vector3(0.7, 0.8, 0.08), house + Vector3(1.2, 1.7, HOUSE_SIZE.z / 2.0 + 0.02), paint)


static func _cyl(arena: StationArena, top: float, bottom: float, height: float, at: Vector3, mat: Material, segments: int) -> void:
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top
	cyl.bottom_radius = bottom
	cyl.height = height
	cyl.radial_segments = segments
	mesh.mesh = cyl
	mesh.material_override = mat
	mesh.position = at
	arena.add_child(mesh)


static func _box(arena: StationArena, size: Vector3, at: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = at
	arena.add_child(mesh)
