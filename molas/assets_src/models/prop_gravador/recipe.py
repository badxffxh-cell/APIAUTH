"""Gravador de fita cassete portátil (bancada da oficina): onde ficam as fitas de Vicente."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    corpo = lp.material("corpo", "#2f2e33", 0.55)
    prata = lp.material("prata", "#a9acb1", 0.35, metallic=0.4)
    janela = lp.material("janela", "#16171a", 0.2)
    fita = lp.material("fita", "#e2d6b6", 0.8)
    verm = lp.material("gravar", "#b8392b", 0.5)
    o = []
    caixa = lp.box("caixa", (.3, .085, .17), (0, 0, .085), mat=corpo, bevel_width=.012, bevel_segments=2)
    o.append(caixa)
    o.append(lp.box("frente", (.28, .01, .15), (0, -.044, .085), mat=prata, bevel_width=.004))
    o.append(lp.box("janela", (.13, .012, .08), (.06, -.05, .1), mat=janela, bevel_width=.004))
    o.append(lp.box("etiqueta_fita", (.1, .006, .025), (.06, -.057, .12), mat=fita))
    for sx in (-1, 1):
        o.append(mk.disc(lp, f"carretel{sx}", (.06 + sx * .03, -.058, .09), (0, -1, 0), .014, .006, verts=8, mat=fita))
    for k in range(6):
        o.append(lp.box(f"grade{k}", (.008, .006, .1), (-.11 + k * .016, -.05, .085), mat=corpo))
    for k in range(6):
        o.append(lp.box(f"tecla{k}", (.032, .05, .02), (-.08 + k * .036, -.01, .18), mat=verm if k == 0 else prata, bevel_width=.004))
    o.append(lp.tube("alca", [(-.12, .0, .17), (-.11, .0, .22), (.11, .0, .22), (.12, .0, .17)], radius=.008, sides=6, mat=prata))
    return mk.finalize(lp, "prop_gravador", o, target_tris=1000, smooth_angle=None, ao=True)
