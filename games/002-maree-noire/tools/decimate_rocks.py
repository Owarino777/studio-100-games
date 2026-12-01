"""Shrink Poly Haven photogrammetry rocks for the game (run inside Blender).

The 1k glTF rocks weigh 15-45 MB (millions of triangles). This keeps their
silhouette and textures but cuts the mesh to about TARGET triangles and the
textures to 512 px, then writes one glTF (+ .bin, .jpg) per rock into
assets/polyhaven/rocks/<id>/ (an embedded .glb lost its albedo in Godot).
Sources stay outside git in build/asset_sources/polyhaven/models/<id>/.

Usage (from the game folder):
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup \
      --python tools/decimate_rocks.py -- coastal_cliff_01 coast_rocks_01 [--target 20000]
"""
import os
import subprocess
import sys

import bpy

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
target = 20000
if "--target" in args:
    i = args.index("--target")
    target = int(args[i + 1])
    del args[i:i + 2]
GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(GAME, "build", "asset_sources", "polyhaven", "models")
OUT = os.path.join(GAME, "assets", "polyhaven", "rocks")
os.makedirs(OUT, exist_ok=True)

for asset_id in args:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, asset_id, f"{asset_id}_1k.gltf"))
    before = 0
    after = 0
    for obj in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        before += tris
        if tris > target:
            mod = obj.modifiers.new("decimate", "DECIMATE")
            mod.ratio = max(target / tris, 0.0005)
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier=mod.name)
        after += sum(len(p.vertices) - 2 for p in obj.data.polygons)
    for image in bpy.data.images:
        if image.size[0] > 512:
            image.scale(512, 512)
    folder = os.path.join(OUT, asset_id)
    os.makedirs(folder, exist_ok=True)
    out = os.path.join(folder, f"{asset_id}.gltf")
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLTF_SEPARATE", export_image_format="JPEG", export_jpeg_quality=85)
    # Blender's JPEGs fail Godot's importer (valid=false): re-encode baseline.
    for name in os.listdir(folder):
        if name.endswith(".jpg"):
            path = os.path.join(folder, name)
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-pix_fmt", "yuvj420p", "-q:v", "3", path + ".tmp.jpg"], check=True)
            os.replace(path + ".tmp.jpg", path)
    size = sum(os.path.getsize(os.path.join(folder, f)) for f in os.listdir(folder))
    print(f"ROCK {asset_id}: {before} -> {after} triangles, {size / 1e6:.2f} MB")
