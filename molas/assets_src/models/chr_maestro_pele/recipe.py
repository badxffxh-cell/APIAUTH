"""Pele do corpo do Maestro, nova (etapa 4 da montagem: veste o endoesqueleto)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    R = mk.rig()
    objs = mk.build_maestro_body(lp, R, worn=False)
    return mk.finalize(lp, "chr_maestro_pele", objs, target_tris=5000, smooth_angle=40, origin="NONE", ao=True)
