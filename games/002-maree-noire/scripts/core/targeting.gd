class_name Targeting
extends RefCounted
## Which player a Drowned goes for. Pure rule, no scene: the game runs it on
## its own players today, a co-op host (or a Roblox server, docs/ROBLOX.md)
## runs the same rule for everyone.
##
## The nearest player still standing, but a Drowned keeps its current prey
## unless another one is clearly closer (STICKINESS metres), so it does not
## turn back and forth between two players side by side.

const STICKINESS := 2.0
## How often a Drowned looks again (seconds).
const RETHINK := 0.5


## Index of the chosen player in positions, or -1 if nobody stands.
static func choose(from: Vector3, positions: Array[Vector3], alive: Array[bool], current: int = -1) -> int:
	var best := -1
	var best_distance := INF
	for i in positions.size():
		if i >= alive.size() or not alive[i]:
			continue
		var d := _flat_distance(from, positions[i])
		if d < best_distance:
			best = i
			best_distance = d
	if current >= 0 and current < positions.size() and current < alive.size() and alive[current]:
		if _flat_distance(from, positions[current]) <= best_distance + STICKINESS:
			return current
	return best


## On the ground plane: a player up a stair is not "further" for a walker.
static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
