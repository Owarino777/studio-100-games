class_name QuestNote
extends Node3D
## A document pinned to a wall: a typed page of the station's staff. Read it
## with [E]; it then goes into the journal (pause menu). The pages hint at
## the secret quest without giving the answer. Faces the node's +Z.

const REACH := 1.8

var id := ""
var title := ""
var text := ""


func setup(note_id: String, note_title: String, note_text: String) -> void:
	id = note_id
	title = note_title
	text = note_text
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.86, 0.82, 0.7)
	paper.roughness = 0.95
	paper.emission_enabled = true
	paper.emission = Color(0.25, 0.23, 0.18)
	var page := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.21, 0.297, 0.004)
	page.mesh = box
	page.material_override = paper
	page.rotation.z = randf_range(-0.08, 0.08)
	add_child(page)
	# Typed lines, too small to read from afar: an invitation to come closer.
	var lines := Label3D.new()
	lines.text = "%s\n\n%s" % [Lang.t(title).to_upper(), Lang.t(text).substr(0, 120) + "…"]
	lines.font = UiTheme.TYPE
	lines.font_size = 14
	lines.pixel_size = 0.0007
	lines.width = 260
	lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.modulate = Color(0.15, 0.12, 0.1)
	lines.outline_size = 0
	lines.position = Vector3(0, 0, 0.003)
	add_child(lines)
	var pin := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.008
	sphere.height = 0.016
	pin.mesh = sphere
	pin.position = Vector3(0, 0.13, 0.005)
	add_child(pin)


func can_reach(at: Vector3) -> bool:
	# Feet on the page's own floor: not from a roof above, nor from the
	# foot of the lighthouse under the lantern's page.
	if at.y < global_position.y - 2.0 or at.y > global_position.y + 0.3:
		return false
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() < REACH
