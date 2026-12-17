"""Trava de mola (etapa 3 da montagem): mola de aço presa por uma trava com pino vermelho."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    latao = lp.material("latao", "#c29a45", 0.35, metallic=0.45)
    aco = lp.material("aco", "#a7acb3", 0.3, metallic=0.45)
    escuro = lp.material("aco_escuro", "#575b62", 0.5, metallic=0.3)
    verm = lp.material("pino", "#b8392b", 0.5)
    o = []
    o.append(lp.box("base", size=(.13, .085, .016), loc=(0, 0, .008), mat=latao, bevel_width=.003))
    for sx in (-1, 1):
        o.append(lp.cylinder(f"parafuso{sx}", radius=.007, depth=.008, verts=6, loc=(sx * .05, -.025, .019), mat=aco))
    o.append(mk.helix(lp, "mola", (0, 0, .016), .036, .165, 5, .0065, pts_per_turn=12, sides=4, mat=aco))
    o.append(lp.cylinder("guia", radius=.008, depth=.17, verts=6, loc=(0, 0, .1), mat=escuro))
    o.append(lp.cylinder("tampa", radius=.046, depth=.014, verts=10, loc=(0, 0, .19), mat=escuro, bevel_width=.003))
    latch = lp.extrude_profile("trava", [(0, 0), (.016, 0), (.016, .175), (-.022, .205), (-.034, .196), (-.004, .17)],
                               depth=.022, loc=(.05, 0, .012), mat=escuro, bevel_width=.002)
    o.append(latch)
    o.append(lp.cylinder("pino", radius=.006, depth=.05, verts=6, loc=(.058, 0, .15), rot=(90, 0, 0), mat=aco))
    o.append(lp.box("aba_pino", size=(.03, .01, .022), loc=(.058, -.03, .15), mat=verm, bevel_width=.002))
    return mk.finalize(lp, "prop_mola", o, target_tris=1000, smooth_angle=None, ao=True)
