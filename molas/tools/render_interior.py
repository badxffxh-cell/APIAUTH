"""Render interno de um cenário com o MESMO modelo de luz do jogo: cor do atlas x luz assada (cor de vértice).

Roda no Blender:  blender -b --factory-startup -P tools/render_interior.py -- <glb> <saida.png> cam_x cam_y cam_z alvo_x alvo_y alvo_z [lente_mm] [ganho]
Coordenadas do Blender (Z para cima). Não há luz nenhuma na cena: tudo vem da cor de vértice, como no shader do Godot.
"""
import math
import sys

import bpy
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
glb, out = a[0], a[1]
cam, tgt = Vector(map(float, a[2:5])), Vector(map(float, a[5:8]))
lens = float(a[8]) if len(a) > 8 else 18.0
gain = float(a[9]) if len(a) > 9 else 1.4
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
for m in bpy.data.materials:
    if not m.use_nodes:
        continue
    nt = m.node_tree
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE" and n.image and "basecolor" in n.image.name.lower()), None)
    if tex is None:
        tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None)
    emi_tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE" and n.image and "emissive" in n.image.name.lower()), None)
    out_node = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    vc = nt.nodes.new("ShaderNodeVertexColor")
    mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs["Factor"].default_value = 1
    nt.links.new(tex.outputs["Color"], mul.inputs["A"])
    nt.links.new(vc.outputs["Color"], mul.inputs["B"])
    em = nt.nodes.new("ShaderNodeEmission"); em.inputs["Strength"].default_value = gain
    if emi_tex:
        add = nt.nodes.new("ShaderNodeMix"); add.data_type = "RGBA"; add.blend_type = "ADD"; add.inputs["Factor"].default_value = 1
        nt.links.new(mul.outputs["Result"], add.inputs["A"]); nt.links.new(emi_tex.outputs["Color"], add.inputs["B"])
        nt.links.new(add.outputs["Result"], em.inputs["Color"])
    else:
        nt.links.new(mul.outputs["Result"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out_node.inputs["Surface"])
sc = bpy.context.scene
sc.render.engine = "CYCLES"; sc.cycles.samples = 8; sc.cycles.device = "CPU"
sc.render.resolution_x, sc.render.resolution_y = 960, 540
sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs["Color"].default_value = (0, 0, 0, 1)
cd = bpy.data.cameras.new("c"); cd.lens = lens
co = bpy.data.objects.new("c", cd); sc.collection.objects.link(co); sc.camera = co
co.location = cam
co.rotation_euler = (tgt - cam).to_track_quat("-Z", "Y").to_euler()
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
print("[interior]", out)
