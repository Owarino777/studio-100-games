class_name Shop
extends RefCounted
## Every transaction of the station: doors, the sluice, planks, the tide
## bench, the sea chest, weapon racks, remedies. Points move only through
## Player.spend() and earn(); this is the code a networked host runs for
## everyone (docs/STANDARDS.md, "Réseau"). Answers true when it happened.

var game: MareeGame


func _init(owner_game: MareeGame) -> void:
	game = owner_game


## Buys a door with points: opens it, rebakes navigation, announces the zone.
func try_open(door: PaidDoor) -> bool:
	if door.is_open:
		return false
	if not game.player.spend(door.cost, "door " + door.zone_name):
		game.hud.show_pickup("Pas assez de points")
		return false
	door.open()
	game.arena.rebake_navigation()
	game.audio.play_door(door)
	game.hud.show_banner(door.zone_name)
	print("MAREE_DOOR %s opened" % door.zone_name)
	if door == game.arena.quay_door:
		game.achievements.unlock("DOOR_QUAY")
	elif door == game.arena.basin.quay_door or door == game.arena.basin.court_door:
		game.achievements.unlock("DOOR_BASIN")
	elif door == game.arena.dike.gate:
		game.achievements.unlock("DOOR_DIKE")
	return true


func sluice_prompt() -> String:
	var basin := game.arena.basin
	if not game.arena.lab.powered:
		return "Vanne de chasse  ·  il faut le courant"
	if basin.flushing > 0.0 or basin.flush_ready_in > 0.0:
		return Lang.t("Vanne de chasse  ·  le bassin se remplit (%d s)") % ceili(basin.flush_ready_in)
	if game.player.points < Economy.SLUICE:
		return Lang.t("Vanne de chasse  ·  %d points (il vous en manque %d)") % [Economy.SLUICE, Economy.SLUICE - game.player.points]
	return Lang.t("[E]  Ouvrir la vanne de chasse  ·  %d points") % Economy.SLUICE


## Trap: the sea through the pit for a few seconds.
func try_flush() -> bool:
	if not game.arena.lab.powered or not game.player.can_afford(Economy.SLUICE) or not game.arena.basin.flush():
		return false
	game.player.spend(Economy.SLUICE, "sluice")
	game.audio.sluice.play()
	game.hud.sound_cue("Vanne de chasse", game.audio.sluice.global_position)
	game.flush_kills = 0
	game.hud.show_pickup("VANNE DE CHASSE")
	print("MAREE_SLUICE")
	return true


func steam_prompt() -> String:
	var cannery := game.arena.cannery
	if not game.arena.lab.powered:
		return "Vanne des autoclaves  ·  il faut le courant"
	if cannery.steaming > 0.0 or cannery.steam_ready_in > 0.0:
		return Lang.t("Vanne des autoclaves  ·  la pression remonte (%d s)") % ceili(cannery.steam_ready_in)
	if game.player.points < Economy.STEAM:
		return Lang.t("Vanne des autoclaves  ·  %d points (il vous en manque %d)") % [Economy.STEAM, Economy.STEAM - game.player.points]
	return Lang.t("[E]  Ouvrir la vanne des autoclaves  ·  %d points") % Economy.STEAM


## Trap: scalding steam down the cannery's middle aisle.
func try_steam() -> bool:
	if not game.arena.lab.powered or not game.player.can_afford(Economy.STEAM) or not game.arena.cannery.vent():
		return false
	game.player.spend(Economy.STEAM, "steam")
	game.hud.sound_cue("Vapeur", CanneryZone.VALVE)
	game.hud.show_pickup("VAPEUR DES AUTOCLAVES")
	print("MAREE_STEAM")
	return true


## One plank back on; pays until the round's repair cap.
func repair_once(barricade: Barricade) -> bool:
	if game.repair_cooldown > 0.0 or not barricade.repair():
		return false
	game.repair_cooldown = Barricade.REPAIR_TIME
	game.repaired_once = true
	game.achievements.add("planks")
	barricade.play_nailing()
	game.player.viewmodel.hammer(Barricade.BLOWS)
	var paid := mini(Economy.REPAIR * game.player.point_scale, Economy.REPAIR_CAP - game.repair_points_round)
	if paid > 0:
		game.player.earn(paid, "repair")
		game.repair_points_round += paid
	return true


## Tide bench: upgrade the weapon held (power on, once per weapon).
func try_upgrade() -> bool:
	if not game.arena.lab.powered or game.player.weapons[game.player.current].data.upgraded:
		return false
	if not game.player.spend(Economy.UPGRADE, "upgrade"):
		game.hud.show_pickup("Pas assez de points")
		return false
	game.player.upgrade_current()
	game.arena.lab.bench.flash()
	game.audio.play_one("upgrade", -3.0)
	game.hud.show_banner("Grande Marée")
	game.achievements.unlock("UPGRADE")
	print("MAREE_UPGRADE %s" % game.player.weapons[game.player.current].data.id)
	return true


## Sea chest: pay and draw, or take the weapon on offer.
func try_chest() -> bool:
	var chest := game.arena.sea_chest
	if chest.state == SeaChest.State.OFFERING:
		var id := chest.take()
		game.player.give_weapon(id)
		game.hud.show_pickup(Lang.t(SeaChest.title(id)).to_upper())
		game.achievements.unlock("CHEST")
		print("MAREE_CHEST took %s" % id)
		return true
	if chest.state != SeaChest.State.CLOSED:
		return false
	if not game.player.spend(Economy.SEA_CHEST, "chest"):
		game.hud.show_pickup("Pas assez de points")
		return false
	var held: Array = []
	for weapon in game.player.weapons:
		held.append(weapon.data.id)
	chest.open(held)
	game.audio.play_one("door_wood", -4.0)
	if chest.uses == SeaChest.MOVE_AFTER - 1:
		# Last draw here: warn once it closes.
		chest.drawn.connect(func(_id: String) -> void: game.hud.show_banner("La caisse a coulé…"), CONNECT_ONE_SHOT)
	return true


## Wall rack: buy the weapon, or its ammunition at half price.
func try_buy(rack: WallBuy) -> bool:
	var owned := game.player.owns(rack.weapon_id)
	if owned:
		for weapon in game.player.weapons:
			if weapon.data.id == rack.weapon_id and weapon.reserve >= weapon.data.reserve and weapon.ammo >= weapon.data.mag:
				return false
	var price := rack.price_for(game.player)
	if not game.player.spend(price, "rack " + rack.weapon_id):
		game.hud.show_pickup("Pas assez de points")
		return false
	game.player.give_weapon(rack.weapon_id)
	# Taking a gun off the wall: the action racked once.
	game.audio.play_one("reload", -3.0)
	game.hud.show_pickup((Lang.t("MUNITIONS : ") if owned else "") + Lang.t(rack.title).to_upper())
	print("MAREE_BUY %s %s" % [rack.weapon_id, "ammo" if owned else "weapon"])
	return true


func try_drink(station: RemedyStation) -> bool:
	if not game.arena.lab.powered or game.player.remedies.has(station.id):
		return false
	if not game.player.spend(station.cost, "remedy " + station.id):
		game.hud.show_pickup("Pas assez de points")
		return false
	game.player.apply_remedy(station.id)
	game.audio.play_drink()
	game.hud.show_pickup(Lang.t(station.title).to_upper())
	print("MAREE_REMEDY %s" % station.id)
	return true
