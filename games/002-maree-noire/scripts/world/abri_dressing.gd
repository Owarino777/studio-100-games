class_name AbriDressing
extends RefCounted
## The lifeboat house's set dressing (docs/ART_BIBLE.md, "Les trois
## zones"). The crew was called on the 13th and never came: the boat is
## ready on her trolley and nobody launched her. What it tells:
## - ready to go: the oilskins and sou'westers on their pegs, boots under
##   them, the winch's cable made fast to the trolley, the rails down to
##   the slip, the oars and coiled lines;
## - the station's memory: the board of rescues (the Saint-Yves in 1947,
##   the search at the dike in 1966: the absent of WaxCrosses);
## - the storm: the signal mast with two black cones hoisted (gale), a
##   dinghy keel up in the yard, anchors and pots, the sea's wet trail
##   from the slip.
## Nothing stands in a doorway or on the paths (tests).

var d: BourgDressing
var arena: StationArena


static func build(on: StationArena) -> void:
	var a := AbriDressing.new()
	a.arena = on
	a.d = BourgDressing.helper(on)
	a._ready_to_go()
	a._memory()
	a._yard()
	a.d.finish()


func _ready_to_go() -> void:
	var cx := (AbriZone.HOUSE_X0 + AbriZone.HOUSE_X1) / 2.0
	# Rails from the trolley down through the big door to the slip.
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.19, 0.18)
	steel.metallic = 0.7
	steel.roughness = 0.45
	for x: float in [cx - 0.7, cx + 0.7]:
		d.piece(Vector3(0.08, 0.06, 28.0), Vector3(x, 0.03, 23.6), steel)
	for k in 18:
		d.piece(Vector3(1.9, 0.035, 0.18), Vector3(cx, 0.017, 10.0 + k * 1.5), d.wood())
	# The winch, its cable made fast to the trolley's stern.
	var winch := Vector3(53.6, 0, 41.6)
	arena.box(Vector3(0.9, 0.8, 0.7), winch + Vector3(0, 0.4, 0), "metal")
	var drum := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.22
	cylinder.bottom_radius = 0.22
	cylinder.height = 0.8
	drum.mesh = cylinder
	drum.material_override = arena.mats["zinc"]
	drum.rotation.z = PI / 2.0
	drum.position = winch + Vector3(0, 0.95, 0)
	arena.add_child(drum)
	d.cable(winch + Vector3(0.3, 0.95, -0.2), Vector3(cx - 0.6, 0.62, 37.9), 0.05)
	# Oilskins and sou'westers on pegs south of the side door, boots below.
	for z: float in [41.0, 41.9, 42.8]:
		oilskin(Vector3(AbriZone.HOUSE_X0 + 0.25, 0, z))
	d.put("rubber_boots", Vector3(AbriZone.HOUSE_X0 + 0.55, 0, 41.9), PI / 2.0, false)
	# Oars standing in the north-west corner, lines coiled on the floor.
	for k in 4:
		var oar := d.piece(Vector3(0.06, 3.4, 0.12), Vector3(AbriZone.HOUSE_X0 + 0.45 + k * 0.18, 1.68, AbriZone.HOUSE_N + 0.45), d.wood())
		oar.rotation.x = -0.1
		oar.name = "Oar"
	for spec: Vector3 in [Vector3(52.2, 0, 27.0), Vector3(60.2, 0, 25.5), Vector3(59.8, 0, 40.2)]:
		coil(spec)
	# The workbench on the east wall: vice, toolbox, a jerrycan, a lantern.
	arena.box(Vector3(0.7, 0.9, 2.0), Vector3(AbriZone.HOUSE_X1 - 0.6, 0.45, 41.5), "planks")
	d.put("bench_vice_01", Vector3(AbriZone.HOUSE_X1 - 0.6, 0.9, 40.8), -PI / 2.0, false)
	d.put("metal_toolbox", Vector3(AbriZone.HOUSE_X1 - 0.6, 0.9, 42.0), -PI / 2.0, false)
	d.put("metal_jerrycan", Vector3(AbriZone.HOUSE_X1 - 1.3, 0, 42.9), 0.2, false)
	d.put("Lantern_01", Vector3(AbriZone.HOUSE_X1 - 0.55, 0.9, 41.4), 0.0, false)


## The board of rescues on the east wall, north of the bench.
func _memory() -> void:
	var board := StandardMaterial3D.new()
	board.albedo_color = Color(0.16, 0.08, 0.04)
	board.roughness = 0.35
	var plank := d.piece(Vector3(0.05, 1.3, 1.7), Vector3(AbriZone.HOUSE_X1 - 0.28, 1.95, 38.6), board)
	plank.name = "RescueBoard"
	var text := Label3D.new()
	text.font = UiTheme.STENCIL
	text.font_size = 28
	text.pixel_size = 0.0034
	text.modulate = Color(0.86, 0.7, 0.32)
	text.shaded = true
	text.double_sided = false
	text.text = "STATION DE KERLANN\nSAUVETAGES\n\n1923  Marie-Jeanne : 4 hommes\n1931  Ar Mor : 2 hommes\n1947  Saint-Yves : perdu corps et biens\n1952  Rumengol II : 6 hommes\n1966  Recherches à la digue, en vain\n1971  Bel-Espoir : 3 hommes"
	text.position = Vector3(AbriZone.HOUSE_X1 - 0.31, 1.95, 38.6)
	text.rotation.y = -PI / 2.0
	text.name = "RescueText"
	arena.add_child(text)


func _yard() -> void:
	# The storm signal mast: two black cones, points together (gale).
	var mast := Vector3(66.5, 0, 40.0)
	var pole := MeshInstance3D.new()
	var spar := CylinderMesh.new()
	spar.top_radius = 0.07
	spar.bottom_radius = 0.12
	spar.height = 9.0
	pole.mesh = spar
	pole.material_override = d.wood()
	pole.position = mast + Vector3(0, 4.5, 0)
	arena.add_child(pole)
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_WORLD
	body.position = pole.position
	var shape := CollisionShape3D.new()
	var round_shape := CylinderShape3D.new()
	round_shape.radius = 0.14
	round_shape.height = 9.0
	shape.shape = round_shape
	body.add_child(shape)
	arena.nav_region.add_child(body)
	d.piece(Vector3(2.4, 0.08, 0.08), mast + Vector3(0, 7.6, 0), d.wood())
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.04, 0.04, 0.04)
	black.roughness = 0.7
	for spec: Array in [[6.9, 0.0], [5.9, PI]]:
		var cone := MeshInstance3D.new()
		var shape_mesh := CylinderMesh.new()
		shape_mesh.top_radius = 0.0
		shape_mesh.bottom_radius = 0.35
		shape_mesh.height = 0.7
		cone.mesh = shape_mesh
		cone.material_override = black
		cone.position = mast + Vector3(0.9, spec[0], 0)
		cone.rotation.z = spec[1]
		cone.name = "StormCone"
		arena.add_child(cone)
	d.cable(mast + Vector3(0.9, 7.6, 0), mast + Vector3(0.9, 5.5, 0), 0.0)
	# A dinghy keel up in the east yard, an anchor and pots in the west yard.
	var dinghy := BoatHull.build(arena, Vector3(66.0, 0, 30.0), 3.6, 1.35, 0.55, 0.1,
		Color(0.7, 0.66, 0.55), Color(0.5, 0.15, 0.1), Color(0.22, 0.24, 0.2), true)
	dinghy.name = "Dinghy"
	var hull_body := StaticBody3D.new()
	hull_body.collision_layer = StationArena.LAYER_WORLD
	hull_body.position = Vector3(66.0, 0.3, 30.0)
	hull_body.rotation.y = 0.1
	var hull_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.35, 0.6, 3.4)
	hull_shape.shape = box
	hull_body.add_child(hull_shape)
	arena.nav_region.add_child(hull_body)
	anchor(Vector3(46.0, 0, 31.0), 0.6)
	d.net_frame(Vector3(42.7, 0, 34.0), Vector3(42.7, 0, 39.0))
	d.lobster_pot(Vector3(44.0, 0, 41.0))
	d.lobster_pot(Vector3(44.7, 0, 41.8))
	# The sea's way in: from the slip to the big door.
	d.trail(AbriZone.SLIP + Vector3(0, 0, 1.2), PI, 4.5)
	d.wrack([Vector3(55.4, 0, 18.5), Vector3(56.9, 0, 20.4), Vector3(56.0, 0, 12.0)])


# -------------------------------------------------------------- builders

## A yellow oilskin coat hung on a peg, its sou'wester above (`at`: the
## wall's inner face at floor level).
func oilskin(at: Vector3) -> void:
	var oil := StandardMaterial3D.new()
	oil.albedo_color = Color(0.85, 0.62, 0.08)
	oil.roughness = 0.35
	d.piece(Vector3(0.05, 0.05, 0.05), at + Vector3(0.03, 2.05, 0), d.wood())
	var coat := d.piece(Vector3(0.14, 0.95, 0.52), at + Vector3(0.1, 1.5, 0), oil)
	coat.name = "Oilskin"
	for s: float in [-1.0, 1.0]:
		var sleeve := d.piece(Vector3(0.1, 0.7, 0.12), at + Vector3(0.12, 1.55, s * 0.3), oil)
		sleeve.rotation.x = s * 0.12
	var hat := MeshInstance3D.new()
	var crown := CylinderMesh.new()
	crown.top_radius = 0.12
	crown.bottom_radius = 0.15
	crown.height = 0.14
	hat.mesh = crown
	hat.material_override = oil
	hat.position = at + Vector3(0.14, 2.17, 0)
	arena.add_child(hat)
	var brim := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.24
	disc.bottom_radius = 0.26
	disc.height = 0.02
	brim.mesh = disc
	brim.material_override = oil
	brim.position = at + Vector3(0.14, 2.1, 0)
	arena.add_child(brim)


## A coil of rope on the floor.
func coil(at: Vector3) -> void:
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.5, 0.42, 0.28)
	rope.roughness = 0.95
	for k in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.2 + k * 0.05
		torus.outer_radius = 0.25 + k * 0.05
		ring.mesh = torus
		ring.material_override = rope
		ring.position = at + Vector3(0, 0.085 + k * 0.03, 0)
		ring.name = "Coil"
		arena.add_child(ring)


## A stocked anchor lying on its side: shank, arms, flukes, stock.
func anchor(at: Vector3, yaw: float) -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.16, 0.1, 0.07)
	iron.metallic = 0.5
	iron.roughness = 0.7
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	root.name = "Anchor"
	arena.add_child(root)
	root.add_to_group("dressing")
	for spec: Array in [[Vector3(0.12, 0.12, 1.8), Vector3(0, 0.09, 0), 0.0], [Vector3(1.2, 0.1, 0.12), Vector3(0, 0.09, 0.85), 0.0],
			[Vector3(0.3, 0.06, 0.3), Vector3(-0.6, 0.06, 0.7), 0.5], [Vector3(0.3, 0.06, 0.3), Vector3(0.6, 0.06, 0.7), -0.5],
			[Vector3(1.4, 0.08, 0.08), Vector3(0, 0.12, -0.8), 0.0]]:
		var part := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = spec[0]
		part.mesh = mesh
		part.material_override = iron
		part.position = spec[1]
		part.rotation.y = spec[2]
		root.add_child(part)
