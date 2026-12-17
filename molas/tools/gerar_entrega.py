"""Monta a pasta de revisão docs/revisao/ a partir dos artefatos verificados (previews, prints, áudio)."""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parent.parent
out = root / "docs" / "revisao"
(out / "ui").mkdir(parents=True, exist_ok=True)
build = root / "assets_build"
prev = build / "models" / "previews"
fnt = ImageFont.truetype(str(root / "assets/fonts/VT323-Regular.ttf"), 30)


def folha(nomes, destino, tile=300):
    s = Image.new("RGB", (tile * 4, tile * len(nomes)), (24, 24, 28))
    d = ImageDraw.Draw(s)
    for r, n in enumerate(nomes):
        for c, t in enumerate(("34", "front", "side", "top")):
            s.paste(Image.open(prev / f"{n}_{t}.png").convert("RGB").resize((tile, tile)), (c * tile, r * tile))
        d.text((8, r * tile + 4), n, fill=(255, 210, 110), font=fnt)
    s.save(out / destino, quality=88)


folha(["chr_maestro", "chr_maestro_desgastado", "chr_maestro_endo", "chr_maestro_pele", "prop_mascara_maestro", "sm_maestro_bico"], "modelos_maestro.jpg")
folha(["prop_servo", "prop_mola", "prop_tablet", "prop_porta", "prop_telefone", "prop_recorte_jornal", "prop_ferramentas",
       "prop_ventilador", "sm_ventilador_helice", "prop_gravador"], "modelos_props.jpg")
# elenco inteiro: personagem x parte (vista 3/4) e frentes novo/desgastado
ELENCO = ["maestro", "tamborim", "cabrita", "dentuco", "cao"]
PARTES = [("chr_{}", "montado"), ("chr_{}_desgastado", "desgastado"), ("chr_{}_endo", "endo"), ("chr_{}_pele", "pele"),
          ("prop_mascara_{}", "máscara")]
t = 280
g = Image.new("RGB", (t * len(PARTES), t * len(ELENCO)), (24, 24, 28))
dg = ImageDraw.Draw(g)
for r, pid in enumerate(ELENCO):
    for c, (fmt, rot) in enumerate(PARTES):
        g.paste(Image.open(prev / f"{fmt.format(pid)}_34.png").convert("RGB").resize((t, t)), (c * t, r * t))
        dg.text((6, r * t + 4) if c == 0 else (c * t + 6, r * t + 4), f"{pid} · {rot}" if c == 0 else rot, fill=(255, 210, 110), font=fnt)
g.save(out / "modelos_elenco.jpg", quality=88)
fr = Image.new("RGB", (240 * len(ELENCO), 600), (30, 30, 34))
df = ImageDraw.Draw(fr)
for i, pid in enumerate(ELENCO):
    for k, suf in enumerate(("", "_desgastado")):
        fr.paste(Image.open(prev / f"chr_{pid}{suf}_front.png").convert("RGB").resize((300, 300)).crop((30, 0, 270, 300)), (i * 240, k * 300))
        df.text((i * 240 + 6, k * 300 + 4), pid + (" (gasto)" if suf else ""), fill=(255, 210, 110), font=fnt)
fr.save(out / "elenco_novo_e_gasto.jpg", quality=88)
# fitas: transcrição com tempos
fitas = json.loads((root / "data" / "fitas.json").read_text(encoding="utf-8"))["fitas"]
fl = ["# Fitas de Vicente — transcrição e tempos", "",
      "Voz: ElevenLabs TTS (voz pronta, sem clonagem) + filtro de fita no FFmpeg + chiado e cliques reais do gravador.", ""]
for f in fitas:
    fl.append(f"## {f['titulo']} ({f['duracao']} s, `assets/audio/{f['audio']}.ogg`)")
    fl += [f"- {x['t']:>5.2f}–{x['fim']:.2f} s: {x['texto']}" for x in f["frases"]]
    fl.append("")
(out / "fitas.md").write_text("\n".join(fl), encoding="utf-8")
# cenários: render interno com a luz assada (o preview padrão vê a sala fechada por fora)
ints = ["int_esc_frente", "int_esc_esq", "int_cor_cam", "int_cor_porta", "int_palco_1a", "int_palco_1b", "int_ofi_jogo", "int_ofi_lado"]
s = Image.new("RGB", (960 * 2, 540 * 4))
for i, n in enumerate(ints):
    s.paste(Image.open(build / "models" / "contact" / f"{n}.png").convert("RGB"), ((i % 2) * 960, (i // 2) * 540))
s.save(out / "cenarios_luz_assada.jpg", quality=88)
# prints
for p in sorted((build / "ui_shots").glob("*.png")):
    Image.open(p).convert("RGB").save(out / "ui" / (p.stem + ".jpg"), quality=86)
(out / "ui" / "resumo.json").write_text((build / "ui_shots" / "resumo.json").read_text())
# áudio
rep = json.loads((build / "report.json").read_text())
aud = [a for a in rep["assets"] if a["type"] == "audio"]
mods = [a for a in rep["assets"] if a["type"] == "model"]
linhas = ["# Relatório de áudio — MOLAS (fatia vertical)", "",
          "Gerado com ElevenLabs Sound Effects (`generate_sfx.py`) + FFmpeg (corte de silêncio, fade, loudness EBU R128 / pico).",
          "Nenhum som sintético. Espectrogramas em `espectrogramas.png`.", "",
          "| Som | Categoria | Duração | Peso | Canais | LUFS | Pico (dBFS) | Status |", "|---|---|---|---|---|---|---|---|"]
for a in sorted(aud, key=lambda x: Path(x["file"]).name):
    st = "ERRO: " + "; ".join(a["errors"]) if a["errors"] else ("aviso: " + "; ".join(a["warnings"]) if a["warnings"] else "OK")
    linhas.append(f"| {Path(a['file']).stem} | {a['category']} | {a['duration']} s | {a['kb']} KB | {a['channels']} | "
                  f"{a['lufs'] if a['lufs'] is not None else '— (curto: normalizado por pico)'} | {a['true_peak_db']} | {st} |")
linhas += ["", f"Total: {len(aud)} arquivos, {sum(a['kb'] for a in aud):.0f} KB."]
(out / "relatorio_audio.md").write_text("\n".join(linhas) + "\n", encoding="utf-8")
import glob
files = sorted(glob.glob(str(build / "audio" / "_inspecao" / "*.png")))
sheet = Image.new("RGB", (640, 112 * ((len(files) + 1) // 2)), (20, 20, 24))
d = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    im = Image.open(f).convert("RGB").resize((320, 96))
    x, y = (i % 2) * 320, (i // 2) * 112
    sheet.paste(im, (x, y + 16))
    d.text((x + 4, y), Path(f).name.replace(".ogg.spectrogram.png", ""), fill=(255, 210, 110), font=ImageFont.truetype(str(root / "assets/fonts/VT323-Regular.ttf"), 16))
sheet.save(out / "espectrogramas.png")
# tabela de modelos
ml = ["| Modelo | Categoria | Triângulos | Peso | Draw calls | Texturas |", "|---|---|---|---|---|---|"]
for m in sorted(mods, key=lambda x: Path(x["file"]).name):
    tx = ", ".join(f"{t['w']}x{t['h']}" for t in m.get("textures", []))
    ml.append(f"| {Path(m['file']).stem} | {m['category']} | {m['tris']} | {m['kb']} KB | {m['primitives']} | {tx} |")
(out / "relatorio_modelos.md").write_text("# Modelos — validação mobile\n\n" + "\n".join(ml) + "\n", encoding="utf-8")
print("entrega:", sorted(p.name for p in out.rglob("*") if p.is_file())[:6], "...")
print("tamanho total: %.1f MB" % (sum(p.stat().st_size for p in out.rglob("*") if p.is_file()) / 1e6))
