# MOLAS — fatia vertical (Godot 4.8, iPhone em paisagem)

Lanchonete do Maestro, 1985. **Dia:** monte o Maestro na oficina arrastando as peças com o dedo
(endoesqueleto → servos → travas de mola → pele → máscara) e arme as 3 travas no minijogo de timing.
**Noite 1 (00:00–06:00):** tablet de câmeras, 2 portas de aço, luz do corredor, energia limitada,
trava de mola falhando (rebobinar no ritmo), apagão com caixinha de música, susto com vibração e,
às 06:00, o primeiro recorte de jornal.

## Rodar
- Abra `molas/project.godot` no Godot **4.8** e aperte F5 (cena inicial: `scenes/menu.tscn`).
- Só toque. No Windows o **mouse emula o toque** (`emulate_touch_from_mouse`); arraste na tela para olhar para as portas.
- Noite mais curta para testar: `Jogo.SEGUNDOS_POR_HORA` em `scripts/jogo.gd` (70 s por hora = 7 min).

## Estrutura
| Pasta | Conteúdo |
|---|---|
| `assets_src/models/<nome>/recipe.py` | receitas do Blender (fonte dos modelos); `_shared/molas_kit.py` = kit de formas, luz assada e o Maestro |
| `data/maestro_rig.json` | pontos do Maestro (fonte única: Blender e Godot leem o mesmo arquivo) |
| `assets_src/audio/sfx.json` | pedidos de som (ElevenLabs) |
| `assets_src/ui/BRIEF.md` | brief de direção de arte da UI (CRT de segurança + fita crepe) |
| `assets/` | o que o jogo usa (copiado só pelo `import_to_engine.py`, depois de validado) |
| `scripts/`, `scenes/` | jogo (menu, oficina, noite, HUD, minijogos, recorte) |
| `tools/` | prints (Movie Maker), render interno dos cenários, ícones, texturas de UI, ajuste de import |
| `testes/` | teste automatizado do fluxo com toques reais |
| `docs/fatia_vertical/` | previews 3D, prints de celular (limpos e anotados), relatório de áudio e de modelos |

## Pipeline (skill gamedev-studio)
```bash
SK=<pasta da skill>
python $SK/scripts/make_model.py chr_maestro          # receita -> .glb -> 4 previews -> otimização -> validação
ELEVENLABS_API_KEY=... python $SK/scripts/generate_sfx.py [--only nome]
python $SK/scripts/import_to_engine.py                # valida tudo (modelos, áudio, lint) e só então copia
python tools/godot_import_fix.py && godot --headless --import   # ASTC 4x4 (High Quality), sem mipmap no atlas, loops
python tools/capturar.py                              # 13 prints 2532x1170 / 1170x2532 + checagem de toque (>= 64 pt, área segura, folga 8 px)
xvfb-run -a godot --path . --rendering-driver opengl3 res://testes/teste_fluxo.tscn   # 31 checagens de jogabilidade
```
Luz: a luz principal de cada cenário é **assada na cor de vértice** no Blender (`mk.bake_light`); no Godot o shader
`assets/shaders/cenario.gdshader` usa essa luz como emissão (custo zero) e deixa as luzes dinâmicas (luz do corredor,
susto) somarem por cima. Nenhuma sombra dinâmica.

## Exportar para iPhone (precisa de um Mac com Xcode)
1. Godot 4.8 no Mac → *Editor › Manage Export Templates* → baixar os templates 4.8.
2. *Project › Export › Add… › iOS*: preencha *Bundle Identifier* e *App Store Team ID*; em *Resources › Exclude filters* use `testes/*`.
   A orientação já vem travada em paisagem (`display/window/handheld/orientation = sensor_landscape`); renderer **Mobile** (Metal).
3. Exporte o projeto Xcode, abra no Xcode, assine e rode num iPhone 11 ou mais novo.

## O que ainda não foi verificado (precisa do aparelho)
- 60 fps no iPhone 11: os draw calls foram medidos (10–45 por quadro, teto 100), mas o fps só num iPhone real.
- Prints e testes rodaram no renderer de compatibilidade (OpenGL por software) porque o container não tem Vulkan; o jogo está configurado para o renderer Mobile.
- Vibração (`Input.vibrate_handheld`) e safe area real (`DisplayServer.get_display_safe_area()`) só no aparelho; nos prints a área segura do iPhone é emulada.
- Licença de áudio: a conta ElevenLabs usada é do plano gratuito; confira a licença comercial antes de publicar.

Fontes: VT323 e Old Standard TT (SIL OFL), Permanent Marker (Apache 2.0) — licenças em `assets/fonts/`.
