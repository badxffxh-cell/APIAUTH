# MOLAS — brief de direção de arte da UI

1. **Mundo/tema:** sala de segurança e oficina de uma lanchonete com banda de animatrônicos, 1985. Noite, máquinas, luz falhando.
2. **Metáfora material:** informação = **monitor CRT de segurança** (fósforo verde para vídeo e dados, âmbar para alertas; scanline, curvatura, chiado, rolagem ao trocar de canal). Ação = **etiqueta de fita crepe** colada torta, escrita à mão com marcador preto, como Vicente rotula tudo na oficina.
3. **Paleta (papéis):** fundo `#0b0d0c` (vidro do tubo apagado) · fósforo `#7dff9a` (vídeo, relógio, dados) · âmbar `#ffb347` (títulos, alertas) · fita `#d9c58f` (superfície das ações) · tinta `#1c1a17` (texto na fita) · perigo `#e0412f` (energia baixa, porta, falha de mola) · raro: branco quente `#fff1d0` (só no flash do susto).
4. **Tipografia:** display **VT323** (relógio, energia, câmeras, títulos); rótulos das fitas em **Permanent Marker**; **Old Standard TT** só nos recortes de jornal. Nenhuma Inter/Roboto. Texto mínimo 30 un. (≈ 16 pt no iPhone em paisagem).
5. **Física do toque:** a fita afunda 6 un., desentorta (rotação → 0) e volta com overshoot; a tela CRT dá um "pulo" de 1 quadro ao trocar de câmera; som `ui_clique_crt` + vibração de 20 ms; alertas tremem 4 un. e piscam em âmbar/vermelho. Nada depende de hover.

Layout (paisagem): estado nos cantos de cima (hora à esquerda, energia à direita); ações nos cantos de baixo, ao alcance dos polegares (porta/luz esquerda | porta/luz direita); barra "CÂMERAS" no centro de baixo. Alvo de toque mínimo 120 un. (= 64 pt no iPhone de 390 pt de altura). Tudo dentro de DisplayServer.get_display_safe_area().
