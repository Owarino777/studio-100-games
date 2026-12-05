class_name Sfx
extends RefCounted
## Procedural sound bank, synthesised once at startup (no third-party audio).

const RATE := 22050
static var _bank: Dictionary = {}


## Recorded sounds (see assets/CREDITS.md) replace the synthesised ones;
## several variants are picked at random to avoid repetition.
const FILES := {
	"pistol": ["res://assets/sounds/gun_pistol.ogg"],
	"rifle": ["res://assets/sounds/gun_rifle.ogg"],
	"shotgun": ["res://assets/sounds/gun_shotgun.ogg"],
	# Recorded footsteps on stone (CC0): the synthesised ones were shrill.
	"step": ["res://assets/sounds/step_stone_l1.ogg", "res://assets/sounds/step_stone_l2.ogg", "res://assets/sounds/step_stone_l3.ogg",
		"res://assets/sounds/step_stone_r1.ogg", "res://assets/sounds/step_stone_r2.ogg", "res://assets/sounds/step_stone_r3.ogg"],
	# The submachine gun shares the rifle recording, played higher (Player).
	"smg": ["res://assets/sounds/gun_rifle.ogg"],
	# Playtest 7: the synthesised "bell" was a foghorn drone. A real ship's
	# bell (icebreaker Kuna, Work With Sounds, CC BY 4.0): one strike for a
	# round, three for the spring tide.
	"round": ["res://assets/sounds/bell_ship_1.ogg"],
	"spring_tide": ["res://assets/sounds/bell_ship_3.ogg"],
	# The lighthouse answers with a real foghorn; the radios hiss with real
	# analogue static; the breaker clicks and a 1930s diesel starts up; the
	# machine room hums (Work With Sounds / Commons, CC BY, see CREDITS).
	"answer": ["res://assets/sounds/foghorn.ogg"],
	"foghorn": ["res://assets/sounds/foghorn.ogg"],
	"static": ["res://assets/sounds/radio_static.ogg"],
	"switch": ["res://assets/sounds/switch_click.ogg"],
	"generator": ["res://assets/sounds/generator_start.ogg"],
	"engine_room": ["res://assets/sounds/engine_room_loop.ogg"],
	# The basin: a torrent for the flushing sluice, drips in the dry pit
	# (Commons: G. F. Norkplim CC BY 4.0; ZooFari CC BY-SA 3.0).
	"sluice": ["res://assets/sounds/sluice_rush.ogg"],
	# A plank nailed back: two dry hammer blows (Antti Luode, CC BY 3.0; the
	# boards' ringing cut, it sounded like notes, playtest 14); the
	# slide or bolt racked at the end of a reload (Mike Koenig, CC BY-SA
	# 4.0); a rusty clasp as a gate is unbarred (public domain).
	"board": ["res://assets/sounds/plank_nail_1.ogg", "res://assets/sounds/plank_nail_2.ogg", "res://assets/sounds/plank_nail_3.ogg"],
	"reload": ["res://assets/sounds/reload_cock.ogg"],
	"gate": ["res://assets/sounds/gate_clasp.ogg"],
	"drips": ["res://assets/sounds/basin_drips.ogg"],
	# Playtest 15, sounds that matched their action: the tide bench rings a
	# ship's engine-order telegraph (Work With Sounds, CC BY 4.0); an oak
	# door and a chest's lid creak; a remedy is swallowed; a page turns in
	# the notebook for an achievement; the player grunts when hit (public
	# domain, Wikimedia Commons, see CREDITS).
	"upgrade": ["res://assets/sounds/bench_telegraph.ogg"],
	"door_wood": ["res://assets/sounds/door_creak.ogg"],
	"gulp": ["res://assets/sounds/drink_gulp.ogg"],
	"page": ["res://assets/sounds/page_turn.ogg"],
	"hurt": ["res://assets/sounds/hurt_grunt_1.ogg", "res://assets/sounds/hurt_grunt_2.ogg", "res://assets/sounds/hurt_grunt_3.ogg", "res://assets/sounds/hurt_grunt_4.ogg"],
	# Real surf on a pebble beach (Commons, public domain), looped.
	"ambience": ["res://assets/sounds/surf_pebbles.ogg"],
	# Steady rain (ezwa, PDSounds via Commons, public domain), looped: the
	# drizzle of fog nights.
	"rain": ["res://assets/sounds/rain_loop.ogg"],
	"groan": ["res://assets/sounds/zombie_1.ogg", "res://assets/sounds/zombie_2.ogg", "res://assets/sounds/zombie_3.ogg",
		"res://assets/sounds/zombie_4.ogg", "res://assets/sounds/zombie_5.ogg", "res://assets/sounds/zombie_6.ogg"],
}


static func get_stream(sound: String) -> AudioStream:
	if FILES.has(sound):
		var variants: Array = FILES[sound]
		var stream: AudioStream = load(variants[randi() % variants.size()])
		if sound in ["ambience", "engine_room", "drips", "rain"] and stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		return stream
	if _bank.is_empty():
		_build()
	return _bank.get(sound)


static func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	# Gunshots: a noise crack over a low body thump, with a short room tail.
	_bank["pistol"] = _make(0.45, func(t: float) -> float:
		var crack := rng.randf_range(-1, 1) * exp(-t * 55.0)
		var body := sin(TAU * lerpf(150.0, 55.0, minf(t * 8.0, 1.0)) * t) * exp(-t * 14.0)
		var tail := rng.randf_range(-1, 1) * 0.12 * exp(-t * 7.0)
		return (crack * 0.8 + body * 0.9 + tail) * 0.8)
	_bank["rifle"] = _make(0.35, func(t: float) -> float:
		var crack := rng.randf_range(-1, 1) * exp(-t * 70.0)
		var body := sin(TAU * lerpf(190.0, 70.0, minf(t * 10.0, 1.0)) * t) * exp(-t * 18.0)
		var tail := rng.randf_range(-1, 1) * 0.1 * exp(-t * 9.0)
		return (crack * 0.9 + body * 0.7 + tail) * 0.75)
	_bank["dry"] = _make(0.06, func(t: float) -> float:
		return rng.randf_range(-1, 1) * exp(-t * 120.0) * 0.5)
	_bank["reload"] = _make(0.5, func(t: float) -> float:
		var c1 := rng.randf_range(-1, 1) * exp(-t * 90.0)
		var t2 := maxf(t - 0.32, 0.0)
		var c2 := rng.randf_range(-1, 1) * exp(-t2 * 80.0) * (1.0 if t > 0.32 else 0.0)
		return (c1 + c2) * 0.45)
	# Hit confirms: dull wet impacts (low-passed noise over a low thump).
	# No pure high tones: the owner heard them as a shrill bell on every hit.
	var lp_hit: Array[float] = [0.0]
	_bank["hit"] = _make(0.12, func(t: float) -> float:
		lp_hit[0] = lerpf(lp_hit[0], rng.randf_range(-1, 1), 0.12)
		return (lp_hit[0] * 2.2 + sin(TAU * 110.0 * t) * 0.5) * exp(-t * 38.0) * 0.4)
	var lp_head: Array[float] = [0.0]
	_bank["head"] = _make(0.16, func(t: float) -> float:
		lp_head[0] = lerpf(lp_head[0], rng.randf_range(-1, 1), 0.3)
		return (lp_head[0] * 1.6 + sin(TAU * 85.0 * t) * 0.7) * exp(-t * 28.0) * 0.5)
	_bank["hurt"] = _make(0.3, func(t: float) -> float:
		return (sin(TAU * 70.0 * t) + rng.randf_range(-1, 1) * 0.3) * exp(-t * 12.0) * 0.8)
	_bank["groan"] = _make(1.4, func(t: float) -> float:
		var f := 95.0 + 25.0 * sin(t * 3.1) + 10.0 * sin(t * 11.0)
		var voice := sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.02 * t) * 0.25 + rng.randf_range(-1, 1) * 0.15
		var env := sin(PI * clampf(t / 1.4, 0.0, 1.0))
		return voice * env * 0.5)
	_bank["swing"] = _make(0.3, func(t: float) -> float:
		return rng.randf_range(-1, 1) * sin(PI * clampf(t / 0.3, 0.0, 1.0)) * 0.35)
	# Ammunition picked up: two dull clacks of boxes knocking together
	# (low-passed noise, no tone: the old rising clicks sounded like a
	# game-show chime, playtest 15).
	var lp_pick: Array[float] = [0.0]
	_bank["pickup"] = _make(0.3, func(t: float) -> float:
		lp_pick[0] = lerpf(lp_pick[0], rng.randf_range(-1, 1), 0.25)
		var out := 0.0
		for k in 2:
			var tk := t - k * 0.11
			if tk >= 0.0:
				out += exp(-tk * 55.0) * (1.0 if k == 0 else 0.7)
		return lp_pick[0] * out * 1.6)
	# A cork pulled from a bottle: a short, hollow pop (filtered noise).
	var lp_cork: Array[float] = [0.0]
	_bank["cork"] = _make(0.12, func(t: float) -> float:
		lp_cork[0] = lerpf(lp_cork[0], rng.randf_range(-1, 1), 0.35)
		return lp_cork[0] * exp(-t * 60.0) * 1.4)
	# Cloth and wax: a soft rustle as a cross is picked up and pocketed.
	var lp_rustle: Array[float] = [0.0]
	_bank["rustle"] = _make(0.5, func(t: float) -> float:
		var n := rng.randf_range(-1, 1)
		lp_rustle[0] = lerpf(lp_rustle[0], n, 0.4)
		var env := sin(PI * clampf(t / 0.5, 0.0, 1.0)) * (0.6 + 0.4 * sin(TAU * 9.0 * t))
		return (n - lp_rustle[0]) * env * 0.35)
	# A rolling shutter going up: slats rattling on their guides, a rumble.
	var lp_shut: Array[float] = [0.0]
	_bank["shutter"] = _make(1.8, func(t: float) -> float:
		lp_shut[0] = lerpf(lp_shut[0], rng.randf_range(-1, 1), 0.2)
		var slats := 0.5 + 0.5 * signf(sin(TAU * 22.0 * t))
		var env := minf(t * 8.0, 1.0) * clampf((1.8 - t) * 3.0, 0.0, 1.0)
		return lp_shut[0] * (0.5 + 0.5 * slats) * env * 1.2)
	# A fire caught with lamp oil: a soft whoomph (low noise swelling in
	# fast), then the crackle settling.
	var lp_fire: Array[float] = [0.0]
	_bank["ignite"] = _make(1.4, func(t: float) -> float:
		lp_fire[0] = lerpf(lp_fire[0], rng.randf_range(-1, 1), 0.08)
		var whoomph := lp_fire[0] * 3.0 * minf(t * 12.0, 1.0) * exp(-t * 3.5)
		var crackle := (rng.randf_range(-1, 1) if rng.randf() < 0.04 else 0.0) * exp(-t * 1.5)
		return (whoomph + crackle * 0.5) * 0.7)
	# Iron gate sliding open: low grinding rumble with a clank at each end.
	var lp_gate: Array[float] = [0.0]
	_bank["gate"] = _make(1.6, func(t: float) -> float:
		lp_gate[0] = lerpf(lp_gate[0], rng.randf_range(-1, 1), 0.05)
		var grind := lp_gate[0] * 3.0 * (0.6 + 0.4 * sin(TAU * 7.0 * t)) * sin(PI * clampf(t / 1.5, 0.0, 1.0))
		var clank := sin(TAU * 140.0 * t) * exp(-t * 18.0) + sin(TAU * 120.0 * maxf(t - 1.4, 0.0)) * exp(-maxf(t - 1.4, 0.0) * 18.0) * (1.0 if t > 1.4 else 0.0)
		return (grind + clank * 0.6) * 0.45)
	# Plank torn off: splintering crack. Plank nailed back: two hammer knocks.
	_bank["tear"] = _make(0.35, func(t: float) -> float:
		var crack := rng.randf_range(-1, 1) * exp(-t * 18.0) * (0.6 + 0.4 * sin(TAU * 31.0 * t))
		return (crack + sin(TAU * 95.0 * t) * exp(-t * 20.0) * 0.5) * 0.6)
	_bank["board"] = _make(0.3, func(t: float) -> float:
		var out := 0.0
		for k in 2:
			var tk := t - k * 0.13
			if tk >= 0.0:
				out += (sin(TAU * 180.0 * tk) * 0.8 + rng.randf_range(-1, 1) * 0.4) * exp(-tk * 45.0)
		return out * 0.5)
	# Cannery steam trap: a broadband hiss (noise with its lows taken out),
	# fluttering a little, looped while the valve is open.
	var lp_steam: Array[float] = [0.0]
	_bank["steam"] = _make(2.0, func(t: float) -> float:
		var n := rng.randf_range(-1, 1)
		lp_steam[0] = lerpf(lp_steam[0], n, 0.08)
		return (n - lp_steam[0]) * 0.5 * (0.85 + 0.15 * sin(TAU * 3.0 * t)), true)
	# Radios: a burst of static (wrong order), a low hum (right set), and the
	# lighthouse's answer: a slow, deep, detuned chord.
	var lp_static: Array[float] = [0.0]
	_bank["static"] = _make(0.7, func(t: float) -> float:
		lp_static[0] = lerpf(lp_static[0], rng.randf_range(-1, 1), 0.5)
		return lp_static[0] * (0.6 + 0.4 * sin(TAU * 13.0 * t)) * exp(-t * 2.5) * 0.5)
	_bank["tone"] = _make(1.3, func(t: float) -> float:
		var env := sin(PI * clampf(t / 1.3, 0.0, 1.0))
		return (sin(TAU * 146.8 * t) + 0.6 * sin(TAU * 147.6 * t) + 0.3 * sin(TAU * 293.6 * t)) * env * 0.25)
	_bank["answer"] = _make(3.5, func(t: float) -> float:
		var env := sin(PI * clampf(t / 3.5, 0.0, 1.0))
		return (sin(TAU * 73.4 * t) + 0.7 * sin(TAU * 87.3 * t) + 0.5 * sin(TAU * 110.0 * t) + 0.3 * sin(TAU * 110.6 * t)) * env * 0.25)
	_bank["step"] = _make(0.12, func(t: float) -> float:
		return rng.randf_range(-1, 1) * exp(-t * 45.0) * 0.25)
	_bank["round"] = _make(2.4, func(t: float) -> float:
		# Foghorn-like round bell: two detuned low tones swelling and fading.
		var env := sin(PI * clampf(t / 2.4, 0.0, 1.0))
		return (sin(TAU * 110.0 * t) + 0.7 * sin(TAU * 110.8 * t) + 0.3 * sin(TAU * 220.0 * t)) * env * 0.3)
	# Looping ambience: surf and wind (smoothed noise), 6 seconds.
	# Lambdas capture by value: keep the filter state in an array (shared reference).
	var surf: Array[float] = [0.0]
	var ambience := func(t: float) -> float:
		surf[0] = lerpf(surf[0], rng.randf_range(-1, 1), 0.04)
		var swell := 0.55 + 0.45 * sin(TAU * t / 6.0)
		return surf[0] * swell * 0.9
	_bank["ambience"] = _make(6.0, ambience, true)


static func _make(duration: float, wave: Callable, loop: bool = false) -> AudioStreamWAV:
	var count := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var fade := 1.0 if loop else minf(1.0, (duration - t) * 60.0)
		data.encode_s16(i * 2, int(clampf(float(wave.call(t)) * fade, -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream
