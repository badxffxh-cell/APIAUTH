"""Corredor modular (8 m). Origem no vão da porta do escritório; corre para +Y (Godot: -Z) até um arco escuro.

Usado duas vezes (oeste e leste). Luz das 2 luminárias do teto assada; a "luz do corredor" do jogador é dinâmica.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402

W, L, H = 1.2, 8.0, 2.8


def build(lp, nome="env_corredor", nicho=True):
    m = lambda n, c, r=.8, **k: lp.material(n, c, r, **k)  # noqa: E731
    creme, carvao = m("piso_creme", "#cdc1a2"), m("piso_carvao", "#34323a")
    rodape, faixa, parede = m("rodape", "#3b4f4c"), m("faixa", "#8e2f2a"), m("parede", "#a39c80")
    teto, escuro = m("teto", "#6f6c64", .95), m("vazio", "#141317", 1.0)
    aco, verde = m("aco", "#8c9196", .5, metallic=.25), m("saida", "#2f7a46", .4, emission="#46d27a", emission_strength=2.5)
    luz = m("luminaria", "#f3ecd8", .3, emission="#fff2cf", emission_strength=3)
    papel, amarelo, azul = m("papel", "#ddd0ae", .9), m("amarelo", "#d6a321", .6), m("azul", "#22325c", .8)
    pena, cinza, branco, verde2 = m("pena", "#8c5a32"), m("guaxinim", "#6f6d6a"), m("cabra", "#d9d2c2"), m("croc", "#4f7a3c")
    o = []
    o.append(mk.grid_mats(lp, "piso", (-W, 0, 0), (2 * W, 0, 0), (0, L + (1.2 if nicho else 0), 0), 6, 23 if nicho else 20, [creme, carvao], mk.checker_xy(.4)))
    ext = 1.2 if nicho else 0.0
    o.append(mk.grid_mats(lp, "teto", (-W, L + ext, H), (2 * W, 0, 0), (0, -(L + ext), 0), 3, 12, [teto]))
    pk = mk.bands(1.0, 1.15)
    mats = [rodape, faixa, parede]
    o += mk.wall(lp, "perto", (W, 0), (-W, 0), H, mats, pk, openings=[(.4, 2.0, 2.3)])
    o += mk.wall(lp, "esq", (-W, 0), (-W, L), H, mats, pk)
    o += mk.wall(lp, "fundo", (-W, L), (W, L), H, mats, pk, openings=[(.6, 1.8, 2.2)])
    o += mk.wall(lp, "dir", (W, L), (W, 0), H, mats, pk)
    # nicho escuro atrás do arco (de onde o Maestro surge); a versão "passagem" deixa o arco aberto
    if nicho:
        o += mk.wall(lp, "nicho_e", (-.6, L), (-.6, L + 1.2), H, [escuro], cell=.6, row=.7)
        o += mk.wall(lp, "nicho_f", (-.6, L + 1.2), (.6, L + 1.2), H, [escuro], cell=.6, row=.7)
        o += mk.wall(lp, "nicho_d", (.6, L + 1.2), (.6, L), H, [escuro], cell=.6, row=.7)
    # batente do lado do corredor (o escritório fica em y < 0)
    o.append(lp.box("batente", (1.84, .14, .16), (0, .06, 2.38), mat=aco, bevel_width=.01))
    for sx in (-1, 1):
        o.append(lp.box(f"trilho{sx}", (.12, .14, 2.3), (sx * .86, .06, 1.15), mat=aco, bevel_width=.01))
    # luminárias do teto
    for k, y in enumerate((2.5, 6.0)):
        o.append(lp.box(f"calha{k}", (.35, 1.2, .07), (0, y, H - .04), mat=aco, bevel_width=.008))
        o.append(lp.box(f"luz{k}", (.25, 1.1, .02), (0, y, H - .085), mat=luz))
    o.append(lp.tube("cano", [(-W + .08, .3, H - .12), (-W + .08, L - .1, H - .12)], radius=.04, sides=6, mat=aco))
    # placa de saída sobre o arco e câmera de segurança no canto
    o.append(lp.box("saida", (.5, .06, .18), (0, L - .04, 2.45), mat=verde, bevel_width=.01))
    o.append(lp.box("cam_corpo", (.12, .22, .12), (W - .15, L - .25, H - .25), rot=(20, 0, 25), mat=papel, bevel_width=.01))
    o.append(mk.disc(lp, "cam_lente", (W - .2, L - .37, H - .3), (-.3, -1, -.35), .035, .04, verts=8, mat=escuro))
    # pôster da banda (4 membros em silhueta: coruja, guaxinim, cabra, crocodilo) e pôster de estrela
    o.append(lp.box("poster1", (.03, .9, 1.2), (-W + .02, 3.6, 1.75), mat=azul))
    o += mk.frame_box(lp, "mold1", (-W + .03, 3.6, 1.75), .96, 1.26, .03, .035, carvao, axis="X")
    for k, (c, z, y) in enumerate(((pena, 1.95, 3.35), (cinza, 1.95, 3.85), (branco, 1.5, 3.35), (verde2, 1.5, 3.85))):
        o.append(mk.disc(lp, f"membro{k}", (-W + .045, y, z), (1, 0, 0), .17, .01, verts=12, mat=c))
    o.append(lp.box("poster2", (.03, .8, 1.0), (W - .02, 5.2, 1.7), mat=faixa))
    o += mk.frame_box(lp, "mold2", (W - .03, 5.2, 1.7), .86, 1.06, .03, .035, carvao, axis="X")
    o.append(lp.extrude_profile("estrela", mk.star(.3, .13), depth=.01, loc=(W - .045, 5.2, 1.72), rot=(0, 0, 90), mat=amarelo))
    # lixeira e placa de "cuidado"
    o.append(lp.lathe("lixeira", [(0, 0), (.18, 0), (.21, .6), (.19, .6), (.16, .03), (0, .03)], segments=10, loc=(W - .35, 1.6, 0), mat=aco))
    o.append(lp.extrude_profile("placa_a", [(-.2, 0), (.2, 0), (.13, .6), (-.13, .6)], depth=.03, loc=(-W + .5, 6.8, 0), rot=(14, 0, 30), mat=amarelo))
    o.append(lp.extrude_profile("placa_b", [(-.2, 0), (.2, 0), (.13, .6), (-.13, .6)], depth=.03, loc=(-W + .6, 6.95, 0), rot=(-14, 0, 30), mat=amarelo))
    ob = mk.finalize(lp, nome, o, target_tris=8000, smooth_angle=None, origin="NONE")
    mk.bake_light(ob, [
        {"type": "AREA", "loc": (0, 2.5, H - .1), "energy": 260, "color": "#fff0d0", "size": .3, "size_y": 1.1},
        {"type": "AREA", "loc": (0, 6.0, H - .1), "energy": 260, "color": "#fff0d0", "size": .3, "size_y": 1.1},
        {"type": "POINT", "loc": (0, L - .15, 2.45), "energy": 6, "color": "#46d27a", "size": .1},
    ], ambient=(0.02, 0.021, 0.026))
    return ob
