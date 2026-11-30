class_name MareeGame
extends Node3D
## Root of the prototype: arena, player, HUD, round spawner, pause and death.

var arena: StationArena
var player: Player
var hud: Hud
var round_number := 0
var drowned_alive: Array[Drowned] = []
var auto_start := true

var _to_spawn := 0
var _spawn_timer := 0.0
var _intermission := 0.0
var _rng := RandomNumberGenerator.new()
var _ambience := AudioStreamPlayer.new()
var _bell := AudioStreamPlayer.new()


func _ready() -> void:
	# The root keeps handling input while paused; the world itself pauses.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_rng.randomize()
	arena = StationArena.new()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.global_position = arena.player_start
	player.died.connect(_on_player_died)
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	_ambience.stream = Sfx.get_stream("ambience")
	_ambience.volume_db = -16.0
	add_child(_ambience)
	_ambience.play()
	_bell.stream = Sfx.get_stream("round")
	_bell.volume_db = -6.0
	add_child(_bell)
	if auto_start:
		_intermission = 2.5
	if DisplayServer.get_name() != "headless":
		# The world waits for the first click instead of running behind the title.
		get_tree().paused = true
		hud.show_overlay("MARÉE NOIRE", "Cliquez pour jouer\n\nZQSD / WASD  déplacement  ·  Maj  sprint  ·  Espace  saut\nClic gauche  tir  ·  Clic droit  visée  ·  R  recharger  ·  1 / 2  armes  ·  Échap  pause")
	print("MAREE_READY")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = true
		hud.show_overlay("PAUSE", "Cliquez pour reprendre  ·  Échap pour quitter")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") and get_tree().paused:
		get_tree().quit()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if not player.alive:
			get_tree().paused = false
			get_tree().reload_current_scene()
			return
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_tree().paused = false
		hud.hide_overlay()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if get_tree().paused or not player.alive:
		return
	if _intermission > 0.0:
		_intermission -= delta
		if _intermission <= 0.0:
			start_round(round_number + 1)
		return
	if _to_spawn > 0:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0 and drowned_alive.size() < RoundRules.MAX_ALIVE:
			_spawn_timer = RoundRules.spawn_interval(round_number)
			spawn_drowned(arena.spawn_points[_rng.randi_range(0, arena.spawn_points.size() - 1)])
			_to_spawn -= 1
	elif drowned_alive.is_empty() and round_number > 0:
		_intermission = 6.0
		hud.show_banner("Marée basse")


func start_round(number: int) -> void:
	round_number = number
	_to_spawn = RoundRules.drowned_count(number)
	_spawn_timer = 1.0
	hud.round_label.text = _roman(number)
	hud.show_banner("Manche %d" % number)
	_bell.play()
	print("MAREE_ROUND %d" % number)


func spawn_drowned(at: Vector3) -> Drowned:
	var drowned := Drowned.new()
	drowned.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(drowned)
	drowned.global_position = at + Vector3(_rng.randf_range(-1.5, 1.5), 0, _rng.randf_range(-1.5, 1.5))
	drowned.setup(RoundRules.drowned_health(max(round_number, 1)), RoundRules.drowned_speed(max(round_number, 1), _rng.randf()), player)
	drowned.died.connect(_on_drowned_died)
	drowned_alive.append(drowned)
	return drowned


func _on_drowned_died(drowned: Drowned, headshot: bool) -> void:
	drowned_alive.erase(drowned)
	print("MAREE_KILL head=%s" % headshot)


func _on_player_died() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_overlay("ENGLOUTI", "Manche %d  ·  %d Noyés  ·  %d à la tête\n\nCliquez pour recommencer" % [round_number, player.kills, player.headshots])
	print("MAREE_DEAD round=%d kills=%d" % [round_number, player.kills])


static func _roman(n: int) -> String:
	var values := [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
	var out := ""
	var rest := n
	for pair: Array in values:
		while rest >= pair[0]:
			out += pair[1]
			rest -= pair[0]
	return out


## Physical keys, so ZQSD (AZERTY) and WASD (QWERTY) both work.
static func _setup_input() -> void:
	var keys := {
		"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
		"jump": KEY_SPACE, "sprint": KEY_SHIFT, "reload": KEY_R, "weapon_1": KEY_1, "weapon_2": KEY_2, "pause": KEY_ESCAPE,
	}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = keys[action]
		InputMap.action_add_event(action, key)
	for pair: Array in [["fire", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT]]:
		if InputMap.has_action(pair[0]):
			continue
		InputMap.add_action(pair[0])
		var button := InputEventMouseButton.new()
		button.button_index = pair[1]
		InputMap.action_add_event(pair[0], button)
