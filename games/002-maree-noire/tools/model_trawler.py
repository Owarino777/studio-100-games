"""Models the station's trawler in Blender and exports it as glTF.

A 1960s Breton side trawler (chalutier latéral), about 11 m: lofted hull
with a sheer rising to the bow, cruiser stern, bulwarks, rubbing strake,
red antifouling below the waterline, white wheelhouse aft with its stack,
foremast with a derrick, two trawl gallows on the starboard side, the
winch and a heap of net. Original model made for MARÉE NOIRE (CC0).

Usage (Blender 5.x, headless):
  blender -b --factory-startup --python tools/model_trawler.py -- <out.glb>
Blender is Z-up with the bow along +Y; the glTF exporter turns it Y-up
with the bow along -Z. The waterline is at height 0.
"""
import math
import sys

import bmesh
import bpy

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "trawler.glb"
STERN_Y = -5.0
BOW_Y = 6.0
STATIONS = 26
POINTS = 10
BEAM = 2.1


def material(name, rgb, rough=0.6, metal=0.0, double=False):
    m = bpy.data.materials.new(name)
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    m.use_backface_culling = not double
    return m


def half_beam(t):
    if t > 0.55:
        return BEAM * max(math.cos((t - 0.55) / 0.45 * math.pi / 2.0), 0.0) ** 0.75 + 0.03
    if t < 0.18:
        return BEAM * (0.72 + 0.28 * math.sin(t / 0.18 * math.pi / 2.0))
    return BEAM


def keel(t):
    if t > 0.78:
        return -1.35 + 1.05 * ((t - 0.78) / 0.22) ** 1.6
    if t < 0.12:
        return -1.35 + 0.75 * (1.0 - t / 0.12) ** 1.5
    return -1.35


def sheer(t):
    return 0.9 + 0.9 * max(t - 0.45, 0.0) ** 1.7 / 0.55 ** 1.7 - 0.08 * math.sin(t * math.pi)


def section(t):
    """Half section, keel to deck edge: (x, z) pairs."""
    b, k, s = half_beam(t), keel(t), sheer(t)
    vee = min(max((t - 0.6) / 0.35, 0.0), 1.0)
    pts = []
    for i in range(POINTS):
        u = i / (POINTS - 1)
        round_x = b * math.sin(u * math.pi / 2.0) ** 0.45
        round_z = k + (s - k) * (1.0 - math.cos(u * math.pi / 2.0)) ** 1.1
        vee_x = b * u
        vee_z = k + (s - k) * u ** 0.9
        pts.append((round_x * (1 - vee) + vee_x * vee, round_z * (1 - vee) + vee_z * vee))
    return pts


def hull(red, black):
    mesh = bpy.data.meshes.new("Hull")
    obj = bpy.data.objects.new("Hull", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(black)
    obj.data.materials.append(red)
    bm = bmesh.new()
    rows = []
    for j in range(STATIONS):
        t = j / (STATIONS - 1)
        y = STERN_Y + (BOW_Y - STERN_Y) * t
        sec = section(t)
        right = [bm.verts.new((x, y, z)) for x, z in sec]
        left = [bm.verts.new((-x, y, z)) for x, z in sec]
        rows.append((right, left))
    for j in range(STATIONS - 1):
        for side in (0, 1):
            a, b = rows[j][side], rows[j + 1][side]
            for i in range(POINTS - 1):
                quad = [a[i], b[i], b[i + 1], a[i + 1]] if side == 0 else [a[i], a[i + 1], b[i + 1], b[i]]
                f = bm.faces.new(quad)
                f.material_index = 1 if sum(v.co.z for v in quad) / 4.0 < 0.0 else 0
    # Stern: close the cruiser stern with a fan to its keel point.
    right, left = rows[0]
    ring = right[::-1] + left[1:]
    centre = bm.verts.new((0.0, STERN_Y - 0.05, 0.3))
    for i in range(len(ring) - 1):
        f = bm.faces.new([centre, ring[i + 1], ring[i]])
        f.material_index = 1 if ring[i].co.z < 0.0 else 0
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    coords = [([v.co.copy() for v in right], [v.co.copy() for v in left]) for right, left in rows]
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    return obj, coords


def deck_and_bulwark(rows, wood, black, white):
    # Deck: a strip of quads between the two deck edges, station by station.
    mesh = bpy.data.meshes.new("Deck")
    obj = bpy.data.objects.new("Deck", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(wood)
    bm = bmesh.new()
    edge = []
    for right, left in rows:
        r, l = right[-1], left[-1]
        edge.append((bm.verts.new((r.x, r.y, r.z - 0.05)), bm.verts.new((l.x, l.y, l.z - 0.05))))
    for j in range(len(edge) - 1):
        bm.faces.new([edge[j][0], edge[j + 1][0], edge[j + 1][1], edge[j][1]])
    bm.to_mesh(mesh)
    bm.free()
    # Bulwark: the topsides carried up 0.55 m, slightly inboard, both faces.
    mesh = bpy.data.meshes.new("Bulwark")
    obj = bpy.data.objects.new("Bulwark", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(black)
    obj.data.materials.append(white)
    bm = bmesh.new()
    for side in (0, 1):
        sign = 1.0 if side == 0 else -1.0
        low, high = [], []
        for right, left in rows:
            c = (right if side == 0 else left)[-1]
            low.append(bm.verts.new((c.x - sign * 0.02, c.y, c.z)))
            high.append(bm.verts.new((c.x - sign * 0.05, c.y, c.z + 0.55)))
        for j in range(len(low) - 1):
            f = bm.faces.new([low[j], low[j + 1], high[j + 1], high[j]])
            f.material_index = 0
        # White capping rail along the top.
        for j in range(len(high) - 1):
            a, b = high[j].co, high[j + 1].co
            v = [bm.verts.new((a.x - sign * 0.06, a.y, a.z)), bm.verts.new((b.x - sign * 0.06, b.y, b.z)),
                 bm.verts.new((b.x + sign * 0.04, b.y, b.z + 0.06)), bm.verts.new((a.x + sign * 0.04, a.y, a.z + 0.06))]
            f = bm.faces.new(v)
            f.material_index = 1
    bm.to_mesh(mesh)
    bm.free()
    # A white sheer stripe on the hull, just under the deck edge.
    mesh = bpy.data.meshes.new("Stripe")
    obj = bpy.data.objects.new("Stripe", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(white)
    bm = bmesh.new()
    for side in (0, 1):
        sign = 1.0 if side == 0 else -1.0
        a_row, b_row = [], []
        for right, left in rows[1:]:
            c = (right if side == 0 else left)[-1]
            a_row.append(bm.verts.new((c.x + sign * 0.015, c.y, c.z - 0.22)))
            b_row.append(bm.verts.new((c.x + sign * 0.015, c.y, c.z - 0.12)))
        for j in range(len(a_row) - 1):
            quad = [a_row[j], a_row[j + 1], b_row[j + 1], b_row[j]]
            bm.faces.new(quad if side == 0 else quad[::-1])
    bm.to_mesh(mesh)
    bm.free()


def box(name, size, at, mat, rot=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=at, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    obj.data.materials.append(mat)
    return obj


def tube(name, radius, length, at, mat, rot=(0.0, 0.0, 0.0), verts=12):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=length, location=at, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    return obj


def deck_height(y):
    t = (y - STERN_Y) / (BOW_Y - STERN_Y)
    return sheer(t) - 0.05


def superstructure(white, black, glass, steel, red, wood, net):
    dz = deck_height(-2.0)
    # Wheelhouse aft, its roof and windows all round.
    box("Wheelhouse", (2.2, 2.0, 1.9), (0.0, -2.2, dz + 0.95), white)
    box("Roof", (2.5, 2.3, 0.1), (0.0, -2.2, dz + 1.95), black)
    box("Front windows", (1.9, 0.04, 0.45), (0.0, -1.19, dz + 1.45), glass)
    for x in (-1.11, 1.11):
        box("Side windows", (0.04, 1.4, 0.4), (x, -2.1, dz + 1.45), glass)
    box("Door", (0.04, 0.7, 1.5), (1.11, -2.75, dz + 0.75), black)
    # Stack with a red band, a mast lamp on the roof.
    tube("Stack", 0.22, 1.8, (0.0, -3.0, dz + 2.6), black)
    tube("Stack band", 0.235, 0.3, (0.0, -3.0, dz + 3.05), red)
    tube("Roof mast", 0.04, 1.6, (0.0, -1.7, dz + 2.75), steel, verts=8)
    # Foremast with a crosstree and a derrick boom.
    fz = deck_height(2.6)
    tube("Foremast", 0.1, 7.0, (0.0, 2.6, fz + 3.5), white)
    box("Crosstree", (1.6, 0.1, 0.1), (0.0, 2.6, fz + 5.4), white)
    tube("Derrick", 0.07, 4.2, (0.0, 1.2, fz + 1.9), steel, rot=(math.radians(-62), 0.0, 0.0))
    # Starboard trawl gallows, fore and aft: inverted U of steel tube.
    for y in (3.4, -3.7):
        gz = deck_height(y)
        x = half_beam((y - STERN_Y) / (BOW_Y - STERN_Y)) - 0.1
        for dy in (-0.45, 0.45):
            tube("Gallows leg", 0.07, 2.3, (x + 0.15, y + dy, gz + 1.1), steel, rot=(0.0, math.radians(-12), 0.0))
        tube("Gallows top", 0.07, 1.0, (x + 0.38, y, gz + 2.2), steel, rot=(math.radians(90), 0.0, 0.0))
        tube("Block", 0.16, 0.12, (x + 0.42, y, gz + 2.0), black, rot=(0.0, math.radians(90), 0.0))
    # Trawl winch before the wheelhouse.
    wz = deck_height(-0.4)
    box("Winch base", (1.6, 0.7, 0.5), (0.0, -0.4, wz + 0.25), steel)
    for x in (-0.55, 0.55):
        tube("Drum", 0.32, 0.45, (x, -0.4, wz + 0.75), red, rot=(0.0, math.radians(90), 0.0))
    # Net heaped on the foredeck, fish boxes, a life ring.
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=0.9, location=(-0.4, 1.4, deck_height(1.4) + 0.15))
    heap = bpy.context.active_object
    heap.name = "Net"
    heap.scale = (1.1, 1.3, 0.35)
    heap.data.materials.append(net)
    bpy.ops.object.shade_smooth()
    for i, (x, y) in enumerate([(0.9, 0.9), (0.9, 0.4), (0.95, 0.65)]):
        box("Fish box", (0.55, 0.38, 0.25), (x, y, deck_height(y) + 0.13 + (0.25 if i == 2 else 0.0)), wood)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.3, minor_radius=0.06, location=(0.0, -1.17, dz + 0.9), rotation=(math.radians(90), 0.0, 0.0))
    ring = bpy.context.active_object
    ring.name = "Life ring"
    ring.data.materials.append(red)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    red = material("Antifouling", (0.32, 0.06, 0.04), 0.8)
    black = material("Topsides", (0.025, 0.03, 0.04), 0.45, double=True)
    white = material("White paint", (0.72, 0.7, 0.64), 0.6, double=True)
    wood = material("Deck planks", (0.24, 0.18, 0.12), 0.85, double=True)
    glass = material("Wheelhouse glass", (0.04, 0.06, 0.07), 0.08, 0.3)
    steel = material("Galvanised steel", (0.35, 0.35, 0.34), 0.45, 0.8)
    net = material("Trawl net", (0.12, 0.16, 0.1), 0.95)
    hull_obj, rows = hull(red, black)
    deck_and_bulwark(rows, wood, black, white)
    superstructure(white, black, glass, steel, red, wood, net)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True)
    print("TRAWLER exported", OUT)


main()
