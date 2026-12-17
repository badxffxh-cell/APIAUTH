"""Salão com o palco da banda (CAM 1A/1B). Sala 12 x 10 m, palco elevado no fundo (+Y).

Lugares da banda no palco: Maestro no púlpito (0, 3.6, 0.6); bateria (Tamborim), microfone (Dona Cabrita) e
caixa de mágica (Dentuço) já ficam no palco. Luz assada: canhões do palco, pendentes das mesas e lua nas janelas.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402

X, Y, H = 6.0, 5.0, 3.6
SY, SH = 2.4, 0.6  # início e altura do palco


def drape(lp, name, width, height, folds, amp, mat, loc, rotz=0.0):
    pts = []
    for i in range(folds * 2 + 1):
        x = -width / 2 + width * i / (folds * 2)
        pts.append((x, amp if i % 2 else 0.0))
    back = [(x, z + .04) for x, z in reversed(pts)]
    ob = lp.extrude_profile(name, pts + back, depth=height, loc=loc, rot=(90, 0, rotz), mat=mat)
    return ob


def build(lp):
    m = lambda n, c, r=.8, **k: lp.material(n, c, r, **k)  # noqa: E731
    creme, carvao = m("piso_creme", "#cdc1a2"), m("piso_carvao", "#34323a")
    rodape, faixa, parede = m("rodape", "#3b4f4c"), m("faixa", "#8e2f2a"), m("parede", "#a39c80")
    teto = m("teto", "#2f2e36", .95)
    tabua_a, tabua_b = m("tabua_a", "#6e4a30", .7), m("tabua_b", "#5c3d27", .7)
    veludo, veludo_esc = m("veludo", "#8a1f24", .9), m("veludo_esc", "#5e1418", .95)
    azul, amarelo = m("azul", "#22325c", .9), m("amarelo", "#e0b33a", .6)
    toalha_v, toalha_c = m("toalha_v", "#a8322c", .85), m("toalha_c", "#e6d3a6", .85)
    madeira, aco = m("madeira", "#7a5236", .7), m("aco", "#8c9196", .5, metallic=.25)
    lamp = m("lampada", "#ffd08a", .3, emission="#ffcf80", emission_strength=4)
    lua = m("janela", "#1b2a44", .2, emission="#2a3f66", emission_strength=.8)
    o = []
    o.append(mk.grid_mats(lp, "piso", (-X, -Y, 0), (2 * X, 0, 0), (0, SY + Y, 0), 24, 15, [creme, carvao], mk.checker_xy(.5)))
    o.append(mk.grid_mats(lp, "teto", (-X, Y, H), (2 * X, 0, 0), (0, -2 * Y, 0), 12, 10, [teto]))
    pk = mk.bands(1.0, 1.15)
    mats = [rodape, faixa, parede]
    o += mk.wall(lp, "fundo_palco", (-X, Y), (X, Y), H, [azul], cell=.75, row=.6)
    o += mk.wall(lp, "dir", (X, Y), (X, -Y), H, mats, pk, cell=.6)
    o += mk.wall(lp, "entrada", (X, -Y), (-X, -Y), H, mats, pk, cell=.6, openings=[(1.3, 2.7, 2.4), (9.3, 10.7, 2.4)])
    o += mk.wall(lp, "esq", (-X, -Y), (-X, Y), H, mats, pk, cell=.6, openings=[(6.0, 7.2, 2.3)])
    # palco: tábuas, saia vermelha, lâmpadas de letreiro na borda
    o.append(mk.grid_mats(lp, "palco_topo", (-X, SY, SH), (2 * X, 0, 0), (0, Y - SY, 0), 24, 6, [tabua_a, tabua_b],
                          lambda c, i, j: j % 2))
    o.append(mk.grid_mats(lp, "palco_frente", (-X, SY, 0), (2 * X, 0, 0), (0, 0, SH), 24, 2, [veludo]))
    for k in range(17):
        x = -5.6 + k * .7
        o.append(mk.blob(lp, f"bulbo{k}", (x, SY - .03, SH - .05), (.045, .045, .045), lamp, subdiv=1))
    # cortinas laterais e bambinela
    o.append(drape(lp, "cortina_e", 1.8, 3.0, 7, .14, veludo, (-X + 1.0, Y - .5, SH + 1.5), 0))
    o.append(drape(lp, "cortina_d", 1.8, 3.0, 7, .14, veludo, (X - 1.0, Y - .5, SH + 1.5), 0))
    o.append(drape(lp, "bambinela", 2 * X - .2, .6, 26, .1, veludo_esc, (0, SY + .3, H - .3), 0))
    # fundo com estrelas e placa do nome (texto entra no Godot)
    for k, (x, z, r) in enumerate(((-3.6, 2.9, .35), (-2.2, 2.2, .22), (2.4, 2.8, .3), (3.8, 2.1, .25), (-4.5, 1.6, .2), (4.6, 3.1, .18))):
        o.append(lp.extrude_profile(f"estrela{k}", mk.star(r, r * .42), depth=.02, loc=(x, Y - .03, z), mat=amarelo))
    o.append(lp.box("placa", (4.6, .06, .8), (0, Y - .05, 2.95), mat=toalha_c, bevel_width=.02))
    o += mk.frame_box(lp, "moldura_placa", (0, Y - .085, 2.95), 4.7, .9, .04, .07, faixa)
    # lugares da banda
    pod = lp.box("pulpito", (.6, .5, .9), (0, 3.0, SH + .45), mat=madeira, bevel_width=.02)
    lp.taper(pod, .8, "z")
    o.append(pod)
    o.append(lp.box("estante", (.5, .04, .34), (0, 2.85, SH + 1.0), rot=(-25, 0, 0), mat=aco, bevel_width=.005))
    drum = lp.lathe("bumbo", [(0, 0), (.38, 0), (.38, .4), (0, .4)], segments=12, mat=toalha_c)
    drum.rotation_euler = (math.radians(90), 0, 0)
    drum.location = (-2.6, 3.4, SH + .4)
    o.append(drum)
    for k, y in enumerate((3.2, 3.62)):
        o.append(mk.disc(lp, f"aro_bumbo{k}", (-2.6, y, SH + .4), (0, 1, 0), .4, .04, verts=12, mat=faixa))
    o.append(mk.disc(lp, "prato", (-2.0, 3.6, SH + 1.1), (0, 0, 1), .25, .01, verts=12, mat=amarelo))
    o.append(mk.limb(lp, "haste_prato", (-2.0, 3.6, SH), (-2.0, 3.6, SH + 1.1), .015, .015, verts=6, mat=aco))
    o.append(mk.limb(lp, "pedestal", (2.6, 3.2, SH), (2.6, 3.2, SH + 1.5), .015, .012, verts=6, mat=aco))
    o.append(mk.disc(lp, "base_pedestal", (2.6, 3.2, SH + .02), (0, 0, 1), .2, .03, verts=10, mat=aco))
    o.append(mk.blob(lp, "microfone", (2.6, 3.15, SH + 1.55), (.04, .04, .06), aco, subdiv=1))
    o.append(lp.box("caixa_magica", (.7, .5, .9), (4.4, 3.8, SH + .45), mat=azul, bevel_width=.02))
    o.append(lp.extrude_profile("estrela_caixa", mk.star(.2, .08), depth=.02, loc=(4.4, 3.54, SH + .5), mat=amarelo))
    # treliça de canhões de luz
    o.append(lp.tube("trelica", [(-4.5, SY - .3, H - .35), (4.5, SY - .3, H - .35)], radius=.04, sides=6, mat=aco))
    for k, x in enumerate((-3.2, -1.1, 1.1, 3.2)):
        o.append(mk.limb(lp, f"canhao{k}", (x, SY - .3, H - .45), (x, SY - .05, H - .75), .1, .13, verts=10, mat=carvao))
    # mesas com toalha xadrez, cadeiras, copos
    for t, tx in enumerate((-3.6, 0.0, 3.6)):
        o.append(mk.grid_mats(lp, f"mesa{t}", (tx - .5, -3.8, .76), (1.0, 0, 0), (0, 3.6, 0), 2, 7, [toalha_v, toalha_c], mk.checker_xy(.5)))
        o.append(lp.box(f"mesa_borda{t}", (1.02, 3.62, .05), (tx, -2.0, .73), mat=toalha_c))
        for k, (dx, dy) in enumerate(((-.4, -3.6), (.4, -3.6), (-.4, -.4), (.4, -.4))):
            o.append(lp.cylinder(f"pe_mesa{t}{k}", .03, .7, 4, (tx + dx, dy, .35), mat=aco))
        for k in range(3):
            y = -3.3 + k * 1.2
            o += mk.chair(lp, f"cad{t}e{k}", (tx - .8, y, 0), 90, madeira, aco)
            o += mk.chair(lp, f"cad{t}d{k}", (tx + .8, y, 0), -90, madeira, aco)
            for sx in ((-1, 1) if k == 1 else ()):
                o.append(lp.lathe(f"copo{t}{k}{sx}", [(0, 0), (.035, 0), (.045, .12), (0, .12)], segments=8,
                                  loc=(tx + sx * .28, y, .785), mat=faixa if (k + t) % 2 else amarelo))
        for k, y in enumerate((-3.0, -1.0)):
            o.append(lp.tube(f"fio{t}{k}", [(tx, y, H), (tx, y, 2.6)], radius=.008, sides=4, mat=carvao))
            o.append(mk.limb(lp, f"pendente{t}{k}", (tx, y, 2.62), (tx, y, 2.38), .05, .22, verts=10, mat=faixa))
            o.append(mk.blob(lp, f"lampada{t}{k}", (tx, y, 2.4), (.06, .06, .06), lamp, subdiv=1))
    # janelas com luar
    for k, y in enumerate((-2.8, -0.2)):
        o.append(lp.box(f"janela{k}", (.03, 1.2, 1.1), (X - .02, y, 2.0), mat=lua))
        o += mk.frame_box(lp, f"mold_jan{k}", (X - .04, y, 2.0), 1.26, 1.16, .05, .06, madeira, axis="X")
        o.append(lp.box(f"cruz{k}", (.05, .05, 1.1), (X - .05, y, 2.0), mat=madeira))
    ob = mk.finalize(lp, "env_palco", o, target_tris=8000, smooth_angle=None, origin="NONE")
    spots = [{"type": "SPOT", "loc": (x, SY - .1, H - .7), "energy": 900, "color": "#ffd8a0", "size": .15, "spot": 55,
              "rot": (32, 0, 0)} for x in (-3.2, -1.1, 1.1, 3.2)]
    pend = [{"type": "POINT", "loc": (tx, y, 2.35), "energy": 60, "color": "#ffc77d", "size": .08}
            for tx in (-3.6, 0.0, 3.6) for y in (-3.0, -1.0)]
    moon = [{"type": "AREA", "loc": (X - .3, y, 2.0), "energy": 90, "color": "#7f9cff", "size": 1.2, "size_y": 1.1, "rot": (0, 90, 0)}
            for y in (-2.8, -0.2)]
    mk.bake_light(ob, spots + pend + moon, ambient=(0.012, 0.013, 0.02))
    return ob
