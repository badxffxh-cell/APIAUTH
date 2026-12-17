"""Ventilador de mesa (som da ambiência). A hélice é o asset sm_ventilador_helice, girada no Godot.
Centro da hélice em relação à base deste asset: (0, -0.035, 0.285) no Blender = (0, 0.285, 0.035) no Godot."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    verde = lp.material("verde", "#7f9a86", 0.6)
    verde_esc = lp.material("verde_escuro", "#5d7364", 0.65)
    aco = lp.material("grade", "#b7bbc0", 0.35, metallic=0.4)
    escuro = lp.material("escuro", "#33343a", 0.6)
    o = []
    o.append(lp.lathe("base", [(0, 0), (.12, 0), (.125, .012), (.1, .035), (.05, .05), (0, .05)], segments=12, mat=verde))
    o.append(mk.limb(lp, "haste", (0, .02, .04), (0, .03, .22), .018, .015, verts=8, mat=verde_esc))
    motor = lp.lathe("motor", [(0, 0), (.05, 0), (.065, .04), (.06, .09), (.03, .11), (0, .11)], segments=12, mat=verde)
    motor.rotation_euler = (math.radians(-90), 0, 0)
    motor.location = (0, -.02, .285)
    o.append(motor)
    o.append(lp.box("botao", size=(.03, .02, .012), loc=(.05, -.03, .045), mat=escuro, bevel_width=.003))
    hub = (0, -.035, .285)
    for k, r in enumerate((.145, .1, .055)):
        o.append(lp.tube(f"aro{k}", mk.ring_points((hub[0], hub[1] - .03, hub[2]), r, r, n=14, plane="XZ"), radius=.004, sides=4, mat=aco, closed=True))
    o.append(lp.tube("aro_tras", mk.ring_points((hub[0], hub[1] + .025, hub[2]), .145, .145, n=14, plane="XZ"), radius=.004, sides=4, mat=aco, closed=True))
    for k in range(8):
        a = 2 * math.pi * k / 8
        ca, sa = math.cos(a), math.sin(a)
        o.append(lp.tube(f"raio{k}", [(hub[0] + .02 * ca, hub[1] - .035, hub[2] + .02 * sa), (hub[0] + .145 * ca, hub[1] - .03, hub[2] + .145 * sa),
                                      (hub[0] + .145 * ca, hub[1] + .025, hub[2] + .145 * sa)], radius=.0035, sides=4, mat=aco))
    o.append(mk.disc(lp, "emblema", (hub[0], hub[1] - .037, hub[2]), (0, -1, 0), .022, .006, verts=10, mat=verde_esc))
    return mk.finalize(lp, "prop_ventilador", o, target_tris=1000, smooth_angle=None, ao=True)
