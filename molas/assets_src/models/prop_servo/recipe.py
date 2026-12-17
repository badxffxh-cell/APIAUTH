"""Servo industrial anos 80 (etapa 2 da montagem). Tamanho real ~19 cm com as orelhas."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    carv = lp.material("carcaca", "#2f2d33", 0.55)
    cinza = lp.material("flange", "#4f535a", 0.5, metallic=0.3)
    aco = lp.material("aco", "#a7acb3", 0.35, metallic=0.4)
    creme = lp.material("etiqueta", "#e5d3a6", 0.8)
    latao = lp.material("latao", "#c29a45", 0.35, metallic=0.45)
    fio = lp.material("fio", "#8e3a2a", 0.6)
    o = []
    body = lp.box("corpo", size=(.14, .075, .1), loc=(0, 0, .05), mat=carv, bevel_width=.006)
    lp.taper(body, .94, "z")
    o.append(body)
    o.append(lp.box("orelhas", size=(.19, .07, .012), loc=(0, 0, .078), mat=cinza, bevel_width=.003))
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(lp.cylinder(f"parafuso{sx}{sy}", radius=.007, depth=.008, verts=6, loc=(sx * .083, sy * .02, .087), mat=aco))
    o.append(lp.box("etiqueta", size=(.08, .004, .045), loc=(-.012, -.0395, .05), mat=creme, bevel_width=.001))
    for k, (w, z) in enumerate(((.06, .062), (.045, .05), (.055, .038))):
        o.append(lp.box(f"texto{k}", size=(w, .002, .005), loc=(-.018 + (w - .06) / 2, -.0425, z), mat=carv))
    o.append(lp.cylinder("eixo", radius=.02, depth=.014, verts=10, loc=(.032, 0, .107), mat=latao, bevel_width=.002))
    horn = lp.box("braco", size=(.085, .016, .006), loc=(.032, 0, .117), rot=(0, 0, 25), mat=creme, bevel_width=.002)
    o.append(horn)
    o.append(lp.cylinder("parafuso_braco", radius=.006, depth=.006, verts=6, loc=(.032, 0, .122), mat=aco))
    o.append(lp.tube("cabo", [(-.07, .02, .03), (-.1, .03, .03), (-.12, .0, .02), (-.14, -.03, .012)], radius=.006, sides=4, mat=fio))
    return mk.finalize(lp, "prop_servo", o, target_tris=1000, smooth_angle=None, ao=True)
