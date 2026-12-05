class_name CanneryDressing
extends RefCounted
## The Kerdreux cannery's set dressing (docs/ART_BIBLE.md, "Les trois
## zones"). Shut in June 1971 when the sardine left; what it tells:
## - the last shift: tins still lined up on the packing tables, baskets
##   stacked by the door, aprons and coiffes on their hooks, the time clock
##   and its cards, the closing notice on the wall;
## - the women who worked there: the poster for the fiftieth anniversary of
##   the Penn Sardin strike (Douarnenez, November 1924), November 1974;
## - the works: the boiler and its granite chimney (seen from the square),
##   sacks of salt, drying racks, a broken skylight letting the moon in;
## - the sea at the slip doors: wet drag marks and wrack, a boat keel up.
## The steam aisle between the tables stays empty (the trap), and nothing
## stands in a doorway (tests).

const TIN_COLOURS := [Color(0.18, 0.3, 0.55), Color(0.62, 0.14, 0.1), Color(0.75, 0.6, 0.2), Color(0.25, 0.42, 0.3)]

var d: BourgDressing
var arena: StationArena


static func build(on: StationArena) -> void:
	var c := CanneryDressing.new()
	c.arena = on
	c.d = BourgDressing.helper(on)
	c._works()
	c._last_shift()
	c._hall()
	c._slip()
	c.d.finish()


## The yard: boiler and chimney, salt, crates, baskets, the notices.
func _works() -> void:
	# The chimney, in the north-east corner of the yard.
	var foot := Vector3(-26.2, 0, 64.4)
	arena.box(Vector3(2.0, 2.4, 2.0), foot + Vector3(0, 1.2, 0), "granite")
	arena.box(Vector3(1.5, 13.0, 1.5), foot + Vector3(0, 8.9, 0), "granite", 0.0, false)
	arena.box(Vector3(1.8, 0.4, 1.8), foot + Vector3(0, 15.6, 0), "granite", 0.0, false)
	# The boiler on its two saddles, its flue into the chimney.
	var boiler := MeshInstance3D.new()
	var drum := CylinderMesh.new()
	drum.top_radius = 0.8
	drum.bottom_radius = 0.8
	drum.height = 3.0
	boiler.mesh = drum
	boiler.material_override = arena.mats["metal"]
	boiler.rotation.z = PI / 2.0
	boiler.position = Vector3(-30.2, 1.05, 63.5)
	boiler.name = "Boiler"
	arena.add_child(boiler)
	for x: float in [-31.3, -29.1]:
		arena.box(Vector3(0.5, 0.5, 1.4), Vector3(x, 0.25, 63.5), "granite")
	var block := StaticBody3D.new()
	block.collision_layer = StationArena.LAYER_WORLD
	block.position = Vector3(-30.2, 1.0, 63.5)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.0, 1.6)
	shape.shape = box
	block.add_child(shape)
	arena.nav_region.add_child(block)
	var flue := MeshInstance3D.new()
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.18
	pipe.bottom_radius = 0.18
	pipe.height = 2.6
	flue.mesh = pipe
	flue.material_override = arena.mats["metal"]
	flue.rotation.z = PI / 2.0
	flue.position = Vector3(-28.0, 1.5, 63.6)
	arena.add_child(flue)
	# Sacks of salt on the south wall, clear of the sea chest's spot.
	d.sandbags(Vector3(-36.0, 0, 93.1), Vector3(-32.6, 0, 93.1))
	d.sandbags(Vector3(-36.0, 0, 93.8), Vector3(-33.4, 0, 93.8))
	# Crates along the east wall.
	d.put("wooden_crate_02", Vector3(-25.0, 0, 70.0), 0.0, true)
	d.put("wooden_crate_02", Vector3(-25.0, 0.46, 70.1), 0.06, false)
	d.put("wooden_crate_01", Vector3(-25.2, 0, 71.6), PI / 2.0, true)
	# Sardine baskets stacked against the hall, between its two doors.
	for k in 3:
		for h in 5:
			d.put("wicker_basket_01", Vector3(-35.4, 0.12 * h, 77.6 + k * 1.3), 0.08 * h, false)
	var east := CanneryZone.HALL_X1 + 0.27
	d.poster(Vector3(east, 1.7, 76.0), PI / 2.0, "CONSERVERIE KERDREUX & FILS\n\nAVIS AU PERSONNEL\n\nFaute de poisson, l'usine cesse toute activité à compter du 30 juin 1971.\nLes soldes seront versés à la mairie.\n\nLa Direction", Color(0.8, 0.77, 0.66), 22, 0.02)
	d.poster(Vector3(east, 1.8, 82.6), PI / 2.0, "1924 - 1974\n\nPENN SARDIN\n\nCinquantenaire de la grève des sardinières de Douarnenez\n\nRéunion salle des fêtes\ndimanche 24 novembre", Color(0.7, 0.32, 0.22), 24, -0.03)


## Inside, by the north door: hooks with aprons and coiffes, the time clock.
func _last_shift() -> void:
	var wall := CanneryZone.HALL_N + 0.27
	d.piece(Vector3(3.6, 0.06, 0.05), Vector3(-39.4, 1.85, wall + 0.02), BourgDressing.wood())
	var colours := [Color(0.82, 0.8, 0.74), Color(0.28, 0.36, 0.5), Color(0.82, 0.8, 0.74), Color(0.4, 0.42, 0.45)]
	for k in 4:
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = colours[k]
		cloth.roughness = 0.95
		var apron := d.piece(Vector3(0.5, 0.85, 0.015), Vector3(-40.8 + k * 0.85, 1.4, wall + 0.04), cloth)
		apron.rotation.z = (k - 1.5) * 0.04
		apron.name = "Apron"
	# Two tall white coiffes on a little shelf above the hooks.
	d.piece(Vector3(1.0, 0.04, 0.22), Vector3(-40.9, 2.4, wall + 0.1), BourgDressing.wood())
	var lace := StandardMaterial3D.new()
	lace.albedo_color = Color(0.9, 0.9, 0.86)
	lace.roughness = 0.8
	for x: float in [-41.2, -40.6]:
		var coiffe := MeshInstance3D.new()
		var tall := CylinderMesh.new()
		tall.top_radius = 0.07
		tall.bottom_radius = 0.09
		tall.height = 0.3
		coiffe.mesh = tall
		coiffe.material_override = lace
		coiffe.position = Vector3(x, 2.57, wall + 0.1)
		arena.add_child(coiffe)
	# The time clock and the rack of cards beside it.
	d.put("vintage_telephone_wall_clock", Vector3(-37.4, 1.2, wall - 0.02), 0.0, false)
	var card := StandardMaterial3D.new()
	card.albedo_color = Color(0.8, 0.76, 0.62)
	d.piece(Vector3(0.36, 0.5, 0.06), Vector3(-36.85, 1.45, wall + 0.03), BourgDressing.wood())
	for k in 6:
		d.piece(Vector3(0.07, 0.14, 0.004), Vector3(-36.98 + (k % 3) * 0.12, 1.36 + (k / 3) * 0.2, wall + 0.065), card)


## The hall: tins on the tables, racks, the skylight, brine on the floor.
func _hall() -> void:
	var tins: Array[Transform3D] = []
	var colours: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1971
	# Rows of tins on each table between the baskets (the aisle stays empty).
	for x: float in [-54.0, -43.0]:
		for z: float in [74.2, 77.7, 81.2]:
			var colour: Color = TIN_COLOURS[rng.randi() % TIN_COLOURS.size()]
			for layer in 2:
				for i in 4:
					for j in 3:
						var at := Vector3(x - 0.27 + i * 0.12 + layer * 0.06, 0.9 + layer * 0.024, z - 0.1 + j * 0.085 + layer * 0.04)
						if layer == 1 and (i == 3 or j == 2):
							continue
						tins.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)), at))
						colours.append(colour)
	# A few fallen on the floor by the tables.
	for k in 18:
		var at := Vector3(rng.randf_range(-56.0, -41.0), 0.072, rng.randf_range(70.0, 87.0))
		if CanneryZone.STEAM_BOX.has_point(Vector3(at.x, 0.5, at.z)) and k % 2 == 0:
			continue
		tins.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at))
		colours.append(TIN_COLOURS[k % TIN_COLOURS.size()])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var tin := BoxMesh.new()
	tin.size = Vector3(0.105, 0.024, 0.075)
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.metallic = 0.75
	metal.roughness = 0.35
	tin.material = metal
	mm.mesh = tin
	mm.instance_count = tins.size()
	for i in tins.size():
		mm.set_instance_transform(i, tins[i])
		mm.set_instance_color(i, colours[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.name = "SardineTins"
	arena.add_child(node)
	# Fish boxes stacked in the south-east corner, a hand truck by them,
	# a knocked-over stool in the aisle's end.
	for k in 3:
		for h in 2:
			d.put("wooden_crate_01", Vector3(-38.0 - k * 0.9, h * 0.35, CanneryZone.HALL_S - 0.6), 0.04 * (k + h), h == 0)
	d.put("hand_truck", Vector3(-40.9, 0, CanneryZone.HALL_S - 0.8), 0.3, false)
	var stool := d.put("metal_stool_02", Vector3(-45.0, 0.2, 87.6), 0.0, false)
	if stool != null:
		stool.rotation = Vector3(0, 0.6, PI / 2.0)
	# Drying racks against the south wall (west of the gun on the wall).
	for x: float in [-58.4, -56.9]:
		d.put("worn_metal_rack", Vector3(x, 0, CanneryZone.HALL_S - 0.6), 0.0, true)
	# The broken skylight: moonlight falls through the dust to a wet floor.
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.1, 0.12, 0.16)
	pane.emission_enabled = true
	pane.emission = Color(0.45, 0.55, 0.72)
	pane.emission_energy_multiplier = 0.8
	d.piece(Vector3(1.4, 0.02, 1.4), Vector3(-52.0, CanneryZone.HALL_H - 0.215, 86.0), pane)
	var moon := SpotLight3D.new()
	moon.light_color = Color(0.6, 0.7, 0.9)
	moon.light_energy = 3.0
	moon.spot_range = 9.0
	moon.spot_angle = 16.0
	moon.light_volumetric_fog_energy = 2.5
	moon.position = Vector3(-52.0, CanneryZone.HALL_H - 0.3, 86.0)
	moon.rotation.x = -PI / 2.0
	moon.name = "Skylight"
	arena.add_child(moon)
	arena.add_puddle(Vector3(-52.0, 0, 86.0), Vector2(2.6, 2.2), 0.4)
	arena.add_puddle(Vector3(-55.0, 0, 70.0), Vector2(3.0, 2.0), 1.1)
	var shards: Array[Transform3D] = []
	for k in 10:
		shards.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(-52.0 + rng.randf_range(-0.9, 0.9), 0.065, 86.0 + rng.randf_range(-0.9, 0.9))))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.6, 0.65, 0.6)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	d.scatter(shards, Vector3(0.12, 0.004, 0.08), glass)


## The slip: the sea's way in through the boarded doors.
func _slip() -> void:
	for gap: Vector3 in CanneryZone.SLIP_GAPS:
		d.trail(gap + Vector3(0.8, 0, 0), -PI / 2.0, 5.0)
	d.wrack([Vector3(-63.5, 0, 72.4), Vector3(-63.0, 0, 87.6), Vector3(-61.2, 0, 78.5), Vector3(-70.0, 0, 79.0)])
	var boat := BoatHull.build(arena, Vector3(-74.0, 0, 80.0), 3.8, 1.4, 0.55, 0.1,
		Color(0.2, 0.32, 0.45), Color(0.75, 0.72, 0.62), Color(0.2, 0.14, 0.1), true)
	boat.name = "SlipBoat"
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_WORLD
	body.position = Vector3(-74.0, 0.3, 80.0)
	body.rotation.y = 0.1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 0.6, 3.6)
	shape.shape = box
	body.add_child(shape)
	arena.nav_region.add_child(body)
	d.lobster_pot(Vector3(-70.5, 0, 83.5))
