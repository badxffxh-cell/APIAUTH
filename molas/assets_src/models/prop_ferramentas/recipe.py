"""Ferramentas da bancada: chave inglesa, chave de fenda e almotolia de óleo."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    aco = lp.material("aco", "#a7acb3", 0.35, metallic=0.4)
    verm = lp.material("cabo", "#b3362b", 0.5)
    amarelo = lp.material("lata", "#c9a032", 0.5)
    escuro = lp.material("escuro", "#3b3a3f", 0.6)
    o = []
    wrench = lp.extrude_profile("chave", [(-.13, -.012), (.08, -.012), (.1, -.03), (.135, -.028), (.12, -.006), (.12, .006),
                                          (.135, .028), (.1, .03), (.08, .012), (-.13, .012), (-.14, 0)],
                                depth=.012, loc=(-.02, -.08, .006), rot=(90, 0, 15), mat=aco, bevel_width=.002)
    o.append(wrench)
    sd = lp.lathe("cabo_fenda", [(0, 0), (.016, 0), (.019, .03), (.017, .09), (.012, .1), (0, .1)], segments=8, mat=verm)
    sd.rotation_euler = (0, math.radians(90), math.radians(-20))
    sd.location = (-.12, .06, .018)
    o.append(sd)
    o.append(mk.limb(lp, "haste_fenda", (-.02, .024, .018), (.12, -.027, .018), .005, .004, verts=6, mat=aco))
    can = lp.lathe("almotolia", [(0, 0), (.05, 0), (.055, .01), (.05, .06), (.03, .08), (.012, .09), (0, .09)], segments=10, mat=amarelo)
    can.location = (.12, .1, 0)
    o.append(can)
    o.append(mk.limb(lp, "bico_oleo", (.12, .1, .088), (.17, .06, .2), .008, .003, verts=6, mat=escuro))
    return mk.finalize(lp, "prop_ferramentas", o, target_tris=1000, smooth_angle=35, ao=True)
