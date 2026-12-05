class_name MusicDirector
extends Node
## The score (Kevin MacLeod, incompetech.com, CC BY 4.0, see CREDITS):
## - "menu": Myst on the Moor, under the title and the opening film;
## - "calm": Dark Fog, low under the surf while the night is quiet;
## - "tense": Gathering Darkness, when the Drowned press (late rounds,
##   the Guardian, a fog night, many of them standing);
## - "end": Lightless Dawn, once, when the player is taken.
## Two players crossfade on the "Music" bus (its own volume in Options).
## Never louder than the game: the music sits under the effects (a horror
## game is heard as much as seen, audio-design rules).

const BUS := "Music"
const TRACKS := {
	"menu": ["res://assets/music/menu_myst_on_the_moor.ogg", -6.0, true],
	"calm": ["res://assets/music/round_dark_fog.ogg", -15.0, true],
	"tense": ["res://assets/music/tense_gathering_darkness.ogg", -11.0, true],
	"end": ["res://assets/music/end_lightless_dawn.ogg", -6.0, false],
}
const FADE := 3.0
const SILENT := -60.0

var state := ""
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _tweens: Array[Tween] = [null, null]


static func ensure_bus() -> int:
	var index := AudioServer.get_bus_index(BUS)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, BUS)
		AudioServer.set_bus_send(index, "Master")
	return index


func _ready() -> void:
	# Music keeps playing under the pause and title menus.
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_bus()
	for k in 2:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		player.volume_db = SILENT
		add_child(player)
		_players.append(player)


## Crossfades to `next` ("" fades out to silence). Asking for the state
## already playing does nothing, so callers may ask every frame.
func play(next: String, fade: float = FADE) -> void:
	if next == state:
		return
	state = next
	var old := _players[_active]
	_fade(old, SILENT, fade, true)
	if next.is_empty():
		return
	_active = 1 - _active
	var player := _players[_active]
	var spec: Array = TRACKS[next]
	var stream := load(spec[0]) as AudioStreamOggVorbis
	if stream == null:
		push_warning("missing music %s" % spec[0])
		return
	stream.loop = spec[2]
	player.stream = stream
	player.volume_db = SILENT
	player.play()
	_fade(player, spec[1], fade, false)


## What the night calls for: tense when the Drowned press, calm otherwise.
## Once tense, it stays so until the crowd has thinned (no back-and-forth
## crossfades when the count hovers round the threshold).
func mood(round_number: int, alive: int, fog_night: bool, guardian: bool) -> String:
	if guardian or fog_night or round_number >= 12 or alive >= 14:
		return "tense"
	if state == "tense" and alive >= 6:
		return "tense"
	return "calm"


func _fade(player: AudioStreamPlayer, to_db: float, time: float, stop_after: bool) -> void:
	# A player fading out may be picked again before it is silent: its old
	# fade (and the stop at its end) must not cut the new track.
	var i := _players.find(player)
	if _tweens[i] != null and _tweens[i].is_valid():
		_tweens[i].kill()
	var tween := create_tween()
	_tweens[i] = tween
	tween.tween_property(player, "volume_db", to_db, maxf(time, 0.01)).set_trans(Tween.TRANS_SINE)
	if stop_after:
		tween.tween_callback(player.stop)
