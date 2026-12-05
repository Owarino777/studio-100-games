class_name Economy
extends RefCounted
## Points earned in combat and prices in the station. Tuned so the first
## door opens early in round 2 (round 1 pays about 600 points).

const HIT := 10
const KILL := 60
const HEAD_KILL := 100
const DOOR_QUAY := 750
const DOOR_LAB := 1000
## Either watertight door of the tide basin (quay side or courtyard side).
const DOOR_BASIN := 1250
## The dike's iron gate (zone 5) and the Rhum de l'Écluse (second chance).
const DOOR_DIKE := 1500
const RHUM := 1500
## Sel de Fosse (basin): health returns sooner and faster, faster sprint.
const SEL := 1500
const SEL_REGEN_DELAY := 2.0
const SEL_REGEN_RATE := 70.0
const SEL_SPRINT := 8.2
## The basin's flushing sluice (trap).
const SLUICE := 1000
## Damage to a player caught in the flush, every half second.
const SLUICE_PLAYER_DAMAGE := 20.0
## Remedies (permanent until death, need the power).
const TONIQUE := 1500
const CAFE := 1000
const TONIQUE_HEALTH := 160.0
const CAFE_RELOAD := 0.65
## Nailing a plank back; capped per round so it cannot be farmed.
const REPAIR := 10
const REPAIR_CAP := 200
## "Double prime" drop: every reward doubled for a while.
const DOUBLE_CHANCE := 0.03
const DOUBLE_TIME := 20.0
## "Lame de fond" drop (a Breton glass fishing float): every Drowned standing
## is swept away, and a flat bounty. Rare, from round 2.
const WAVE_CHANCE := 0.018
const WAVE_BOUNTY := 400
## Bounty for the Guardian of the Fosse (boss), on top of the kill reward.
const GUARDIAN_BOUNTY := 1000
## Tide bench upgrade of the weapon held.
const UPGRADE := 2500
const UPGRADE_DAMAGE := 1.7
const UPGRADE_AMMO := 1.5
## Lot 6, the village (docs/BOURG_PLAN.md): the fort's main gate, then
## either entry of the parish close and of the cannery.
const DOOR_FORT := 1000
const DOOR_ENCLOS := 1250
const DOOR_CANNERY := 1250
## Either gate of the lifeboat house (zone 9), off the glacis or the venelle.
const DOOR_ABRI := 1000
## Lambig de l'Aïeul (Café du Port): a third weapon carried.
const LAMBIG := 2000
const LAMBIG_WEAPONS := 3
## The cannery's steam trap (autoclaves): price, seconds of steam, damage
## per second to the Drowned in the line and to a player caught in it.
const STEAM := 1000
const STEAM_TIME := 25.0
const STEAM_DPS := 900.0
const STEAM_PLAYER_DPS := 30.0
## The sea chest: a random weapon.
const SEA_CHEST := 950
## Wall racks (ammunition at half price).
const WALL_RIFLE := 600
const WALL_SHOTGUN := 900
const WALL_SMG := 1200


static func reward(killed: bool, headshot: bool) -> int:
	if not killed:
		return HIT
	return HIT + (HEAD_KILL if headshot else KILL)
