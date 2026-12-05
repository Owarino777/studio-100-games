class_name Hud
extends CanvasLayer
## Dynamic crosshair, hitmarker, ammo, round, damage vignette and overlays.

const FONT_COLOR := Color(0.92, 0.9, 0.84)
const SODIUM := Color(1.0, 0.68, 0.35)
## Sound cues for what comes from outside a 110° view (cos 55°).
const UNSEEN_COS := 0.57
## Groans shown within this distance (the ones that matter).
const GROAN_REACH := 14.0

var player: Player
var round_label := Label.new()
var ammo_label := Label.new()
var weapon_slots := VBoxContainer.new()
var switch_hint := Label.new()
var pickup_label := Label.new()
## "Succès" ticket, top right, a few seconds per achievement.
var achievement_label := Label.new()
var _achievements_queue: Array[String] = []
var controls_card := ControlsCard.new()
var controls_hint := Label.new()
var interact_label := Label.new()
var points_label := Label.new()
var _shown_points := 0
var remedies_label := Label.new()
var bonus_label := Label.new()
## The "consigne": what to do next, under the round (Objectives).
var objective_label := Label.new()
var _objective_caption := Label.new()
## A typed page being read (quest documents).
var note_panel := PanelContainer.new()
var _note_title := Label.new()
var _note_text := Label.new()
var _note_footer := Label.new()
const NOTE_FOOTER := "[E] ranger  ·  retrouvé dans le carnet (Échap)"
var _slot_labels: Array[Label] = []
var kills_label := Label.new()
var banner := Label.new()
## Opening lines (who, where, why), typed in the lower third once.
var intro_label := Label.new()
var overlay := PanelContainer.new()
var overlay_title := Label.new()
var overlay_text := Label.new()
var crosshair := Crosshair.new()
var vignette := ColorRect.new()
var fps_label := Label.new()
var reserve_label := Label.new()
var prompt_label := Label.new()
var health_bar := HealthBar.new()

var _hurt := 0.0


func _ready() -> void:
	add_to_group("sound_cues")
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float strength = 0.0;
uniform float low_health = 0.0;
void fragment() {
	float d = distance(UV, vec2(0.5));
	float edge = smoothstep(0.35, 0.75, d);
	COLOR = vec4(0.45, 0.02, 0.02, edge * clamp(strength + low_health * 0.6, 0.0, 0.9));
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	vignette.material = mat
	add_child(vignette)
	crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)
	var caption := Label.new()
	_style(caption, 15, Color(SODIUM, 0.75))
	caption.text = "MANCHE"
	caption.position = Vector2(42, 20)
	add_child(caption)
	_style(round_label, 70, SODIUM, true)
	round_label.position = Vector2(38, 30)
	add_child(round_label)
	_style(kills_label, 16, Color(FONT_COLOR, 0.65))
	kills_label.position = Vector2(42, 112)
	add_child(kills_label)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_right = -40
	bottom.offset_bottom = -30
	bottom.alignment = BoxContainer.ALIGNMENT_END
	add_child(bottom)
	# Weapon list with the keys that select them (CoD / R6 convention):
	# the held weapon is bright, the other dimmed.
	weapon_slots.alignment = BoxContainer.ALIGNMENT_END
	weapon_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(pickup_label, 18, Color(1.0, 0.8, 0.45))
	pickup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pickup_label.modulate.a = 0.0
	bottom.add_child(pickup_label)
	bottom.add_child(weapon_slots)
	_style(switch_hint, 14, Color(FONT_COLOR, 0.5))
	switch_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	switch_hint.text = Lang.t("Molette ou %s : changer d'arme") % InputSetup.label("weapon_swap")
	bottom.add_child(switch_hint)
	var ammo_row := HBoxContainer.new()
	ammo_row.alignment = BoxContainer.ALIGNMENT_END
	ammo_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(ammo_row)
	_style(ammo_label, 58, FONT_COLOR, true)
	ammo_row.add_child(ammo_label)
	_style(reserve_label, 22, Color(FONT_COLOR, 0.55), true)
	reserve_label.size_flags_vertical = Control.SIZE_SHRINK_END
	ammo_row.add_child(reserve_label)
	# Bottom-left: health.
	health_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	health_bar.offset_left = 40
	health_bar.offset_top = -74
	health_bar.offset_right = 340
	health_bar.offset_bottom = -30
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(health_bar)
	# Points on a paper "bon de prime", slightly askew, above the health.
	var ticket_caption := Label.new()
	_style(ticket_caption, 12, Color(SODIUM, 0.7))
	ticket_caption.text = "BON DE PRIME"
	ticket_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ticket_caption.offset_left = 42
	ticket_caption.offset_top = -150
	ticket_caption.offset_bottom = -134
	add_child(ticket_caption)
	_style(points_label, 36, UiTheme.INK, true)
	UiTheme.ticket(points_label)
	points_label.custom_minimum_size = Vector2(120, 0)
	points_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	points_label.offset_left = 40
	points_label.offset_top = -138
	points_label.offset_bottom = -88
	points_label.rotation = -0.025
	add_child(points_label)
	# Remedies drunk, as small coloured tags above the points.
	_style(remedies_label, 15, Color(0.6, 1.0, 0.65))
	remedies_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	remedies_label.offset_left = 40
	remedies_label.offset_top = -176
	remedies_label.offset_bottom = -154
	add_child(remedies_label)
	_style(_objective_caption, 12, Color(SODIUM, 0.7))
	_objective_caption.text = "CONSIGNE"
	_objective_caption.position = Vector2(42, 172)
	add_child(_objective_caption)
	_style(objective_label, 17, FONT_COLOR)
	objective_label.position = Vector2(42, 188)
	add_child(objective_label)
	# Running bonus ("Double prime") under the consigne, gold.
	_style(bonus_label, 20, Color(1.0, 0.82, 0.3), true)
	bonus_label.position = Vector2(42, 224)
	add_child(bonus_label)
	# Door prompt, a little lower than the reload prompt.
	_style(interact_label, 19, FONT_COLOR)
	UiTheme.halo(interact_label, 1.6)
	interact_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	interact_label.offset_top = 104
	interact_label.offset_bottom = 134
	# Zero width, growing both ways: centred on the crosshair.
	interact_label.offset_left = 0
	interact_label.offset_right = 0
	interact_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(interact_label)
	# Contextual prompt under the crosshair (reload, empty).
	_style(prompt_label, 18, SODIUM)
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	prompt_label.offset_top = 70
	prompt_label.offset_bottom = 100
	prompt_label.offset_left = -200
	prompt_label.offset_right = 200
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(prompt_label)
	_style(banner, 72, SODIUM, true)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	# Below the round, the consigne and the bonus line (a long banner such
	# as "Le Gardien de la Fosse" ran over the consigne).
	banner.offset_top = 250
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.modulate.a = 0.0
	add_child(banner)
	_style(intro_label, 20, FONT_COLOR)
	UiTheme.halo(intro_label, 1.6)
	intro_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	intro_label.offset_top = 150
	intro_label.offset_left = -460
	intro_label.offset_right = 460
	intro_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_label.visible_ratio = 0.0
	add_child(intro_label)
	# Held Tab shows the key card; a discreet reminder says so.
	_style(controls_hint, 14, Color(FONT_COLOR, 0.45))
	controls_hint.text = "Tab : commandes"
	controls_hint.position = Vector2(42, 136)
	add_child(controls_hint)
	controls_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	controls_card.offset_left = 40
	controls_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	controls_card.visible = false
	add_child(controls_card)
	_build_note()
	_build_overlay()
	_style(fps_label, 16, Color(0.6, 1.0, 0.7))
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -220
	fps_label.offset_top = 16
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.visible = false
	add_child(fps_label)


## A sound worth seeing (GameSettings.sound_cues, for players who cannot hear
## it): its name and a chevron towards it, for a few seconds. Anything may
## call it through the "sound_cues" group. unseen_only: only when it comes
## from outside the view (a Drowned groaning behind the player), within reach.
func sound_cue(text: String, at: Vector3, unseen_only: bool = false, reach: float = 0.0) -> void:
	if not GameSettings.sound_cues or crosshair.player == null:
		return
	var p := crosshair.player
	var offset := at - p.global_position
	if reach > 0.0 and offset.length() > reach:
		return
	if unseen_only:
		var flat := Vector3(offset.x, 0.0, offset.z).normalized()
		var forward := -p.global_transform.basis.z
		if flat.dot(Vector3(forward.x, 0.0, forward.z).normalized()) > UNSEEN_COS:
			return
	crosshair.add_cue(text, at)


func bind(p: Player) -> void:
	player = p
	crosshair.player = p
	p.shot_hit.connect(func(headshot: bool, killed: bool) -> void: crosshair.hitmarker(headshot, killed))
	health_bar.player = p
	_rebuild_slots()
	p.inventory_changed.connect(_rebuild_slots)
	# The hint stays until the player has switched once: then they know.
	p.weapon_changed.connect(func(_w: WeaponState) -> void: switch_hint.visible = false)
	p.hurt.connect(func(amount: float, from: Vector3) -> void:
		_hurt = minf(_hurt + amount / 60.0, 0.9)
		crosshair.damage_from(from))


func _rebuild_slots() -> void:
	for slot in _slot_labels:
		slot.queue_free()
	_slot_labels.clear()
	for i in player.weapons.size():
		var slot := Label.new()
		_style(slot, 20, FONT_COLOR)
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slot.text = "%s   %d" % [player.weapons[i].data.shown_name().to_upper(), i + 1]
		weapon_slots.add_child(slot)
		_slot_labels.append(slot)


## Typewriter intro: types out, stays, fades.
func show_intro(text: String) -> void:
	intro_label.text = text
	intro_label.visible_ratio = 0.0
	intro_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(intro_label, "visible_ratio", 1.0, text.length() * 0.028)
	tween.tween_interval(4.5)
	tween.tween_property(intro_label, "modulate:a", 0.0, 1.5)


func set_objective(text: String) -> void:
	if text != objective_label.text and not text.is_empty() and not objective_label.text.begins_with(text.get_slice("  ·", 0)):
		# A new order: it flashes in sodium, then settles.
		objective_label.modulate = Color(1.6, 1.1, 0.7)
		create_tween().tween_property(objective_label, "modulate", Color.WHITE, 1.2)
	objective_label.text = text
	_objective_caption.visible = not text.is_empty()


func show_banner(text: String) -> void:
	banner.text = text
	var tween := create_tween()
	banner.modulate.a = 0.0
	tween.tween_property(banner, "modulate:a", 1.0, 0.6)
	tween.tween_interval(1.8)
	tween.tween_property(banner, "modulate:a", 0.0, 1.0)


## A paper ticket slides in top right: SUCCÈS and its title. Several in a
## row wait their turn.
func show_achievement(title: String) -> void:
	_achievements_queue.append(title)
	if _achievements_queue.size() == 1:
		_next_achievement()


func _next_achievement() -> void:
	if _achievements_queue.is_empty():
		return
	if achievement_label.get_parent() == null:
		_style(achievement_label, 20, UiTheme.INK, true)
		UiTheme.ticket(achievement_label)
		UiTheme.no_halo(achievement_label)
		achievement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		achievement_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		achievement_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		achievement_label.offset_top = 56
		achievement_label.offset_right = -28
		add_child(achievement_label)
	achievement_label.text = Lang.t("SUCCÈS\n%s") % Lang.t(_achievements_queue[0])
	achievement_label.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(achievement_label, "modulate:a", 1.0, 0.4)
	tween.tween_interval(3.2)
	tween.tween_property(achievement_label, "modulate:a", 0.0, 0.8)
	tween.tween_callback(func() -> void:
		_achievements_queue.pop_front()
		_next_achievement())


func show_pickup(text: String) -> void:
	pickup_label.text = text
	var tween := create_tween()
	pickup_label.modulate.a = 1.0
	tween.tween_interval(1.4)
	tween.tween_property(pickup_label, "modulate:a", 0.0, 0.6)


## `footer`: what the player can do with the page (a quest page goes in
## the notebook; the ossuary's does not).
func show_note(title: String, text: String, footer: String = NOTE_FOOTER) -> void:
	_note_footer.text = Lang.t(footer)
	_note_title.text = Lang.t(title).to_upper()
	_note_text.text = text
	note_panel.visible = true


func hide_note() -> void:
	note_panel.visible = false


func _build_note() -> void:
	var paper := StyleBoxFlat.new()
	paper.bg_color = UiTheme.PAPER
	paper.border_color = Color(0.55, 0.5, 0.42)
	paper.set_border_width_all(1)
	paper.set_content_margin_all(28)
	paper.shadow_color = Color(0, 0, 0, 0.5)
	paper.shadow_size = 10
	note_panel.add_theme_stylebox_override("panel", paper)
	note_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	note_panel.custom_minimum_size = Vector2(560, 0)
	note_panel.offset_left = -280
	note_panel.offset_right = 280
	note_panel.offset_top = -200
	note_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	note_panel.rotation = 0.012
	note_panel.visible = false
	add_child(note_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note_panel.add_child(column)
	_style(_note_title, 20, UiTheme.RED_INK)
	UiTheme.no_halo(_note_title)
	column.add_child(_note_title)
	_style(_note_text, 18, UiTheme.INK)
	UiTheme.no_halo(_note_text)
	_note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_text.custom_minimum_size = Vector2(500, 0)
	column.add_child(_note_text)
	_style(_note_footer, 13, Color(UiTheme.INK, 0.6))
	UiTheme.no_halo(_note_footer)
	_note_footer.text = NOTE_FOOTER
	_note_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_note_footer)


func show_overlay(title: String, text: String) -> void:
	overlay_title.text = title
	overlay_text.text = text
	overlay.visible = true


func hide_overlay() -> void:
	overlay.visible = false


func _process(delta: float) -> void:
	if player == null:
		return
	controls_card.visible = InputMap.has_action("controls") and Input.is_action_pressed("controls") and not get_tree().paused
	var weapon := player.weapons[player.current]
	ammo_label.text = str(weapon.ammo)
	reserve_label.text = "  / %d" % weapon.reserve
	var low := weapon.ammo <= weapon.data.mag / 4
	ammo_label.add_theme_color_override("font_color", Color(1, 0.4, 0.3) if low and not weapon.reloading else FONT_COLOR)
	if weapon.reloading:
		prompt_label.text = "RECHARGEMENT"
	elif weapon.ammo == 0 and weapon.reserve == 0:
		prompt_label.text = "PLUS DE MUNITIONS"
	elif low:
		prompt_label.text = Lang.t("RECHARGER  [R]").replace("[R]", "[%s]" % InputSetup.label("reload"))
	else:
		prompt_label.text = ""
	health_bar.queue_redraw()
	# Points roll up quickly instead of jumping.
	_shown_points = int(move_toward(_shown_points, player.points, maxf(delta * 900.0, 1.0)))
	points_label.text = "%d" % _shown_points
	interact_label.visible = not interact_label.text.is_empty()
	var names := {"tonique": "TONIQUE DU MARIN", "cafe": "CAFÉ DE QUART"}
	var tags: PackedStringArray = []
	for remedy in player.remedies:
		tags.append(names.get(remedy, remedy))
	remedies_label.text = "  ·  ".join(tags)
	for i in _slot_labels.size():
		_slot_labels[i].modulate.a = 1.0 if i == player.current else 0.38
	kills_label.text = Lang.t("%d Noyés · %d à la tête") % [player.kills, player.headshots]
	if fps_label.visible:
		fps_label.text = "%d i/s · %.1f ms" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0)]
	_hurt = move_toward(_hurt, 0.0, delta * 0.8)
	var mat := vignette.material as ShaderMaterial
	mat.set_shader_parameter("strength", _hurt)
	mat.set_shader_parameter("low_health", clampf(1.0 - player.health / 60.0, 0.0, 1.0))


func _build_overlay() -> void:
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.03, 0.04, 0.78)
	overlay.add_theme_stylebox_override("panel", bg)
	# The overlay must never swallow the click that starts or resumes the game.
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Hidden by default: menus live in GameMenu; a forgotten visible overlay
	# would darken the whole game.
	overlay.visible = false
	add_child(overlay)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	_style(overlay_title, 72, SODIUM)
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(overlay_title)
	_style(overlay_text, 22, FONT_COLOR)
	overlay_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(overlay_text)


func _style(label: Label, font_size: int, color: Color, stencil: bool = false) -> void:
	UiTheme.style(label, font_size, color, stencil)


## Crosshair whose gap follows the real spread; hitmarker on hits.
class Crosshair extends Control:
	const CUE_TIME := 2.5
	var player: Player
	var _marker := 0.0
	var _marker_color := Color.WHITE
	## Recent hits on the player: [world position, remaining time].
	var _damage: Array = []

	func damage_from(world_position: Vector3) -> void:
		_damage.append([world_position, 1.2])

	## Sounds on screen (GameSettings.sound_cues): [text, world position, time left].
	var cues: Array = []

	func add_cue(text: String, at: Vector3) -> void:
		for cue: Array in cues:
			if cue[0] == text and (cue[1] as Vector3).distance_to(at) < 4.0:
				cue[1] = at
				cue[2] = CUE_TIME
				return
		cues.append([text, at, CUE_TIME])

	func _draw_cues(c: Vector2) -> void:
		for cue: Array in cues:
			var local: Vector3 = player.global_transform.basis.inverse() * ((cue[1] as Vector3) - player.global_position)
			var angle := atan2(local.x, -local.z) - PI / 2.0
			var a := minf(float(cue[2]), 1.0)
			var dir := Vector2.from_angle(angle)
			var tip := c + dir * 235.0
			# A chevron pointing at the sound, its name just beyond it (clear of
			# the prompts under the crosshair and the banners above it).
			draw_colored_polygon(PackedVector2Array([tip + dir * 12.0, tip + dir.orthogonal() * 9.0, tip - dir.orthogonal() * 9.0]), Color(1, 1, 1, 0.8 * a))
			var text := Lang.t(cue[0])
			var width := UiTheme.TYPE.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var at := c + dir * 270.0 - Vector2(width / 2.0, -6.0)
			draw_string(UiTheme.TYPE, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0, 0.7 * a))
			draw_string(UiTheme.TYPE, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.93, 0.86, a))

	func hitmarker(headshot: bool, killed: bool) -> void:
		_marker = 0.22 if killed else 0.14
		_marker_color = Color(1.0, 0.35, 0.25) if killed else (Color(1.0, 0.8, 0.3) if headshot else Color.WHITE)

	func _process(delta: float) -> void:
		_marker = maxf(_marker - delta, 0.0)
		for entry: Array in _damage:
			entry[1] -= delta
		_damage = _damage.filter(func(entry: Array) -> bool: return entry[1] > 0.0)
		for cue: Array in cues:
			cue[2] -= delta
		cues = cues.filter(func(cue: Array) -> bool: return cue[2] > 0.0)
		queue_redraw()

	func _draw() -> void:
		if player == null or not player.alive:
			return
		var c := size / 2.0
		var weapon := player.weapons[player.current]
		var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.5
		var spread := weapon.spread(player.aim_blend > 0.5, moving)
		var fov := deg_to_rad(player.camera.fov)
		var gap := tan(deg_to_rad(spread)) / tan(fov / 2.0) * size.y / 2.0 + 4.0
		var alpha := 1.0 - player.aim_blend
		var tint: Color = GameSettings.CROSSHAIR_RGB[GameSettings.crosshair_colour]
		var shape := GameSettings.crosshair
		if alpha > 0.05:
			var col := Color(tint, 0.85 * alpha)
			var shade := Color(0, 0, 0, 0.5 * alpha)
			if shape == 0 or shape == 3:
				for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					draw_line(c + d * gap, c + d * (gap + 10.0), shade, 4.0)
					draw_line(c + d * gap, c + d * (gap + 10.0), col, 2.0)
			elif shape == 2:
				draw_arc(c, gap + 4.0, 0.0, TAU, 48, shade, 4.0, true)
				draw_arc(c, gap + 4.0, 0.0, TAU, 48, col, 2.0, true)
		# The centre dot stays when aiming down the sights (all but the cross alone).
		if shape == 0:
			draw_circle(c, 1.5, Color(tint, 0.8))
		else:
			draw_circle(c, 3.0, Color(0, 0, 0, 0.5))
			draw_circle(c, 2.0, Color(tint, 0.95))
		_draw_cues(c)
		# Where the hit came from: arc on a ring, oriented with the view.
		for entry: Array in _damage:
			var local: Vector3 = player.global_transform.basis.inverse() * ((entry[0] as Vector3) - player.global_position)
			var angle := atan2(local.x, -local.z) - PI / 2.0
			draw_arc(c, 110.0, angle - 0.35, angle + 0.35, 16, Color(1.0, 0.2, 0.15, minf(entry[1], 1.0) * 0.85), 6.0, true)
		if weapon.reloading:
			var progress := 1.0 - weapon.reload_left / weapon.reload_time()
			draw_arc(c, 22.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 32, Color(1.0, 0.68, 0.35, 0.9), 3.0, true)
		if _marker > 0.0:
			var a := minf(_marker * 8.0, 1.0)
			var col := Color(_marker_color, a)
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(c + d.normalized() * 8.0, c + d.normalized() * 17.0, col, 2.5)


## Bottom-left health: label, segmented bar that turns red when low.
class HealthBar extends Control:
	var player: Player

	func _draw() -> void:
		if player == null:
			return
		var ratio := clampf(player.health / player.max_health, 0.0, 1.0)
		var font: Font = UiTheme.TYPE
		var colour := Color(0.92, 0.9, 0.84) if ratio > 0.4 else Color(1.0, 0.3, 0.25)
		draw_string(font, Vector2(0, 14), Lang.t("SANTÉ"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(colour, 0.75))
		# A thin bar with a dark hairline: no filled black slab behind it.
		var bar := Rect2(0, 26, size.x, 8)
		draw_rect(bar.grow(1.0), Color(0, 0, 0, 0.35), false, 2.0)
		draw_rect(bar, Color(colour, 0.15))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), colour)
		for k in range(1, 4):
			var x := bar.size.x * k / 4.0
			draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Color(0, 0, 0, 0.6), 2.0)
