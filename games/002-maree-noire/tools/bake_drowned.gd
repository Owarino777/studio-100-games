extends SceneTree
## Bakes the Drowned's animations: clips from the Quaternius Universal
## Animation Libraries 1 and 2 (CC0), retargeted onto the MakeHuman
## "game_engine" skeleton of the Drowned (tools/model_drowned.py).
## Sources (not committed): build/asset_sources/ual1.glb, ual2.glb
## Usage: godot --headless --path . --script res://tools/bake_drowned.gd
##
## Retargeting, per frame: each source bone's change from its rest, taken in
## skeleton (world) space, is applied to the matching target bone. Limbs are
## first turned so their rest direction matches the source's (the mannequin
## rests in a T pose, MakeHuman in a relaxed A pose), so an arm raised
## sideways in the clip is raised sideways on the Drowned too.

const OUT := "res://assets/makehuman/drowned_anims.res"
const TARGET := "res://assets/makehuman/drowned_fisherman.gltf"
## Path of the skeleton in the Drowned's model scene (AnimationPlayer root).
const TARGET_PATH := "Rig/Skeleton3D"
const FPS := 30.0
## clip name in the game: [source, clip in the source]
const CLIPS := {
	"Zombie_Walk_Fwd": ["ual2", "Zombie_Walk_Fwd"],
	"Zombie_Idle": ["ual2", "Zombie_Idle"],
	"Zombie_Scratch": ["ual2", "Zombie_Scratch"],
	"Attack_Hook": ["ual2", "Melee_Hook"],
	"Hit_Chest": ["ual1", "Hit_Chest"],
	"Hit_Head": ["ual1", "Hit_Head"],
	"Hit_Knockback": ["ual2", "Hit_Knockback"],
	"Death01": ["ual1", "Death01"],
	"Climb_Up": ["ual2", "ClimbUp_1m_RM"],
	"Rise": ["ual2", "LayToIdle"],
}
## Torso bones keep their rest (both stand upright); everything else is
## aligned on the source's rest direction first.
const NO_ALIGN := ["Root", "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head"]
## Bone that gives each target bone its direction (towards this child).
const AIM := {
	"clavicle": "upperarm", "upperarm": "lowerarm", "lowerarm": "hand", "hand": "middle_01",
	"thigh": "calf", "calf": "foot", "foot": "ball",
}


func _initialize() -> void:
	var target_root := (load(TARGET) as PackedScene).instantiate()
	var target := target_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var library := AnimationLibrary.new()
	var sources := {}
	for clip_name: String in CLIPS:
		var spec: Array = CLIPS[clip_name]
		if not sources.has(spec[0]):
			var scene := load("res://build/asset_sources/%s.glb" % spec[0]) as PackedScene
			if scene == null:
				push_error("missing source %s.glb" % spec[0])
				quit(1)
				return
			sources[spec[0]] = scene.instantiate()
		var src_root: Node = sources[spec[0]]
		var player := src_root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var source := src_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var anim := player.get_animation(spec[1])
		if anim == null:
			push_error("missing animation %s in %s" % [spec[1], spec[0]])
			quit(1)
			return
		library.add_animation(clip_name, retarget(anim, source, target, spec[0]))
	var err := ResourceSaver.save(library, OUT, ResourceSaver.FLAG_COMPRESS)
	print("BAKE anims=%s (%d animations)" % [error_string(err), library.get_animation_list().size()])
	for node: Node in sources.values():
		node.free()
	target_root.free()
	quit(0 if err == OK else 1)


## Target bone name -> source bone name.
func bone_map(source_kind: String, target: Skeleton3D, source: Skeleton3D) -> Dictionary:
	var out := {}
	for b in target.get_bone_count():
		var t_name := target.get_bone_name(b)
		var s_name := t_name if source_kind == "ual2" else _ual1_name(t_name)
		if t_name == "head":
			s_name = "Head" if source_kind == "ual2" else "DEF-head"
		if t_name == "Root":
			s_name = "root"
		if source.find_bone(s_name) >= 0:
			out[t_name] = s_name
	return out


func _ual1_name(t: String) -> String:
	var side := ".L" if t.ends_with("_l") else (".R" if t.ends_with("_r") else "")
	var base := t.trim_suffix("_l").trim_suffix("_r")
	var names := {
		"pelvis": "DEF-hips", "spine_01": "DEF-spine.001", "spine_02": "DEF-spine.002",
		"spine_03": "DEF-spine.003", "neck_01": "DEF-neck", "clavicle": "DEF-shoulder",
		"upperarm": "DEF-upper_arm", "lowerarm": "DEF-forearm", "hand": "DEF-hand",
		"thigh": "DEF-thigh", "calf": "DEF-shin", "foot": "DEF-foot", "ball": "DEF-toe",
	}
	if names.has(base):
		return names[base] + side
	for finger: String in ["index", "middle", "ring", "pinky"]:
		if base.begins_with(finger + "_0"):
			return "DEF-f_%s.0%s%s" % [finger, base.right(1), side]
	if base.begins_with("thumb_0"):
		return "DEF-thumb.0%s%s" % [base.right(1), side]
	return ""


func retarget(anim: Animation, source: Skeleton3D, target: Skeleton3D, kind: String) -> Animation:
	var map := bone_map(kind, target, source)
	# Source tracks by bone.
	var rot_track := {}
	var pos_track := {}
	for t in anim.get_track_count():
		var path := String(anim.track_get_path(t))
		var bone := path.get_slice(":", 1)
		if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot_track[bone] = t
		elif anim.track_get_type(t) == Animation.TYPE_POSITION_3D:
			pos_track[bone] = t
	# Rest data.
	var s_rest_g := _global_rests(source)
	var t_rest_g := _global_rests(target)
	var align := {}
	for b in target.get_bone_count():
		var t_name := target.get_bone_name(b)
		align[t_name] = Quaternion.IDENTITY
		if t_name in NO_ALIGN or not map.has(t_name):
			continue
		var child := _aim_child(t_name)
		if child.is_empty() or not map.has(child) or target.find_bone(child) < 0:
			continue
		var t_dir: Vector3 = (t_rest_g[target.find_bone(child)] as Transform3D).origin - (t_rest_g[b] as Transform3D).origin
		var s_b := source.find_bone(map[t_name])
		var s_c := source.find_bone(map[child])
		var s_dir: Vector3 = (s_rest_g[s_c] as Transform3D).origin - (s_rest_g[s_b] as Transform3D).origin
		align[t_name] = Quaternion(t_dir.normalized(), s_dir.normalized())
	var height_ratio: float = (t_rest_g[target.find_bone("pelvis")] as Transform3D).origin.y \
		/ (s_rest_g[source.find_bone(map["pelvis"])] as Transform3D).origin.y

	var out := Animation.new()
	out.length = anim.length
	out.loop_mode = anim.loop_mode
	var out_rot := {}
	for b in target.get_bone_count():
		var tr := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(tr, NodePath("%s:%s" % [TARGET_PATH, target.get_bone_name(b)]))
		out_rot[b] = tr
	var pelvis_pos := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pelvis_pos, NodePath("%s:pelvis" % TARGET_PATH))
	var root_pos := -1
	if pos_track.has(map.get("Root", "")):
		root_pos = out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(root_pos, NodePath("%s:Root" % TARGET_PATH))

	var frames := int(ceil(anim.length * FPS))
	for f in frames + 1:
		var time := minf(f / FPS, anim.length)
		# Source pose in skeleton space.
		var s_pose := []
		s_pose.resize(source.get_bone_count())
		for b in source.get_bone_count():
			var name := source.get_bone_name(b)
			var rest := source.get_bone_rest(b)
			var q := rest.basis.get_rotation_quaternion()
			var p := rest.origin
			if rot_track.has(name):
				q = anim.rotation_track_interpolate(rot_track[name], time)
			if pos_track.has(name):
				p = anim.position_track_interpolate(pos_track[name], time)
			var local := Transform3D(Basis(q), p)
			var parent := source.get_bone_parent(b)
			s_pose[b] = local if parent < 0 else (s_pose[parent] as Transform3D) * local
		# Target rotations in skeleton space, then local.
		var t_glob := []
		t_glob.resize(target.get_bone_count())
		for b in target.get_bone_count():
			var t_name := target.get_bone_name(b)
			var parent := target.get_bone_parent(b)
			var parent_q: Quaternion = Quaternion.IDENTITY if parent < 0 else t_glob[parent]
			var g: Quaternion
			if map.has(t_name):
				var s_b := source.find_bone(map[t_name])
				var s_now := (s_pose[s_b] as Transform3D).basis.get_rotation_quaternion()
				var s_rest := (s_rest_g[s_b] as Transform3D).basis.get_rotation_quaternion()
				var t_rest := (t_rest_g[b] as Transform3D).basis.get_rotation_quaternion()
				g = (s_now * s_rest.inverse() * (align[t_name] as Quaternion) * t_rest).normalized()
			else:
				g = parent_q * target.get_bone_rest(b).basis.get_rotation_quaternion()
			t_glob[b] = g
			out.rotation_track_insert_key(out_rot[b], time, (parent_q.inverse() * g).normalized())
		# Hips height and travel, scaled to the Drowned's size.
		var s_pelvis := source.find_bone(map["pelvis"])
		var s_root_rest: Vector3 = (s_rest_g[s_pelvis] as Transform3D).origin
		var moved: Vector3 = ((s_pose[s_pelvis] as Transform3D).origin - s_root_rest) * height_ratio
		var t_pelvis := target.find_bone("pelvis")
		var t_parent := target.get_bone_parent(t_pelvis)
		var want: Vector3 = (t_rest_g[t_pelvis] as Transform3D).origin + moved
		var parent_g: Transform3D = t_rest_g[t_parent]
		out.position_track_insert_key(pelvis_pos, time, parent_g.affine_inverse() * want)
		if root_pos >= 0:
			var s_root := source.find_bone(map["Root"])
			var r_moved: Vector3 = ((s_pose[s_root] as Transform3D).origin - (s_rest_g[s_root] as Transform3D).origin) * height_ratio
			out.position_track_insert_key(root_pos, time, target.get_bone_rest(target.find_bone("Root")).origin + r_moved)
	return out


func _aim_child(t_name: String) -> String:
	var side := t_name.right(2) if t_name.ends_with("_l") or t_name.ends_with("_r") else ""
	var base := t_name.trim_suffix(side)
	if AIM.has(base):
		return AIM[base] + side
	# Finger segments aim at the next segment.
	for finger: String in ["index", "middle", "ring", "pinky", "thumb"]:
		for k in [1, 2]:
			if base == "%s_0%d" % [finger, k]:
				return "%s_0%d%s" % [finger, k + 1, side]
	return ""


func _global_rests(skel: Skeleton3D) -> Array:
	var out := []
	out.resize(skel.get_bone_count())
	for b in skel.get_bone_count():
		var parent := skel.get_bone_parent(b)
		var rest := skel.get_bone_rest(b)
		out[b] = rest if parent < 0 else (out[parent] as Transform3D) * rest
	return out
