"""Kit compartilhado das receitas do MOLAS (roda dentro do Blender, via make_model.py).

Uso numa receita:
    import os, sys
    sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
    import molas_kit as mk

Convenção: metros, Z para cima, frente do personagem para -Y (vira +Z no glTF/Godot).
Pontos do Maestro: data/maestro_rig.json (fonte única, lida também pelo Godot).
"""
from __future__ import annotations

import json
import math
import os
import random

import bmesh
import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))


# ----------------------------------------------------------------------------- dados
def rig(nome: str = "maestro") -> dict:
    with open(os.path.join(ROOT, "data", "rigs", f"{nome}.json"), encoding="utf-8") as f:
        return json.load(f)


def V(p) -> Vector:
    return Vector(p)


def mirror_x(p):
    return (-p[0], p[1], p[2])


# ----------------------------------------------------------------------------- formas orientadas
def orient(ob, p0, p1):
    """Alinha o eixo Z local do objeto ao segmento p0 -> p1 (centro no meio)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob.location = (p0 + p1) / 2
    ob.rotation_mode = "XYZ"
    ob.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    bpy.context.view_layer.update()
    return ob


def limb(lp, name, p0, p1, r0, r1=None, verts=8, mat=None, bevel=0.0):
    """Tronco de cone entre dois pontos (membros, canos, ossos). r0 em p0, r1 em p1.

    Membros compridos ganham anéis no meio: se só houver vértices nas pontas (enterradas no ombro/cotovelo),
    a AO assada nessas pontas escurece o membro inteiro.
    """
    d = (Vector(p1) - Vector(p0)).length
    ob = lp.cylinder(name, radius=r0, depth=max(d, 1e-4), verts=verts, mat=mat,
                     radius_top=(r0 if r1 is None else r1), bevel_width=bevel)
    cortes = int(d / .14) if d > .2 and verts >= 6 else 0
    if cortes:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        lados = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > d * .9]
        bmesh.ops.subdivide_edges(bm, edges=lados, cuts=cortes, use_grid_fill=False)
        bm.to_mesh(ob.data)
        bm.free()
    return orient(ob, p0, p1)


def disc(lp, name, center, normal, r, depth, verts=10, mat=None, r_front=None, bevel=0.0):
    """Disco/cilindro curto com a face de cima apontando para 'normal' (juntas, botões, olhos)."""
    c, n = Vector(center), Vector(normal).normalized()
    return limb(lp, name, c - n * depth / 2, c + n * depth / 2, r, r_front, verts, mat, bevel)


def cut(lp, target, cutter):
    """Booleana de diferença com as transformações atualizadas antes (evita matriz velha)."""
    bpy.context.view_layer.update()
    return lp.boolean(target, cutter)


def blob(lp, name, center, radii, mat, subdiv=2, jit=0.0, seed=1):
    """Elipsoide (icosfera escalada) com irregularidade opcional."""
    ob = lp.ico(name, radius=1.0, subdiv=subdiv, loc=center, mat=mat, scale=radii)
    if jit:
        lp.jitter(ob, jit, seed=seed, keep_base=False)
    return ob


def ring_points(center, rx, ry, n=12, plane="XY", phase=0.0):
    cx, cy, cz = center
    pts = []
    for i in range(n):
        a = phase + 2 * math.pi * i / n
        if plane == "XY":
            pts.append((cx + rx * math.cos(a), cy + ry * math.sin(a), cz))
        elif plane == "XZ":
            pts.append((cx + rx * math.cos(a), cy, cz + ry * math.sin(a)))
        else:  # YZ
            pts.append((cx, cy + rx * math.cos(a), cz + ry * math.sin(a)))
    return pts


def arc_points(center, r, a0, a1, n=8, plane="XZ"):
    cx, cy, cz = center
    out = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        if plane == "XZ":
            out.append((cx + r * math.cos(a), cy, cz + r * math.sin(a)))
        else:
            out.append((cx, cy + r * math.cos(a), cz + r * math.sin(a)))
    return out


def helix(lp, name, base, radius, height, turns, wire_r, pts_per_turn=8, sides=4, mat=None):
    """Mola helicoidal (fio enrolado) ao longo de +Z."""
    n = int(turns * pts_per_turn)
    pts = []
    for i in range(n + 1):
        t = i / n
        a = 2 * math.pi * turns * t
        pts.append((base[0] + radius * math.cos(a), base[1] + radius * math.sin(a), base[2] + height * t))
    return lp.tube(name, pts, radius=wire_r, sides=sides, mat=mat)


def jagged_ring(lp, name, center, normal, r, depth, mat, teeth=10, amp=0.25, seed=3):
    """Borda rasgada (pele/tecido rasgado): cilindro curto com a borda da frente serrilhada."""
    ob = disc(lp, name, center, normal, r, depth, verts=teeth * 2, mat=mat)
    rnd = random.Random(seed)
    zmax = max(v.co.z for v in ob.data.vertices)
    for v in ob.data.vertices:
        if abs(v.co.z - zmax) < 1e-5:
            v.co.z += rnd.uniform(-amp, amp * 0.3) * depth * 4
    return ob


# ----------------------------------------------------------------------------- cenário: grades
def quad_grid(lp, name, origin, u, v, nu, nv, mat, mat2=None, pattern=None, jit=0.0, seed=7):
    """Grade de quads a partir de 'origin' ao longo dos vetores u e v. Normal = u x v.

    Subdividida de propósito: a luz é assada na cor de vértice, então o cenário precisa de vértices.
    pattern(i, j) -> 0/1 escolhe mat/mat2 por célula (xadrez, faixas, tijolos).
    """
    o, u, v = Vector(origin), Vector(u), Vector(v)
    bm = bmesh.new()
    rnd = random.Random(seed)
    grid = []
    for j in range(nv + 1):
        row = []
        for i in range(nu + 1):
            p = o + u * (i / nu) + v * (j / nv)
            if jit and 0 < i < nu and 0 < j < nv:
                n = u.cross(v).normalized()
                p = p + n * rnd.uniform(-jit, jit)
            row.append(bm.verts.new(p))
        grid.append(row)
    for j in range(nv):
        for i in range(nu):
            f = bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
            if mat2 is not None:
                f.material_index = (pattern(i, j) if pattern else (i + j) % 2)
    ob = lp._obj_from_bm(name, bm, mat)
    if mat2 is not None:
        ob.data.materials.append(mat2)
    return ob


def checker(i, j):
    return (i + j) % 2


# ----------------------------------------------------------------------------- luz assada
def bake_light(ob, lights, ambient=(0.02, 0.022, 0.03), samples=64, name="LUZ"):
    """Assa a luz difusa (direta + indireta, sem a cor do material) na cor de vértice.

    No Godot o shader do cenário faz albedo * COLOR (unshaded): a luz principal sai de graça no celular.
    lights: [{"type": "POINT"|"AREA"|"SPOT", "loc": (x,y,z), "energy": W, "color": "#hex",
              "size": m, "rot": (graus), "spot": graus}]
    """
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.device = "CPU"
    if sc.world is None:
        sc.world = bpy.data.worlds.new("World")
    sc.world.use_nodes = True
    bg = sc.world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (*ambient, 1.0)
    bg.inputs["Strength"].default_value = 1.0
    made = []
    for i, L in enumerate(lights):
        ld = bpy.data.lights.new(f"bake_{i}", L.get("type", "POINT"))
        ld.energy = L.get("energy", 100)
        c = L.get("color", "#ffffff").lstrip("#")
        ld.color = tuple(int(c[k:k + 2], 16) / 255 for k in (0, 2, 4))
        if ld.type == "AREA":
            ld.size = L.get("size", 1.0)
            if "size_y" in L:
                ld.shape = "RECTANGLE"
                ld.size_y = L["size_y"]
        elif ld.type in ("POINT", "SPOT"):
            ld.shadow_soft_size = L.get("size", 0.1)
        if ld.type == "SPOT":
            ld.spot_size = math.radians(L.get("spot", 60))
            ld.spot_blend = 0.4
        lo = bpy.data.objects.new(f"bake_{i}", ld)
        sc.collection.objects.link(lo)
        lo.location = L["loc"]
        lo.rotation_euler = [math.radians(a) for a in L.get("rot", (0, 0, 0))]
        made.append(lo)

    ca = ob.data.color_attributes.new(name, "BYTE_COLOR", "CORNER")
    ob.data.color_attributes.active_color = ca
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bk = sc.render.bake
    bk.use_pass_direct = True
    bk.use_pass_indirect = True
    bk.use_pass_color = False
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS")
    smooth_corner_colors(ob.data, name)

    # material: base * luz (para o preview do Blender ficar igual ao jogo)
    m = ob.data.materials[0]
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    link = bsdf.inputs["Base Color"].links[0] if bsdf.inputs["Base Color"].links else None
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = name
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    if link:
        nt.links.new(link.from_socket, mix.inputs["A"])
    nt.links.new(attr.outputs["Color"], mix.inputs["B"])
    nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    for lo in made:
        bpy.data.objects.remove(lo, do_unlink=True)
    bpy.context.view_layer.update()
    return ca


def smooth_corner_colors(me, attr_name, cos_thresh=0.9):
    """Média da luz assada por vértice entre faces de mesma orientação: tira as manchas triangulares
    das paredes sem borrar as quinas (faces com normais diferentes ficam separadas)."""
    from collections import defaultdict
    ca = me.color_attributes[attr_name]
    groups = defaultdict(list)
    for p in me.polygons:
        for li in p.loop_indices:
            groups[me.loops[li].vertex_index].append((li, p.normal.copy()))
    for items in groups.values():
        clusters = []
        for li, n in items:
            for c in clusters:
                if c[0].dot(n) > cos_thresh:
                    c[1].append(li)
                    break
            else:
                clusters.append([n, [li]])
        for _n, lis in clusters:
            if len(lis) < 2:
                continue
            acc = [0.0, 0.0, 0.0]
            for li in lis:
                col = ca.data[li].color
                for k in range(3):
                    acc[k] += col[k]
            avg = [a / len(lis) for a in acc]
            for li in lis:
                ca.data[li].color = (*avg, 1.0)


# ----------------------------------------------------------------------------- MAESTRO (coruja regente)
def maestro_mats(lp, worn=False):
    if not worn:
        return dict(
            pena=lp.material("pena", "#8c5a32", 0.85),
            pena_esc=lp.material("pena_escura", "#5c3a22", 0.9),
            creme=lp.material("creme", "#ead6ab", 0.8),
            casaca=lp.material("casaca", "#a8322c", 0.7),
            laranja=lp.material("laranja", "#e48a28", 0.55),
            carvao=lp.material("carvao", "#2e2b33", 0.6),
        )
    return dict(
        pena=lp.material("pena", "#6c5643", 0.95),
        pena_esc=lp.material("pena_escura", "#463729", 0.95),
        creme=lp.material("creme", "#b3a586", 0.9),
        casaca=lp.material("casaca", "#6b3631", 0.9),
        laranja=lp.material("laranja", "#9e6e3b", 0.8),
        carvao=lp.material("carvao", "#262428", 0.7),
        aco=lp.material("aco", "#8d9299", 0.45, metallic=0.3),
    )


def feather_fan(lp, name, n, width, length, depth, mat, loc, rot, notch=0.45):
    """Leque de n penas pontudas (mão-asa, cauda, topete)."""
    pts = [(-width / 2, 0.0)]
    for i in range(n):
        x0 = -width / 2 + width * i / n
        x1 = -width / 2 + width * (i + 1) / n
        xm = (x0 + x1) / 2
        tip = -length * (0.85 + 0.15 * math.sin(math.pi * (i + 0.5) / n))
        pts.append((xm, tip))
        if i < n - 1:
            pts.append((x1, tip * notch))
    pts.append((width / 2, 0.0))
    return lp.extrude_profile(name, pts, depth=depth, loc=loc, rot=rot, mat=mat)


def build_maestro_body(lp, R, worn=False, M=None):
    """Pele do corpo (sem cabeça): tronco, casaca, asas-braço, pernas, cauda."""
    M = M or maestro_mats(lp, worn)
    objs = []
    # tronco em ovo (coruja é redonda), levemente achatado na profundidade
    torso = lp.lathe("tronco", [(0, .66), (.2, .69), (.31, .8), (.37, .98), (.38, 1.15), (.36, 1.3),
                                (.3, 1.45), (.2, 1.56), (0, 1.6)], segments=12, mat=M["pena"])
    torso.scale = (1.0, 0.86, 1.0)
    torso.location = (0, 0.02, 0)
    objs.append(torso)
    # peito creme com marcas em V (detalhe terciário)
    belly = blob(lp, "peito", (0, -.2, 1.08), (.24, .14, .3), M["creme"], subdiv=2, jit=.02, seed=3)
    objs.append(belly)
    vee = [(-.045, 0), (0, -.032), (.045, 0), (.045, .014), (0, -.016), (-.045, .014)]
    for k, (x, z) in enumerate([(-.07, 1.2), (.07, 1.2), (0, 1.1), (-.09, 1.0), (.09, 1.0), (0, .9)]):
        if worn and k in (1, 4):
            continue
        objs.append(lp.extrude_profile(f"v{k}", vee, depth=.03, loc=(x, -.335 + abs(x) * .25, z), mat=M["pena_esc"]))

    # casaca de regente: casca aberta na frente + abas compridas atrás
    coat = lp.lathe("casaca", [(.355, .9), (.39, 1.0), (.405, 1.16), (.385, 1.31), (.33, 1.45),
                                (.24, 1.545), (0, 1.56)], segments=12, mat=M["casaca"])
    coat.scale = (1.0, 0.9, 1.0)
    coat.location = (0, 0.03, 0)
    cutter = lp.box("corte", size=(.36, .5, .8), loc=(0, -.36, 1.2), mat=M["carvao"])
    lp.taper(cutter, top_scale=.55, axis="z")
    coat = cut(lp, coat, cutter)
    objs.append(coat)
    tail_l = [(0, 0), (.15, 0), (.12, -.52), (.06, -.6), (.02, -.5)]
    tail_r = [(-x, z) for x, z in tail_l]
    if worn:
        tail_r = [(0, 0), (-.15, 0), (-.13, -.3), (-.09, -.27), (-.06, -.36), (-.02, -.28)]
    objs.append(lp.extrude_profile("aba_l", tail_l, depth=.03, loc=(.02, .37, .98), rot=(-10, 0, 0), mat=M["casaca"]))
    objs.append(lp.extrude_profile("aba_r", tail_r, depth=.03, loc=(-.02, .37, .98), rot=(-10, 0, 0), mat=M["casaca"]))
    for k, z in enumerate([1.03, 1.2]):
        for s in (-1, 1):
            objs.append(disc(lp, f"botao{k}{s}", (s * .2, -.3, z), (s * .4, -1, 0), .026, .02, verts=8, mat=M["laranja"]))
    # gravata-borboleta
    for s in (-1, 1):
        objs.append(limb(lp, f"gravata{s}", (s * .11, -.245, 1.53), (0, -.26, 1.53), .055, .015, verts=4, mat=M["carvao"]))
    objs.append(blob(lp, "no_gravata", (0, -.265, 1.53), (.032, .025, .032), M["carvao"], subdiv=1))
    # gola de penas
    ruff = lp.lathe("gola", [(.17, 1.5), (.28, 1.54), (.23, 1.62), (.14, 1.64)], segments=12, mat=M["pena_esc"])
    lp.jitter(ruff, .012, seed=5, keep_base=False)
    ruff.location = (0, .02, 0)
    objs.append(ruff)

    # braços (mangas da casaca) e mãos-asa
    for side, sx in (("l", -1), ("r", 1)):
        sh, el, ha = R[f"ombro_{side}"], R[f"cotovelo_{side}"], R[f"mao_{side}"]
        objs.append(blob(lp, f"ombreira_{side}", sh, (.12, .12, .11), M["casaca"], subdiv=2))
        objs.append(limb(lp, f"braco_{side}", sh, el, .1, .086, verts=8, mat=M["casaca"]))
        objs.append(blob(lp, f"cotovelo_{side}", el, (.088, .088, .088), M["casaca"], subdiv=1))
        if worn and side == "l":
            # antebraço rasgado: pele acabou, aparece o endoesqueleto com fios
            objs.append(jagged_ring(lp, "rasgo_manga", V(el) + (V(ha) - V(el)) * .18, V(ha) - V(el), .09, .06,
                                    M["casaca"], teeth=8, amp=.35, seed=11))
            objs.append(limb(lp, "osso_antebraco", el, ha, .03, .026, verts=6, mat=M["aco"]))
            objs.append(lp.tube("fio_antebraco", [V(el) + V((.03, -.03, 0)), V(el) * .5 + V(ha) * .5 + V((.05, -.05, .02)),
                                                  V(ha) + V((.02, -.02, .03))], radius=.009, sides=4, mat=M["casaca"]))
            objs.append(blob(lp, "punho_l", ha, (.05, .05, .05), M["aco"], subdiv=1))
            continue
        objs.append(limb(lp, f"antebraco_{side}", el, ha, .086, .072, verts=8, mat=M["casaca"]))
        cuff_c = V(el) + (V(ha) - V(el)) * .92
        objs.append(disc(lp, f"punho_{side}", cuff_c, V(ha) - V(el), .082, .05, verts=8, mat=M["creme"]))
        d = (V(ha) - V(el)).normalized()
        pitch = math.degrees(math.atan2(-d.y, -d.z))
        hand = feather_fan(lp, f"mao_{side}", 3 if not (worn and side == "r") else 2, .17, .2, .045,
                           M["pena_esc"], loc=V(ha) + d * .02, rot=(pitch, 0, sx * 12))
        objs.append(hand)
    # batuta na mão direita
    hr = V(R["mao_r"])
    objs.append(limb(lp, "batuta", hr + V((0, .02, -.04)), hr + V((.14, -.32, .3)), .013, .005, verts=6,
                     mat=M["creme"]))
    objs.append(blob(lp, "cabo_batuta", hr + V((.01, -.01, -.02)), (.025, .025, .04), M["laranja"], subdiv=1))

    # pernas: calça de penas + canela laranja + garras
    for side, sx in (("l", -1), ("r", 1)):
        hp, kn, an = R[f"quadril_{side}"], R[f"joelho_{side}"], R[f"tornozelo_{side}"]
        thigh = limb(lp, f"coxa_{side}", hp, kn, .15, .11, verts=8, mat=M["pena"])
        lp.jitter(thigh, .01, seed=21 if side == "l" else 22, keep_base=False)
        objs.append(thigh)
        objs.append(limb(lp, f"canela_{side}", kn, an, .065, .05, verts=8, mat=M["laranja"]))
        objs.append(blob(lp, f"joelho_pena_{side}", V(kn) + V((0, -.01, .03)), (.115, .11, .08), M["pena_esc"],
                         subdiv=1, jit=.08, seed=23))
        base = V((an[0], an[1], .045))
        for k, dx in enumerate((-.07, 0, .07)):
            tip = base + V((dx * 1.1, -.19, -.025))
            objs.append(limb(lp, f"dedo_{side}{k}", base, tip, .035, .024, verts=6, mat=M["laranja"]))
            objs.append(limb(lp, f"garra_{side}{k}", tip, tip + V((dx * .2, -.05, -.015)), .022, .0, verts=5,
                             mat=M["carvao"]))
        objs.append(limb(lp, f"dedo_tras_{side}", base, base + V((0, .12, -.02)), .03, .02, verts=6, mat=M["laranja"]))
    # cauda de penas
    objs.append(feather_fan(lp, "cauda", 4 if not worn else 3, .34, .3, .04, M["pena_esc"],
                            loc=(0, .3, .78), rot=(-55, 0, 0)))

    if worn:
        # buraco no peito: a pele foi arrancada e aparecem costelas de aço
        hole = blob(lp, "buraco", (.11, -.3, 1.02), (.13, .14, .14), M["carvao"], subdiv=2, jit=.25, seed=31)
        for nm in ("tronco", "peito"):
            o = next(x for x in objs if x.name == nm)
            objs[objs.index(o)] = cut(lp, o, lp.duplicate(hole, f"cut_{nm}"))
        bpy.data.objects.remove(hole, do_unlink=True)
        for k, z in enumerate((.96, 1.04, 1.12)):
            objs.append(lp.tube(f"costela{k}", [(.0, -.2, z), (.1, -.27, z + .01), (.2, -.22, z)],
                                radius=.014, sides=4, mat=M["aco"]))
        objs.append(lp.tube("fio_peito", [(.04, -.2, .95), (.12, -.29, 1.02), (.18, -.24, 1.12)], radius=.01,
                            sides=4, mat=M["casaca"]))
    return objs


def build_maestro_head(lp, R, worn=False, M=None, jaw=True):
    """Máscara/cabeça: crânio de penas, disco facial em coração, olhos enormes, bico, cartola amassada."""
    M = M or maestro_mats(lp, worn)
    eye = lp.material("olho", "#f2b42c" if not worn else "#b48d3a", 0.35)
    shine = lp.material("brilho", "#fff4d6", 0.3, emission="#fff0c8", emission_strength=2.0)
    C = V(R["cabeca"])
    objs = []
    skull = blob(lp, "cranio", C, (.34, .29, .3), M["pena"], subdiv=2, jit=.025, seed=41)
    objs.append(skull)
    objs.append(blob(lp, "bochecha", C + V((0, -.06, -.12)), (.3, .22, .16), M["pena"], subdiv=2, jit=.02, seed=42))
    # disco facial (dois discos em coração; profundidades diferentes = sem z-fighting)
    for k, sx in enumerate((-1, 1)):
        objs.append(disc(lp, f"disco_{k}", C + V((sx * .115, -.25 - .012 * k, .0)), (0, -1, 0), .165, .06, verts=12,
                         mat=M["creme"], r_front=.14))
    # olhos
    for k, sx in enumerate((-1, 1)):
        ec = C + V((sx * .115, -.29 - .012 * k, .02))
        if worn and sx < 0:
            # olho arrancado: soquete escuro e o olho de metal do endoesqueleto lá dentro
            objs.append(disc(lp, "soquete", ec + V((0, .01, 0)), (0, -1, 0), .075, .03, verts=10, mat=M["carvao"]))
            objs.append(blob(lp, "olho_metal", ec + V((0, -.005, 0)), (.045, .03, .045), M["aco"], subdiv=1))
            objs.append(blob(lp, "brilho_l", ec + V((0, -.04, 0)), (.012, .008, .012), shine, subdiv=1))
            continue
        e = lp.lathe(f"olho_{k}", [(0, 0), (.088, 0), (.083, .028), (.058, .052), (0, .062)], segments=12, mat=eye)
        e.rotation_euler = (math.radians(90), 0, 0)
        e.location = ec
        objs.append(e)
        p = lp.lathe(f"pupila_{k}", [(0, 0), (.045, 0), (.04, .018), (0, .026)], segments=10, mat=M["carvao"])
        p.rotation_euler = (math.radians(90), 0, 0)
        p.location = ec + V((sx * -.008, -.05, -.004))
        objs.append(p)
        objs.append(blob(lp, f"brilho_{k}", ec + V((sx * -.024, -.078, .018)), (.012, .006, .012), shine, subdiv=1))
        # sobrancelha severa de regente
        objs.append(lp.extrude_profile(f"sobrancelha_{k}", [(-.1, 0), (.1, .0), (.08, .035), (-.1, .02)], depth=.05,
                                       loc=C + V((sx * .11, -.3, .115)), rot=(0, sx * -16, 0), mat=M["pena_esc"]))
    # bico (superior fixo; inferior separado no personagem para abrir no susto)
    up_len = .17 if not worn else .12
    objs.append(limb(lp, "bico_sup", C + V((0, -.27, -.02)), C + V((0, -.27 - up_len, -.12)), .065, .0, verts=8,
                     mat=M["laranja"]))
    if jaw:
        objs.extend(build_maestro_jaw(lp, R, worn, M))
    # tufos de orelha
    for k, sx in enumerate((-1, 1)):
        if worn and sx > 0:
            continue
        tuft = lp.extrude_profile(f"tufo_{k}", [(-.06, 0), (.06, 0), (.035, .1), (.0, .15), (-.03, .09)], depth=.05,
                                  loc=C + V((sx * .27, .02, .1)), rot=(0, sx * 48, 0), mat=M["pena_esc"])
        objs.append(tuft)
    # cartola amassada, inclinada, com fita vermelha
    hat = lp.lathe("cartola", [(0, 0), (.27, 0), (.28, .018), (.175, .025), (.168, .1), (.178, .24), (.172, .32),
                               (0, .33)], segments=12, mat=M["carvao"])
    rnd = random.Random(44 if not worn else 45)
    for vtx in hat.data.vertices:
        if vtx.co.z > .2:
            vtx.co.z -= rnd.uniform(0, .06 if not worn else .1)
            vtx.co.x += rnd.uniform(-.015, .015)
        if vtx.co.z > .3:
            vtx.co.z -= .03 * (1 + vtx.co.x / .18)
    band = lp.lathe("fita", [(.181, .035), (.186, .04), (.186, .09), (.18, .095)], segments=12, mat=M["casaca"])
    for o in (hat, band):
        o.location = C + V((.05, .02, .24))
        o.rotation_euler = (math.radians(-6), math.radians(14), 0)
        objs.append(o)
    if worn:
        hole = blob(lp, "rasgo_cartola", C + V((.12, -.02, .45)), (.07, .12, .07), M["carvao"], subdiv=1, jit=.3,
                    seed=46)
        i = objs.index(hat)
        objs[i] = cut(lp, hat, hole)
    return objs


def build_maestro_jaw(lp, R, worn=False, M=None):
    M = M or maestro_mats(lp, worn)
    h = V(R["bico_charneira"])
    jaw_len = .14 if not worn else .1
    return [limb(lp, "bico_inf", h + V((0, -.01, 0)), h + V((0, -jaw_len, -.07)), .048, .0, verts=8, mat=M["laranja"])]


def build_maestro_endo(lp, R):
    """Endoesqueleto do Maestro: estrutura de aço, juntas de latão, fios, olhos mecânicos."""
    aco = lp.material("aco", "#a2a7ae", 0.4, metallic=0.35)
    aco_esc = lp.material("aco_escuro", "#5d6168", 0.5, metallic=0.3)
    latao = lp.material("latao", "#c29a45", 0.35, metallic=0.45)
    fio = lp.material("fio", "#9b2f24", 0.6)
    olho = lp.material("olho_endo", "#ddd4bf", 0.4)
    pupila = lp.material("pupila_endo", "#28252a", 0.5)
    objs = []
    hip = V(R["quadril"])
    pel = lp.box("pelve", size=(.42, .2, .13), loc=hip, mat=aco_esc, bevel_width=.015)
    lp.taper(pel, .8, "z")
    objs.append(pel)
    for side in ("l", "r"):
        hp, kn, an = V(R[f"quadril_{side}"]), V(R[f"joelho_{side}"]), V(R[f"tornozelo_{side}"])
        objs.append(disc(lp, f"junta_quadril_{side}", hp, (1, 0, 0), .055, .07, verts=10, mat=latao))
        objs.append(limb(lp, f"femur_{side}", hp, kn, .045, .038, verts=6, mat=aco))
        objs.append(disc(lp, f"junta_joelho_{side}", kn, (1, 0, 0), .045, .06, verts=10, mat=latao))
        objs.append(limb(lp, f"tibia_{side}", kn, an, .038, .032, verts=6, mat=aco))
        objs.append(disc(lp, f"junta_tornozelo_{side}", an, (1, 0, 0), .035, .05, verts=8, mat=latao))
        foot = lp.box(f"pe_{side}", size=(.13, .22, .035), loc=(an.x, an.y - .05, .018), mat=aco_esc, bevel_width=.008)
        objs.append(foot)
        for k, dx in enumerate((-.045, 0, .045)):
            b = V((an.x + dx, an.y - .15, .03))
            objs.append(limb(lp, f"garra_endo_{side}{k}", b, b + V((dx * .4, -.09, -.02)), .014, .0, verts=5, mat=aco))
    # pistões hidráulicos nas coxas (detalhe secundário que dá massa ao endo)
    for side in ("l", "r"):
        hp, kn = V(R[f"quadril_{side}"]), V(R[f"joelho_{side}"])
        off = V((0, -.06, 0))
        objs.append(limb(lp, f"pistao_coxa_{side}", hp + off + V((0, 0, -.05)), (hp + kn) / 2 + off, .028, .028, verts=8, mat=aco_esc))
        objs.append(limb(lp, f"haste_coxa_{side}", (hp + kn) / 2 + off, kn + off + V((0, 0, .04)), .014, .014, verts=6, mat=aco))
    # coluna com vértebras de latão
    neck = V(R["pescoco"])
    objs.append(limb(lp, "coluna", hip + V((0, .04, .05)), neck + V((0, 0, -.02)), .03, .026, verts=6, mat=aco_esc))
    for k in range(5):
        z = hip.z + .14 + k * .16
        objs.append(disc(lp, f"vertebra{k}", (0, .04, z), (0, 0, 1), .046, .03, verts=8, mat=latao))
    # caixa torácica: 3 aros + esterno
    for k, (z, rx) in enumerate(((1.04, .25), (1.18, .27), (1.32, .24))):
        objs.append(lp.tube(f"costela{k}", ring_points((0, .02, z), rx, .2, n=12), radius=.016, sides=4, mat=aco,
                            closed=True))
    objs.append(limb(lp, "esterno", (0, -.18, .98), (0, -.17, 1.36), .016, .016, verts=6, mat=aco))
    # ombros e braços
    objs.append(limb(lp, "clavicula", R["ombro_l"], R["ombro_r"], .03, .03, verts=6, mat=aco_esc))
    for side in ("l", "r"):
        sh, el, ha = V(R[f"ombro_{side}"]), V(R[f"cotovelo_{side}"]), V(R[f"mao_{side}"])
        objs.append(disc(lp, f"junta_ombro_{side}", sh, (1, 0, 0), .055, .07, verts=10, mat=latao))
        objs.append(limb(lp, f"umero_{side}", sh, el, .04, .035, verts=6, mat=aco))
        objs.append(disc(lp, f"junta_cotovelo_{side}", el, (1, 0, 0), .04, .055, verts=8, mat=latao))
        objs.append(limb(lp, f"radio_{side}", el, ha, .034, .028, verts=6, mat=aco))
        d = (ha - el).normalized()
        for k, off in enumerate(((-.03, 0, 0), (.0, -.03, 0), (.03, 0, 0))):
            b = ha + V(off) * .6
            tip = b + d * .1 + V(off) * .8
            objs.append(limb(lp, f"dedo_endo_{side}{k}", b, tip, .011, .006, verts=5, mat=aco))
        objs.append(lp.tube(f"fio_braco_{side}", [sh + V((0, -.03, -.03)), (sh + el) / 2 + V((0, -.04, 0)),
                                                  el + V((0, -.03, .02)), (el + ha) / 2 + V((0, -.035, 0))],
                            radius=.008, sides=4, mat=fio))
    # pistões dos braços e caixa de força nas costas
    for side in ("l", "r"):
        sh, el = V(R[f"ombro_{side}"]), V(R[f"cotovelo_{side}"])
        off = V((0, .06, 0))
        objs.append(limb(lp, f"pistao_braco_{side}", sh + off + V((0, 0, -.06)), (sh + el) / 2 + off, .024, .024, verts=8, mat=aco_esc))
        objs.append(limb(lp, f"haste_braco_{side}", (sh + el) / 2 + off, el + off, .012, .012, verts=6, mat=aco))
    caixa = lp.box("caixa_forca", size=(.26, .11, .3), loc=(0, .17, 1.18), mat=aco_esc, bevel_width=.012)
    objs.append(caixa)
    objs.append(lp.box("etiqueta_caixa", size=(.14, .01, .07), loc=(0, .228, 1.24), mat=latao, bevel_width=.003))
    for sx in (-1, 1):
        objs.append(disc(lp, f"terminal{sx}", (sx * .08, .228, 1.1), (0, 1, 0), .018, .02, verts=6, mat=fio))
    # pescoço e cabeça (gaiola + olhos mecânicos + bico de chapa)
    C = V(R["cabeca"])
    objs.append(limb(lp, "pescoco", neck, C + V((0, .02, -.12)), .034, .03, verts=6, mat=aco_esc))
    objs.append(disc(lp, "base_cranio", C + V((0, .0, -.13)), (0, 0, 1), .2, .035, verts=10, mat=aco_esc, r_front=.17))
    for sx in (-1, 1):
        objs.append(limb(lp, f"haste_cranio{sx}", C + V((sx * .15, 0, -.12)), C + V((sx * .25, 0, -.02)), .014, .014, verts=4, mat=aco))
    objs.append(disc(lp, "anel_pescoco", neck + V((0, 0, .06)), (0, 0, 1), .05, .03, verts=8, mat=latao))
    objs.append(lp.tube("aro_cabeca", ring_points(C + V((0, .0, -.02)), .26, .23, n=12), radius=.012, sides=4,
                        mat=aco, closed=True))
    objs.append(lp.tube("arco_cabeca", arc_points(C + V((0, .02, -.02)), .25, 0, 180, n=8, plane="XZ"), radius=.012,
                        sides=4, mat=aco))
    objs.append(lp.tube("arco_cabeca2", arc_points(C + V((0, 0, -.02)), .23, 20, 160, n=6, plane="YZ"),
                        radius=.012, sides=4, mat=aco))
    for k, sx in enumerate((-1, 1)):
        ec = C + V((sx * .115, -.2, .02))
        objs.append(disc(lp, f"soquete_{k}", ec + V((0, .03, 0)), (0, -1, 0), .07, .05, verts=10, mat=aco_esc))
        objs.append(blob(lp, f"olho_endo_{k}", ec + V((0, -.02, 0)), (.06, .05, .06), olho, subdiv=2))
        objs.append(blob(lp, f"pupila_endo_{k}", ec + V((0, -.068, 0)), (.026, .012, .026), pupila, subdiv=1))
    objs.append(limb(lp, "bico_chapa", C + V((0, -.2, -.04)), C + V((0, -.34, -.11)), .05, .0, verts=4, mat=aco_esc))
    objs.append(limb(lp, "mandibula_chapa", V(R["bico_charneira"]) + V((0, .02, 0)),
                     V(R["bico_charneira"]) + V((0, -.1, -.06)), .036, .0, verts=4, mat=aco_esc))
    # feixe de fios descendo pelas costas
    objs.append(lp.tube("fio_coluna", [hip + V((.05, .1, .05)), (hip + neck) / 2 + V((.07, .12, 0)),
                                       neck + V((.04, .09, 0)), C + V((.05, .12, -.1))], radius=.011, sides=4, mat=fio))
    objs.append(lp.tube("fio_coluna2", [hip + V((-.05, .1, .05)), (hip + neck) / 2 + V((-.06, .11, .05)),
                                        neck + V((-.04, .08, 0))], radius=.009, sides=4, mat=fio))
    return objs


# ----------------------------------------------------------------------------- finalização segura
def finalize(lp, name, objs, **kw):
    """Finalização segura: converte peças com modificadores antes, guarda a normal de cada face e desvira depois.

    1) Evita uma entrada velha (None) em view_layer.objects no Blender 4.5 quando o finalize remove objetos.
    2) lp.finalize recalcula normais; numa sala fechada isso vira paredes/teto para FORA (no Godot, com culling,
       a parede some). Guardamos a normal de criação de cada face e desviramos o que o recalculo inverteu.
    3) AO (ao=True) roda depois da correção, para assar no lado certo.
    """
    ao = kw.pop("ao", False)
    objs = [lp.to_mesh(o) if (o.type != "MESH" or o.modifiers) else o for o in objs]
    bpy.context.view_layer.update()
    total = 0
    for o in objs:
        me = o.data
        attr = me.attributes.get("nrm0") or me.attributes.new("nrm0", "FLOAT_VECTOR", "FACE")
        nmat = o.matrix_world.to_3x3().inverted_safe().transposed()
        for p in me.polygons:
            attr.data[p.index].vector = (nmat @ p.normal).normalized()
        total += sum(len(p.vertices) - 2 for p in me.polygons)
    budget = kw.get("target_tris")
    print(f"[mk] {name}: {total} tris antes do finalize" + (f" (orçamento {budget}; DECIMA)" if budget and total > budget else ""))
    ob = lp.finalize(name, objs, **kw)
    flipped = fix_normals(ob)
    print(f"[mk] {name}: {flipped} faces desviradas")
    try:
        raw = os.path.join(ROOT, "assets_build", "models", "raw")
        os.makedirs(raw, exist_ok=True)
        with open(os.path.join(raw, f"{name}.kit.json"), "w", encoding="utf-8") as fh:
            json.dump({"tris_antes": total, "orcamento": budget, "decimou": bool(budget and total > budget), "faces_desviradas": flipped}, fh)
    except OSError:
        pass
    if ao:
        lp.bake_vertex_ao(ob)
        bpy.context.view_layer.update()
    return ob


def fix_normals(ob) -> int:
    me = ob.data
    attr = me.attributes.get("nrm0")
    if attr is None:
        return 0
    bad = [p.index for p in me.polygons
           if Vector(attr.data[p.index].vector).length > .5 and p.normal.dot(Vector(attr.data[p.index].vector)) < 0]
    me.attributes.remove(me.attributes["nrm0"])
    if bad:
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        bmesh.ops.reverse_faces(bm, faces=[bm.faces[i] for i in bad])
        bm.to_mesh(me)
        bm.free()
        me.update()
    return len(bad)


# ----------------------------------------------------------------------------- cenário: paredes e grades multi-material
def grid_mats(lp, name, origin, u, v, nu, nv, mats, pick=None):
    """Grade de quads (normal = u x v) com material escolhido por célula: pick(centro, i, j) -> índice em mats."""
    o, u, v = Vector(origin), Vector(u), Vector(v)
    bm = bmesh.new()
    g = [[bm.verts.new(o + u * (i / nu) + v * (j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            f = bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
            if pick:
                c = o + u * ((i + .5) / nu) + v * ((j + .5) / nv)
                f.material_index = pick(c, i, j)
    ob = lp._obj_from_bm(name, bm, mats[0])
    for m in mats[1:]:
        ob.data.materials.append(m)
    return ob


def wall(lp, name, p0, p1, h, mats, pick=None, openings=(), cell=.5, row=.4, z0=0.0):
    """Parede de p0 a p1 (vista de cima, percorra a sala no sentido horário para a face apontar para dentro).

    openings: [(t0, t1, topo)] em metros ao longo da parede: vão do chão até 'topo' (portas, arcos).
    pick(centro, i, j) escolhe o material por altura/posição (rodapé, faixa, parte de cima).
    """
    p0, p1 = Vector((p0[0], p0[1], z0)), Vector((p1[0], p1[1], z0))
    L = (p1 - p0).length
    d = (p1 - p0) / L
    cuts = sorted({0.0, L, *[t for op in openings for t in op[:2]]})
    parts = []
    for a, b in zip(cuts, cuts[1:]):
        if b - a < 1e-4:
            continue
        mid = (a + b) / 2
        top_open = next((op[2] for op in openings if op[0] <= mid <= op[1]), None)
        zb = top_open if top_open is not None else 0.0
        if zb >= h:
            continue
        nu = max(1, round((b - a) / cell))
        nv = max(1, round((h - zb) / row))
        parts.append(grid_mats(lp, f"{name}_{len(parts)}", p0 + d * a + Vector((0, 0, zb)), d * (b - a),
                               Vector((0, 0, h - zb)), nu, nv, mats, pick))
    return parts


def bands(*limits):
    """pick por altura: bands(1.0, 1.15) -> índice 0 abaixo de 1.0, 1 até 1.15, 2 acima."""
    def pick(c, i, j):
        for k, z in enumerate(limits):
            if c.z < z:
                return k
        return len(limits)
    return pick


def checker_xy(size):
    def pick(c, i, j):
        return (math.floor(c.x / size + 1e-6) + math.floor(c.y / size + 1e-6)) % 2
    return pick


def star(r_out, r_in, n=5, rot=90.0):
    pts = []
    for k in range(n * 2):
        a = math.radians(rot + k * 180 / n)
        r = r_out if k % 2 == 0 else r_in
        pts.append((r * math.cos(a), r * math.sin(a)))
    return pts


def frame_box(lp, name, center, w, h, depth, t, mat, axis="Y"):
    """Moldura retangular (4 réguas) no plano XZ (axis Y) ou YZ (axis X)."""
    cx, cy, cz = center
    out = []
    if axis == "Y":
        out.append(lp.box(f"{name}_t", (w, depth, t), (cx, cy, cz + h / 2 - t / 2), mat=mat, bevel_width=.004))
        out.append(lp.box(f"{name}_b", (w, depth, t), (cx, cy, cz - h / 2 + t / 2), mat=mat, bevel_width=.004))
        out.append(lp.box(f"{name}_l", (t, depth, h), (cx - w / 2 + t / 2, cy, cz), mat=mat, bevel_width=.004))
        out.append(lp.box(f"{name}_r", (t, depth, h), (cx + w / 2 - t / 2, cy, cz), mat=mat, bevel_width=.004))
    else:
        out.append(lp.box(f"{name}_t", (depth, w, t), (cx, cy, cz + h / 2 - t / 2), mat=mat, bevel_width=.004))
        out.append(lp.box(f"{name}_b", (depth, w, t), (cx, cy, cz - h / 2 + t / 2), mat=mat, bevel_width=.004))
        out.append(lp.box(f"{name}_l", (depth, t, h), (cx, cy - w / 2 + t / 2, cz), mat=mat, bevel_width=.004))
        out.append(lp.box(f"{name}_r", (depth, t, h), (cx, cy + w / 2 - t / 2, cz), mat=mat, bevel_width=.004))
    return out


def chair(lp, name, loc, rot_z, wood, metal):
    x, y, z = loc
    out = []
    c, s = math.cos(math.radians(rot_z)), math.sin(math.radians(rot_z))

    def R(dx, dy):
        return (x + dx * c - dy * s, y + dx * s + dy * c)
    out.append(lp.box(f"{name}_assento", (.42, .4, .04), (*R(0, 0), .45), rot=(0, 0, rot_z), mat=wood))
    out.append(lp.box(f"{name}_encosto", (.42, .04, .36), (*R(0, .19), .7), rot=(0, 0, rot_z), mat=wood))
    for k, (dx, dy) in enumerate(((-.18, -.17), (.18, -.17), (-.18, .17), (.18, .17))):
        out.append(lp.cylinder(f"{name}_perna{k}", .018, .45, 4, (*R(dx, dy), .225), mat=metal))
    return out
