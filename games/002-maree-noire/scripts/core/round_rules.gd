class_name RoundRules
extends RefCounted
## Difficulty per round (own curve, tuned for solo play).

const MAX_ALIVE := 24
## Every fifth round is a fog night: thick sea fog, faster Drowned, the
## foghorn all night, and a full crate on the last of them.
const FOG_EVERY := 5
const FOG_SPEED := 1.25


## Every tenth round the Guardian of the Fosse comes up with the Drowned.
const GUARDIAN_EVERY := 10
const GUARDIAN_HEALTH := 14.0
const GUARDIAN_SPEED := 1.7


static func is_guardian_round(round_number: int) -> bool:
	return round_number > 0 and round_number % GUARDIAN_EVERY == 0


static func is_fog_night(round_number: int) -> bool:
	return round_number > 0 and round_number % FOG_EVERY == 0


static func drowned_health(round_number: int) -> float:
	return roundf(150.0 * pow(1.18, maxi(round_number, 1) - 1))


static func drowned_count(round_number: int) -> int:
	return 6 + 3 * (maxi(round_number, 1) - 1)


## Walking speed (m/s): shamblers early, a growing share of runners later.
static func drowned_speed(round_number: int, roll: float) -> float:
	var base := minf(1.5 + 0.12 * (round_number - 1), 3.2)
	var runner_chance := clampf((round_number - 3) * 0.08, 0.0, 0.6)
	return base * (1.7 if roll < runner_chance else 1.0)


static func spawn_interval(round_number: int) -> float:
	return maxf(2.2 - 0.12 * (round_number - 1), 0.6)
