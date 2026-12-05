class_name EnclosDressing
extends RefCounted
## The parish close's set dressing (docs/ART_BIBLE.md, "Les trois
## zones"). November 1974, a fortnight after All Saints': what it tells:
## - the dead the sea kept: cenotaphs engraved "péri en mer", pots of
##   chrysanthemums still fresh from the first of November, a Celtic cross;
## - the sailors' chapel: a model ship hung as an ex-voto over the nave, the
##   saint by the altar, candlesticks, votive candles, the parish banner,
##   narrow windows lit by the moon;
## - the absent came out: three slabs pushed aside on empty graves, wet
##   drag marks and wrack from the shore gaps, the gravedigger's tools left
##   by a heap of earth; low mist between the rows.
## Nothing in a doorway (tests: _test_dressing_clear), nothing on the
## paths from the arch and the gaps.

const NAMES := [
	"Jean-Marie Le Gall\n1931", "Pierre Kerhoas\n1952", "Yves Le Roux\n1938", "Hervé Cozien\n1925",
	"Famille Abgrall\nSaint-Yves, 1947\nsix hommes", "Louis Guéguen\n1962", "René Le Bihan\n1951", "Joseph Tanguy\n1919",
	"Alain Quéméner\n1958", "François Le Floch\n1944", "Guillaume Bernard\n1936", "Michel Le Dréau\n1969",
]
const BLOOMS := [Color(0.85, 0.62, 0.12), Color(0.86, 0.84, 0.78), Color(0.55, 0.22, 0.12), Color(0.62, 0.36, 0.55)]

var d: BourgDressing
var arena: StationArena


static func build(on: StationArena, enclos: EnclosZone) -> void:
	var e := EnclosDressing.new()
	e.arena = on
	e.d = BourgDressing.helper(on)
	e._chapel()
	e._cemetery(enclos)
	e._absent(enclos)
	e._shore()
	e.d.finish()


## Inside Notre-Dame-des-Flots.
func _chapel() -> void:
	var cx := (EnclosZone.CHAPEL_X0 + EnclosZone.CHAPEL_X1) / 2.0
	# A worn red runner up the aisle (stops short of the south door).
	var runner := StandardMaterial3D.new()
	runner.albedo_color = Color(0.32, 0.07, 0.06)
	runner.roughness = 0.95
	d.piece(Vector3(1.2, 0.012, 12.6), Vector3(cx, 0.066, 76.4), runner)
	# The ex-voto: a model trawler hung from the roof by two chains.
	var ship := (load("res://assets/models/trawler/trawler.glb") as PackedScene).instantiate() as Node3D
	var holder := Node3D.new()
	holder.add_child(ship)
	var size := PaidDoor.bounds(ship).size
	var s := 1.4 / maxf(size.x, size.z)
	holder.scale = Vector3.ONE * s
	holder.rotation.y = PI / 2.0 if size.x > size.z else 0.0
	holder.position = Vector3(cx, 4.2, 78.0)
	holder.name = "ExVoto"
	arena.add_child(holder)
	holder.add_to_group("dressing")
	var chain := StandardMaterial3D.new()
	chain.albedo_color = Color(0.12, 0.11, 0.1)
	chain.metallic = 0.6
	chain.roughness = 0.5
	# Chains from the roof beams down to the deck (about half the model's
	# height above its keel), fore and aft.
	var box := PaidDoor.bounds(ship)
	var deck := 4.2 + (box.position.y + box.size.y * 0.45) * s
	for dz: float in [-0.45, 0.45]:
		d.piece(Vector3(0.015, 5.8 - deck, 0.015), Vector3(cx, (5.8 + deck) / 2.0, 78.0 + dz), chain)
	# A lantern-chandelier over the nave, dimly lit.
	d.put("lantern_chandelier_01", Vector3(cx, 5.8, 72.0), 0.0, false)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.72, 0.42)
	glow.light_energy = 0.7
	glow.omni_range = 8.0
	glow.position = Vector3(cx, 5.0, 72.0)
	arena.add_child(glow)
	# The saint on a plinth beside the altar, candlesticks on the altar.
	arena.box(Vector3(1.2, 0.5, 1.2), Vector3(38.6, 0.25, 67.6), "granite")
	d.put("gothic_statue", Vector3(38.6, 0.5, 67.7), 0.0, false, 0.8)
	d.put("brass_candleholders", Vector3(cx, 1.08, EnclosZone.CHAPEL_N + 1.6), 0.0, false)
	# Votive candles on an iron stand in the south-west corner.
	votive_stand(Vector3(31.0, 0, 82.9))
	# The parish banner on its pole in the south-east corner.
	banner(Vector3(38.9, 0, 82.7))
	# Narrow windows, moonlit (both faces of the wall).
	for spec: Array in [[EnclosZone.CHAPEL_X0, 70.5], [EnclosZone.CHAPEL_X0, 74.5], [EnclosZone.CHAPEL_X1, 75.0], [EnclosZone.CHAPEL_X1, 79.0]]:
		lancet(Vector3(spec[0], 3.1, spec[1]))


func _cemetery(enclos: EnclosZone) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1101
	var blooms: Array[Transform3D] = []
	var colours: Array[Color] = []
	var named := 0
	for i in enclos.graves.size():
		var grave: Dictionary = enclos.graves[i]
		var at: Vector3 = grave["at"]
		var lean: float = grave["lean"]
		if grave["open"]:
			continue
		# Chrysanthemums from All Saints' on most slabs.
		if rng.randf() < 0.6:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var pot := at + Vector3(side * 0.2, 0.25, 0.35)
			d.put("planter_pot_clay", pot, rng.randf() * TAU, false)
			# A bushy pot: a dozen small flower heads over the rim.
			var colour: Color = BLOOMS[rng.randi() % BLOOMS.size()]
			for k in 12:
				var a := TAU * k / 7.0 + rng.randf() * 0.4
				var r := 0.05 + 0.08 * float(k % 3) / 2.0
				var head := pot + Vector3(cos(a) * r, 0.25 + 0.06 * (1.0 - r / 0.13) + rng.randf() * 0.03, sin(a) * r)
				blooms.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.07, 0.1)), head))
				colours.append(colour * rng.randf_range(0.85, 1.1))
		# Names cut in the headstone's face (every third grave).
		if i % 3 == 0 and named < NAMES.size():
			var basis := Basis.from_euler(Vector3(lean, lean, 0))
			var text := Label3D.new()
			text.text = "PÉRI EN MER\n" + NAMES[named]
			named += 1
			text.font = UiTheme.STENCIL
			text.font_size = 32
			text.pixel_size = 0.0032
			text.modulate = Color(0.12, 0.12, 0.13)
			text.outline_size = 0
			text.shaded = true
			text.double_sided = false
			text.transform = Transform3D(basis, at + Vector3(0, 0.6, -0.85) + basis * Vector3(0, 0.08, 0.093))
			text.name = "Epitaph%d" % i
			arena.add_child(text)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var dome := SphereMesh.new()
	dome.radius = 0.5
	dome.height = 1.0
	dome.radial_segments = 10
	dome.rings = 5
	var petals := StandardMaterial3D.new()
	petals.vertex_color_use_as_albedo = true
	petals.roughness = 0.9
	petals.albedo_texture = _petal_texture()
	dome.material = petals
	mm.mesh = dome
	mm.instance_count = blooms.size()
	for i in blooms.size():
		mm.set_instance_transform(i, blooms[i])
		mm.set_instance_color(i, colours[i])
	var flowers := MultiMeshInstance3D.new()
	flowers.multimesh = mm
	flowers.name = "Chrysanthemums"
	arena.add_child(flowers)
	# The Celtic cross at the end of the rows, clear of the shore gap.
	celtic_cross(Vector3(51.5, 0, 87.5))
	# Weeds at the feet of the walls; mist between the rows.
	for z: float in [66.0, 80.0, 100.0]:
		d.put("grass_medium_01", Vector3(EnclosZone.X0 + 0.5, 0, z), PI / 2.0, false)
	for x: float in [30.0, 42.0]:
		d.put("nettle_plant", Vector3(x, 0, EnclosZone.SOUTH - 0.5), 0.0, false)
	var fog := FogVolume.new()
	fog.size = Vector3(26.0, 1.2, 18.0)
	fog.position = Vector3(40.0, 0.4, 94.0)
	var mist := FogMaterial.new()
	mist.density = 0.06
	mist.albedo = Color(0.62, 0.68, 0.74)
	mist.edge_fade = 0.6
	fog.material = mist
	arena.add_child(fog)


## The absent's way: from the shore gaps to the opened graves.
func _absent(enclos: EnclosZone) -> void:
	d.trail(Vector3(53.2, 0, 74.0), PI / 2.0, 7.0)
	d.trail(Vector3(53.2, 0, 96.0), PI / 2.0, 8.0)
	var spots: Array = []
	for grave: Dictionary in enclos.graves:
		if grave["open"]:
			spots.append((grave["at"] as Vector3) + Vector3(0.2, 0, 1.3))
	spots.append_array([Vector3(50.5, 0, 74.4), Vector3(49.0, 0, 96.3)])
	d.wrack(spots)
	# The gravedigger's heap and tools, in the corner by the ossuary.
	var heap := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.9
	sphere.height = 1.8
	heap.mesh = sphere
	heap.material_override = arena.mats["mud"]
	heap.scale = Vector3(1.0, 0.35, 0.8)
	heap.position = Vector3(52.3, 0.0, 65.6)
	arena.add_child(heap)
	heap.add_to_group("dressing")
	var spade := d.put("rusted_spade_01", Vector3(52.4, 0.62, 65.5), 0.4, false)
	if spade != null:
		spade.rotation.z = 0.25
	var pick := d.put("picke_dirty_01", Vector3(53.45, 0.36, 63.2), PI / 2.0, false)
	if pick != null:
		pick.rotation.x = -0.2


## Beyond the east wall: an old boat keel up on the shore, pots, wrack.
func _shore() -> void:
	var boat := BoatHull.build(arena, Vector3(60.5, 0, 85.0), 4.2, 1.5, 0.6, 0.25,
		Color(0.24, 0.3, 0.27), Color(0.5, 0.16, 0.1), Color(0.18, 0.12, 0.08), true)
	boat.name = "ShoreBoat"
	var body := StaticBody3D.new()
	body.collision_layer = StationArena.LAYER_WORLD
	body.position = Vector3(60.5, 0.35, 85.0)
	body.rotation.y = 0.25
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 0.7, 4.0)
	shape.shape = box
	body.add_child(shape)
	arena.nav_region.add_child(body)
	d.lobster_pot(Vector3(62.5, 0, 80.0))
	d.lobster_pot(Vector3(63.2, 0, 81.0))
	d.wrack([Vector3(58.0, 0, 76.0), Vector3(61.0, 0, 92.0), Vector3(57.0, 0, 99.0)])


# -------------------------------------------------------------- builders

## An iron stand of votive candles: three tiers of little flames, one
## flickering light for all of them.
func votive_stand(at: Vector3) -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.08, 0.07, 0.06)
	iron.metallic = 0.7
	iron.roughness = 0.5
	# An open iron frame: two legs and a back rail, the tiers on them.
	for x: float in [-0.48, 0.48]:
		d.piece(Vector3(0.035, 1.3, 0.035), at + Vector3(x, 0.65, 0), iron)
	d.piece(Vector3(1.0, 0.035, 0.035), at + Vector3(0, 1.3, 0), iron)
	d.piece(Vector3(1.0, 0.035, 0.035), at + Vector3(0, 0.3, 0), iron)
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color(0.9, 0.88, 0.8)
	wax.roughness = 0.6
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1.0, 0.7, 0.3)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.62, 0.25)
	flame.emission_energy_multiplier = 3.0
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for tier in 3:
		d.piece(Vector3(1.0, 0.03, 0.2), at + Vector3(0, 0.95 + tier * 0.14, -0.05 + tier * 0.0), iron)
		for k in 6:
			var x := -0.42 + k * 0.17
			var y := 0.97 + tier * 0.14
			var candle := d.piece(Vector3(0.025, 0.08, 0.025), at + Vector3(x, y + 0.04, -0.05), wax)
			candle.name = "Candle"
			var tip := MeshInstance3D.new()
			var drop := SphereMesh.new()
			drop.radius = 0.008
			drop.height = 0.026
			tip.mesh = drop
			tip.material_override = flame
			tip.position = at + Vector3(x, y + 0.095, -0.05)
			arena.add_child(tip)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.36)
	light.light_energy = 0.9
	light.omni_range = 4.5
	light.position = at + Vector3(0, 1.2, -0.4)
	arena.add_child(light)


## The parish banner: a pole, a cross-bar, the cloth and its embroidery.
func banner(at: Vector3) -> void:
	var wood := BourgDressing.wood()
	d.piece(Vector3(0.06, 3.0, 0.06), at + Vector3(0, 1.5, 0), wood)
	d.piece(Vector3(0.9, 0.04, 0.04), at + Vector3(0, 2.7, 0), wood)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.42, 0.06, 0.08)
	cloth.roughness = 0.85
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var flag := d.piece(Vector3(0.82, 1.2, 0.01), at + Vector3(0, 2.08, 0), cloth)
	flag.rotation.y = -PI / 4.0
	var text := Label3D.new()
	text.text = "N.-D.\nDES FLOTS"
	text.font = UiTheme.STENCIL
	text.font_size = 40
	text.pixel_size = 0.004
	text.modulate = Color(0.85, 0.68, 0.3)
	text.shaded = true
	text.position = Vector3(0, 0, 0.008)
	flag.add_child(text)


## A lancet window: glass faces on both sides of a 0.5 m wall at `at`
## (x of the wall's centre line, y and z of the window's centre).
func lancet(at: Vector3) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.05, 0.07, 0.1)
	glass.emission_enabled = true
	glass.emission = Color(0.3, 0.42, 0.62)
	glass.emission_energy_multiplier = 0.55
	glass.roughness = 0.2
	for side: float in [-1.0, 1.0]:
		var pane := d.piece(Vector3(0.02, 1.7, 0.42), at + Vector3(side * 0.26, 0, 0), glass)
		pane.name = "Lancet"
		d.piece(Vector3(0.03, 0.04, 0.46), at + Vector3(side * 0.27, 0.2, 0), BourgDressing.wood())


func celtic_cross(at: Vector3) -> void:
	arena.box(Vector3(1.2, 0.6, 1.2), at + Vector3(0, 0.3, 0), "granite")
	arena.box(Vector3(0.36, 3.2, 0.26), at + Vector3(0, 2.2, 0), "granite", 0.0, false)
	arena.box(Vector3(1.4, 0.3, 0.26), at + Vector3(0, 3.0, 0), "granite", 0.0, false)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.38
	torus.outer_radius = 0.5
	ring.mesh = torus
	ring.material_override = arena.mats["granite"]
	ring.rotation.x = PI / 2.0
	ring.position = at + Vector3(0, 3.0, 0)
	ring.name = "CelticRing"
	arena.add_child(ring)


static var _petals: ImageTexture


## Petal speckle so the blooms are not smooth balls.
static func _petal_texture() -> ImageTexture:
	if _petals != null:
		return _petals
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for y in 64:
		for x in 64:
			var v := 0.65 + 0.35 * absf(sin(x * 1.9 + rng.randf() * 0.6)) * (0.7 + 0.3 * rng.randf())
			image.set_pixel(x, y, Color(v, v, v))
	_petals = ImageTexture.create_from_image(image)
	return _petals
