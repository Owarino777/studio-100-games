"""Fetch CC0 assets from the official Poly Haven API into assets/polyhaven/.

Usage (from the game folder):
  python tools/fetch_polyhaven.py --list coastal_cliff_01 coast_rocks_01     # sizes only
  python tools/fetch_polyhaven.py --models coast_rocks_01 --small            # 512 px textures
  python tools/fetch_polyhaven.py --textures stone_wall_04
  python tools/fetch_polyhaven.py --textures stone_wall_04 --res 2k          # sharp up close

Models land in assets/polyhaven/models/<id>/<id>_1k.gltf (+ .bin, textures/),
textures in assets/polyhaven/textures/<id>/{albedo,rough,normal}.jpg, the
layout StationArena already loads. --small shrinks model textures to 512 px
with ffmpeg (no Python imaging library needed). Remember the CREDITS.md line.
"""
import argparse
import json
import os
import subprocess
import sys
import urllib.request

API = "https://api.polyhaven.com"
UA = {"User-Agent": "studio-games-asset-fetch/1.0"}
ROOT = os.environ.get("PH_ROOT") or os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "polyhaven")


def get_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
        return json.load(r)


def download(url, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=300) as r, open(path, "wb") as f:
        f.write(r.read())


def shrink(path, size):
    tmp = path + ".tmp.jpg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-vf", f"scale={size}:{size}", "-q:v", "3", tmp], check=True)
    os.replace(tmp, path)


def info(asset_id):
    meta = get_json(f"{API}/info/{asset_id}")
    files = get_json(f"{API}/files/{asset_id}")
    return meta, files


def list_sizes(ids):
    for asset_id in ids:
        meta, files = info(asset_id)
        if "gltf" in files:
            g = files["gltf"]["1k"]["gltf"]
            total = g["size"] + sum(v["size"] for v in g["include"].values())
            mesh = sum(v["size"] for k, v in g["include"].items() if k.endswith(".bin"))
            print(f"{asset_id}: model 1k {total / 1e6:.1f} MB (mesh {mesh / 1e6:.1f} MB) by {', '.join(meta.get('authors', {}))}")
        else:
            total = sum(files[k]["1k"]["jpg"]["size"] for k in ("Diffuse", "Rough", "nor_gl") if k in files)
            print(f"{asset_id}: texture 1k {total / 1e6:.1f} MB by {', '.join(meta.get('authors', {}))}")


def fetch_model(asset_id, small):
    _, files = info(asset_id)
    g = files["gltf"]["1k"]["gltf"]
    folder = os.path.join(ROOT, "models", asset_id)
    download(g["url"], os.path.join(folder, f"{asset_id}_1k.gltf"))
    for rel, item in g["include"].items():
        target = os.path.join(folder, rel)
        download(item["url"], target)
        if small and rel.endswith(".jpg"):
            shrink(target, 512)
    print(f"model {asset_id} -> {folder}")


def reencode(path):
    tmp = path + ".tmp.jpg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-q:v", "4", tmp], check=True)
    os.replace(tmp, path)


def fetch_texture(asset_id, res):
    _, files = info(asset_id)
    folder = os.path.join(ROOT, "textures", asset_id)
    for key, name in (("Diffuse", "albedo"), ("Rough", "rough"), ("nor_gl", "normal")):
        # Roughness stays 1k: it reads at a distance; colour and relief carry the detail.
        size = "1k" if key == "Rough" else res
        target = os.path.join(folder, f"{name}.jpg")
        download(files[key][size]["jpg"]["url"], target)
        if size != "1k":
            reencode(target)
    print(f"texture {asset_id} -> {folder}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--list", nargs="*", default=[])
    parser.add_argument("--models", nargs="*", default=[])
    parser.add_argument("--textures", nargs="*", default=[])
    parser.add_argument("--small", action="store_true")
    parser.add_argument("--res", default="1k", help="texture resolution for colour and normal (1k, 2k)")
    args = parser.parse_args()
    if args.list:
        list_sizes(args.list)
    for asset_id in args.models:
        fetch_model(asset_id, args.small)
    for asset_id in args.textures:
        fetch_texture(asset_id, args.res)
    return 0


if __name__ == "__main__":
    sys.exit(main())
