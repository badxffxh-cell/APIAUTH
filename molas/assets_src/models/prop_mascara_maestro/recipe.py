"""Máscara do Maestro (etapa 5 da montagem): cabeça de coruja, cartola amassada, bico completo."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    R = mk.rig()
    objs = mk.build_maestro_head(lp, R, worn=False, jaw=True)
    return mk.finalize(lp, "prop_mascara_maestro", objs, target_tris=1000, smooth_angle=40, origin="NONE", ao=True)
