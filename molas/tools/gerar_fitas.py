"""Fitas de Vicente: ElevenLabs TTS (voz pronta, com marcação de tempo) -> filtro de fita no FFmpeg + chiado e cliques
REAIS do gravador (sons gerados pelo generate_sfx.py) -> generate_sfx.py --postprocess-only (categoria ambience)
-> data/fitas.json com as legendas sincronizadas por frase (o jogo mostra o texto enquanto a fita toca).

Uso: ELEVENLABS_API_KEY=... python tools/gerar_fitas.py [--force]
Requer antes: fita_play, fita_stop e fita_chiado em assets_src/audio/raw/ (generate_sfx.py).
"""
import base64
import json
import os
import re
import subprocess
import sys
import urllib.request
from pathlib import Path

root = Path(__file__).resolve().parent.parent
cfg = json.loads((root / "assets_src" / "audio" / "fitas.json").read_text(encoding="utf-8"))
raw = root / "assets_src" / "audio" / "raw"
SK = os.environ.get("SK") or next(l.split("=", 1)[1].strip() for l in (root / "tools" / "env.sh").read_text().splitlines() if "SK=" in l)
force = "--force" in sys.argv
ATRASO = 0.65  # a voz começa depois do clique do play


def tts(texto: str, destino: Path, alinhamento: Path) -> None:
    key = os.environ.get("ELEVENLABS_API_KEY")
    if not key:
        raise SystemExit("ELEVENLABS_API_KEY não definida")
    body = {"text": texto, "model_id": cfg["modelo"], "voice_settings": cfg["ajustes"]}
    req = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/text-to-speech/{cfg['voz']}/with-timestamps?output_format=mp3_44100_128",
        data=json.dumps(body).encode(), headers={"xi-api-key": key, "Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=180) as r:
        resp = json.loads(r.read())
    destino.write_bytes(base64.b64decode(resp["audio_base64"]))
    alinhamento.write_text(json.dumps(resp["alignment"], ensure_ascii=False), encoding="utf-8")


def duracao(p: Path) -> float:
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(p)],
                         capture_output=True, text=True).stdout.strip()
    return float(out or 0)


def frases(ali: dict) -> list:
    chars, ini, fim = ali["characters"], ali["character_start_times_seconds"], ali["character_end_times_seconds"]
    texto = "".join(chars)
    out = []
    for m in re.finditer(r"[^.?!]+(?:\.\.\.|[.?!])?", texto):
        a, b = m.start(), m.end()
        while a < b and texto[a] == " ":
            a += 1
        if b - a < 2:
            continue
        out.append({"t": round(ini[a] + ATRASO, 2), "fim": round(fim[b - 1] + ATRASO, 2), "texto": texto[a:b].strip()})
    return out


def main() -> int:
    for n in ("fita_play", "fita_stop", "fita_chiado"):
        if not list(raw.glob(f"{n}.*")):
            raise SystemExit(f"falta {n} em {raw}: rode generate_sfx.py antes")
    play, stop, chiado = (next(raw.glob(f"{n}.*")) for n in ("fita_play", "fita_stop", "fita_chiado"))
    dados = []
    for f in cfg["fitas"]:
        i = f["id"]
        voz, ali_p = raw / f"voz_fita{i}.mp3", raw / f"voz_fita{i}.json"
        if force or not voz.exists():
            print(f"[tts] fita {i}…")
            tts(f["texto"], voz, ali_p)
        else:
            print(f"[cache] voz_fita{i}.mp3")
        dur = duracao(voz) + ATRASO + 0.9
        mix = raw / f"fita_{i}_mix.wav"
        filtro = (f"[1:a]highpass=f=260,lowpass=f=3600,vibrato=f=0.7:d=0.05,acompressor=threshold=-20dB:ratio=3,"
                  f"adelay={int(ATRASO * 1000)}|{int(ATRASO * 1000)},volume=1.6[v];"
                  f"[2:a]aloop=loop=-1:size=2000000000,atrim=0:{dur:.2f},volume=0.5[h];"
                  f"[3:a]adelay={int((dur - 0.55) * 1000)}|{int((dur - 0.55) * 1000)}[s];"
                  f"[0:a][v][h][s]amix=inputs=4:normalize=0:duration=longest,atrim=0:{dur + 0.5:.2f},aformat=channel_layouts=mono")
        r = subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(play), "-i", str(voz), "-i", str(chiado), "-i", str(stop),
                            "-filter_complex", filtro, "-ar", "44100", str(mix)], capture_output=True, text=True)
        if r.returncode != 0:
            raise SystemExit(f"ffmpeg falhou na fita {i}: {r.stderr[-600:]}")
        r = subprocess.run([sys.executable, f"{SK}/scripts/generate_sfx.py", "--postprocess-only", str(mix), "--name", f"fita_{i}",
                            "--category", "ambience"], cwd=root, capture_output=True, text=True)
        linha = [l for l in r.stdout.splitlines() if l.startswith("[") and f"fita_{i}." in l]
        print("  ", linha[0] if linha else r.stdout[-400:])
        ali = json.loads(ali_p.read_text(encoding="utf-8"))
        dados.append({"id": i, "data": f["data"], "titulo": f"FITA {i}  ·  {f['data']}", "audio": f"fita_{i}",
                      "duracao": round(dur, 2), "frases": frases(ali)})
    (root / "data" / "fitas.json").write_text(json.dumps({"fitas": dados}, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print("legendas: data/fitas.json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
