"""Maestro desgastado: cores apagadas, pele rasgada no peito e no antebraço, olho arrancado, cartola furada."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    R = mk.rig()
    M = mk.maestro_mats(lp, worn=True)
    objs = mk.build_maestro_body(lp, R, worn=True, M=M) + mk.build_maestro_head(lp, R, worn=True, M=M, jaw=False)
    return mk.finalize(lp, "chr_maestro_desgastado", objs, target_tris=5000, smooth_angle=40, origin="NONE", ao=True)
