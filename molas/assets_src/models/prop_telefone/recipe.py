"""Telefone de disco mostarda (mesa do escritório)."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    mostarda = lp.material("mostarda", "#c99a2e", 0.5)
    mostarda_esc = lp.material("mostarda_escura", "#9a7422", 0.6)
    creme = lp.material("creme", "#e8dcc0", 0.6)
    carv = lp.material("carvao", "#2c2b30", 0.6)
    o = []
    base = lp.box("base", size=(.22, .2, .085), loc=(0, 0, .0425), mat=mostarda, bevel_width=.022, bevel_segments=2)
    lp.taper(base, .78, "z")
    o.append(base)
    o.append(lp.box("pe", size=(.2, .18, .012), loc=(0, 0, .006), mat=mostarda_esc, bevel_width=.004))
    from mathutils import Vector
    n = Vector((0, -.38, .92)).normalized()
    c = Vector((0, -.035, .092))
    u = Vector((1, 0, 0))
    v = n.cross(u)
    o.append(mk.disc(lp, "disco", c, n, .062, .012, verts=14, mat=creme))
    for k in range(10):
        a = math.radians(-40 + k * 26)
        p = c + n * .008 + (u * math.cos(a) + v * math.sin(a)) * .042
        o.append(mk.disc(lp, f"furo{k}", p, n, .009, .006, verts=6, mat=carv))
    o.append(mk.disc(lp, "centro", c + n * .008, n, .02, .006, verts=10, mat=mostarda_esc))
    for sx in (-1, 1):
        o.append(lp.box(f"gancho{sx}", size=(.025, .03, .04), loc=(sx * .075, .06, .1), mat=mostarda_esc, bevel_width=.005))
    o.append(mk.limb(lp, "fone", (-.1, .055, .135), (.1, .055, .135), .02, .02, verts=8, mat=mostarda))
    for sx in (-1, 1):
        o.append(mk.disc(lp, f"concha{sx}", (sx * .1, .055, .125), (0, 0, -1), .04, .035, verts=10, mat=mostarda, r_front=.03))
    o.append(mk.helix(lp, "fio", (-.13, .07, .012), .009, .11, 9, .003, pts_per_turn=6, sides=4, mat=carv))
    return mk.finalize(lp, "prop_telefone", o, target_tris=1000, smooth_angle=35, ao=True)
