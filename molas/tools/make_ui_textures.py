"""Gera as texturas de UI do MOLAS (fita crepe e papel de jornal) com ruído de fibra, rasgos e manchas.

Uso: python tools/make_ui_textures.py   ->  assets/ui/fita_crepe.png, assets/ui/papel_jornal.png
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

root = Path(__file__).resolve().parent.parent
out = root / "assets" / "ui"
out.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(1985)


def fita(w=512, h=128):
    base = np.array([217, 197, 143], dtype=np.float32)
    # fibras: ruído esticado na horizontal + grão fino
    fib = rng.normal(0, 1, (h, w // 8)).astype(np.float32)
    fib = np.array(Image.fromarray(fib).resize((w, h), Image.BICUBIC))
    grain = rng.normal(0, 1, (h, w)).astype(np.float32)
    crinkle = np.zeros((h, w), np.float32)
    for _ in range(9):
        x0 = rng.integers(0, w)
        slope = rng.uniform(-.6, .6)
        ys = np.arange(h)
        xs = (x0 + slope * (ys - h / 2)).astype(int)
        ok = (xs >= 0) & (xs < w)
        crinkle[ys[ok], xs[ok]] += rng.uniform(.6, 1.0)
    crinkle = np.array(Image.fromarray(np.clip(crinkle * 120, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6))).astype(np.float32) / 120
    shade = 1 + fib * .035 + grain * .02 - crinkle * .18
    # borda de cima/baixo um pouco mais escura (cola acumulada)
    y = np.linspace(-1, 1, h)[:, None]
    shade *= 1 - .08 * np.clip(np.abs(y) - .75, 0, 1) * 4
    rgb = np.clip(base[None, None, :] * shade[..., None], 0, 255)
    # rasgos nas pontas (alfa serrilhado)
    alpha = np.full((h, w), 238, np.float32)
    for side in (0, 1):
        edge = 10 + np.cumsum(rng.normal(0, 1.4, h))
        edge = np.clip(edge - edge.min() + 6, 4, 26)
        for yy in range(h):
            e = int(edge[yy])
            if side == 0:
                alpha[yy, :e] = 0
                alpha[yy, e:e + 2] *= .6
            else:
                alpha[yy, w - e:] = 0
                alpha[yy, w - e - 2:w - e] *= .6
    img = np.dstack([rgb, alpha]).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(out / "fita_crepe.png")


def papel(w=512, h=512):
    base = np.array([226, 214, 182], dtype=np.float32)
    grain = rng.normal(0, 1, (h, w)).astype(np.float32)
    blot = rng.normal(0, 1, (h // 32, w // 32)).astype(np.float32)
    blot = np.array(Image.fromarray(blot).resize((w, h), Image.BICUBIC))
    yy, xx = np.mgrid[0:h, 0:w]
    vign = ((xx / w - .5) ** 2 + (yy / h - .5) ** 2) * 1.6
    fold = np.exp(-((xx - w * .52) / 3.0) ** 2) * .12
    shade = 1 + grain * .03 + blot * .015 - vign * .22 - fold
    rgb = base[None, None, :] * shade[..., None]
    rgb[..., 2] -= vign * 30  # amarelado nas bordas
    Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").save(out / "papel_jornal.png")


fita()
papel()
print("ok:", sorted(p.name for p in out.glob("*.png")))
