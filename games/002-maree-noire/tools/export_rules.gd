extends SceneTree
## Writes data/rules_reference.json: the round curve (rounds 1-30) and every
## price and reward, as the game computes them. It is the contract any other
## version of the rules must meet (a server, a Roblox port: docs/ROBLOX.md),
## and core_runner.gd checks the game still matches it, so a balance change
## is always a deliberate one: change the rules, run this tool, commit both.
## godot --headless --path . --script res://tools/export_rules.gd


func _initialize() -> void:
	FileAccess.open("res://data/rules_reference.json", FileAccess.WRITE).store_string(JSON.stringify(build(), "\t") + "\n")
	print("rules_reference.json written")
	quit(0)


static func build() -> Dictionary:
	var rounds := []
	for n in range(1, 31):
		rounds.append({"round": n, "count": RoundRules.drowned_count(n), "health": RoundRules.drowned_health(n),
			"walker_speed": RoundRules.drowned_speed(n, 0.999), "runner_speed": RoundRules.drowned_speed(n, 0.0),
			"spawn_interval": snappedf(RoundRules.spawn_interval(n), 0.0001), "fog_night": RoundRules.is_fog_night(n),
			"guardian": RoundRules.is_guardian_round(n)})
	var prices := {}
	for key: String in ["DOOR_QUAY", "DOOR_LAB", "DOOR_BASIN", "DOOR_DIKE", "RHUM", "SEL", "SLUICE", "TONIQUE", "CAFE",
			"UPGRADE", "SEA_CHEST", "WALL_RIFLE", "WALL_SHOTGUN", "WALL_SMG"]:
		prices[key] = _const(Economy, key)
	return {"version": 1, "max_alive": RoundRules.MAX_ALIVE, "fog_speed": RoundRules.FOG_SPEED,
		"targeting": {"rule": "nearest standing player, flat distance", "stickiness": Targeting.STICKINESS, "rethink": Targeting.RETHINK},
		"guardian_health_factor": RoundRules.GUARDIAN_HEALTH, "guardian_speed": RoundRules.GUARDIAN_SPEED,
		"rewards": {"hit": Economy.reward(false, false), "kill": Economy.reward(true, false), "head_kill": Economy.reward(true, true),
			"repair": Economy.REPAIR, "repair_cap": Economy.REPAIR_CAP, "wave_bounty": Economy.WAVE_BOUNTY,
			"guardian_bounty": Economy.GUARDIAN_BOUNTY},
		"prices": prices, "rounds": rounds}


static func _const(script: Script, key: String) -> Variant:
	return script.get_script_constant_map()[key]
