"""Endoesqueleto do Maestro (etapa 1 da montagem). Origem = pés do Maestro (encaixa nas outras peças)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    R = mk.rig()
    objs = mk.build_maestro_endo(lp, R)
    return mk.finalize(lp, "chr_maestro_endo", objs, target_tris=5000, smooth_angle=35, origin="NONE", ao=True)
