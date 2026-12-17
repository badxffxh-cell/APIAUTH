"""Maestro montado, versão nova (noite). Bico inferior separado em sm_maestro_bico para abrir no susto."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    R = mk.rig()
    M = mk.maestro_mats(lp, worn=False)
    objs = mk.build_maestro_body(lp, R, worn=False, M=M) + mk.build_maestro_head(lp, R, worn=False, M=M, jaw=False)
    return mk.finalize(lp, "chr_maestro", objs, target_tris=5000, smooth_angle=40, origin="NONE", ao=True)
