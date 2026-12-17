"""Ícone do app (1024x1024, opaco como o iOS exige): máscara do Maestro (render real) num monitor CRT verde, título em âmbar.

Uso: ICONE_TAM=900 blender -b -P tools/render_icons.py -- <dir> prop_mascara_maestro ; python tools/make_app_icon.py <dir>/prop_mascara_maestro.png
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

root = Path(__file__).resolve().parent.parent
N = 1024
yy, xx = np.mgrid[0:N, 0:N] / N
d = np.sqrt((xx - .5) ** 2 + (yy - .46) ** 2)
base = np.clip(1 - d * 1.5, 0, 1)
scan = 0.88 + 0.12 * (np.sin(yy * N * np.pi / 3) > 0)
rgb = np.stack([0.04 + 0.10 * base, 0.06 + 0.32 * base, 0.05 + 0.16 * base], -1) * scan[..., None]
img = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8), "RGB").convert("RGBA")
masc = Image.open(sys.argv[1]).convert("RGBA").resize((820, 820), Image.LANCZOS)
sombra = Image.new("RGBA", masc.size, (0, 0, 0, 0))
sombra.putalpha(masc.getchannel("A").filter(ImageFilter.GaussianBlur(18)).point(lambda a: a * 0.7))
img.alpha_composite(sombra, (110, 40))
img.alpha_composite(masc, (102, 20))
d2 = ImageDraw.Draw(img)
fnt = ImageFont.truetype(str(root / "assets/fonts/VT323-Regular.ttf"), 210)
w = d2.textlength("MOLAS", font=fnt)
d2.text(((N - w) / 2 + 6, 792), "MOLAS", font=fnt, fill=(20, 12, 6, 255))
d2.text(((N - w) / 2, 786), "MOLAS", font=fnt, fill=(255, 179, 71, 255))
out = root / "assets" / "ui" / "icone_1024.png"
img.convert("RGB").save(out)
print(out)
