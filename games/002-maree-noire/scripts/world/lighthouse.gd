class_name Lighthouse
extends RefCounted
## The Kerlann light on its rock terrace (zone 5), a Breton granite tower of
## the 19th century that one climbs: a door in the plinth, a stone spiral
## stair round a central newel with small windows and oil lamps on the way
## up, then the lantern room (the lens on its brass pedestal, a landing,
## a rail over the stairwell) and the gallery outside, behind a railing.
## The walls are generated (tubes with the door cut out) so the inside and
## the outside are both real. Walkable stone is one concave collider: a
## smooth helical ramp under the treads (as the basin's stairs) and the
## landing. The beam and the bulb are StationArena's (the quest drives them).

const AT := Vector3(34.0, 0.0, -48.0)
const BASE_Y := -0.6
const PLINTH_TOP := 2.6
const PLINTH_R := 3.9
const PLINTH_R_TOP := 3.6
const SHAFT_TOP := 20.6
const SHAFT_R := 2.9
const SHAFT_R_TOP := 2.6
## Inside: the stairwell's wall and the newel the treads turn round
## (wide enough for the Drowned to follow: 2 m of tread).
const INNER_R := 2.3
const NEWEL_R := 0.3
## The lantern room's floor and the gallery outside, one level.
const GALLERY_Y := 21.0
const GALLERY_R := 4.5
const RAIL_R := 4.42
const LANTERN_R := 2.36
const GLAZING_Y := 21.8
const LANTERN_TOP := 24.2
const LAMP_Y := 22.7
## The door faces the causeway (north-west of the tower).
const DOOR_ANGLE := -0.96
const DOOR_HALF := 1.0
const DOOR_H := 2.3
## Spiral stair: 18 treads a turn, 20 cm each, 105 up to the lantern.
const TREAD := PI / 9.0
const RISE := 0.2
const TREADS := 105
const STAIR_START := DOOR_ANGLE + 0.61
## Treads lower than this are solid masonry down to the floor.
const SOLID_BELOW := 2.4
## The landing's arc at the top (the rest is the open stairwell).
const LANDING := 2.09
## The lens: brass pedestal and its glass rings.
const LENS_R := 0.5
## The keeper's house, north-west of the tower on the rock terrace.
const HOUSE := Vector3(-7.0, 0.0, -4.1)
const HOUSE_SIZE := Vector3(4.0, 3.0, 3.0)
## Its door, on the south front, 0.4 m west of the middle.
const DOOR_W := 0.9
const LANTERN_SEGMENTS := 16

var lens_material: StandardMaterial3D
var lantern_light: OmniLight3D
var lens_mounted := false
var keeper_door: MeshInstance3D


static func build(arena: StationArena) -> Lighthouse:
	var light := Lighthouse.new()
	var granite: Material = arena.mats["wall"]
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.12, 0.14, 0.13)
	paint.roughness = 0.55
	paint.metallic = 0.5
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.18, 0.22, 0.24, 0.07)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.62, 0.46, 0.2)
	brass.roughness = 0.35
	brass.metallic = 0.9
	_masonry(arena, granite)
	_stair(arena, granite)
	_door(arena)
	_windows(arena, paint)
	_lantern(arena, paint, glass, brass)
	light._lens(arena, brass)
	light.keeper_door = _house(arena, granite, paint)
	_colliders(arena)
	light._lights(arena)
	return light


## Stair end and lantern door, as angles round the tower.
static func stair_end() -> float:
	return STAIR_START + TREADS * TREAD


static func lantern_door() -> float:
	return stair_end() + LANDING / 2.0


## Height of the walkable ramp under the treads at angle `a` on the climb.
static func ramp_y(a: float) -> float:
	return clampf(RISE * 0.5 + RISE * (a - STAIR_START) / TREAD, 0.0, GALLERY_Y)


## Standing in the lantern room or on its gallery.
static func is_up(at: Vector3) -> bool:
	return at.y > GALLERY_Y - 0.5 and Vector2(at.x - AT.x, at.z - AT.z).length() < GALLERY_R


static func in_lantern(at: Vector3) -> bool:
	return at.y > GALLERY_Y - 0.5 and Vector2(at.x - AT.x, at.z - AT.z).length() < INNER_R + 0.2


static func at_lens(at: Vector3) -> bool:
	return in_lantern(at) and Vector2(at.x - AT.x, at.z - AT.z).length() < 1.9


## During the final, Drowned climb the outside of the tower and come over
## the railing: on the gallery, on the far side from the player.
static func climb_spawn(player_at: Vector3) -> Vector3:
	var player_angle := atan2(player_at.x - AT.x, player_at.z - AT.z)
	var best := 0.0
	var best_gap := -1.0
	for k in 6:
		var a := TAU * k / 6.0
		var gap := absf(wrapf(a - player_angle, -PI, PI))
		if gap > best_gap:
			best_gap = gap
			best = a
	return _p(best, (LANTERN_R + RAIL_R) / 2.0, GALLERY_Y + 0.1)


## The spare lens is up: the glass catches the light.
func mount_lens() -> void:
	lens_mounted = true
	lens_material.emission_enabled = true
	lens_material.emission = Color(0.75, 0.95, 1.0)
	lens_material.emission_energy_multiplier = 1.6
	lantern_light.light_energy = 2.4
	lantern_light.light_color = Color(0.85, 0.95, 1.0)


# ---------------------------------------------------------------- shapes

static func _dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, cos(a))


static func _p(a: float, r: float, y: float) -> Vector3:
	return AT + Vector3(sin(a) * r, y, cos(a) * r)


## A quad p0-p1-p2-p3 (in order round it) with per-corner normals; wound
## so it faces its normals (Godot's front faces wind clockwise).
static func _quad(st: SurfaceTool, p: Array, n: Array) -> void:
	var face: Vector3 = ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3))
	var order := [0, 2, 1, 0, 3, 2]
	if face.dot((n[0] as Vector3) + (n[1] as Vector3) + (n[2] as Vector3) + (n[3] as Vector3)) < 0.0:
		order = [0, 1, 2, 0, 2, 3]
	for i: int in order:
		st.set_normal(n[i])
		st.add_vertex(p[i])


static func _flat(st: SurfaceTool, p: Array, normal: Vector3) -> void:
	_quad(st, p, [normal, normal, normal, normal])


## Angles round the tower from the far side, with extra cut edges.
static func _angles(segments: int, extra: Array) -> Array:
	var list := []
	for k in segments + 1:
		list.append(DOOR_ANGLE - PI + TAU * k / segments)
	for a: float in extra:
		list.append(a)
	list.sort()
	return list


## A conical wall from (r0 at y0) to (r1 at y1), outward or inward, with
## the door's patch left open where `cut` says so.
static func _tube(st: SurfaceTool, r0: float, r1: float, y0: float, y1: float, angles: Array, rows: Array, inward: bool, cut: Callable) -> void:
	var slope := (r0 - r1) / (y1 - y0)
	for i in angles.size() - 1:
		var a0: float = angles[i]
		var a1: float = angles[i + 1]
		if a1 - a0 < 0.0001:
			continue
		for j in rows.size() - 1:
			var ya: float = rows[j]
			var yb: float = rows[j + 1]
			if cut.is_valid() and cut.call((a0 + a1) / 2.0, (ya + yb) / 2.0):
				continue
			var ra := lerpf(r0, r1, (ya - y0) / (y1 - y0))
			var rb := lerpf(r0, r1, (yb - y0) / (y1 - y0))
			var normals := []
			for a: float in [a0, a1, a1, a0]:
				var normal := Vector3(sin(a), slope, cos(a)).normalized()
				normals.append(-normal if inward else normal)
			_quad(st, [_p(a0, ra, ya), _p(a1, ra, ya), _p(a1, rb, yb), _p(a0, rb, yb)], normals)


## A flat ring sector at height y, facing up or down.
static func _annulus(st: SurfaceTool, ri: float, ro: float, y: float, a0: float, a1: float, segments: int, up: bool) -> void:
	for k in segments:
		var b0 := lerpf(a0, a1, float(k) / segments)
		var b1 := lerpf(a0, a1, float(k + 1) / segments)
		_flat(st, [_p(b0, ri, y), _p(b1, ri, y), _p(b1, ro, y), _p(b0, ro, y)], Vector3.UP if up else Vector3.DOWN)


static func _mesh(arena: StationArena, st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = mat
	arena.add_child(instance)
	return instance


static func _new_surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _door_cut(r: float) -> Callable:
	var half := DOOR_HALF / r
	return func(a: float, y: float) -> bool:
		return y < DOOR_H and absf(wrapf(a - DOOR_ANGLE, -PI, PI)) < half


# ---------------------------------------------------------------- building

## Plinth, shaft, corbelled gallery, all hollow: the outside and the inside
## of the same granite.
static func _masonry(arena: StationArena, granite: Material) -> void:
	var st := _new_surface()
	var plinth_mid := (PLINTH_R + PLINTH_R_TOP) / 2.0
	var half_out := DOOR_HALF / plinth_mid
	_tube(st, PLINTH_R, PLINTH_R_TOP, BASE_Y, PLINTH_TOP, _angles(48, [DOOR_ANGLE - half_out, DOOR_ANGLE + half_out]),
			[BASE_Y, DOOR_H, PLINTH_TOP], false, _door_cut(plinth_mid))
	_annulus(st, SHAFT_R - 0.05, PLINTH_R_TOP, PLINTH_TOP, DOOR_ANGLE - PI, DOOR_ANGLE + PI, 48, true)
	_tube(st, SHAFT_R, SHAFT_R_TOP, PLINTH_TOP, SHAFT_TOP, _angles(40, []), [PLINTH_TOP, SHAFT_TOP], false, Callable())
	# The corbel flares out under the gallery.
	_tube(st, SHAFT_R_TOP, GALLERY_R, SHAFT_TOP - 1.4, SHAFT_TOP, _angles(40, []), [SHAFT_TOP - 1.4, SHAFT_TOP], false, Callable())
	_tube(st, GALLERY_R, GALLERY_R, SHAFT_TOP, GALLERY_Y, _angles(40, []), [SHAFT_TOP, GALLERY_Y], false, Callable())
	_annulus(st, INNER_R, GALLERY_R, GALLERY_Y, DOOR_ANGLE - PI, DOOR_ANGLE + PI, 40, true)
	# The stairwell's wall, seen from the stair.
	var half_in := DOOR_HALF / INNER_R
	_tube(st, INNER_R, INNER_R, 0.0, GALLERY_Y, _angles(40, [DOOR_ANGLE - half_in, DOOR_ANGLE + half_in]),
			[0.0, DOOR_H, GALLERY_Y], true, _door_cut(INNER_R))
	_mesh(arena, st, granite)
	# The newel the treads turn round.
	var newel := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = NEWEL_R
	cylinder.bottom_radius = NEWEL_R
	cylinder.height = GALLERY_Y
	cylinder.radial_segments = 16
	newel.mesh = cylinder
	newel.material_override = granite
	newel.position = AT + Vector3(0, GALLERY_Y / 2.0, 0)
	arena.add_child(newel)


## 105 stone treads round the newel, solid at the foot, then the landing.
static func _stair(arena: StationArena, granite: Material) -> void:
	var st := _new_surface()
	for k in TREADS:
		var a0 := STAIR_START + k * TREAD
		var a1 := a0 + TREAD
		var top := RISE * (k + 1)
		var bottom := 0.0 if top <= SOLID_BELOW else top - 0.25
		_annulus(st, NEWEL_R, INNER_R, top, a0, a1, 3, true)
		if bottom > 0.0:
			_annulus(st, NEWEL_R, INNER_R, bottom, a0, a1, 3, false)
		# The riser in front, the back edge behind.
		var front := -Vector3(cos(a0), 0, -sin(a0))
		_flat(st, [_p(a0, NEWEL_R, bottom), _p(a0, INNER_R, bottom), _p(a0, INNER_R, top), _p(a0, NEWEL_R, top)], front)
		if bottom > 0.0:
			var back := Vector3(cos(a1), 0, -sin(a1))
			_flat(st, [_p(a1, NEWEL_R, bottom), _p(a1, INNER_R, bottom), _p(a1, INNER_R, top), _p(a1, NEWEL_R, top)], back)
	# The landing under the lantern: a stone slab over part of the well.
	var end := stair_end()
	_annulus(st, NEWEL_R, INNER_R, GALLERY_Y, end, end + LANDING, 10, true)
	_annulus(st, NEWEL_R, INNER_R, GALLERY_Y - 0.25, end, end + LANDING, 10, false)
	var edge := end + LANDING
	_flat(st, [_p(edge, NEWEL_R, GALLERY_Y - 0.25), _p(edge, INNER_R, GALLERY_Y - 0.25), _p(edge, INNER_R, GALLERY_Y), _p(edge, NEWEL_R, GALLERY_Y)],
			Vector3(cos(edge), 0, -sin(edge)))
	_mesh(arena, st, granite)
	# An iron rail where the landing drops into the stairwell.
	var rail_mid := (NEWEL_R + INNER_R) / 2.0
	for y: float in [GALLERY_Y + 0.5, GALLERY_Y + 1.0]:
		arena.box(Vector3(0.05, 0.05, INNER_R - NEWEL_R), _p(edge - 0.03, rail_mid, y), "metal", edge, false)
	for r: float in [NEWEL_R + 0.25, rail_mid, INNER_R - 0.2]:
		arena.box(Vector3(0.05, 1.0, 0.05), _p(edge - 0.03, r, GALLERY_Y + 0.5), "metal", 0.0, false)


## The door through the plinth: granite jambs, a lintel stone with the
## light's name, a weathered leaf swung open against the reveal.
static func _door(arena: StationArena) -> void:
	var dir := _dir(DOOR_ANGLE)
	var side := Vector3(cos(DOOR_ANGLE), 0, -sin(DOOR_ANGLE))
	# The passage's walls and ceiling, flush with both faces of the wall.
	var st := _new_surface()
	var inner := sqrt(INNER_R * INNER_R - DOOR_HALF * DOOR_HALF)
	var outer := sqrt(PLINTH_R_TOP * PLINTH_R_TOP - DOOR_HALF * DOOR_HALF) + 0.25
	for s: float in [-1.0, 1.0]:
		var at := side * s * DOOR_HALF
		_flat(st, [AT + dir * inner + at, AT + dir * outer + at, AT + dir * outer + at + Vector3(0, DOOR_H, 0), AT + dir * inner + at + Vector3(0, DOOR_H, 0)], -side * s)
	var up := Vector3(0, DOOR_H, 0)
	_flat(st, [AT + dir * inner - side * DOOR_HALF + up, AT + dir * outer - side * DOOR_HALF + up, AT + dir * outer + side * DOOR_HALF + up, AT + dir * inner + side * DOOR_HALF + up], Vector3.DOWN)
	_mesh(arena, st, arena.mats["wall"])
	# Lintel stone proud of the wall.
	arena.box(Vector3(DOOR_HALF * 2.0 + 0.6, 0.35, 0.3), AT + dir * 3.85 + Vector3(0, DOOR_H + 0.15, 0), "wall", DOOR_ANGLE, false)
	var leaf := MeshInstance3D.new()
	var plank := BoxMesh.new()
	plank.size = Vector3(1.75, DOOR_H - 0.1, 0.07)
	leaf.mesh = plank
	leaf.material_override = arena.mats["planks"]
	leaf.position = AT + dir * 2.95 + side * (DOOR_HALF - 0.05) + Vector3(0, DOOR_H / 2.0, 0)
	leaf.rotation.y = DOOR_ANGLE + PI / 2.0
	arena.add_child(leaf)
	var plate := Label3D.new()
	plate.text = "KERLANN\n1868"
	plate.font = UiTheme.STENCIL
	plate.font_size = 64
	plate.pixel_size = 0.004
	plate.modulate = Color(0.85, 0.82, 0.74, 0.85)
	plate.position = AT + dir * 4.02 + Vector3(0, DOOR_H + 0.15, 0)
	plate.rotation.y = DOOR_ANGLE
	arena.add_child(plate)


## Small windows up the climb, each above a tread: moonlight inside,
## dark glass in a painted frame outside.
static func _windows(arena: StationArena, paint: Material) -> void:
	var moon := StandardMaterial3D.new()
	moon.albedo_color = Color(0.05, 0.08, 0.12)
	moon.emission_enabled = true
	moon.emission = Color(0.35, 0.45, 0.62)
	moon.emission_energy_multiplier = 0.6
	for k: int in [14, 32, 50, 68, 86]:
		var a := STAIR_START + (k + 0.5) * TREAD
		var y := RISE * (k + 1) + 1.5
		var outer := lerpf(SHAFT_R, SHAFT_R_TOP, (y - PLINTH_TOP) / (SHAFT_TOP - PLINTH_TOP))
		arena.box(Vector3(0.5, 0.85, 0.12), _p(a, outer - 0.03, y), "metal", a, false)
		var pane := arena.box(Vector3(0.36, 0.7, 0.04), _p(a, outer + 0.01, y), "window", a, false) as MeshInstance3D
		pane.material_override = paint
		var inside := arena.box(Vector3(0.4, 0.75, 0.04), _p(a, INNER_R - 0.01, y), "window", a, false) as MeshInstance3D
		inside.material_override = moon
		# Deep embrasure: the sill and the reveal.
		arena.box(Vector3(0.56, 0.06, 0.3), _p(a, INNER_R - 0.05, y - 0.42), "wall", a, false)


## The lantern room: a low iron wall, glazing in sixteen panes, mullions,
## a door onto the gallery, the dome and its vent ball; the gallery's
## railing outside.
static func _lantern(arena: StationArena, paint: Material, glass: Material, brass: Material) -> void:
	var door := lantern_door()
	var step := TAU / LANTERN_SEGMENTS
	for k in LANTERN_SEGMENTS:
		var a := door + step * (k + 0.5)
		var chord := 2.0 * LANTERN_R * tan(step / 2.0) + 0.02
		var in_door := k == LANTERN_SEGMENTS - 1 or k == 0
		if not in_door:
			_part(arena, Vector3(chord, GLAZING_Y - GALLERY_Y, 0.1), _p(a, LANTERN_R, (GALLERY_Y + GLAZING_Y) / 2.0), a, paint)
			_part(arena, Vector3(chord, LANTERN_TOP - GLAZING_Y, 0.03), _p(a, LANTERN_R, (GLAZING_Y + LANTERN_TOP) / 2.0), a, glass)
		else:
			# Over the door: a transom pane.
			_part(arena, Vector3(chord, LANTERN_TOP - 23.3, 0.03), _p(a, LANTERN_R, (23.3 + LANTERN_TOP) / 2.0), a, glass)
		var edge := door + step * k
		if k != 0:
			_part(arena, Vector3(0.07, LANTERN_TOP - GALLERY_Y, 0.08), _p(edge, LANTERN_R + 0.02, (GALLERY_Y + LANTERN_TOP) / 2.0), edge, paint)
	_part(arena, Vector3(2.0 * LANTERN_R * sin(step) + 0.1, 0.1, 0.12), _p(door, LANTERN_R * cos(step), 23.25), door, paint)
	# Roof: a flat ring, the dome, the vent ball and its rod.
	_cylinder(arena, LANTERN_R + 0.25, LANTERN_R + 0.25, 0.15, Vector3(0, LANTERN_TOP + 0.075, 0), paint)
	var dome := MeshInstance3D.new()
	var half := SphereMesh.new()
	half.radius = LANTERN_R + 0.05
	half.height = LANTERN_R + 0.05
	half.is_hemisphere = true
	dome.mesh = half
	dome.material_override = paint
	dome.position = AT + Vector3(0, LANTERN_TOP + 0.15, 0)
	arena.add_child(dome)
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.56
	ball.mesh = sphere
	ball.material_override = brass
	ball.position = AT + Vector3(0, LANTERN_TOP + 0.15 + LANTERN_R + 0.3, 0)
	arena.add_child(ball)
	_cylinder(arena, 0.03, 0.03, 1.4, Vector3(0, LANTERN_TOP + LANTERN_R + 1.2, 0), paint)
	# Gallery railing: two rings on iron posts.
	for y: float in [GALLERY_Y + 0.55, GALLERY_Y + 1.1]:
		var rail := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = RAIL_R - 0.03
		ring.outer_radius = RAIL_R + 0.03
		ring.rings = 48
		rail.mesh = ring
		rail.material_override = paint
		rail.position = AT + Vector3(0, y, 0)
		arena.add_child(rail)
	for k in 28:
		var a := TAU * k / 28.0
		_part(arena, Vector3(0.05, 1.1, 0.05), _p(a, RAIL_R, GALLERY_Y + 0.55), a, paint)


static func _part(arena: StationArena, size: Vector3, at: Vector3, rot_y: float, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = at
	mesh.rotation.y = rot_y
	arena.add_child(mesh)
	return mesh


static func _cylinder(arena: StationArena, top: float, bottom: float, height: float, offset: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top
	cyl.bottom_radius = bottom
	cyl.height = height
	cyl.radial_segments = 24
	mesh.mesh = cyl
	mesh.material_override = mat
	mesh.position = AT + offset
	arena.add_child(mesh)
	return mesh


## The optic: a brass pedestal on the newel and the glass rings round the
## bulb. Dull until the spare lens is mounted (the quest's final).
func _lens(arena: StationArena, brass: Material) -> void:
	_cylinder(arena, LENS_R - 0.1, LENS_R, 0.9, Vector3(0, GALLERY_Y + 0.45, 0), brass)
	_cylinder(arena, 0.62, 0.62, 0.08, Vector3(0, GALLERY_Y + 0.94, 0), brass)
	_cylinder(arena, 0.62, 0.62, 0.08, Vector3(0, GALLERY_Y + 2.5, 0), brass)
	lens_material = StandardMaterial3D.new()
	lens_material.albedo_color = Color(0.55, 0.75, 0.78, 0.3)
	lens_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	lens_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens_material.roughness = 0.05
	lens_material.metallic_specular = 1.0
	# A Fresnel barrel: bulging glass in two halves, brass hoops round it.
	for half: int in 2:
		var glass := MeshInstance3D.new()
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.6 if half == 0 else 0.44
		barrel.bottom_radius = 0.44 if half == 0 else 0.6
		barrel.height = 0.75
		barrel.radial_segments = 24
		barrel.cap_top = false
		barrel.cap_bottom = false
		glass.mesh = barrel
		glass.material_override = lens_material
		glass.position = AT + Vector3(0, GALLERY_Y + 1.35 + half * 0.75, 0)
		arena.add_child(glass)
	for k in 7:
		var t := k / 6.0
		var radius := lerpf(0.44, 0.6, 1.0 - absf(t * 2.0 - 1.0)) + 0.015
		var hoop := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = radius
		torus.outer_radius = radius + 0.025
		torus.rings = 32
		torus.ring_segments = 4
		hoop.mesh = torus
		hoop.material_override = brass
		hoop.position = AT + Vector3(0, GALLERY_Y + 0.98 + t * 1.5, 0)
		arena.add_child(hoop)
	for k in 8:
		var a := TAU * k / 8.0
		_part(arena, Vector3(0.03, 1.56, 0.03), _p(a, 0.63, GALLERY_Y + 1.72), a, brass)


## The keeper's house at the foot, on the station side. Returns its door
## (Yves opens it a crack in ReliefQuest).
static func _house(arena: StationArena, granite: Material, paint: Material) -> MeshInstance3D:
	var house := AT + HOUSE
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = HOUSE_SIZE
	body.mesh = box
	body.material_override = granite
	body.position = house + Vector3(0, HOUSE_SIZE.y / 2.0, 0)
	arena.add_child(body)
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(HOUSE_SIZE.z + 0.3, 1.4, HOUSE_SIZE.x + 0.3)
	roof.mesh = prism
	roof.material_override = paint
	roof.position = house + Vector3(0, HOUSE_SIZE.y + 0.7, 0)
	roof.rotation.y = PI / 2.0
	arena.add_child(roof)
	_part(arena, Vector3(0.5, 1.0, 0.5), house + Vector3(1.3, HOUSE_SIZE.y + 1.2, -0.6), 0.0, granite)
	# Door and windows on the south front, towards the causeway.
	# A planked door painted the grey-blue of the coast's shutters.
	var boards := (arena.mats["planks"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	boards.albedo_color = Color(0.42, 0.56, 0.62)
	var door := _part(arena, Vector3(DOOR_W, 2.0, 0.08), house + Vector3(-0.4, 1.0, HOUSE_SIZE.z / 2.0 + 0.02), 0.0, boards)
	_part(arena, Vector3(0.7, 0.8, 0.08), house + Vector3(1.2, 1.7, HOUSE_SIZE.z / 2.0 + 0.02), 0.0, paint)
	return door


# ---------------------------------------------------------------- collision

static func _body(arena: StationArena, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	arena.nav_region.add_child(body)
	return body


static func _solid(body: StaticBody3D, size: Vector3, at: Vector3, rot_y: float) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	shape.rotation.y = rot_y
	body.add_child(shape)


## A ring of boxes between two radii (the door's segments left out).
static func _ring(body: StaticBody3D, ri: float, ro: float, y0: float, y1: float, segments: int, start: float, skip: Array) -> void:
	var step := TAU / segments
	for k in segments:
		if skip.has(k):
			continue
		var a := start + step * (k + 0.5)
		var chord := 2.0 * ro * tan(step / 2.0) + 0.04
		_solid(body, Vector3(chord, y1 - y0, ro - ri), _p(a, (ri + ro) / 2.0, (y0 + y1) / 2.0), a)


static func _colliders(arena: StationArena) -> void:
	var world := _body(arena, StationArena.LAYER_WORLD)
	# The plinth's ring, open at the door; the passage's sides fill the gap
	# up to the curve of the wall (convex blocks in plan).
	_ring(world, INNER_R, PLINTH_R - 0.15, BASE_Y, PLINTH_TOP, 24, DOOR_ANGLE - PI, [10, 11, 12, 13])
	var dir := _dir(DOOR_ANGLE)
	var side := Vector3(cos(DOOR_ANGLE), 0, -sin(DOOR_ANGLE))
	var plan := [Vector2(sqrt(INNER_R * INNER_R - DOOR_HALF * DOOR_HALF) + 0.01, DOOR_HALF), Vector2(3.75, DOOR_HALF)]
	for k in 5:
		var a := lerpf(asin(DOOR_HALF / 3.75), PI / 6.0, (k + 1) / 5.0)
		plan.append(Vector2(cos(a), sin(a)) * 3.75)
	plan.append(Vector2(cos(PI / 6.0), sin(PI / 6.0)) * (INNER_R + 0.01))
	for s: float in [-1.0, 1.0]:
		var points := PackedVector3Array()
		for q: Vector2 in plan:
			for y: float in [BASE_Y, PLINTH_TOP]:
				points.append(AT + dir * q.x + side * s * q.y + Vector3(0, y, 0))
		var jamb := CollisionShape3D.new()
		var convex := ConvexPolygonShape3D.new()
		convex.points = points
		jamb.shape = convex
		world.add_child(jamb)
	_ring(world, INNER_R, SHAFT_R_TOP, PLINTH_TOP, SHAFT_TOP, 24, DOOR_ANGLE - PI, [])
	# The gallery's slab, its railing, the lantern's wall with its door.
	_ring(world, INNER_R, GALLERY_R, SHAFT_TOP, GALLERY_Y, 24, 0.0, [])
	_ring(world, RAIL_R - 0.07, GALLERY_R, GALLERY_Y, GALLERY_Y + 1.15, 24, 0.0, [])
	_ring(world, INNER_R, LANTERN_R + 0.06, GALLERY_Y, LANTERN_TOP, LANTERN_SEGMENTS, lantern_door(), [0, LANTERN_SEGMENTS - 1])
	# Newel, lens, and the rail over the stairwell.
	var newel := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = NEWEL_R
	cylinder.height = GALLERY_Y + 2.6
	newel.shape = cylinder
	newel.position = AT + Vector3(0, (GALLERY_Y + 2.6) / 2.0, 0)
	world.add_child(newel)
	var edge := stair_end() + LANDING
	_solid(world, Vector3(0.1, 1.05, INNER_R - NEWEL_R + 0.1), _p(edge - 0.03, (NEWEL_R + INNER_R) / 2.0, GALLERY_Y + 0.52), edge)
	# Solid masonry under the first treads (no hollow under the stair).
	var mid := (NEWEL_R + INNER_R) / 2.0
	for k in range(1, TREADS):
		var top := ramp_y(STAIR_START + k * TREAD) - 0.05
		if RISE * (k + 1) > SOLID_BELOW:
			break
		var a := STAIR_START + (k + 0.5) * TREAD
		_solid(world, Vector3(2.0 * mid * tan(TREAD / 2.0), top, INNER_R - NEWEL_R), _p(a, mid, top / 2.0), a)
	# Walkable stone: the helical ramp under the treads, then the landing.
	var faces := PackedVector3Array()
	var sub := 4
	var a := STAIR_START - TREAD / 2.0
	var stop := stair_end()
	var da := TREAD / sub
	while a < stop - 0.0001:
		var b := minf(a + da, stop)
		_face(faces, _p(a, NEWEL_R, ramp_y(a)), _p(b, NEWEL_R, ramp_y(b)), _p(b, INNER_R + 0.05, ramp_y(b)), _p(a, INNER_R + 0.05, ramp_y(a)))
		a = b
	var end := stair_end()
	for k in 10:
		var b0 := end + LANDING * k / 10.0
		var b1 := end + LANDING * (k + 1) / 10.0
		_face(faces, _p(b0, NEWEL_R, GALLERY_Y), _p(b1, NEWEL_R, GALLERY_Y), _p(b1, INNER_R + 0.05, GALLERY_Y), _p(b0, INNER_R + 0.05, GALLERY_Y))
	var walk := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.backface_collision = true
	concave.set_faces(faces)
	walk.shape = concave
	world.add_child(walk)
	# Navigation links up the stair every four treads: the navigation mesh
	# of a helix can tear where two polygons meet at different heights;
	# the links keep the Drowned climbing.
	var lane := (NEWEL_R + INNER_R) / 2.0
	for k in range(0, TREADS - 4, 4):
		var link := NavigationLink3D.new()
		var a0 := STAIR_START + (k + 0.5) * TREAD
		var a1 := STAIR_START + (k + 4.5) * TREAD
		link.start_position = _p(a0, lane, ramp_y(a0))
		link.end_position = _p(a1, lane, ramp_y(a1))
		arena.add_child(link)
	# Nobody jumps the gallery's railing.
	var clip := _body(arena, StationArena.LAYER_PLAYER_CLIP)
	_ring(clip, RAIL_R - 0.07, GALLERY_R, GALLERY_Y, GALLERY_Y + 4.0, 24, 0.0, [])


static func _face(faces: PackedVector3Array, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	# Wound as Godot front faces seen from above (walkable for the navigation).
	faces.append_array([p0, p1, p2, p0, p2, p3])


# ---------------------------------------------------------------- lights

## Oil lamps on the climb and the lantern's own glow.
func _lights(arena: StationArena) -> void:
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1.0, 0.75, 0.45)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.62, 0.28)
	flame.emission_energy_multiplier = 4.0
	for k: int in [6, 30, 54, 78, 98]:
		var a := STAIR_START + (k + 0.5) * TREAD
		var y := RISE * (k + 1) + 1.9
		_part(arena, Vector3(0.14, 0.22, 0.14), _p(a, INNER_R - 0.12, y), a, flame)
		_part(arena, Vector3(0.2, 0.04, 0.2), _p(a, INNER_R - 0.12, y - 0.13), a, arena.mats["metal"])
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.68, 0.38)
		lamp.light_energy = 1.5
		lamp.omni_range = 6.5
		lamp.omni_attenuation = 1.3
		lamp.position = _p(a, INNER_R - 0.45, y)
		arena.add_child(lamp)
	lantern_light = OmniLight3D.new()
	lantern_light.light_color = Color(1.0, 0.85, 0.6)
	lantern_light.light_energy = 1.0
	lantern_light.omni_range = 7.0
	lantern_light.position = AT + Vector3(0, LAMP_Y + 0.6, 0)
	arena.add_child(lantern_light)
