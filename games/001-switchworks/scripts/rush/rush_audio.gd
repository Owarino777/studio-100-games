class_name RushAudio
extends Node
## Small procedural sound kit: every sound is synthesised at startup, so no
## third-party audio file or licence is involved.

const RATE := 22050
const PENTATONIC: Array[float] = [0, 2, 4, 7, 9, 12, 14, 16, 19]

var enabled := true
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in 8:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_streams["click"] = _make(0.07, func(t: float) -> float:
		return (sin(TAU * 1300.0 * t) * 0.5 + randf_range(-0.3, 0.3)) * exp(-t * 70.0))
	_streams["spawn"] = _make(0.32, func(t: float) -> float:
		var f := 660.0 if t < 0.14 else 880.0
		return sin(TAU * f * t + 2.0 * sin(TAU * 5.0 * t)) * 0.35 * minf(1.0, t * 60.0) * exp(-t * 6.0))
	_streams["bad"] = _make(0.42, func(t: float) -> float:
		var f := lerpf(220.0, 90.0, t / 0.42)
		return (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.22 * exp(-t * 5.0))
	for i in PENTATONIC.size():
		var freq := 660.0 * pow(2.0, PENTATONIC[i] / 12.0)
		_streams["good%d" % i] = _make(0.5, func(t: float) -> float:
			return (sin(TAU * freq * t) * 0.45 + sin(TAU * freq * 2.0 * t) * 0.18 + sin(TAU * freq * 3.01 * t) * 0.08) * exp(-t * 7.0))
	_streams["won"] = _make(1.1, func(t: float) -> float:
		var idx := mini(int(t / 0.12), 4)
		var f := 523.25 * pow(2.0, [0, 4, 7, 12, 16][idx] / 12.0)
		var local := t - idx * 0.12
		return sin(TAU * f * t) * 0.4 * exp(-local * (4.0 if idx == 4 else 10.0)))
	_streams["lost"] = _make(0.9, func(t: float) -> float:
		var idx := mini(int(t / 0.22), 3)
		var f := 392.0 * pow(2.0, [0, -2, -4, -7][idx] / 12.0)
		return sin(TAU * f * t) * 0.35 * exp(-(t - idx * 0.22) * 5.0))


func play(name: String, pitch: float = 1.0) -> void:
	if not enabled or not _streams.has(name):
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[name]
	player.pitch_scale = pitch
	player.play()


func play_good(combo: int) -> void:
	play("good%d" % clampi(combo - 1, 0, PENTATONIC.size() - 1))


func _make(duration: float, wave: Callable) -> AudioStreamWAV:
	var count := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var fade := minf(1.0, (duration - t) * 80.0)
		data.encode_s16(i * 2, int(clampf(float(wave.call(t)) * fade, -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream
