"""Corredor de passagem (noite final): o mesmo módulo do env_corredor, com o arco do fundo aberto (sem nicho)."""
import importlib.util
import os

_spec = importlib.util.spec_from_file_location("corredor_base", os.path.join(os.path.dirname(__file__), "..", "env_corredor", "recipe.py"))
_base = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_base)


def build(lp):
    return _base.build(lp, nome="env_corredor_passagem", nicho=False)
