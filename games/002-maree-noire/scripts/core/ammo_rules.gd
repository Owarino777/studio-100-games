class_name AmmoRules
extends RefCounted
## Ammo drops from fallen Drowned. Like Resident Evil's adaptive drops, the
## emptier the player's pouches, the likelier a box: nobody stays stuck with
## an empty gun, and a full player is not showered with useless boxes.
## A rare "caisse de la Marine" refills everything (once per round at most).

const BASE_CHANCE := 0.08
const EMPTY_CHANCE := 0.6
const CRATE_CHANCE := 0.025
## A box gives each weapon this many magazines of reserve.
const BOX_MAGAZINES := 1
## Seconds a drop stays on the ground (it blinks the last few).
const LIFETIME := 25.0


## 0 = nothing left in any weapon, 1 = everything full.
static func ammo_fraction(weapons: Array) -> float:
	var have := 0
	var full := 0
	for weapon: WeaponState in weapons:
		have += weapon.ammo + weapon.reserve
		full += weapon.data.mag + weapon.data.reserve
	return clampf(float(have) / maxf(full, 1.0), 0.0, 1.0)


static func drop_chance(fraction: float) -> float:
	return lerpf(EMPTY_CHANCE, BASE_CHANCE, 1.0 - pow(1.0 - clampf(fraction, 0.0, 1.0), 2.0))


## Returns "crate", "box" or "" from two uniform rolls in [0, 1).
static func roll(box_roll: float, crate_roll: float, fraction: float, crate_available: bool) -> String:
	if crate_available and crate_roll < CRATE_CHANCE:
		return "crate"
	return "box" if box_roll < drop_chance(fraction) else ""


## Adds the pickup to one weapon's reserve, capped at its carry limit.
## Returns the rounds actually added.
static func refill(weapon: WeaponState, kind: String) -> int:
	var cap := weapon.data.reserve
	var room := maxi(cap - weapon.reserve, 0)
	var added := room if kind == "crate" else mini(room, weapon.data.mag * BOX_MAGAZINES)
	if kind == "crate":
		# The crate also tops up the magazine, like a fresh issue.
		weapon.ammo = weapon.data.mag
	weapon.reserve += added
	return added
