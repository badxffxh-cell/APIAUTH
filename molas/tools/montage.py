"""Junta os 4 previews de um asset numa imagem 2x2 (para inspeção rápida). Uso: python tools/montage.py nome [...]"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parent.parent
prev = root / "assets_build" / "models" / "previews"
out = root / "assets_build" / "models" / "contact"
out.mkdir(parents=True, exist_ok=True)
for name in sys.argv[1:]:
    tiles = [Image.open(prev / f"{name}_{t}.png").convert("RGB") for t in ("34", "front", "side", "top")]
    w, h = tiles[0].size
    sheet = Image.new("RGB", (w * 2, h * 2))
    for i, t in enumerate(tiles):
        sheet.paste(t, ((i % 2) * w, (i // 2) * h))
    d = ImageDraw.Draw(sheet)
    d.text((8, 6), name, fill=(255, 220, 120))
    sheet.save(out / f"{name}.png")
    print(out / f"{name}.png")
