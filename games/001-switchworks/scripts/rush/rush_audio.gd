class_name RushAudio
extends Node
## Small procedural sound kit: every sound is synthesised at startup, so no
## third-party audio file or licence is involved.

const RATE := 22050
const PENTATONIC: Array[float] = [0, 2, 4, 7, 9, 12, 14, 16, 19]

var enabled := true
var music_enabled := true:
	set(value):
		music_enabled = value
		_update_music()
var _music_player := AudioStreamPlayer.new()
var _music_task := -1
var _music_stream: AudioStreamWAV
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
	_streams["combo"] = _make(0.45, func(t: float) -> float:
		var f := 1046.5 * pow(2.0, floorf(t / 0.07) * 4.0 / 12.0)
		return sin(TAU * f * t) * 0.25 * exp(-fmod(t, 0.07) * 18.0) * exp(-t * 2.0))
	_music_player.volume_db = -9.0
	add_child(_music_player)
	_music_task = WorkerThreadPool.add_task(_build_music, false, "rush music")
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


## Music tempo follows the endless-mode speed (pitch shift, kept subtle).
func set_music_intensity(factor: float) -> void:
	_music_player.pitch_scale = clampf(1.0 + (factor - 1.0) * 0.18, 1.0, 1.2)


func _process(_delta: float) -> void:
	if _music_task >= 0 and WorkerThreadPool.is_task_completed(_music_task):
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1
		_music_player.stream = _music_stream
		_update_music()


func _exit_tree() -> void:
	if _music_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1


func _update_music() -> void:
	if _music_player == null or _music_player.stream == null:
		return
	if music_enabled and not _music_player.playing:
		_music_player.play()
	elif not music_enabled and _music_player.playing:
		_music_player.stop()


## Four bars at 104 BPM: soft bass, marimba arpeggio over I-vi-IV-V, light hats.
func _build_music() -> void:
	var bpm := 104.0
	var beat := 60.0 / bpm
	var bars := 4
	var count := int(beat * 4.0 * bars * RATE)
	var chords: Array = [[0, 4, 7], [-3, 0, 4], [-7, -3, 0], [-5, -1, 2]]
	var pattern: Array[int] = [0, 1, 2, 1, 0, 1, 2, 4]
	var data := PackedByteArray()
	data.resize(count * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 7
	for i in count:
		var t := float(i) / RATE
		var bar := int(t / (beat * 4.0)) % bars
		var chord: Array = chords[bar]
		var in_bar := fmod(t, beat * 4.0)
		var eighth := int(in_bar / (beat * 0.5))
		var te := fmod(in_bar, beat * 0.5)
		var step: int = pattern[eighth % 8]
		var semitone: float = chord[step % 3] + (12 if step >= 3 else 0)
		var f_arp := 523.25 * pow(2.0, semitone / 12.0)
		var arp := (sin(TAU * f_arp * te) + 0.3 * sin(TAU * f_arp * 4.0 * te) * exp(-te * 40.0)) * exp(-te * 9.0) * 0.22
		var tb := fmod(in_bar, beat * 2.0)
		var f_bass := 130.81 * pow(2.0, float(chord[0]) / 12.0)
		var bass := sin(TAU * f_bass * tb) * exp(-tb * 2.2) * 0.32 * minf(1.0, tb * 200.0)
		var tq := fmod(t, beat)
		var hat := noise.randf_range(-1.0, 1.0) * exp(-fmod(tq + beat * 0.5, beat) * 60.0) * 0.05
		var value := clampf(arp + bass + hat, -1.0, 1.0)
		data.encode_s16(i * 2, int(value * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	_music_stream = stream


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
