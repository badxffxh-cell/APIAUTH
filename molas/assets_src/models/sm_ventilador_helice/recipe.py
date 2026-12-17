"""Hélice do ventilador (gira no Godot em torno do eixo de frente). Origem = centro do cubo."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    pa = lp.material("pa", "#c9cdd1", 0.4, metallic=0.3)
    cubo = lp.material("cubo", "#5d7364", 0.6)
    o = [mk.disc(lp, "cubo", (0, 0, 0), (0, -1, 0), .025, .03, verts=10, mat=cubo)]
    for k in range(4):
        blade = lp.extrude_profile(f"pa{k}", [(.0, -.02), (.06, -.035), (.12, -.025), (.13, .01), (.1, .035), (.04, .03), (0, .02)],
                                   depth=.006, mat=pa, rot=(0, k * 90, 0))
        blade.rotation_euler = (math.radians(12), math.radians(k * 90), 0)
        o.append(blade)
    return mk.finalize(lp, "sm_ventilador_helice", o, target_tris=300, smooth_angle=None, origin="NONE")
