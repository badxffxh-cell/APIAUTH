"""Ajusta os .import do Godot depois do import_to_engine.py (rode e depois `godot --headless --import`).

- Texturas de atlas dos modelos: VRAM Compressed High Quality = ASTC 4x4 no iPhone (BPTC no desktop), sem mipmaps
  (atlas de paleta com filtro nearest: mipmap misturaria as cores das células).
- Ambiência e música (category ambience/music no manifesto): loop ligado no import.
"""
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parent.parent
n = 0
for imp in (root / "assets" / "models").glob("*.png.import"):
    s = imp.read_text(encoding="utf-8")
    s2 = re.sub(r"^compress/mode=\d", "compress/mode=2", s, flags=re.M)
    s2 = re.sub(r"^mipmaps/generate=\w+", "mipmaps/generate=false", s2, flags=re.M)
    s2 = re.sub(r"^compress/high_quality=\w+", "compress/high_quality=true", s2, flags=re.M)  # ASTC 4x4 no celular
    s2 = re.sub(r"^detect_3d/compress_to=\d", "detect_3d/compress_to=0", s2, flags=re.M)
    if s2 != s:
        imp.write_text(s2, encoding="utf-8")
        n += 1
man = json.loads((root / "assets" / "manifest.json").read_text(encoding="utf-8"))
loops = [k for k, v in man["audio"].items() if v.get("loop")]
for k in loops:
    imp = root / "assets" / "audio" / f"{k}.ogg.import"
    if imp.exists():
        s = imp.read_text(encoding="utf-8")
        imp.write_text(re.sub(r"^loop=\w+", "loop=true", s, flags=re.M), encoding="utf-8")
print(f"texturas ajustadas: {n}; loops: {loops}")
