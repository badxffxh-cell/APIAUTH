"""Bico inferior do Maestro (abre no jumpscare). Origem = pés do Maestro; o Godot gira na charneira do rig."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import molas_kit as mk  # noqa: E402


def build(lp):
    R = mk.rig()
    objs = mk.build_maestro_jaw(lp, R, worn=False)
    return mk.finalize(lp, "sm_maestro_bico", objs, target_tris=300, smooth_angle=40, origin="NONE")
