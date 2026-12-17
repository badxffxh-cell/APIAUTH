"""Porta de aço do escritório: persiana corrugada que desce, barra inferior com faixas de perigo."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    aco = lp.material("aco", "#8c9196", 0.55, metallic=0.25)
    escuro = lp.material("escuro", "#4a4d52", 0.6)
    amarelo = lp.material("amarelo", "#d6a321", 0.6)
    carv = lp.material("carvao", "#2c2b30", 0.6)
    ferrugem = lp.material("ferrugem", "#7a4a2c", 0.9)
    o = []
    prof = []
    rib, n, w = .19, 12, .035
    for i in range(n):
        z = .12 + i * rib
        prof += [(0.0, z), (-w, z + .04), (-w, z + rib - .04)]
    prof += [(0.0, .12 + n * rib), (.018, .12 + n * rib), (.018, .12)]
    o.append(lp.extrude_profile("persiana", prof, depth=1.5, loc=(0, 0, 0), rot=(0, 0, 90), mat=aco))
    o.append(lp.box("barra", size=(1.52, .09, .12), loc=(0, -.01, .06), mat=escuro, bevel_width=.008))
    for k in range(9):
        x = -.68 + k * .17
        o.append(lp.extrude_profile(f"faixa{k}", [(0, 0), (.07, 0), (.13, .1), (.06, .1)], depth=.008,
                                    loc=(x - .06, -.059, .01), mat=amarelo if k % 2 == 0 else carv))
    o.append(lp.tube("puxador", [(-.15, -.06, .07), (-.15, -.09, .07), (.15, -.09, .07), (.15, -.06, .07)], radius=.012, sides=6, mat=carv))
    for k, (x, z, s) in enumerate(((-.5, 1.6, .12), (.42, .9, .09), (.1, 2.1, .07))):
        patch = lp.extrude_profile(f"ferrugem{k}", [(-s, 0), (s * .6, -s * .3), (s, s * .5), (0, s), (-s * .7, s * .6)],
                                   depth=.02, loc=(x, -.03, z), mat=ferrugem)
        o.append(patch)
    return mk.finalize(lp, "prop_porta", o, target_tris=1000, smooth_angle=None, ao=True)
