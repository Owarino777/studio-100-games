class_name GameAudio
extends Node
## The sounds the game itself plays (not the player's or the Drowned's):
## ambience, bells, foghorn, sluice, gates, planks, chest, radios.

var ambience := AudioStreamPlayer.new()
var foghorn := AudioStreamPlayer3D.new()
var bell := AudioStreamPlayer.new()
var spring_bell := AudioStreamPlayer.new()
var sluice := AudioStreamPlayer3D.new()
var wave := AudioStreamPlayer.new()
var pickup := AudioStreamPlayer.new()
var gate := AudioStreamPlayer.new()
var board := AudioStreamPlayer.new()
var chest := AudioStreamPlayer.new()
var radio := AudioStreamPlayer.new()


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
	gate.stream = Sfx.get_stream("gate")
	gate.volume_db = -2.0
	add_child(gate)
	board.stream = Sfx.get_stream("board")
	add_child(board)
	chest.stream = Sfx.get_stream("chest")
	chest.volume_db = -4.0
	add_child(chest)
	radio.volume_db = -4.0
	add_child(radio)


func play_radio(sound: String) -> void:
	radio.stream = Sfx.get_stream(sound)
	radio.play()
