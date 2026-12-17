"""Prints do jogo pelo Movie Maker do Godot (2532x1170 paisagem / 1170x2532 retrato, iPhone 3x) + anotação.

Uso: python tools/capturar.py [nome ...]      (sem nomes = todos os SHOTS)
Saída: assets_build/ui_shots/<nome>.png, <nome>.annotated.png, <nome>.json e resumo.json
Anotação: área segura emulada (verde), recorte da Dynamic Island, alvos de toque com tamanho em pt
(verde >= 64 pt e dentro da área segura; vermelho = erro).
"""
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parent.parent
shots_dir = root / "assets_build" / "ui_shots"
shots_dir.mkdir(parents=True, exist_ok=True)
tmp = root / ".captura_tmp"
PAIS, RET = (2532, 1170), (1170, 2532)
SHOTS = {
    "menu_paisagem": ("menu", "", PAIS, 40),
    "menu_retrato": ("menu", "", RET, 40),
    "oficina_paisagem": ("oficina", "montagem", PAIS, 50),
    "oficina_retrato": ("oficina", "montagem", RET, 50),
    "oficina_travas": ("oficina", "travas", PAIS, 50),
    "noite_hud_paisagem": ("noite", "hud", PAIS, 60),
    "noite_hud_retrato": ("noite", "hud", RET, 60),
    "noite_porta_luz": ("noite", "porta", PAIS, 60),
    "noite_tablet_paisagem": ("noite", "tablet", PAIS, 60),
    "noite_tablet_retrato": ("noite", "tablet", RET, 60),
    "noite_mola": ("noite", "mola", PAIS, 60),
    "noite_susto": ("noite", "susto", PAIS, 52),
    "noite_6h_recorte": ("noite", "recorte", PAIS, 50),
}
MIN_PT = 64


def run(nome, cena, estado, size, frames):
    if tmp.exists():
        shutil.rmtree(tmp)
    tmp.mkdir()
    (root / "override.cfg").write_text(
        f"[display]\nwindow/size/window_width_override={size[0]}\nwindow/size/window_height_override={size[1]}\n")
    dump = tmp / "dump.json"
    cmd = ["xvfb-run", "-a", "-s", "-screen 0 2600x2600x24", "godot", "--path", str(root), "--rendering-driver", "opengl3",
           "--write-movie", str(tmp / "f.png"), "--fixed-fps", "30", "--quit-after", str(frames), "--",
           f"--cena={cena}", f"--estado={estado}", "--safe=iphone", "--escala=3", f"--dump={dump}"]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    (root / "override.cfg").unlink(missing_ok=True)
    erros = [l for l in (r.stdout + r.stderr).splitlines() if "SCRIPT ERROR" in l or "Parse Error" in l]
    frames_png = sorted(tmp.glob("f*.png"))
    if not frames_png:
        print(r.stdout[-3000:], r.stderr[-3000:])
        raise SystemExit(f"{nome}: nenhum quadro gravado")
    shutil.copyfile(frames_png[-1], shots_dir / f"{nome}.png")
    info = json.loads(dump.read_text()) if dump.exists() else {}
    info["script_errors"] = erros
    (shots_dir / f"{nome}.json").write_text(json.dumps(info, indent=2, ensure_ascii=False))
    shutil.rmtree(tmp)
    return info


def anotar(nome, info):
    im = Image.open(shots_dir / f"{nome}.png").convert("RGB")
    d = ImageDraw.Draw(im, "RGBA")
    W, H = im.size
    try:
        fnt = ImageFont.truetype(str(root / "assets/fonts/VT323-Regular.ttf"), 44)
    except OSError:
        fnt = None
    erros = list(info.get("script_errors", []))
    sx, sy, sw, sh = info.get("area_segura_px", [0, 0, W, H])
    # recorte do aparelho fora da área segura (Dynamic Island na lateral em paisagem / no topo em retrato)
    if W > H:
        d.rounded_rectangle([18, H / 2 - 190, 18 + 110, H / 2 + 190], radius=55, fill=(0, 0, 0, 255))
    else:
        d.rounded_rectangle([W / 2 - 190, 18, W / 2 + 190, 128], radius=55, fill=(0, 0, 0, 255))
    d.rectangle([sx, sy, sx + sw, sy + sh], outline=(80, 255, 140, 255), width=5)
    for a in info.get("alvos", []):
        x, y, w, h = a["px"]
        pw, ph = a["pt"]
        dentro = x >= sx - 1 and y >= sy - 1 and x + w <= sx + sw + 1 and y + h <= sy + sh + 1
        ok = pw >= MIN_PT and ph >= MIN_PT and dentro
        cor = (60, 230, 120, 255) if ok else (255, 60, 50, 255)
        d.rectangle([x, y, x + w, y + h], outline=cor, width=4)
        d.text((x + 8, y + 4), f"{pw:.0f}x{ph:.0f}pt", fill=cor, font=fnt)
        if not ok:
            erros.append(f"{a['nome']}: {pw:.0f}x{ph:.0f} pt{'' if dentro else ' FORA da área segura'}")
    # alvos sobrepostos ou colados (< 8 px de folga) = toque ambíguo
    alv = info.get("alvos", [])
    for i in range(len(alv)):
        for j in range(i + 1, len(alv)):
            ax, ay, aw, ah = alv[i]["px"]
            bx, by, bw, bh = alv[j]["px"]
            if ax < bx + bw + 8 and bx < ax + aw + 8 and ay < by + bh + 8 and by < ay + ah + 8:
                # sobreposição real (não só folga) conta como erro; folga < 8 px também
                erros.append(f"{alv[i]['nome']} x {alv[j]['nome']}: alvos sobrepostos ou a menos de 8 px")
                x0, y0 = max(ax, bx) - 8, max(ay, by) - 8
                x1, y1 = max(min(ax + aw, bx + bw) + 8, x0 + 1), max(min(ay + ah, by + bh) + 8, y0 + 1)
                d.rectangle([x0, y0, x1, y1], outline=(255, 60, 50, 255), width=8)
    im.save(shots_dir / f"{nome}.annotated.png")
    return erros


def main():
    nomes = sys.argv[1:] or list(SHOTS)
    resumo = json.loads((shots_dir / "resumo.json").read_text()) if (shots_dir / "resumo.json").exists() else {}
    for nome in nomes:
        cena, estado, size, frames = SHOTS[nome]
        info = run(nome, cena, estado, size, frames)
        erros = anotar(nome, info)
        resumo[nome] = {"draw_calls": info.get("draw_calls"), "alvos": len(info.get("alvos", [])), "erros": erros,
                        "renderer": info.get("renderer")}
        print(f"[{ 'OK ' if not erros else 'ERRO'}] {nome}: draw_calls={info.get('draw_calls')} alvos={len(info.get('alvos', []))} erros={erros}")
    (shots_dir / "resumo.json").write_text(json.dumps(resumo, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
