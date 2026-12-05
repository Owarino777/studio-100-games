class_name GameAudio
extends Node
## The sounds the game itself plays (not the player's or the Drowned's):
## ambience, bells, foghorn, sluice, radios, the player's own actions
## (play_one) and the music (MusicDirector).

var ambience := AudioStreamPlayer.new()
var foghorn := AudioStreamPlayer3D.new()
var bell := AudioStreamPlayer.new()
var spring_bell := AudioStreamPlayer.new()
var sluice := AudioStreamPlayer3D.new()
var wave := AudioStreamPlayer.new()
var pickup := AudioStreamPlayer.new()
var radio := AudioStreamPlayer.new()
## One-shot sounds of the player's own actions (buying, drinking, the
## bench, doors, the notebook): GameAudio.play_one().
var _ones: Array[AudioStreamPlayer] = []
var _one_next := 0
var music: MusicDirector


func _ready() -> void:
	ambience.stream = Sfx.get_stream("ambience")
	ambience.volume_db = -14.0
	add_child(ambience)
	ambience.play()
	foghorn.stream = Sfx.get_stream("foghorn")
	foghorn.unit_size = 60.0
	foghorn.max_db = -2.0
	foghorn.position = Vector3(40, 12, -40)
	add_child(foghorn)
	bell.stream = Sfx.get_stream("round")
	bell.volume_db = -4.0
	add_child(bell)
	sluice.stream = Sfx.get_stream("sluice")
	sluice.unit_size = 10.0
	sluice.max_distance = 60.0
	sluice.position = Vector3(BasinZone.SEA_GATE_X, -1.0, (BasinZone.CHANNEL_S + BasinZone.CHANNEL_N) / 2.0)
	add_child(sluice)
	wave.stream = Sfx.get_stream("sluice")
	wave.volume_db = -3.0
	add_child(wave)
	spring_bell.stream = Sfx.get_stream("spring_tide")
	spring_bell.volume_db = -4.0
	add_child(spring_bell)
	pickup.stream = Sfx.get_stream("pickup")
	pickup.volume_db = -4.0
	add_child(pickup)
	radio.volume_db = -4.0
	add_child(radio)
	for k in 4:
		var one := AudioStreamPlayer.new()
		add_child(one)
		_ones.append(one)
	music = MusicDirector.new()
	add_child(music)


## A sound of the player's own action, heard close (not placed in 3D).
func play_one(sound: String, volume_db: float = -4.0, delay: float = 0.0) -> void:
	if delay > 0.0 and is_inside_tree():
		get_tree().create_timer(delay, false).timeout.connect(play_one.bind(sound, volume_db))
		return
	var one := _ones[_one_next]
	_one_next = (_one_next + 1) % _ones.size()
	one.stream = Sfx.get_stream(sound)
	one.volume_db = volume_db
	one.play()


## A remedy: the cork, then a swallow.
func play_drink() -> void:
	play_one("cork", -6.0)
	play_one("gulp", -3.0, 0.45)


func play_door(door: PaidDoor) -> void:
	play_one(door.sound, -2.0)


func play_radio(sound: String) -> void:
	radio.stream = Sfx.get_stream(sound)
	radio.play()
