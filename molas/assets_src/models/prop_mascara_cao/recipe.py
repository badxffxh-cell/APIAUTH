"""Traje Cão de Cobre (vestível, travas de mola) — máscara/cabeça com mandíbula (etapa 5). Origem = pés do personagem (encaixa nas outras peças pelo rig)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "_shared"))
import elenco  # noqa: E402


def build(lp):
    return elenco.receita_personagem(lp, "cao", "mascara")
