"""Escritório do segurança (noite). Sala 6 x 4,5 m, pé-direito 2,8 m. Jogador sentado olhando para +Y (Godot: -Z).

Portas: esquerda em x=-3 e direita em x=+3, vão de y=-1,6 a 0,0, altura 2,3 m (as persianas prop_porta entram no Godot).
Luz principal assada na cor de vértice: fluorescente do teto + luminária da mesa + brilho dos monitores.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402

X0, X1, Y0, Y1, H = -3.0, 3.0, -2.5, 2.0, 2.8
DOOR_Y0, DOOR_Y1, DOOR_TOP = -1.6, 0.0, 2.3


def build(lp):
    m = lambda n, c, r=.8, **k: lp.material(n, c, r, **k)  # noqa: E731
    piso_a, piso_b = m("piso_a", "#6b665c"), m("piso_b", "#55514a")
    rodape, parede = m("rodape", "#3e5550"), m("parede", "#9c967a")
    teto = m("teto", "#7c796f", .95)
    madeira, madeira_esc = m("madeira", "#7a5236", .7), m("madeira_esc", "#553824", .75)
    bege, tela = m("bege", "#c9b88f", .7), m("tela", "#24583a", .2, emission="#3a9a5a", emission_strength=1.2)
    aco, amarelo, carvao = m("aco", "#8c9196", .5, metallic=.25), m("amarelo", "#d6a321", .6), m("carvao", "#2c2b30", .6)
    cortica, papel = m("cortica", "#8b6a45", .95), m("papel", "#ddd0ae", .9)
    fluor = m("fluor", "#e8f2ff", .3, emission="#eef6ff", emission_strength=3)
    lamp = m("lampada", "#ffd08a", .3, emission="#ffcf80", emission_strength=4)
    verm, creme, pena = m("poster", "#8e2f2a"), m("creme", "#e6d3a6"), m("pena", "#8c5a32")
    o = []
    # piso em ladrilho, teto em placas
    o.append(mk.grid_mats(lp, "piso", (X0, Y0, 0), (X1 - X0, 0, 0), (0, Y1 - Y0, 0), 12, 9, [piso_a, piso_b], mk.checker_xy(.5)))
    o.append(mk.grid_mats(lp, "teto", (X0, Y1, H), (X1 - X0, 0, 0), (0, Y0 - Y1, 0), 6, 5, [teto]))
    # paredes (sentido horário visto de cima), rodapé escuro até 1,2 m
    pk = mk.bands(1.2)
    o += mk.wall(lp, "frente", (X0, Y1), (X1, Y1), H, [rodape, parede], pk)
    o += mk.wall(lp, "direita", (X1, Y1), (X1, Y0), H, [rodape, parede], pk, openings=[(Y1 - DOOR_Y1, Y1 - DOOR_Y0, DOOR_TOP)])
    o += mk.wall(lp, "fundo", (X1, Y0), (X0, Y0), H, [rodape, parede], pk)
    o += mk.wall(lp, "esquerda", (X0, Y0), (X0, Y1), H, [rodape, parede], pk, openings=[(DOOR_Y0 - Y0, DOOR_Y1 - Y0, DOOR_TOP)])
    # batentes de aço com faixa de perigo e trilhos da persiana
    for sx in (-1, 1):
        x = sx * (X1 - .06)
        cy = (DOOR_Y0 + DOOR_Y1) / 2
        o.append(lp.box(f"batente_topo{sx}", (.14, 1.84, .16), (x, cy, DOOR_TOP + .08), mat=aco, bevel_width=.01))
        for yy in (DOOR_Y0 - .06, DOOR_Y1 + .06):
            o.append(lp.box(f"trilho{sx}{yy}", (.14, .12, DOOR_TOP), (x, yy, DOOR_TOP / 2), mat=aco, bevel_width=.01))
            for k in range(7):
                z = .2 + k * .3
                o.append(lp.extrude_profile(f"perigo{sx}{yy}{k}", [(-.05, 0), (.05, 0), (.05, .15), (-.05, .1)], depth=.006,
                                            loc=(x - sx * .073, yy, z), rot=(0, 0, 90), mat=amarelo if k % 2 == 0 else carvao))
        # painel de botões ao lado da porta (porta / luz)
        py = DOOR_Y1 + .35
        o.append(lp.box(f"painel{sx}", (.04, .18, .3), (sx * (X1 - .02), py, 1.25), mat=carvao, bevel_width=.008))
        o.append(mk.disc(lp, f"bt_porta{sx}", (sx * (X1 - .045), py, 1.32), (-sx, 0, 0), .035, .02, verts=10, mat=verm))
        o.append(mk.disc(lp, f"bt_luz{sx}", (sx * (X1 - .045), py, 1.18), (-sx, 0, 0), .035, .02, verts=10, mat=creme))
    # mesa de madeira
    o.append(lp.box("tampo", (2.7, .9, .05), (0, .55, .76), mat=madeira, bevel_width=.012))
    o.append(lp.box("frente_mesa", (2.6, .04, .66), (0, .14, .41), mat=madeira_esc, bevel_width=.008))
    for sx in (-1, 1):
        o.append(lp.box(f"lateral{sx}", (.05, .82, .72), (sx * 1.3, .55, .37), mat=madeira_esc, bevel_width=.008))
        o.append(lp.box(f"gaveteiro{sx}", (.45, .7, .55), (sx * .95, .58, .38), mat=madeira, bevel_width=.01))
        for k in range(2):
            o.append(lp.box(f"puxador{sx}{k}", (.12, .02, .02), (sx * .95, .22, .5 - k * .24), mat=aco))
    # três monitores CRT com imagem das câmeras (tela emissiva)
    for k, (x, rz) in enumerate(((-.75, 12), (0, 0), (.75, -12))):
        cx, cy = x, .78
        case = lp.box(f"crt{k}", (.46, .42, .38), (cx, cy, .99), rot=(0, 0, rz), mat=bege, bevel_width=.02)
        lp.taper(case, .8, "y")
        o.append(case)
        nx, ny = math.sin(math.radians(rz)), -math.cos(math.radians(rz))
        o.append(lp.box(f"crt_tela{k}", (.34, .02, .27), (cx + nx * .2, cy + ny * .2, 1.0), rot=(0, 0, rz), mat=tela, bevel_width=.015))
    # luminária de mesa articulada
    b = (1.15, .4, .785)
    o.append(lp.cylinder("lum_base", .1, .03, 10, b, mat=carvao, bevel_width=.008))
    o.append(mk.limb(lp, "lum_braco1", b, (1.05, .45, 1.15), .012, .012, verts=6, mat=carvao))
    o.append(mk.limb(lp, "lum_braco2", (1.05, .45, 1.15), (.8, .3, 1.2), .012, .012, verts=6, mat=carvao))
    shade = mk.limb(lp, "lum_cupula", (.82, .31, 1.21), (.72, .24, 1.05), .04, .12, verts=10, mat=verm)
    o.append(shade)
    o.append(mk.blob(lp, "lum_bulbo", (.74, .25, 1.08), (.04, .04, .04), lamp, subdiv=1))
    # caneca e papéis
    o.append(lp.lathe("caneca", [(0, 0), (.045, 0), (.05, .1), (.044, .1), (.04, .01), (0, .01)], segments=10,
                      loc=(-1.05, .4, .785), mat=creme))
    for k in range(3):
        o.append(lp.box(f"papeis{k}", (.24, .32, .006), (-.5 + k * .03, .38 + k * .01, .789 + k * .007),
                        rot=(0, 0, 8 - k * 9), mat=papel))
    # parede da frente: quadro de cortiça com recortes, relógio, pôster do Maestro, grade de ventilação
    o.append(lp.box("cortica", (1.3, .03, .9), (-1.4, Y1 - .02, 1.75), mat=cortica))
    o += mk.frame_box(lp, "moldura_cortica", (-1.4, Y1 - .035, 1.75), 1.36, .96, .03, .04, madeira_esc)
    for k, (x, z, w, h, r) in enumerate(((-1.75, 1.95, .26, .3, 6), (-1.4, 1.62, .3, .22, -4), (-1.05, 1.9, .2, .28, -8),
                                         (-1.7, 1.48, .22, .18, 3), (-1.1, 1.5, .24, .2, 10))):
        o.append(lp.box(f"recorte{k}", (w, .005, h), (x, Y1 - .042, z), rot=(0, r, 0), mat=papel))
        o.append(mk.disc(lp, f"tacha{k}", (x, Y1 - .05, z + h / 2 - .03), (0, -1, 0), .012, .01, verts=6, mat=verm))
    o.append(mk.disc(lp, "relogio", (.2, Y1 - .03, 2.3), (0, -1, 0), .2, .05, verts=16, mat=creme, bevel=.01))
    o.append(mk.disc(lp, "aro_relogio", (.2, Y1 - .02, 2.3), (0, -1, 0), .22, .03, verts=16, mat=carvao))
    o.append(lp.box("ponteiro_h", (.015, .01, .12), (.2, Y1 - .06, 2.34), rot=(0, 30, 0), mat=carvao))
    o.append(lp.box("ponteiro_m", (.012, .01, .17), (.2, Y1 - .065, 2.35), rot=(0, -100, 0), mat=carvao))
    o.append(lp.box("poster", (.9, .02, 1.2), (1.6, Y1 - .015, 1.75), mat=verm))
    o += mk.frame_box(lp, "moldura_poster", (1.6, Y1 - .03, 1.75), .96, 1.26, .03, .035, madeira_esc)
    o.append(lp.box("poster_faixa", (.8, .01, .2), (1.6, Y1 - .028, 2.2), mat=creme))
    o.append(mk.disc(lp, "poster_corpo", (1.6, Y1 - .028, 1.5), (0, -1, 0), .26, .01, verts=14, mat=pena))
    o.append(mk.disc(lp, "poster_cabeca", (1.6, Y1 - .03, 1.86), (0, -1, 0), .2, .01, verts=14, mat=pena))
    for sx in (-1, 1):
        o.append(mk.disc(lp, f"poster_olho{sx}", (1.6 + sx * .08, Y1 - .036, 1.88), (0, -1, 0), .065, .01, verts=12, mat=amarelo))
        o.append(lp.extrude_profile(f"poster_tufo{sx}", [(-.05, 0), (.05, 0), (.0, .12)], depth=.01,
                                    loc=(1.6 + sx * .15, Y1 - .03, 2.0), rot=(0, sx * -20, 0), mat=pena))
    o.append(lp.box("ventilacao", (.6, .04, .3), (-1.4, Y1 - .02, 2.5), mat=aco, bevel_width=.005))
    for k in range(5):
        o.append(lp.box(f"aleta{k}", (.54, .02, .02), (-1.4, Y1 - .045, 2.4 + k * .05), rot=(30, 0, 0), mat=carvao))
    # luminária fluorescente e eletroduto no teto
    o.append(lp.box("calha", (1.4, .3, .08), (0, -.3, H - .05), mat=aco, bevel_width=.01))
    o.append(lp.box("fluor", (1.3, .2, .02), (0, -.3, H - .1), mat=fluor))
    o.append(lp.tube("eletroduto", [(X0 + .1, Y1 - .1, H - .1), (X1 - .1, Y1 - .1, H - .1), (X1 - .1, Y0 + .1, H - .1)],
                     radius=.025, sides=4, mat=aco))
    ob = mk.finalize(lp, "env_escritorio", o, target_tris=8000, smooth_angle=None, origin="NONE")
    mk.bake_light(ob, [
        {"type": "AREA", "loc": (0, -.3, H - .14), "energy": 520, "color": "#dfeaff", "size": 1.3, "size_y": .25},
        {"type": "POINT", "loc": (.74, .25, 1.0), "energy": 22, "color": "#ffc67a", "size": .05},
        {"type": "AREA", "loc": (0, .5, 1.0), "energy": 14, "color": "#5fd28a", "size": 1.6, "size_y": .3, "rot": (90, 0, 0)},
    ], ambient=(0.03, 0.032, 0.04))
    return ob
