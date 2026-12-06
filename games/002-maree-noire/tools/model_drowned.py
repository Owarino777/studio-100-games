"""Builds the Drowned (and the player's arms) from MakeHuman data files.

Reads only data: the hm08 base mesh (OBJ), macro targets, the "game_engine"
rig and weights (JSON) shipped with MPFB, and clothes from the MakeHuman
asset packs (.mhclo fitting tables, OBJ, textures). Nothing of the MPFB
add-on's code runs here: the fitting, rigging and skinning are done below.
Licences: core assets CC0; clothes CC0 or CC BY 4.0 (see assets/CREDITS.md).

Sources (not committed, downloaded once, see docs/ASSET_RESEARCH.md):
  build/asset_sources/makehuman/data/            asset packs, unzipped
  build/asset_sources/makehuman/mpfb_addon/mpfb/data/   base mesh, targets, rigs

Usage:
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup \
      --python tools/model_drowned.py -- build/asset_sources/makehuman assets/makehuman

Coordinates: everything is computed in the OBJ's native space (Y up,
decimetres), then converted to Blender (Z up, metres) when objects are made.
"""
import gzip
import json
import math
import os
import subprocess
import sys

import bpy
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
ROOT = os.path.abspath(ARGS[0])
OUT = os.path.abspath(ARGS[1])
ONLY = ARGS[2].split(",") if len(ARGS) > 2 else []
PACKS = os.path.join(ROOT, "data")
CORE = os.path.join(ROOT, "mpfb_addon", "mpfb", "data")
TEX_SIZE = 1024
SMALL_TEX = 512

## Each Drowned is a body (macro values as in MakeHuman: 0..1) and clothes.
## Clothes entries: (asset folder, material override or None, decimate ratio),
## listed from the innermost layer out (boots under trousers, trousers under
## sweaters).
## Material overrides recolour a garment into another period cloth:
## "oilskin_yellow" turns the work overalls into oilskin bib trousers.
OUTFITS = {
	"fisherman": {
		"macro": {"age": 0.72, "muscle": 0.6, "weight": 0.55, "height": 0.55},
		"skin": "old_caucasian_male",
		"hair": "short02",
		"clothes": [
			("toigo_ankle_boots_male", "rubber_black", 1.0),
			("toigo_fisherman_sweater", "wool_navy", 1.0),
			# The overalls come with a white T-shirt: its faces are dropped.
			("male_worksuit01", "oilskin_yellow", 1.0, {"drop_white": True}),
			("mindfront_knitted_hat_01", None, 1.0),
		],
	},
	"mechanic": {
		"macro": {"age": 0.62, "muscle": 0.55, "weight": 0.62, "height": 0.5},
		"skin": "middleage_caucasian_male",
		"hair": "short02",
		"clothes": [
			("toigo_ankle_boots_male", None, 1.0),
			# Its own cut of the body left a ragged neck above the open collar:
			# the whole body is kept and tucked under the cloth instead.
			("elvs_male_coveralls_1", "boiler_blue", 0.5, {"no_delete": True}),
		],
	},
	"sailor": {
		"macro": {"age": 0.55, "muscle": 0.62, "weight": 0.45, "height": 0.6},
		"skin": "middleage_caucasian_male",
		"hair": "short02",
		"clothes": [
			("toigo_ankle_boots_male", "rubber_black", 1.0),
			("toigo_wool_pants", None, 1.0),
			("mindfront_knitted_sweater_02", None, 1.0),
			("mindfront_knitted_hat_01", None, 1.0),
		],
	},
	"villager": {
		"macro": {"age": 0.8, "muscle": 0.45, "weight": 0.6, "height": 0.45},
		"skin": "old_caucasian_male",
		"hair": "short02",
		"clothes": [
			("toigo_ankle_boots_male", None, 1.0),
			("toigo_wool_pants", None, 1.0),
			("mindfront_knitted_sweater_01", None, 1.0),
			("elvs_male_flat_cap1", None, 1.0),
		],
	},
}

## The lab's specimen in its tank: a bare body (MakeHuman's base mesh has no
## genitals).
OUTFITS["specimen"] = {
	"macro": {"age": 0.6, "muscle": 0.5, "weight": 0.4, "height": 0.5},
	"skin": "middleage_caucasian_male",
	"hair": None,
	"clothes": [],
}

## Modern marks painted over with the cloth around them (boxes in texture
## fractions, from the top left): the coveralls carry a "MakeHuman" badge, a
## brand tag and a printed zip pull.
BLANK = {
	"overallstexture1.png": [(0.455, 0.03, 0.56, 0.08), (0.48, 0.105, 0.565, 0.185), (0.61, 0.285, 0.72, 0.395)],
}
# The relief of the same marks, in the coveralls' normal map.
BLANK["normals.png"] = BLANK["overallstexture1.png"]

## Flat recolours (multiplied over the garment's own texture, which keeps
## its folds, seams and normal map).
OVERRIDES = {
	"wool_navy": {"tint": (0.16, 0.19, 0.27), "rough": 0.95},
	"oilskin_yellow": {"tint": (0.85, 0.62, 0.12), "rough": 0.38},
	"rubber_black": {"tint": (0.09, 0.09, 0.09), "rough": 0.5},
	"boiler_blue": {"tint": (0.36, 0.48, 0.78), "rough": 0.85},
}


# ---------------------------------------------------------------- reading

def read_obj(path):
	"""Returns verts, uvs, faces [(vert ids, uv ids, group)]."""
	verts, uvs, faces = [], [], []
	group = ""
	with open(path, encoding="utf-8", errors="replace") as f:
		for line in f:
			w = line.split()
			if not w:
				continue
			if w[0] == "v":
				verts.append(Vector((float(w[1]), float(w[2]), float(w[3]))))
			elif w[0] == "vt":
				uvs.append((float(w[1]), float(w[2])))
			elif w[0] == "g":
				group = w[1] if len(w) > 1 else ""
			elif w[0] == "f":
				vi, ti = [], []
				for c in w[1:]:
					parts = c.split("/")
					vi.append(int(parts[0]) - 1)
					ti.append(int(parts[1]) - 1 if len(parts) > 1 and parts[1] else -1)
				faces.append((vi, ti, group))
	return verts, uvs, faces


def read_target(name):
	path = os.path.join(CORE, "targets", name + ".target.gz")
	out = []
	if not os.path.exists(path):
		return out
	with gzip.open(path, "rt") as f:
		for line in f:
			w = line.split()
			if len(w) == 4 and not line.startswith("#"):
				out.append((int(w[0]), Vector((float(w[1]), float(w[2]), float(w[3])))))
	return out


def read_mhclo(path):
	info = {"verts": [], "delete": set(), "scale": {}, "obj": None, "material": None}
	status = ""
	folder = os.path.dirname(path)
	with open(path, encoding="utf-8", errors="replace") as f:
		for line in f:
			w = line.split()
			if not w or line.startswith("#"):
				continue
			if status == "v":
				if w[0].lstrip("-").replace(".", "", 1).isdigit() or w[0].isnumeric():
					if len(w) == 1:
						v = int(w[0])
						info["verts"].append(((v, v, v), (1.0, 0.0, 0.0), (0.0, 0.0, 0.0)))
					else:
						info["verts"].append(((int(w[0]), int(w[1]), int(w[2])),
							(float(w[3]), float(w[4]), float(w[5])),
							(float(w[6]), float(w[7]), float(w[8]))))
					continue
				status = ""
			if status == "d":
				if w[0].isnumeric():
					seq, prev = False, 0
					for token in w:
						if token == "-":
							seq = True
						else:
							n = int(token)
							if seq:
								info["delete"].update(range(prev, n + 1))
								seq = False
							else:
								info["delete"].add(n)
							prev = n
					continue
				status = ""
			key = w[0]
			if key == "obj_file":
				info["obj"] = os.path.join(folder, w[1])
			elif key == "material":
				info["material"] = os.path.join(folder, w[1])
			elif key in ("x_scale", "y_scale", "z_scale"):
				info["scale"][key[0]] = (int(w[1]), int(w[2]), float(w[3]))
			elif key == "verts":
				status = "v"
			elif key == "delete_verts":
				status = "d"
	return info


def read_mhmat(path):
	mat = {}
	if not path or not os.path.exists(path):
		return mat
	folder = os.path.dirname(path)
	with open(path, encoding="utf-8", errors="replace") as f:
		for line in f:
			w = line.split()
			if len(w) >= 2 and w[0] in ("diffuseTexture", "normalmapTexture", "transparent", "name"):
				value = " ".join(w[1:])
				if w[0].endswith("Texture"):
					value = os.path.join(folder, os.path.basename(value))
				mat[w[0]] = value
	return mat


def find_asset(kind, name):
	for base, _dirs, files in os.walk(os.path.join(PACKS, kind)):
		if name + ".mhclo" in files:
			return os.path.join(base, name + ".mhclo")
	raise FileNotFoundError(name)


# ---------------------------------------------------------------- body

MACRO = json.load(open(os.path.join(CORE, "targets", "macrodetails", "macro.json")))["macrotargets"]


def components(name, value):
	out = []
	for part in MACRO[name]["parts"]:
		if part["lowest"] < value < part["highest"]:
			pos = (value - part["lowest"]) / (part["highest"] - part["lowest"])
			if part["low"]:
				out.append((part["low"], 1.0 - pos))
			if part["high"]:
				out.append((part["high"], pos))
	return out


def target_stack(macro):
	"""Same weighting as MakeHuman's macro sliders (male, caucasian)."""
	g = [("male", 1.0)]
	age = components("age", macro["age"])
	mus = components("muscle", macro["muscle"])
	wei = components("weight", macro["weight"])
	hei = components("height", macro["height"])
	stack = []
	for a, aw in age:
		stack.append(("macrodetails/caucasian-male-" + a, aw))
		for m, mw in mus:
			for w, ww in wei:
				stack.append(("macrodetails/universal-male-%s-%s-%s" % (a, m, w), aw * mw * ww))
				for h, hw in hei:
					stack.append(("macrodetails/height/male-%s-%s-%s-%s" % (a, m, w, h), aw * mw * ww * hw))
	return [(n, wt) for n, wt in stack if wt > 0.01]


def shaped_base(macro):
	verts, uvs, faces = read_obj(os.path.join(CORE, "3dobjs", "base.obj"))
	for name, weight in target_stack(macro):
		for idx, delta in read_target(name):
			verts[idx] += delta * weight
	return verts, uvs, faces


def joints(verts, faces):
	groups = {}
	for vi, _ti, g in faces:
		if g.startswith("joint-"):
			groups.setdefault(g, set()).update(vi)
	return {g: sum((verts[i] for i in ids), Vector()) / len(ids) for g, ids in groups.items()}


def to_blender(v, lift):
	return Vector((v.x, -v.z, v.y - lift)) * 0.1


# ---------------------------------------------------------------- building

def texture(path, size, alpha=False, tint=None):
	"""Loads a texture, shrinks it, optionally recolours it, and saves the
	result beside the exported model (JPEG, or PNG when it has alpha), so the
	glTF points at the small file and several models share it."""
	base = os.path.splitext(os.path.basename(path))[0]
	if tint:
		base += "_" + "".join("%02x" % int(c * 255) for c in tint)
	ext = ".png" if alpha else ".jpg"
	target = os.path.join(OUT, "textures", base + ext)
	if base in bpy.data.images:
		return bpy.data.images[base]
	if not os.path.exists(target):
		src = bpy.data.images.load(path)
		if max(src.size) > size:
			src.scale(size, size)
		if os.path.basename(path) in BLANK:
			_blank(src, BLANK[os.path.basename(path)])
		if tint:
			_tint_image(src, tint)
		# Godot cannot read the JPEGs Blender 5.3 writes: Blender saves a
		# PNG, ffmpeg makes the JPEG (as tools/fetch_polyhaven.py does).
		png = target if alpha else target + ".tmp.png"
		src.filepath_raw = png
		src.file_format = "PNG"
		src.save()
		bpy.data.images.remove(src)
		if not alpha:
			subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", png, "-q:v", "3", target], check=True)
			os.remove(png)
	img = bpy.data.images.load(target)
	img.name = base
	return img


def make_material(name, mhmat, override=None, alpha=False):
	if name in bpy.data.materials:
		return bpy.data.materials[name]
	mat = bpy.data.materials.new(name)
	mat.use_nodes = True
	nodes = mat.node_tree.nodes
	links = mat.node_tree.links
	bsdf = nodes["Principled BSDF"]
	bsdf.inputs["Roughness"].default_value = override["rough"] if override else 0.85
	bsdf.inputs["Specular IOR Level"].default_value = 0.3
	size = SMALL_TEX if "small" in name else TEX_SIZE
	if "diffuseTexture" in mhmat and os.path.exists(mhmat["diffuseTexture"]):
		tex = nodes.new("ShaderNodeTexImage")
		tex.image = texture(mhmat["diffuseTexture"], size, alpha, override["tint"] if override else None)
		links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
		if alpha:
			links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
	if "normalmapTexture" in mhmat and os.path.exists(mhmat["normalmapTexture"]):
		ntex = nodes.new("ShaderNodeTexImage")
		ntex.image = texture(mhmat["normalmapTexture"], SMALL_TEX)
		ntex.image.colorspace_settings.name = "Non-Color"
		nmap = nodes.new("ShaderNodeNormalMap")
		links.new(ntex.outputs["Color"], nmap.inputs["Color"])
		links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
	return mat


def _blank(img, boxes):
	import numpy as np
	w, h = img.size
	px = np.empty(w * h * 4, dtype=np.float32)
	img.pixels.foreach_get(px)
	px = px.reshape(h, w, 4)
	# Rows run bottom-up in Blender: the cloth colour is read near the badge.
	cloth = px[h - 1 - int(0.25 * h), int(0.75 * w)].copy()
	for x0, y0, x1, y1 in boxes:
		px[h - int(y1 * h):h - int(y0 * h), int(x0 * w):int(x1 * w)] = cloth
	img.pixels.foreach_set(px.ravel())


def _tint_image(img, tint):
	"""Recolours a garment texture: keeps its light and dark (weave, folds,
	wear) and replaces the hue with `tint`."""
	import numpy as np
	px = np.empty(len(img.pixels), dtype=np.float32)
	img.pixels.foreach_get(px)
	px = px.reshape(-1, 4)
	lum = px[:, 0] * 0.3 + px[:, 1] * 0.59 + px[:, 2] * 0.11
	k = 0.35 + lum * 1.3
	for c in range(3):
		px[:, c] = np.minimum(1.0, tint[c] * k)
	img.pixels.foreach_set(px.ravel())


def mesh_object(name, coords, faces, uvs, uv_faces, material, lift):
	mesh = bpy.data.meshes.new(name)
	mesh.from_pydata([to_blender(c, lift) for c in coords], [], faces)
	mesh.update()
	if uvs:
		layer = mesh.uv_layers.new(name="UVMap")
		loop = 0
		for poly, tf in zip(mesh.polygons, uv_faces):
			for k in range(poly.loop_total):
				u = uvs[tf[k]] if tf[k] >= 0 else (0.0, 0.0)
				layer.data[poly.loop_start + k].uv = u
	mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
	mesh.materials.append(material)
	obj = bpy.data.objects.new(name, mesh)
	bpy.context.scene.collection.objects.link(obj)
	return obj


def build_rig(name, joint_pos, verts, lift):
	rig_def = json.load(open(os.path.join(CORE, "rigs", "standard", "rig.game_engine.json")))
	arm = bpy.data.armatures.new(name)
	obj = bpy.data.objects.new(name, arm)
	bpy.context.scene.collection.objects.link(obj)
	bpy.context.view_layer.objects.active = obj
	bpy.ops.object.mode_set(mode="EDIT")

	def place(end):
		if end["strategy"] == "CUBE":
			return to_blender(joint_pos[end["cube_name"]], lift)
		ids = end["vertex_indices"]
		return to_blender(sum((verts[i] for i in ids), Vector()) / len(ids), lift)

	for bone_name, spec in rig_def.items():
		eb = arm.edit_bones.new(bone_name)
		eb.head = place(spec["head"])
		eb.tail = place(spec["tail"])
		if (eb.tail - eb.head).length < 1e-4:
			eb.tail = eb.head + Vector((0, 0, 0.02))
		eb.roll = spec.get("roll", 0.0)
	for bone_name, spec in rig_def.items():
		if spec["parent"]:
			arm.edit_bones[bone_name].parent = arm.edit_bones[spec["parent"]]
			arm.edit_bones[bone_name].use_connect = spec.get("use_connect", False)
	bpy.ops.object.mode_set(mode="OBJECT")
	return obj


BASE_WEIGHTS = json.load(open(os.path.join(CORE, "rigs", "standard", "weights.game_engine.json")))["weights"]
_PER_VERT = {}
for _bone, _pairs in BASE_WEIGHTS.items():
	for _v, _w in _pairs:
		_PER_VERT.setdefault(_v, []).append((_bone, _w))


def skin(obj, rig, vertex_weights):
	"""vertex_weights: list (per object vertex) of [(bone, weight)]."""
	groups = {}
	for i, pairs in enumerate(vertex_weights):
		total = sum(w for _b, w in pairs) or 1.0
		for bone, w in sorted(pairs, key=lambda p: -p[1])[:4]:
			if bone not in groups:
				groups[bone] = obj.vertex_groups.new(name=bone)
			groups[bone].add([i], w / total, "REPLACE")
	mod = obj.modifiers.new("Armature", "ARMATURE")
	mod.object = rig
	obj.parent = rig


def blend_weights(refs):
	acc = {}
	for v, w in refs:
		for bone, bw in _PER_VERT.get(v, []):
			acc[bone] = acc.get(bone, 0.0) + bw * w
	return list(acc.items())


def fit(info, verts):
	"""Places each garment vertex from its three body vertices (MakeClothes)."""
	scales = {}
	for axis, k in (("x", 0), ("y", 1), ("z", 2)):
		if axis in info["scale"]:
			a, b, ref = info["scale"][axis]
			scales[axis] = abs(verts[a][k] - verts[b][k]) / ref
		else:
			scales[axis] = 1.0
	out, weights = [], []
	for (v0, v1, v2), (w0, w1, w2), (d0, d1, d2) in info["verts"]:
		p = verts[v0] * w0 + verts[v1] * w1 + verts[v2] * w2
		p = p + Vector((d0 * scales["x"], d1 * scales["y"], d2 * scales["z"]))
		out.append(p)
		weights.append(blend_weights(((v0, w0), (v1, w1), (v2, w2))))
	return out, weights


def build_outfit(key, spec):
	for obj in list(bpy.data.objects):
		bpy.data.objects.remove(obj)
	verts, uvs, faces = shaped_base(spec["macro"])
	joint_pos = joints(verts, faces)
	body_ids = {i for vi, _t, g in faces if g == "body" for i in vi}
	lift = min(verts[i].y for i in body_ids)
	rig = build_rig("Rig", joint_pos, verts, lift)

	garments = []
	deleted = set()
	for asset, override, ratio, *opts in spec["clothes"]:
		info = read_mhclo(find_asset("clothes", asset))
		info["opts"] = opts[0] if opts else {}
		if not info["opts"].get("no_delete"):
			deleted |= info["delete"]
		garments.append((asset, override, ratio, info))

	# Body: only the "body" faces that no garment hides.
	keep = [(vi, ti) for vi, ti, g in faces if g == "body" and not (set(vi) & deleted)]
	used = sorted({i for vi, _t in keep for i in vi})
	remap = {old: new for new, old in enumerate(used)}
	skin_mat = make_material("skin_" + spec["skin"], {"diffuseTexture": _skin_texture(spec["skin"])})
	body = mesh_object("Body", [verts[i] for i in used], [[remap[i] for i in vi] for vi, _t in keep],
		uvs, [ti for _v, ti in keep], skin_mat, lift)
	skin(body, rig, [_PER_VERT.get(i, []) for i in used])

	parts = [("Eyes", "eyes", "low-poly", None, {"diffuseTexture": os.path.join(PACKS, "eyes", "materials", "brown_eye.png")}, False)]
	parts.append(("Brows", "eyebrows", "eyebrow001", None, None, True))
	if spec.get("hair"):
		parts.append(("Hair", "hair", spec["hair"], None, None, True))
	for asset, override, ratio, info in garments:
		parts.append((asset, "clothes", asset, (override, ratio, info), None, False))

	layers = [body]
	for label, kind, asset, extra, mat_spec, alpha in parts:
		info = extra[2] if extra else read_mhclo(find_asset(kind, asset))
		if label == "Hair" and _hat_covers(spec):
			continue
		g_verts, g_uvs, g_faces = read_obj(info["obj"])
		coords, weights = fit(info, verts)
		override = OVERRIDES.get(extra[0]) if extra and extra[0] else None
		mhmat = mat_spec or read_mhmat(info["material"])
		suffix = ("_" + extra[0]) if extra and extra[0] else ""
		mat = make_material(asset + suffix + ("_small" if kind != "clothes" else ""), mhmat, override, alpha)
		if info.get("opts", {}).get("drop_white"):
			g_faces = _drop_white(g_faces, g_uvs, read_mhmat(info["material"])["diffuseTexture"])
		# Keep only the vertices the remaining faces use, weights alongside
		# (renumbering one without the other scrambles the skinning).
		used = sorted({i for vi, _t, _g in g_faces for i in vi})
		remap = {old: new for new, old in enumerate(used)}
		coords = [coords[i] for i in used]
		weights = [weights[i] for i in used]
		obj = mesh_object(label, coords, [[remap[i] for i in vi] for vi, _t, _g in g_faces], g_uvs, [ti for _v, ti, _g in g_faces], mat, lift)
		skin(obj, rig, weights)
		if extra and extra[1] < 1.0:
			_decimate(obj, extra[1])
		if kind == "clothes":
			layers.append(obj)
	resolve_layers(layers, rig.data.bones["neck_01"].head_local.z - 0.01)
	return rig


def _drop_white(faces, uvs, texture_path):
	"""Drops the faces painted (near) white in the garment's texture."""
	import numpy as np
	img = bpy.data.images.load(texture_path)
	w, h = img.size
	px = np.empty(w * h * 4, dtype=np.float32)
	img.pixels.foreach_get(px)
	px = px.reshape(h, w, 4)
	kept = []
	for f in faces:
		u = sum(uvs[i][0] for i in f[1]) / len(f[1])
		v = sum(uvs[i][1] for i in f[1]) / len(f[1])
		r, g, b, _a = px[min(h - 1, int(v * h)), min(w - 1, int(u * w))]
		if min(r, g, b) < 0.8:
			kept.append(f)
	bpy.data.images.remove(img)
	return kept


def _copy_weights(src_obj, src_index, dst_obj, dst_vertex):
	src_v = src_obj.data.vertices[src_index]
	for g in list(dst_vertex.groups):
		dst_obj.vertex_groups[g.group].remove([dst_vertex.index])
	for g in src_v.groups:
		name = src_obj.vertex_groups[g.group].name
		group = dst_obj.vertex_groups.get(name) or dst_obj.vertex_groups.new(name=name)
		group.add([dst_vertex.index], g.weight, "REPLACE")


def resolve_layers(layers, neck_z):
	"""Pushes each inner layer (body, then garments in list order) back under
	every outer garment it pokes through, with a 6 mm gap: MakeHuman draws
	clothes in depth order, a game engine does not."""
	from mathutils.kdtree import KDTree
	gap = 0.006
	for i, outer in enumerate(layers):
		if i == 0:
			continue
		mesh = outer.data
		mesh.update()
		tree = KDTree(len(mesh.vertices))
		for v in mesh.vertices:
			tree.insert(v.co, v.index)
		tree.balance()
		normals = [v.normal.copy() for v in mesh.vertices]
		for inner in layers[:i]:
			# A cap is wider than the skull it sits on: pushing the head
			# under its rim only dents the brow.
			if inner.name == "Body" and ("hat" in outer.name or "cap" in outer.name):
				continue
			moved = 0
			for v in inner.data.vertices:
				# The neck is left alone: pushed along an open collar's
				# normals it crumpled into folds.
				if inner.name == "Body" and v.co.z > neck_z:
					continue
				# Skin may stand further out than cloth under cloth.
				reach, poke = (0.04, 0.03) if inner.name == "Body" else (0.025, 0.015)
				near = tree.find_n(v.co, 3)
				if not near or near[0][2] > reach:
					continue
				co = sum((c for c, _i, _d in near), Vector()) / len(near)
				n = sum((normals[k] for _c, k, _d in near), Vector()).normalized()
				depth = (v.co - co).dot(n)
				# Only a vertex that pokes through a little is under this
				# garment; one far outside is beyond its edge (a face under
				# a cap's rim).
				if -gap < depth < poke:
					v.co -= n * (depth + gap)
					moved += 1
				if inner.name == "Body" and depth < poke:
					# Skin just under a garment moves with it: a neck turning
					# inside a stiff collar no longer pokes through it.
					_copy_weights(outer, near[0][1], inner, v)
			inner.data.update()
			print("LAYER %s under %s: %d vertices moved" % (inner.name, outer.name, moved))


def _hat_covers(spec):
	return any("hat" in c[0] or "cap" in c[0] for c in spec["clothes"])


def _skin_texture(name):
	folder = os.path.join(PACKS, "skins", name)
	for f in os.listdir(folder):
		if f.endswith("diffuse.png"):
			return os.path.join(folder, f)
	raise FileNotFoundError(folder)


def _decimate(obj, ratio):
	bpy.context.view_layer.objects.active = obj
	mod = obj.modifiers.new("Decimate", "DECIMATE")
	mod.ratio = ratio
	# Decimate must run before the armature modifier.
	bpy.ops.object.modifier_move_to_index(modifier="Decimate", index=0)
	bpy.ops.object.modifier_apply(modifier="Decimate")


def export(path):
	bpy.ops.object.select_all(action="SELECT")
	bpy.ops.export_scene.gltf(filepath=path, export_format="GLTF_SEPARATE", export_texture_dir="textures",
		export_image_format="AUTO", export_jpeg_quality=85, export_skins=True, export_animations=False,
		export_morph=False, export_yup=True, export_apply=False, use_selection=True)


def main():
	os.makedirs(OUT, exist_ok=True)
	for key, spec in OUTFITS.items():
		if ONLY and key not in ONLY:
			continue
		build_outfit(key, spec)
		count = 0
		for o in bpy.data.objects:
			if o.type == "MESH":
				o.data.calc_loop_triangles()
				count += len(o.data.loop_triangles)
		export(os.path.join(OUT, "drowned_%s.gltf" % key))
		print("DROWNED %s triangles=%d" % (key, count))


main()
