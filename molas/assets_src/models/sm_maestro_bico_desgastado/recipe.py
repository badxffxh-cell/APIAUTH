"""Bico inferior do Maestro desgastado (noites 4 e 5)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    R = mk.rig()
    return mk.finalize(lp, "sm_maestro_bico_desgastado", mk.build_maestro_jaw(lp, R, worn=True), target_tris=300, smooth_angle=40, origin="NONE")
