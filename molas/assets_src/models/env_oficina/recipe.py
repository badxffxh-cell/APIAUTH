"""Oficina de Vicente (dia). Sala 7 x 6 m, bloco de concreto, bancada, pegboard, estante de peças e o suporte de montagem.

Suporte de montagem: o Maestro fica com os pés em (0, 0, 0.04) e o braço do suporte segura a coluna na altura do pescoço.
Luz assada: pendente industrial sobre o suporte, fluorescente da bancada e a janela alta (dia nublado).
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402

X, Y, H = 3.5, 3.0, 3.0


def build(lp):
    m = lambda n, c, r=.8, **k: lp.material(n, c, r, **k)  # noqa: E731
    conc_a, conc_b, mancha = m("concreto_a", "#77736b", .95), m("concreto_b", "#6c6860", .95), m("mancha", "#3e3b36", .6)
    bloco_a, bloco_b, base = m("bloco_a", "#8d887b", .95), m("bloco_b", "#817c70", .95), m("base", "#5b5750", .95)
    teto, viga = m("teto", "#6d6a62", .95), m("viga", "#4f4c47", .8)
    madeira, madeira_esc = m("madeira", "#8a6240", .7), m("madeira_esc", "#5c3e27", .75)
    aco, aco_esc = m("aco", "#9aa0a7", .45, metallic=.3), m("aco_escuro", "#4d5157", .55, metallic=.25)
    peg, contorno = m("pegboard", "#b58e5f", .9), m("contorno", "#3b3a3f", .8)
    verm, amarelo, azul, fita = m("vermelho", "#a8322c", .6), m("amarelo", "#d6a321", .6), m("azul", "#3f5a78", .7), m("fita", "#d9c896", .8)
    lamp = m("lampada", "#ffe2a8", .3, emission="#ffdc9a", emission_strength=4)
    jan = m("janela", "#9fb6c8", .2, emission="#b8cde0", emission_strength=1.2)
    fluor = m("fluor", "#eef6ff", .3, emission="#eef6ff", emission_strength=3)
    o = []
    o.append(mk.grid_mats(lp, "piso", (-X, -Y, 0), (2 * X, 0, 0), (0, 2 * Y, 0), 14, 12, [conc_a, conc_b], mk.checker_xy(.5)))
    for k, (x, y, r) in enumerate(((-1.2, 1.1, .45), (1.6, -.8, .3), (2.4, 1.9, .5))):
        o.append(lp.extrude_profile(f"mancha{k}", [(-r, 0), (-r * .3, -r * .7), (r * .6, -r * .5), (r, .1), (r * .2, r * .6), (-r * .7, r * .5)],
                                    depth=.004, loc=(x, y, .002), rot=(90, 0, k * 40), mat=mancha))
    o.append(mk.grid_mats(lp, "teto", (-X, Y, H), (2 * X, 0, 0), (0, -2 * Y, 0), 7, 6, [teto]))
    for k, y in enumerate((-1.8, 0, 1.8)):
        o.append(lp.box(f"viga{k}", (2 * X, .18, .24), (0, y, H - .12), mat=viga))

    def blk(c, i, j):
        return 2 if c.z < .3 else (i + j) % 2
    mats = [bloco_a, bloco_b, base]
    o += mk.wall(lp, "fundo", (-X, Y), (X, Y), H, mats, blk, cell=.4, row=.2)
    o += mk.wall(lp, "dir", (X, Y), (X, -Y), H, mats, blk, cell=.4, row=.2)
    # porta dos fundos (vão de 1,6 m): por ela Vicente foge na noite final
    o += mk.wall(lp, "frente", (X, -Y), (-X, -Y), H, mats, blk, cell=.6, row=.3, openings=[(X - .8, X + .8, 2.3)])
    o.append(lp.box("batente_fundos", (1.84, .16, .16), (0, -Y + .06, 2.38), mat=aco_esc, bevel_width=.01))
    for sx in (-1, 1):
        o.append(lp.box(f"trilho_fundos{sx}", (.12, .16, 2.3), (sx * .86, -Y + .06, 1.15), mat=aco_esc, bevel_width=.01))
    o += mk.wall(lp, "esq", (-X, -Y), (-X, Y), H, mats, blk, cell=.4, row=.2)
    # bancada com morsa e gaveteiro
    o.append(lp.box("tampo", (3.4, .8, .06), (.2, 2.55, .92), mat=madeira, bevel_width=.01))
    o.append(lp.box("prateleira_baixa", (3.3, .7, .03), (.2, 2.55, .25), mat=madeira_esc))
    for x in (-1.45, 1.85):
        for y in (2.22, 2.88):
            o.append(lp.box(f"perna{x}{y}", (.06, .06, .9), (x, y, .45), mat=aco_esc))
    o.append(lp.box("gaveteiro", (.6, .7, .6), (-1.05, 2.55, .58), mat=aco_esc, bevel_width=.01))
    for k in range(3):
        o.append(lp.box(f"gaveta{k}", (.5, .02, .15), (-1.05, 2.19, .78 - k * .19), mat=aco, bevel_width=.005))
        o.append(lp.box(f"etiqueta_gav{k}", (.14, .005, .04), (-1.05, 2.175, .8 - k * .19), mat=fita))
    o.append(lp.box("morsa", (.18, .25, .12), (1.6, 2.3, 1.01), mat=azul, bevel_width=.01))
    o.append(mk.limb(lp, "fuso_morsa", (1.6, 2.15, 1.0), (1.6, 2.0, 1.0), .015, .015, verts=6, mat=aco))
    # pegboard com contornos pintados das ferramentas
    o.append(lp.box("pegboard", (2.6, .02, 1.0), (.3, Y - .02, 1.65), mat=peg))
    shapes = [[(-.04, -.25), (.04, -.25), (.04, .15), (.09, .22), (.03, .3), (-.03, .3), (-.09, .22), (-.04, .15)],
              [(-.03, -.25), (.03, -.25), (.03, .12), (.12, .14), (.12, .24), (-.12, .24), (-.12, .14), (-.03, .12)],
              [(-.015, -.2), (.015, -.2), (.03, .15), (-.03, .15)]]
    for k, x in enumerate((-.7, -.35, 0.0, .35, .7, 1.05)):
        o.append(lp.extrude_profile(f"contorno{k}", shapes[k % 3], depth=.006, loc=(x, Y - .034, 1.7), mat=contorno))
    # estante de peças com caixas etiquetadas
    for y in (-1.5, -.3):
        o.append(lp.box(f"coluna_est{y}", (.05, .05, 2.2), (-X + .3, y, 1.1), mat=aco_esc))
        o.append(lp.box(f"coluna_est2{y}", (.05, .05, 2.2), (-X + .75, y, 1.1), mat=aco_esc))
    for k, z in enumerate((.5, 1.1, 1.7)):
        o.append(lp.box(f"prateleira{k}", (.55, 1.3, .03), (-X + .52, -.9, z), mat=aco))
        for b, c in enumerate((verm, amarelo, azul)):
            if (k + b) % 3 == 2 and k == 2:
                continue
            o.append(lp.box(f"caixa{k}{b}", (.42, .34, .25), (-X + .52, -1.35 + b * .44, z + .14), mat=c, bevel_width=.01))
            o.append(lp.box(f"rotulo{k}{b}", (.005, .16, .06), (-X + .735, -1.35 + b * .44, z + .16), mat=fita))
    # suporte de montagem (o Maestro fica de pé na base)
    o.append(lp.box("base_suporte", (1.0, 1.0, .04), (0, .1, .02), mat=aco_esc, bevel_width=.01))
    for k in range(4):
        a = k * 90
        o.append(lp.box(f"perigo_base{k}", (.98, .03, .006), (0, .1, .043), rot=(0, 0, a), mat=amarelo))
    o.append(mk.limb(lp, "poste", (0, .5, .04), (0, .5, 1.78), .045, .04, verts=8, mat=aco_esc))
    o.append(mk.limb(lp, "braco_suporte", (0, .5, 1.68), (0, .17, 1.68), .03, .03, verts=8, mat=aco_esc))
    o.append(mk.disc(lp, "abracadeira", (0, .12, 1.68), (0, 0, 1), .05, .05, verts=10, mat=amarelo))
    # pendente industrial sobre o suporte
    o.append(lp.tube("fio_pendente", [(0, -.1, H), (0, -.1, 2.55)], radius=.008, sides=4, mat=contorno))
    o.append(lp.lathe("cupula", [(.02, 2.55), (.06, 2.55), (.3, 2.33), (.28, 2.32), (.05, 2.52), (.02, 2.52)], segments=12,
                      loc=(0, -.1, 0), mat=aco_esc))
    o.append(mk.blob(lp, "lampada", (0, -.1, 2.38), (.07, .07, .08), lamp, subdiv=1))
    # fluorescente da bancada e janela alta
    o.append(lp.box("calha_bancada", (1.6, .25, .06), (.2, 2.4, H - .3), mat=aco, bevel_width=.008))
    o.append(lp.box("fluor_bancada", (1.5, .16, .02), (.2, 2.4, H - .34), mat=fluor))
    for k, tube_z in enumerate((H - .2,)):
        o.append(lp.tube(f"corrente{k}", [(.2, 2.4, H), (.2, 2.4, H - .27)], radius=.006, sides=4, mat=aco))
    o.append(lp.box("janela", (.03, 1.6, .7), (X - .02, .2, 2.2), mat=jan))
    o += mk.frame_box(lp, "mold_jan", (X - .04, .2, 2.2), 1.66, .76, .05, .06, aco_esc, axis="X")
    for k in range(3):
        o.append(lp.box(f"montante{k}", (.05, .04, .7), (X - .05, -.2 + k * .4, 2.2), mat=aco_esc))
    # tambor de óleo, carretel de cabo, carrinho
    o.append(lp.lathe("tambor", [(0, 0), (.3, 0), (.31, .05), (.3, .45), (.31, .5), (.3, .88), (0, .88)], segments=12,
                      loc=(2.9, 2.5, 0), mat=verm))
    spool = lp.lathe("carretel", [(0, 0), (.32, 0), (.32, .05), (.16, .05), (.16, .35), (.32, .35), (.32, .4), (0, .4)],
                     segments=12, mat=madeira)
    spool.rotation_euler = (0, math.radians(90), 0)
    spool.location = (2.7, -1.8, .32)
    o.append(spool)
    o.append(lp.box("carrinho", (.8, .5, .05), (1.7, .4, .8), mat=verm, bevel_width=.01))
    o.append(lp.box("carrinho_baixo", (.8, .5, .04), (1.7, .4, .3), mat=verm, bevel_width=.01))
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(lp.box(f"perna_car{sx}{sy}", (.03, .03, .72), (1.7 + sx * .37, .4 + sy * .22, .45), mat=aco))
            o.append(mk.disc(lp, f"roda{sx}{sy}", (1.7 + sx * .37, .4 + sy * .22, .05), (1, 0, 0), .05, .03, verts=8, mat=contorno))
    o.append(lp.tube("alca_carrinho", [(1.3, .2, .82), (1.2, .2, .95), (1.2, .6, .95), (1.3, .6, .82)], radius=.012, sides=4, mat=aco))
    ob = mk.finalize(lp, "env_oficina", o, target_tris=8000, smooth_angle=None, origin="NONE")
    mk.bake_light(ob, [
        {"type": "POINT", "loc": (0, -.1, 2.3), "energy": 260, "color": "#ffd29a", "size": .1},
        {"type": "AREA", "loc": (.2, 2.4, H - .36), "energy": 300, "color": "#e6f0ff", "size": 1.5, "size_y": .2},
        {"type": "AREA", "loc": (X - .25, .2, 2.2), "energy": 380, "color": "#c9dcff", "size": 1.6, "size_y": .7, "rot": (0, -90, 0)},
    ], ambient=(0.035, 0.037, 0.042))
    return ob
