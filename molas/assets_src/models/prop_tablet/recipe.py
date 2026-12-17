"""Tablet de câmeras: monitor CRT portátil de segurança, anos 80 (bege, alça, antena)."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    bege = lp.material("bege", "#c9b88f", 0.75)
    bege_esc = lp.material("bege_escuro", "#9b8a66", 0.8)
    moldura = lp.material("moldura", "#3a3833", 0.7)
    tela = lp.material("tela", "#2c5a3a", 0.2, emission="#3d9a5c", emission_strength=1.5)
    aco = lp.material("aco", "#a7acb3", 0.35, metallic=0.4)
    led = lp.material("led", "#d23a2a", 0.4, emission="#ff4a30", emission_strength=3.0)
    o = []
    case = lp.box("caixa", size=(.34, .13, .3), loc=(0, .0, .15), mat=bege, bevel_width=.016, bevel_segments=2)
    lp.taper(case, .86, "y")
    o.append(case)
    o.append(lp.box("moldura", size=(.29, .012, .19), loc=(0, -.066, .185), mat=moldura, bevel_width=.008))
    scr = lp.box("tela", size=(.235, .012, .15), loc=(0, -.07, .188), mat=tela, bevel_width=.01, bevel_segments=2)
    o.append(scr)
    o.append(lp.box("painel", size=(.29, .01, .055), loc=(0, -.066, .045), mat=bege_esc, bevel_width=.004))
    for k, x in enumerate((-.1, -.065, -.03)):
        o.append(lp.box(f"botao{k}", size=(.026, .014, .02), loc=(x, -.074, .045), mat=moldura, bevel_width=.003))
    for k, x in enumerate((.055, .1)):
        o.append(lp.cylinder(f"knob{k}", radius=.016, depth=.018, verts=10, loc=(x, -.077, .045), rot=(90, 0, 0), mat=moldura, bevel_width=.003))
    o.append(lp.cylinder("led", radius=.005, depth=.006, verts=6, loc=(.0, -.073, .052), rot=(90, 0, 0), mat=led))
    for k in range(4):
        o.append(lp.box(f"grade{k}", size=(.012, .006, .1), loc=(.155, -.01 + k * .022, .15), mat=moldura))
    o.append(lp.tube("alca", [(-.12, .0, .29), (-.11, .0, .35), (-.05, .0, .37), (.05, .0, .37), (.11, .0, .35), (.12, .0, .29)],
                     radius=.011, sides=6, mat=moldura))
    o.append(mk.limb(lp, "antena", (.13, .04, .29), (.19, .06, .5), .005, .003, verts=5, mat=aco))
    o.append(mk.blob(lp, "ponta_antena", (.19, .06, .505), (.009, .009, .009), aco, subdiv=1))
    return mk.finalize(lp, "prop_tablet", o, target_tris=1000, smooth_angle=None, ao=True)
