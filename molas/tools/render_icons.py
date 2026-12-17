"""Ícones das peças da bandeja (render real dos .glb, fundo transparente, 256 px).

blender -b --factory-startup -P tools/render_icons.py -- <saida_dir> nome1 nome2 ...
"""
import math
import os
import sys

import bpy
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
out_dir, names = a[0], a[1:]
os.makedirs(out_dir, exist_ok=True)
for name in names:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f"assets_build/models/{name}.glb")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    center, radius = (lo + hi) / 2, max((hi - lo).length / 2, .01)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.samples = int(os.environ.get("ICONE_AMOSTRAS", "24")); sc.cycles.device = "CPU"
    sc.render.resolution_x = sc.render.resolution_y = int(os.environ.get("ICONE_TAM", "256"))
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (.5, .5, .52, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = .8
    sun = bpy.data.lights.new("s", "SUN"); sun.energy = 3.5
    so = bpy.data.objects.new("s", sun); sc.collection.objects.link(so)
    so.rotation_euler = (math.radians(45), 0, math.radians(30))
    cd = bpy.data.cameras.new("c"); cd.lens = 50
    co = bpy.data.objects.new("c", cd); sc.collection.objects.link(co); sc.camera = co
    d = radius / math.tan(cd.angle / 2) * 1.02
    az, el = math.radians(25), math.radians(12)
    co.location = center + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * d
    co.rotation_euler = (center - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(out_dir, f"{name}.png")
    bpy.ops.render.render(write_still=True)
    print("[icone]", name)
