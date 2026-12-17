# MOLAS — terror de sobrevivência (Godot 4.8, iPhone em paisagem)

Lanchonete do Maestro, 1985. Vicente Rocha, engenheiro da casa, constrói os animatrônicos na oficina dos fundos
e vigia a lanchonete à noite. Os crimes dele aparecem **só** nos recortes de jornal e nas fitas de áudio.
Nada é mostrado na tela: nenhuma criança, nenhum gore. Tensão, barulho mecânico e luz falhando.

## Fluxo do jogo
| | Dia (oficina): monta e testa as travas | Noite (escritório, 00:00–06:00): quem anda |
|---|---|---|
| 1 | **Maestro** (coruja regente) · 3 travas · fita 1 | Maestro (corredores oeste e leste) |
| 2 | **Tamborim** (guaxinim baterista) · 3 travas · fita 2 | + Tamborim (leste; as baquetas anunciam) |
| 3 | **Dona Cabrita** (cabra cantora) · 3 travas · fita 3 | + Cabrita (oeste; cantarola) |
| 4 | **Dentuço** (crocodilo mágico) · 4 travas · fita 4 | + Dentuço (some do palco se você não olha a CAM 1A e reaparece numa porta) · versões **desgastadas** |
| 5 | **Traje Cão de Cobre** (vestível) · 5 travas · fita 5 | todos, desgastados; o traje muda de lugar na oficina (CAM 4) |
| final | — | **Noite final**: Vicente veste o traje e foge pelos fundos; as máquinas só andam quando você não olha; correr solta as travas; na saída a porta bate, elas cercam e as molas disparam |

Depois de cada noite vencida: recorte de jornal e o próximo dia. Progresso salvo em `user://molas.cfg` (menu: CONTINUAR).

## Controles (só toque; no Windows o mouse emula o toque)
- **Oficina:** arraste a peça da bandeja até o suporte; ARMAR no momento certo; OUVIR FITA abre o gravador com legenda.
- **Noite:** arraste na tela para olhar as portas; PORTA / LUZ em cada canto de baixo; CÂMERAS no centro;
  REBOBINAR quando uma trava soltar (toque GIRAR no ritmo dos dentes).
- **Noite final:** joystick no polegar esquerdo (até o fim = correr); arraste no resto da tela para olhar.
- Noite mais curta para testar: `Jogo.SEGUNDOS_POR_HORA` em `scripts/jogo.gd` (70 s por hora = 7 min).

## Estrutura
| Pasta | Conteúdo |
|---|---|
| `assets_src/models/<nome>/recipe.py` | receita do Blender de cada um dos 50 modelos |
| `assets_src/models/_shared/` | `molas_kit.py` (formas, luz assada, Maestro) e `elenco.py` (endoesqueleto genérico + Tamborim, Cabrita, Dentuço, Cão de Cobre) |
| `data/rigs/<id>.json` | pontos do corpo de cada personagem (fonte única: Blender e Godot leem o mesmo arquivo) |
| `data/fitas.json` | legendas das fitas, com o tempo de cada frase |
| `assets_src/audio/sfx.json`, `fitas.json` | pedidos de som (ElevenLabs Sound Effects) e textos das fitas (ElevenLabs TTS, voz pronta) |
| `assets_src/ui/BRIEF.md` | brief de direção de arte da UI (monitor CRT de segurança + fita crepe) |
| `assets/` | o que o jogo usa (só entra pelo `import_to_engine.py`, depois de validado) |
| `scripts/`, `scenes/` | menu, oficina, noite, final, HUD, minijogos, toca-fitas, recortes, elenco |
| `tools/` | prints (Movie Maker), render interno dos cenários, ícones, construção em lote, fitas, ajuste de import |
| `testes/` | teste automatizado do fluxo com toques reais (47 checagens) |
| `docs/revisao/` | previews 3D, prints de celular (limpos e anotados), relatórios de áudio, fitas e modelos |

## Pipeline (skill gamedev-studio)
```bash
source tools/env.sh                                   # define SK (pasta da skill)
python $SK/scripts/make_model.py chr_tamborim         # receita -> .glb -> 4 previews -> otimização -> validação
tools/lote.sh chr_cabrita chr_dentuco                 # vários modelos + aviso se o finalize decimou
ELEVENLABS_API_KEY=... python $SK/scripts/generate_sfx.py
ELEVENLABS_API_KEY=... python tools/gerar_fitas.py    # voz + filtro de fita + chiado real -> fita_N.ogg + data/fitas.json
python $SK/scripts/import_to_engine.py                # valida tudo (modelos, áudio, lint) e só então copia
godot --headless --import && python tools/godot_import_fix.py && godot --headless --import   # ASTC 4x4, loops
python tools/capturar.py                              # 27 prints 2532x1170 / 1170x2532 + checagem de toque
xvfb-run -a godot --path . --rendering-driver opengl3 res://testes/teste_fluxo.tscn
python tools/gerar_entrega.py                         # monta docs/revisao/
```
Luz: a luz principal de cada cenário é assada na cor de vértice no Blender; no Godot o shader `cenario.gdshader`
usa essa luz como emissão (custo zero) e as luzes dinâmicas (luz do corredor, susto, palco) somam por cima.
Nenhuma sombra dinâmica. A colisão da noite final é gerada das próprias malhas dos cenários.

## Exportar para iPhone (precisa de um Mac com Xcode)
1. Godot 4.8 no Mac → *Editor › Manage Export Templates* → baixar os templates 4.8.
2. *Project › Export › Add… › iOS*: *Bundle Identifier* e *App Store Team ID*; em *Resources › Exclude filters*: `testes/*`.
   Orientação já travada em paisagem (`sensor_landscape`); renderer **Mobile** (Metal); texturas ASTC.
3. Exporte o projeto Xcode, abra no Xcode, assine e rode num iPhone 11 ou mais novo.

## O que só dá para conferir no aparelho
- 60 fps no iPhone 11: os draw calls foram medidos nos prints (teto 100); o fps só num iPhone real.
- Prints e testes rodaram no renderer de compatibilidade (OpenGL por software): o container não tem Vulkan.
- Vibração (`Input.vibrate_handheld`) e safe area real (`DisplayServer.get_display_safe_area()`); nos prints a área segura do iPhone é emulada.
- Licença de áudio: a conta ElevenLabs usada é do plano gratuito; confira a licença comercial antes de publicar.

Fontes: VT323 e Old Standard TT (SIL OFL), Permanent Marker (Apache 2.0) — licenças em `assets/fonts/`.
