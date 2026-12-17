"""Recorte de jornal (pista da história). O texto legível aparece na UI; aqui é o objeto no cenário."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    papel = lp.material("papel", "#e2d6b6", 0.95)
    tinta = lp.material("tinta", "#3f3b36", 0.9)
    foto = lp.material("foto", "#6b675f", 0.9)
    fita = lp.material("fita", "#d8c48f", 0.7)
    o = []
    paper = mk.quad_grid(lp, "papel", (-.1, -.14, 0), (.2, 0, 0), (0, .28, 0), 4, 6, papel, jit=.0)
    import random
    rnd = random.Random(9)
    for v in paper.data.vertices:
        if abs(v.co.x) > .099 or abs(v.co.y) > .139:
            v.co.x += rnd.uniform(-.006, .006)
            v.co.y += rnd.uniform(-.006, .006)
        v.co.z = .004 * (v.co.x / .1) ** 2 + .0015
    o.append(paper)
    o.append(lp.box("manchete", size=(.17, .024, .002), loc=(0, .1, .0045), mat=tinta))
    o.append(lp.box("foto", size=(.075, .07, .002), loc=(-.045, .035, .004), mat=foto))
    for k in range(9):
        y = .055 - k * .018 if k < 3 else .0 - (k - 3) * .018
        x, w = (.045, .07) if k < 3 else (0, .17)
        if k >= 3 and y < -.12:
            break
        o.append(lp.box(f"linha{k}", size=(w, .006, .0015), loc=(x, y, .0042), mat=tinta))
    o.append(lp.box("fita", size=(.06, .022, .0012), loc=(.075, .135, .005), rot=(0, 0, -30), mat=fita))
    return mk.finalize(lp, "prop_recorte_jornal", o, target_tris=1000, smooth_angle=None)
